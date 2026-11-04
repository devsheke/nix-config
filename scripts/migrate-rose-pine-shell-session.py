#!/usr/bin/env python3
"""Seed DMS 2 sessions and import legacy state without resetting user choices."""

import argparse
import json
import os
from pathlib import Path
import tempfile
import stat


MARKERS = (".rose-pine-dock-v2", ".rose-pine-dolphin-v1")


def regular_file(path):
    if not stat.S_ISREG(path.lstat().st_mode):
        raise ValueError(f"DMS state must be a regular file: {path}")
    return path.read_text()


def read_session(path):
    original = regular_file(path)
    data = json.loads(original)
    if not isinstance(data, dict):
        raise ValueError("Invalid DMS session")
    if "pinnedApps" in data and (
        not isinstance(data["pinnedApps"], list)
        or not all(isinstance(pin, str) for pin in data["pinnedApps"])
    ):
        raise ValueError("Invalid DMS dock pins")
    if "dockPins" in data and (
        not isinstance(data["dockPins"], dict)
        or not all(isinstance(pins, list) and all(isinstance(pin, str) for pin in pins)
                   for pins in data["dockPins"].values())
    ):
        raise ValueError("Invalid DMS dock pins")
    return original, data


def seed(state_dir, defaults, legacy_dir=None):
    """Import once; an existing 2.0 session always takes precedence."""
    if state_dir.is_symlink():
        raise ValueError("DMS state directory must not be a symlink")
    session = state_dir / "session.json"
    if session.exists() or session.is_symlink():
        read_session(session)
        return False

    source = legacy_dir / "session.json" if legacy_dir else None
    importing = source is not None and (source.exists() or source.is_symlink())
    markers = {}
    if importing:
        if legacy_dir.is_symlink():
            raise ValueError("Legacy DMS state directory must not be a symlink")
        original, _ = read_session(source)
        for name in MARKERS:
            marker = legacy_dir / name
            if marker.exists() or marker.is_symlink():
                markers[name] = regular_file(marker)
        # Existing users' pins remain authoritative even without an old marker.
        markers.setdefault(".rose-pine-dock-v2", "2\n")
    else:
        original, _ = read_session(defaults)

    # Validate every input before creating destination state. Publish the session
    # last so an interrupted import can safely retry with its legacy markers.
    state_dir.mkdir(mode=0o700, parents=True, exist_ok=True)
    state_dir.chmod(0o700)
    for name, content in markers.items():
        atomic_write(state_dir / name, content)
    atomic_write(session, original)
    return True


def atomic_write(path, content):
    fd, temporary = tempfile.mkstemp(prefix=f".{path.name}.", dir=path.parent)
    try:
        with os.fdopen(fd, "w") as stream:
            os.fchmod(stream.fileno(), 0o600)
            stream.write(content)
            stream.flush()
            os.fsync(stream.fileno())
        os.replace(temporary, path)
    finally:
        if os.path.exists(temporary):
            os.unlink(temporary)


def migrate(state_dir, defaults):
    marker = state_dir / ".rose-pine-dock-v2"
    if marker.exists():
        return False
    session = state_dir / "session.json"
    if session.is_symlink():
        raise ValueError("DMS session.json must be a writable regular file")
    original = session.read_text()
    data = json.loads(original)
    pins = json.loads(defaults.read_text())["pinnedApps"]
    if not isinstance(data, dict) or not isinstance(pins, list):
        raise ValueError("Invalid session or dock defaults")
    backup = state_dir / "session.before-rose-pine-dock-v2.json"
    if not backup.exists():
        atomic_write(backup, original)
    data["pinnedApps"] = pins
    atomic_write(session, json.dumps(data, indent=2) + "\n")
    atomic_write(marker, "2\n")
    return True


def migrate_dolphin(state_dir):
    marker = state_dir / ".rose-pine-dolphin-v1"
    if marker.exists():
        return False
    session = state_dir / "session.json"
    if session.is_symlink():
        raise ValueError("DMS session.json must be a writable regular file")
    original, data = read_session(session)
    pin_lists = [data] if "pinnedApps" in data else []
    # DMS 2.0 moves pins into a map keyed by dock ID.
    dock_pins = data.get("dockPins", {})
    changed = "thunar" in data.get("pinnedApps", []) or any("thunar" in pins for pins in dock_pins.values())

    def replace_thunar(original_pins):
        pins = []
        for pin in original_pins:
            if pin == "org.kde.dolphin":
                continue
            replacement = "org.kde.dolphin" if pin == "thunar" else pin
            if replacement == "org.kde.dolphin" and replacement in pins:
                continue
            pins.append(replacement)
        return pins

    if changed:
        backup = state_dir / "session.before-rose-pine-dolphin-v1.json"
        if not backup.exists():
            atomic_write(backup, original)
        for item in pin_lists:
            if "thunar" in item["pinnedApps"]:
                item["pinnedApps"] = replace_thunar(item["pinnedApps"])
        for dock, pins in dock_pins.items():
            if "thunar" in pins:
                dock_pins[dock] = replace_thunar(pins)
        atomic_write(session, json.dumps(data, indent=2) + "\n")
    atomic_write(marker, "1\n")
    return changed


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("state_dir", type=Path)
    parser.add_argument("defaults", type=Path)
    parser.add_argument("--legacy-dir", type=Path)
    args = parser.parse_args()
    seed(args.state_dir, args.defaults, args.legacy_dir)
    migrate_dolphin(args.state_dir)
