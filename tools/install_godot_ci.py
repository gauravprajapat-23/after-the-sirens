#!/usr/bin/env python3
"""Install the hash-pinned Linux M0 editor and selected templates, without sudo."""
from __future__ import annotations

import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess
import tarfile
import urllib.request
import zipfile

ROOT = Path(__file__).resolve().parents[1]


def download(url: str, expected: str, destination: Path) -> None:
    if not destination.exists():
        temporary = destination.with_suffix(destination.suffix + ".partial")
        with urllib.request.urlopen(url, timeout=90) as source, temporary.open("wb") as out:
            while chunk := source.read(1024 * 1024):
                out.write(chunk)
        temporary.replace(destination)
    with destination.open("rb") as source:
        actual = hashlib.file_digest(source, "sha256").hexdigest()
    if actual != expected:
        raise RuntimeError(f"Checksum mismatch: {destination.name}")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--directory", type=Path, default=ROOT / ".toolchain")
    parser.add_argument("--android", action="store_true", help="Also install the pinned JDK/SDK and accept SDK licenses")
    args = parser.parse_args()
    root = args.directory.resolve()
    root.mkdir(parents=True, exist_ok=True)
    all_versions = json.loads((ROOT / "tools/toolchain.lock.json").read_text())
    lock = all_versions["godot"]
    editor = root / "godot-editor.zip"
    templates = root / "godot-templates.tpz"
    download(lock["linux_editor_url"], lock["linux_editor_sha256"], editor)
    download(lock["templates_url"], lock["templates_sha256"], templates)
    binary = root / "godot"
    with zipfile.ZipFile(editor) as archive:
        name = next(name for name in archive.namelist() if name.endswith("linux.x86_64"))
        binary.write_bytes(archive.read(name))
    binary.chmod(0o755)
    data_root = Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local/share"))
    target = data_root / "godot/export_templates" / (lock["version"] + ".stable")
    target.mkdir(parents=True, exist_ok=True)
    wanted = {"version.txt", "windows_debug_x86_64.exe", "windows_release_x86_64.exe",
              "android_debug.apk", "android_release.apk"}
    with zipfile.ZipFile(templates) as archive:
        for name in archive.namelist():
            if Path(name).name in wanted:
                (target / Path(name).name).write_bytes(archive.read(name))
    print(f"Installed verified Godot {lock['version']} at {binary}")
    if args.android:
        android = all_versions["android"]
        java_archive = root / "jdk17.tar.gz"
        command_archive = root / "android-commandline.zip"
        download(android["java_linux_url"], android["java_linux_sha256"], java_archive)
        download(android["command_line_tools_url"], android["command_line_tools_sha256"], command_archive)
        java_dir = root / "jdk17"
        java_dir.mkdir(exist_ok=True)
        with tarfile.open(java_archive) as archive:
            for member in archive.getmembers():
                parts = Path(member.name).parts
                if len(parts) <= 1:
                    continue
                member.name = str(Path(*parts[1:]))
                archive.extract(member, java_dir, filter="data")
        sdk = root / "android-sdk"
        with zipfile.ZipFile(command_archive) as archive:
            for item in archive.infolist():
                if item.is_dir():
                    continue
                parts = Path(item.filename).parts
                if parts[0] != "cmdline-tools" or ".." in parts:
                    raise RuntimeError("Unexpected Android tools archive path")
                path = sdk / "cmdline-tools/latest" / Path(*parts[1:])
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_bytes(archive.read(item))
                if parts[1] == "bin":
                    path.chmod(0o755)
        env = os.environ.copy()
        env["JAVA_HOME"] = str(java_dir)
        manager = [str(sdk / "cmdline-tools/latest/bin/sdkmanager"), "--sdk_root=" + str(sdk)]
        subprocess.run(manager + ["--licenses"], input="y\n" * 100, text=True, env=env, check=True)
        subprocess.run(manager + ["platform-tools", "build-tools;" + android["build_tools"],
                                  "platforms;" + android["sdk_platform"]], env=env, check=True)
        print(f"ATS_JAVA_SDK={java_dir}\nATS_ANDROID_SDK={sdk}")


if __name__ == "__main__":
    main()
