#!/usr/bin/env python3
"""Static integration checks for SWORDMASTERS physics and destruction batch."""
from pathlib import Path

root = Path(__file__).resolve().parents[1]
errors = []

def read(path):
    file = root / path
    if not file.is_file():
        errors.append(f"Missing required file: {path}")
        return ""
    return file.read_text(encoding="utf-8")

config = read("src/shared/Config/PhysicsConfig.lua")
server = read("src/server/Services/PhysicsService.lua")
client = read("src/client/Controllers/PhysicsController.lua")
sandbox = read("src/server/Services/SandboxService.lua")
destruction = read("src/server/Services/WorldDestructionService.lua")
melee = read("src/server/Services/MeleeCombatService.lua")
remote_names = read("src/shared/RemoteNames.lua")
remote_service = read("src/server/Services/RemoteService.lua")
server_boot = read("src/server/Bootstrap.server.lua")
client_boot = read("src/client/Bootstrap.client.lua")

for token in ["MaximumGrabDistance", "MaximumObjectMass", "MaximumForce", "ThrowSpeed", "PushImpulse", "PullImpulse"]:
    if token not in config:
        errors.append(f"Physics configuration missing {token}")

for token in ['"Grab"', '"Move"', '"Release"', '"Throw"', '"Push"', '"Pull"', "AlignPosition", "AlignOrientation", "SetNetworkOwner(nil)", "ApplyImpulse", "SwordmastersPhysicsObject", "OwnerUserId", 'action ~= "Throw"', 'action ~= "Release"']:
    if token not in server:
        errors.append(f"Server physics handling missing {token}")

for token in ["GrabKey", "ThrowKey", "PushKey", "PullKey", "aimDirection", "RunService.Heartbeat"]:
    if token not in client:
        errors.append(f"Physics keyboard controller missing {token}")

if 'model:SetAttribute("SwordmastersPhysicsObject", true)' not in sandbox or 'part:SetAttribute("SwordmastersPhysicsObject", true)' not in sandbox:
    errors.append("Sandbox-spawned props are not marked for server physics interactions")
if 'model:GetAttribute("SwordmastersHeldByUserId")' not in sandbox or 'model:GetAttribute("HeldByUserId")' not in server:
    errors.append("Physics and prompt carry systems do not protect against conflicting holds")

for token in ["SwordmastersDestructible", "SwordmastersMaxDurability", "SwordmastersDurability", "SwordmastersStructuralRole", "SwordmastersOriginalSupportCount", "collapseStructure", "spawnDebris", "MAX_DEBRIS", "DamagePart", "DataStoreService", "GetAsync", "UpdateAsync", "SwordmastersStableDestructionId", "MAX_SAVED_DESTROYED_PARTS", "persistenceVersion", "saveVersion"]:
    if token not in destruction:
        errors.append(f"World destruction system missing {token}")

if "WorldDestructionService.DamagePart" not in melee:
    errors.append("Melee weapons are not integrated with destructible world parts")

for token in ["PhysicsRequest", "PhysicsState"]:
    if token not in remote_names or token not in remote_service:
        errors.append(f"Physics remote is not registered: {token}")

if "PhysicsService.Initialize()" not in server_boot or "WorldDestructionService.Initialize()" not in server_boot:
    errors.append("Server bootstrap is missing physics/destruction initialization")
if "PhysicsController.Initialize()" not in client_boot:
    errors.append("Client bootstrap is missing physics controls")

if errors:
    print("\n".join("ERROR: " + error for error in errors))
    raise SystemExit(1)
print("SWORDMASTERS physics and destruction integration checks passed.")
