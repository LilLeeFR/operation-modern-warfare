#!/usr/bin/env python3
"""Static integration checks for SWORDMASTERS stages 31-40."""
from pathlib import Path
root = Path(__file__).resolve().parents[1]
errors = []
def read(path):
    p = root / path
    if not p.is_file():
        errors.append(f"Missing required file: {path}")
        return ""
    return p.read_text(encoding="utf-8")

config = read("src/shared/Config/MeleeWeaponConfig.lua")
server = read("src/server/Services/MeleeCombatService.lua")
client = read("src/client/Controllers/MeleeWeaponController.lua")
remote_names = read("src/shared/RemoteNames.lua")
remote_service = read("src/server/Services/RemoteService.lua")
server_boot = read("src/server/Bootstrap.server.lua")
client_boot = read("src/client/Bootstrap.client.lua")
visuals = read("src/server/Services/CharacterVisualService.lua")
mesh_armor = read("src/server/Services/MeshArmorService.lua")
required_weapons = ["TrainingSword", "Shortsword", "Longsword", "Greatsword", "BattleAxe", "Warhammer", "Mace", "Spear", "Halberd", "Lance", "OakShield", "KiteShield", "Longbow", "Crossbow"]
for weapon in required_weapons:
    if weapon not in config:
        errors.append(f"Missing medieval weapon definition: {weapon}")
if "ProjectileSpeed=165" not in config or "ProjectileSpeed=225" not in config:
    errors.append("Longbow and crossbow must have distinct projectile flight profiles")
for token in ["GetPartBoundsInBox", "workspace:Raycast", "sightParams", "IsDescendantOf", "RunService.Heartbeat", "fireArrow", "aimDirection", "BlockStart", "BlockEnd", "ParryWindow", "ArmorRating", "SWORDMASTERS_EquippedShield", "MeleeRequest"]:
    if token not in server:
        errors.append(f"Melee server validation is missing: {token}")
for token in ["tool.Activated", "camera.CFrame.LookVector", "BlockKey", "Enum.KeyCode.V", "MeleeRequest"]:
    if token not in client:
        errors.append(f"PC melee control is missing: {token}")
for token in ["MeleeRequest", "MeleeState"]:
    if token not in remote_names or token not in remote_service:
        errors.append(f"Melee remote is not registered: {token}")
if "MeleeCombatService.Initialize()" not in server_boot:
    errors.append("Server bootstrap does not initialize MeleeCombatService")
if "MeleeWeaponController.Initialize()" not in client_boot:
    errors.append("Client bootstrap does not initialize MeleeWeaponController")
if "SWORDMASTERS_R6_KnightArmorTemplate" not in visuals or visuals.count("addImportedR6Armor(") < 2:
    errors.append("R6 appearance pipeline does not actually apply the owner's imported Blender armor")
if "AssetService" in visuals or "125699725030648" in visuals or "AssetService" in mesh_armor or "125699725030648" in mesh_armor:
    errors.append("R6 appearance pipeline must not load a substitute Creator Store armor asset")
if "SWORDMASTERS_R6_KnightArmorTemplate" not in mesh_armor:
    errors.append("Mesh armor service must use the supplied Blender model")
for token in ['Head = "Head"', 'Torso = "Torso"', 'LeftArm = "Left Arm"', 'RightArm = "Right Arm"', 'HipScabbard = "Torso"', 'BackScabbard = "Torso"', '^([%a]+)_', 'SwordmastersBlenderArmorGroups']:
    if token not in visuals:
        errors.append(f"Blender armor R6 group mapping is missing: {token}")
if errors:
    print("\n".join("ERROR: " + error for error in errors))
    raise SystemExit(1)
print("SWORDMASTERS stages 31-40 static integration checks passed.")
