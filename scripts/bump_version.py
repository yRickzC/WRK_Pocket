#!/usr/bin/env python3
"""Bump the Godot project version using the project's release convention."""

from __future__ import annotations

import re
import subprocess
import sys
from pathlib import Path


PROJECT = Path("project.godot")
PRESETS = Path("export_presets.cfg")
VERSION_PATTERN = re.compile(r'^config/version="(\d+)\.(\d+)\.(\d+)"$', re.MULTILINE)


def commits_for_range(base: str, head: str) -> list[str]:
    if not base or set(base) == {"0"}:
        command = ["git", "log", "--format=%B", "-1", head]
    else:
        command = ["git", "log", "--format=%B", f"{base}..{head}"]
    result = subprocess.run(command, check=True, capture_output=True, text=True)
    return [message.strip() for message in result.stdout.split("\x00") if message.strip()] or [result.stdout.strip()]


def bump_kind(messages: list[str]) -> str:
    if any(
        "BREAKING CHANGE:" in message
        or re.search(r"^[a-z]+(?:\([^\n)]*\))?!:", message, re.MULTILINE)
        for message in messages
    ):
        return "major"
    if any(re.search(r"^feat(?:\([^\n)]*\))?:", message, re.MULTILINE) for message in messages):
        return "minor"
    return "patch"


def next_version(current: tuple[int, int, int], kind: str) -> tuple[int, int, int]:
    major, minor, patch = current
    if kind == "major":
        return major + 1, 0, 0
    if kind == "minor":
        return major, minor + 1, 0
    return major, minor, patch + 1


def android_version_code(version: tuple[int, int, int]) -> int:
    major, minor, patch = version
    if minor >= 1000 or patch >= 1000:
        raise ValueError("Android version code supports fewer than 1000 minor and patch releases")
    code = major * 1_000_000 + minor * 1_000 + patch
    if code > 2_100_000_000:
        raise ValueError("Android version code exceeds the Play Store limit")
    return code


def main() -> int:
    if len(sys.argv) == 2 and sys.argv[1] in {"major", "minor", "patch"}:
        kind = sys.argv[1]
    elif len(sys.argv) == 4 and sys.argv[1] == "--range":
        kind = bump_kind(commits_for_range(sys.argv[2], sys.argv[3]))
    else:
        print("Usage: bump_version.py major|minor|patch | --range BASE HEAD", file=sys.stderr)
        return 2

    project = PROJECT.read_text(encoding="utf-8")
    match = VERSION_PATTERN.search(project)
    if not match:
        raise SystemExit("project.godot must contain application/config/version in X.Y.Z form")

    current = tuple(map(int, match.groups()))
    updated = next_version(current, kind)
    version_text = ".".join(map(str, updated))
    project = VERSION_PATTERN.sub(f'config/version="{version_text}"', project, count=1)
    PROJECT.write_text(project, encoding="utf-8")

    presets = PRESETS.read_text(encoding="utf-8")
    android_preset = re.search(r"(?ms)^\[preset\.3\.options\]\n(.*?)(?=^\[preset\.|\Z)", presets)
    if not android_preset:
        raise SystemExit("Android export preset [preset.3.options] was not found")
    options = android_preset.group(1)
    if "version/code=" not in options:
        raise SystemExit("Android export preset is missing version/code")
    updated_options = re.sub(
        r"^version/code=\d+$",
        f"version/code={android_version_code(updated)}",
        options,
        count=1,
        flags=re.MULTILINE,
    )
    PRESETS.write_text(presets[: android_preset.start(1)] + updated_options + presets[android_preset.end(1) :], encoding="utf-8")
    print(version_text)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
