#!/usr/bin/env python3
"""Set only the two local SDK paths in Godot's existing editor settings."""
from __future__ import annotations

import json
import os
from pathlib import Path
import platform


def main() -> None:
    java = os.environ.get("ATS_JAVA_SDK", "")
    sdk = os.environ.get("ATS_ANDROID_SDK", "")
    if not java or not sdk:
        raise RuntimeError("Set ATS_JAVA_SDK and ATS_ANDROID_SDK to local installed toolchains.")
    if platform.system() == "Windows":
        config = Path(os.environ["APPDATA"]) / "Godot"
    elif platform.system() == "Darwin":
        config = Path.home() / "Library/Application Support/Godot"
    else:
        config = Path(os.environ.get("XDG_CONFIG_HOME", Path.home() / ".config")) / "godot"
    path = config / "editor_settings-4.7.tres"
    if not path.is_file():
        raise RuntimeError("Run the Godot editor import once to create the local settings resource.")
    text = path.read_text()
    sections = [line.strip() for line in text.splitlines() if line.startswith("[")]
    if not sections or sections[-1] != "[resource]":
        raise RuntimeError("Unexpected editor settings structure; configure Android paths in the editor UI.")
    updates = {"export/android/java_sdk_path": str(Path(java).resolve()),
               "export/android/android_sdk_path": str(Path(sdk).resolve())}
    lines = [line for line in text.splitlines()
             if line.partition("=")[0].strip() not in updates]
    lines += [key + " = " + json.dumps(value) for key, value in updates.items()]
    temporary = path.with_suffix(".m0.tmp")
    temporary.write_text("\n".join(lines) + "\n")
    temporary.chmod(path.stat().st_mode & 0o777)
    temporary.replace(path)
    print("M0_ANDROID_EDITOR_CONFIGURED: existing settings preserved; two local SDK paths updated")


if __name__ == "__main__":
    main()
