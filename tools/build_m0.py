#!/usr/bin/env python3
"""Run M0 checks and export both platforms; record exact source and artifact hashes."""
from __future__ import annotations

import argparse
import hashlib
import json
import os
from pathlib import Path
import platform
import re
import shutil
import subprocess
import sys
import time
import zipfile

ROOT = Path(__file__).resolve().parents[1]


def sha256(path: Path) -> str:
    with path.open("rb") as source:
        return hashlib.file_digest(source, "sha256").hexdigest()


def validate_suite(output: str, suite: str, expected: int) -> dict:
    summaries = []
    for line in output.splitlines():
        try:
            value = json.loads(line)
        except json.JSONDecodeError:
            continue
        if isinstance(value, dict) and value.get("suite") == suite:
            summaries.append(value)
    if len(summaries) != 1:
        raise RuntimeError(f"Expected one completion summary for {suite}")
    summary = summaries[0]
    if (type(summary.get("passed")) is not int or summary["passed"] != expected
            or type(summary.get("failed")) is not int or summary["failed"] != 0
            or summary.get("failures") != []):
        raise RuntimeError(f"{suite} must report {expected} passed checks and zero failures: {summary}")
    return summary


def validate_smoke(output: str) -> dict:
    lines = output.splitlines()
    checks = [line for line in lines if line.startswith("M0_CHECK_OK:")]
    if (len(checks) != 21 or len(set(checks)) != 21
            or sum(line.startswith("M0_SCENE_SMOKE_OK:") for line in lines) != 1
            or "M0_SCENE_SMOKE_FAIL:" in output):
        raise RuntimeError("Scene smoke must finish with its success marker, 21 distinct checks, and no failures")
    return {"suite": "m0_scene_smoke", "passed": len(checks), "failed": 0}


def validate_android_metadata(badging: str, manifest: str, abis: list[str]) -> dict:
    def field(text: str, pattern: str) -> str:
        matches = re.findall(pattern, text, re.MULTILINE)
        if len(matches) != 1:
            raise RuntimeError(f"Missing or ambiguous Android metadata: {pattern}")
        return matches[0]

    package = field(badging, r"^package: name='([^']+)'")
    minimum = int(field(badging, r"^minSdkVersion:'(\d+)'$"))
    target = int(field(badging, r"^targetSdkVersion:'(\d+)'$"))
    native = re.findall(r"'([^']+)'", field(badging, r"^native-code:\s*(.+)$"))
    xml_package = field(manifest, r'^\s*A: package="([^"]+)"')
    xml_minimum = int(field(manifest, r"^\s*A: [^\n]*:minSdkVersion\([^)]*\)=(\d+)\s*$"))
    xml_target = int(field(manifest, r"^\s*A: [^\n]*:targetSdkVersion\([^)]*\)=(\d+)\s*$"))
    if package != "com.gauravprajapat.afterthesirens.m0" or xml_package != package:
        raise RuntimeError(f"Unexpected Android package identity: {package} / {xml_package}")
    if (minimum, target, xml_minimum, xml_target) != (24, 36, 24, 36):
        raise RuntimeError(f"Unexpected Android SDK metadata: {(minimum, target, xml_minimum, xml_target)}")
    if native != ["arm64-v8a"] or abis != ["arm64-v8a"]:
        raise RuntimeError(f"Unexpected Android ABIs: badging={native}, archive={abis}")
    if "android.permission.INTERNET" in badging or "android.permission.INTERNET" in manifest:
        raise RuntimeError("M0 APK unexpectedly requests INTERNET permission")
    return {"package": package, "min_sdk": minimum, "target_sdk": target,
            "abis": abis, "internet_permission": False,
            "provisional_device_test_floor_sdk": 29, "physical_install": "not run"}


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default="godot")
    parser.add_argument("--output", type=Path, default=ROOT / "builds/m0")
    parser.add_argument("--verify-only", action="store_true")
    args = parser.parse_args()
    out = args.output.resolve()
    logs = out / "logs"
    report: dict = {"result": "running", "mode": "verify-only" if args.verify_only else "paired-export",
                    "steps": [], "artifacts": [],
                    "physical_windows_playtest": "not run by this script",
                    "physical_android_playtest": "not run by this script"}
    env = os.environ.copy()
    if env.get("ATS_JAVA_SDK"):
        env["JAVA_HOME"] = env["ATS_JAVA_SDK"]

    def write_report() -> None:
        (out / "results.json").write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")

    def run(name: str, command: list[str], timeout: int = 300, validator=None) -> str:
        print(f"Running {name}...", flush=True)
        start = time.monotonic()
        output = ""
        step = {"name": name, "exit_code": None, "passed": False}
        try:
            result = subprocess.run(command, cwd=ROOT, env=env, text=True, encoding="utf-8", errors="replace",
                                    stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=timeout)
            output = result.stdout or ""
            step["exit_code"] = result.returncode
            if result.returncode != 0 or any(token in output for token in ("SCRIPT ERROR:", "Parse Error:", "ERROR:")):
                raise RuntimeError(f"{name} failed; see {logs / (name + '.log')}")
            if validator is not None:
                step["evidence"] = validator(output)
            step["passed"] = True
        except subprocess.TimeoutExpired as error:
            output = error.stdout or ""
            if isinstance(output, bytes):
                output = output.decode("utf-8", errors="replace")
            step.update({"timed_out": True, "error": f"{name} timed out after {timeout} seconds"})
            raise RuntimeError(step["error"]) from error
        except (OSError, RuntimeError, ValueError) as error:
            step["error"] = str(error)
            raise
        finally:
            step["seconds"] = round(time.monotonic() - start, 3)
            report["steps"].append(step)
            suffix = "\nM0_RUN_FAILED: " + step["error"] + "\n" if "error" in step else ""
            (logs / (name + ".log")).write_text(output + suffix, encoding="utf-8")
            write_report()
        print(f"Passed {name}", flush=True)
        return output

    base = [args.godot, "--headless", "--path", str(ROOT / "game")]
    try:
        out.mkdir(parents=True, exist_ok=True)
        write_report()  # Invalidate an earlier success before any preflight command.
        logs.mkdir(exist_ok=True)
        report["host"] = platform.platform()
        (out / "source_manifest.json").unlink(missing_ok=True)
        version = run("godot-version", [args.godot, "--version"], 30).strip()
        report["godot"] = version
        if not version.startswith("4.7.2.stable"):
            raise RuntimeError(f"Expected the M0 candidate Godot 4.7.2.stable; found {version}")
        report["source_revision"] = run("source-revision", ["git", "rev-parse", "HEAD"], 30).strip()
        report["working_tree_dirty"] = bool(run("source-status", ["git", "status", "--porcelain"], 30).strip())
        run("import", base + ["--editor", "--import"])
        source_paths = []
        for base_path in (ROOT / "game", ROOT / "tools", ROOT / "third_party"):
            for path in base_path.rglob("*"):
                relative = path.relative_to(ROOT)
                if (not path.is_file() or path.is_relative_to(out)
                        or any(part in (".godot", "__pycache__", ".git", "builds", "exports") for part in relative.parts)
                        or relative.parts[:3] == ("game", "android", "build")
                        or path.name in ("export_credentials.cfg", "local.properties", ".DS_Store", "Thumbs.db")
                        or path.name.startswith(".env") or path.suffix.lower() in (".keystore", ".jks", ".pyc", ".tmp")):
                    continue
                source_paths.append(path)
        sources = {str(path.relative_to(ROOT)): sha256(path) for path in sorted(source_paths)}
        (out / "source_manifest.json").write_text(json.dumps(sources, indent=2) + "\n", encoding="utf-8")
        report["source_manifest_sha256"] = sha256(out / "source_manifest.json")
        run("state-tests", base + ["--script", "res://tests/test_m0_state.gd"],
            validator=lambda output: validate_suite(output, "m0_state", 42))
        run("save-tests", base + ["--script", "res://tests/test_m0_integration.gd"],
            validator=lambda output: validate_suite(output, "m0_save_integration", 45))
        run("scene-smoke", base + ["--", "--smoke-test"], validator=validate_smoke)
        if not args.verify_only:
            if not env.get("ATS_JAVA_SDK") or not env.get("ATS_ANDROID_SDK"):
                raise RuntimeError("Set ATS_JAVA_SDK and ATS_ANDROID_SDK for paired exports.")
            shutil.copytree(ROOT / "third_party", out / "third_party", dirs_exist_ok=True)
            run("android-settings", [sys.executable, str(ROOT / "tools/configure_android.py")])
            windows = out / "windows/AfterTheSirens-M0.exe"
            android = out / "android/AfterTheSirens-M0.apk"
            windows.parent.mkdir(exist_ok=True)
            android.parent.mkdir(exist_ok=True)
            run("windows-export", base + ["--export-debug", "Windows Desktop", str(windows)], 600)
            run("android-export", base + ["--export-debug", "Android Debug", str(android)], 600)
            android_lock = json.loads((ROOT / "tools/toolchain.lock.json").read_text())["android"]
            sdk_tools = Path(env["ATS_ANDROID_SDK"]) / "build-tools" / android_lock["build_tools"]
            signing_tool = "apksigner.bat" if os.name == "nt" else "apksigner"
            run("android-signature", [str(sdk_tools / signing_tool), "verify", "--verbose", str(android)])
            align_tool = "zipalign.exe" if os.name == "nt" else "zipalign"
            run("android-alignment", [str(sdk_tools / align_tool), "-c", "-P", "16", "4", str(android)])
            aapt_tool = "aapt2.exe" if os.name == "nt" else "aapt2"
            badging = run("android-package", [str(sdk_tools / aapt_tool), "dump", "badging", str(android)])
            with zipfile.ZipFile(android) as archive:
                abis = sorted({n.split('/')[1] for n in archive.namelist() if n.startswith('lib/') and n.endswith('.so')})
            run("android-manifest", [str(sdk_tools / aapt_tool), "dump", "xmltree", str(android), "--file", "AndroidManifest.xml"],
                validator=lambda output: validate_android_metadata(badging, output, abis))
            report["android_package"] = report["steps"][-1]["evidence"]
            data = windows.read_bytes()
            pe_offset = int.from_bytes(data[0x3C:0x40], "little")
            if data[:2] != b"MZ" or data[pe_offset:pe_offset + 6] != b"PE\0\0d\x86":
                raise RuntimeError("Windows artifact is not an x86_64 PE executable")
            for path in [windows, android]:
                report["artifacts"].append({"path": str(path.relative_to(out)), "bytes": path.stat().st_size,
                                            "sha256": sha256(path)})
        report["result"] = "passed"
        return 0
    except (OSError, RuntimeError, ValueError, zipfile.BadZipFile, subprocess.SubprocessError) as error:
        report["result"] = "failed"
        report["error"] = str(error)
        print(str(error), file=sys.stderr)
        return 1
    finally:
        if report["result"] == "running":
            report.update({"result": "failed", "error": "Build interrupted before completion"})
        try:
            write_report()
        except OSError as error:
            print(f"Could not write build evidence: {error}", file=sys.stderr)
            return 1


if __name__ == "__main__":
    raise SystemExit(main())
