#!/usr/bin/env python3
"""Capture actual Mobile-renderer frames on Linux software Vulkan, not device proof."""
from __future__ import annotations

import argparse
import json
import os
from pathlib import Path
import subprocess
import sys
import time

ROOT = Path(__file__).resolve().parents[1]


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default=str(ROOT / ".toolchain/godot"))
    args = parser.parse_args()
    out = ROOT / "builds/m0/captures"
    report = {"result": "running", "environment": "Linux software Vulkan; physical review not run", "captures": []}
    layouts = [("windows-layout", "1280x720", []), ("touch-layout", "1440x648", ["--touch-controls"])]

    def write_report() -> None:
        (out / "capture-results.json").write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")

    try:
        out.mkdir(parents=True, exist_ok=True)
        write_report()
        for name, _, _ in layouts:
            for suffix in (".png", ".log"):
                (out / (name + suffix)).unlink(missing_ok=True)
        drivers = sorted(Path("/usr/share/vulkan/icd.d").glob("*lvp*.json"))
        if not drivers:
            raise RuntimeError("Install Mesa's Vulkan software driver before capturing.")
        env = os.environ.copy()
        env["VK_ICD_FILENAMES"] = str(drivers[0])
        report["vulkan_icd"] = str(drivers[0])
        for name, resolution, extra in layouts:
            destination = out / (name + ".png")
            command = ["xvfb-run", "-a", "-s", "-screen 0 1440x900x24", args.godot,
                       "--audio-driver", "Dummy", "--path", str(ROOT / "game"), "--resolution", resolution, "--",
                       "--capture-path=" + str(destination)] + extra
            start, output = time.monotonic(), ""
            capture = {"name": name, "passed": False, "exit_code": None}
            try:
                result = subprocess.run(command, env=env, text=True, encoding="utf-8", errors="replace",
                                        stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=90)
                output = result.stdout or ""
                capture["exit_code"] = result.returncode
                if (result.returncode or "M0_CAPTURE_SAVED:" not in output
                        or any(token in output for token in ("ERROR:", "SCRIPT ERROR:", "Parse Error:"))
                        or not destination.is_file() or destination.read_bytes()[:8] != b"\x89PNG\r\n\x1a\n"):
                    raise RuntimeError(f"Failed rendered capture: {name}")
                capture["passed"] = True
            except subprocess.TimeoutExpired as error:
                output = error.stdout or ""
                if isinstance(output, bytes):
                    output = output.decode("utf-8", errors="replace")
                capture.update({"timed_out": True, "error": f"{name} capture timed out after 90 seconds"})
                raise RuntimeError(capture["error"]) from error
            except (OSError, RuntimeError) as error:
                capture["error"] = str(error)
                raise
            finally:
                capture["seconds"] = round(time.monotonic() - start, 3)
                report["captures"].append(capture)
                suffix = "\nM0_CAPTURE_FAILED: " + capture["error"] + "\n" if "error" in capture else ""
                (out / (name + ".log")).write_text(output + suffix, encoding="utf-8")
                write_report()
            print(f"Captured {name}: Linux software Vulkan; physical platform review remains pending")
        report["result"] = "passed"
        return 0
    except (OSError, RuntimeError, subprocess.SubprocessError) as error:
        report.update({"result": "failed", "error": str(error)})
        print(str(error), file=sys.stderr)
        return 1
    finally:
        if report["result"] == "running":
            report.update({"result": "failed", "error": "Capture interrupted before completion"})
        try:
            write_report()
        except OSError as error:
            print(f"Could not write capture evidence: {error}", file=sys.stderr)
            return 1


if __name__ == "__main__":
    raise SystemExit(main())
