#!/usr/bin/env python3
"""Structural validation for the Rojo project; does not replace Studio testing."""
from __future__ import annotations

import json
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
PROJECT_FILE = ROOT / "default.project.json"

REQUIRED_FILES = [
    "src/shared/Config/GameConfig.lua",
    "src/shared/RemoteNames.lua",
    "src/shared/Util/Logger.lua",
    "src/server/Bootstrap.server.lua",
    "src/server/Services/RemoteService.lua",
    "src/server/Services/PlayerService.lua",
    "src/client/Bootstrap.client.lua",
    "src/client/Controllers/InputController.lua",
    "src/client/Controllers/PlayerController.lua",
    "src/client/Controllers/CameraController.lua",
    "src/client/Controllers/CharacterController.lua",
    "src/client/Controllers/AnimationController.lua",
]

def fail(message: str) -> None:
    print(f"FAIL: {message}")
    raise SystemExit(1)

def main() -> None:
    if not PROJECT_FILE.is_file():
        fail("default.project.json is missing")
    try:
        project = json.loads(PROJECT_FILE.read_text(encoding="utf-8"))
    except json.JSONDecodeError as exc:
        fail(f"default.project.json is invalid JSON: {exc}")

    if project.get("name") != "OperationModernWarfare":
        fail("unexpected Rojo project name")
    tree = project.get("tree", {})
    if tree.get("$className") != "DataModel":
        fail("Rojo root must be a DataModel")

    for relative in REQUIRED_FILES:
        path = ROOT / relative
        if not path.is_file():
            fail(f"required source file missing: {relative}")
        content = path.read_text(encoding="utf-8")
        if not content.strip():
            fail(f"required source file is empty: {relative}")

    mappings = [
        ("ReplicatedStorage", "Shared", "src/shared"),
        ("ServerScriptService", "Server", "src/server"),
        ("StarterPlayer", "StarterPlayerScripts", "Client", "src/client"),
    ]
    try:
        assert tree["ReplicatedStorage"]["Shared"]["$path"] == mappings[0][2]
        assert tree["ServerScriptService"]["Server"]["$path"] == mappings[1][2]
        assert tree["StarterPlayer"]["StarterPlayerScripts"]["Client"]["$path"] == mappings[2][3]
    except (KeyError, AssertionError):
        fail("Rojo service mappings do not match expected source folders")

    if (ROOT / "index.html").exists():
        fail("legacy browser entrypoint remains in repository root")

    print(f"PASS: Rojo JSON and {len(REQUIRED_FILES)} required source files validated.")
    print("NOTE: This is structural validation only; run Rojo and Roblox Studio tests separately.")

if __name__ == "__main__":
    main()
