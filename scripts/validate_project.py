#!/usr/bin/env python3
"""Structural validation for the SWORDMASTERS Roblox/Rojo project."""
from pathlib import Path
import json
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
errors = []

def require_file(relative):
    path = ROOT / relative
    if not path.is_file():
        errors.append(f"Missing required file: {relative}")
    return path

def read(relative):
    path = require_file(relative)
    return path.read_text(encoding="utf-8") if path.is_file() else ""

project_path = require_file("default.project.json")
if project_path.is_file():
    try:
        project = json.loads(project_path.read_text(encoding="utf-8"))
        if project.get("name") != "SWORDMASTERS":
            errors.append("Rojo project name must be SWORDMASTERS")
        tree = project["tree"]
        expected = [
            tree["ReplicatedStorage"]["Shared"]["$path"],
            tree["ServerScriptService"]["Server"]["$path"],
            tree["StarterPlayer"]["StarterPlayerScripts"]["Client"]["$path"],
        ]
        if expected != ["src/shared", "src/server", "src/client"]:
            errors.append("Rojo source mappings do not match src/shared, src/server, and src/client")
    except (ValueError, KeyError, TypeError) as exc:
        errors.append(f"Invalid Rojo project configuration: {exc}")

required = [
    "src/server/Bootstrap.server.lua",
    "src/server/Services/RemoteService.lua",
    "src/server/Services/PlayerLifecycleService.lua",
    "src/server/Services/WorldFoundationService.lua",
    "src/server/Services/WorldGenerationService.lua",
    "src/server/Services/WorldQualityService.lua",
    "src/server/Services/CharacterVisualService.lua",
    "src/server/Services/MeshArmorService.lua",
    "src/server/Services/RagdollService.lua",
    "src/server/Services/CharacterQualityService.lua",
    "src/shared/Config/CharacterVisualConfig.lua",
    "docs/SWORDMASTERS_CHARACTERS.md",
    "src/client/Bootstrap.client.lua",
    "src/client/Controllers/InputController.lua",
    "src/client/Controllers/CameraController.lua",
    "src/client/Controllers/CharacterController.lua",
    "src/client/Controllers/AnimationController.lua",
    "src/shared/Config/GameConfig.lua",
    "src/shared/Config/MapConfig.lua",
    "src/shared/Config/EnvironmentConfig.lua",
    "src/shared/RemoteNames.lua",
    "docs/SWORDMASTERS_FOUNDATION.md",
]
for relative in required:
    require_file(relative)

game_config = read("src/shared/Config/GameConfig.lua")
if 'ProjectName = "SWORDMASTERS"' not in game_config:
    errors.append("GameConfig must identify SWORDMASTERS")
if "MaximumPlayers = 4" not in game_config:
    errors.append("GameConfig must set the four-player maximum")
if 'Platform = "PC"' not in game_config:
    errors.append("GameConfig must identify PC controls")

server_bootstrap = read("src/server/Bootstrap.server.lua")
for name in ("RemoteService", "PlayerLifecycleService", "WorldFoundationService", "WorldGenerationService", "WorldQualityService", "CharacterVisualService", "RagdollService"):
    if f"{name}.Initialize()" not in server_bootstrap:
        errors.append(f"Server bootstrap does not initialize {name}")
if "Players.CharacterAutoLoads = false" not in server_bootstrap:
    errors.append("Automatic Roblox avatar spawning must remain disabled")
player_lifecycle = read("src/server/Services/PlayerLifecycleService.lua")
if "LoadCharacterWithHumanoidDescriptionAsync" not in player_lifecycle:
    errors.append("Players must load randomized human descriptions instead of personal avatars")
if 'GetService("AssetService")' not in player_lifecycle or "ROBLOXIAN_2_BUNDLE_ID = 311" not in player_lifecycle:
    errors.append("Player characters must load the actual Robloxian 2.0 bundle, not a proportion approximation")
if "GetBundleDetailsAsync(ROBLOXIAN_2_BUNDLE_ID)" not in player_lifecycle or "GetHumanoidDescriptionFromOutfitIdAsync(outfitId)" not in player_lifecycle:
    errors.append("Robloxian 2.0 body-part meshes must be retrieved from the official bundle outfit")
if "getRobloxian2DescriptionTemplate():Clone()" not in player_lifecycle:
    errors.append("Each randomized spawn must clone the real Robloxian 2.0 body description")
if "description.BodyTypeScale = 0" not in player_lifecycle or "description.ProportionScale = 0" not in player_lifecycle:
    errors.append("Robloxian 2.0 body proportions must not be replaced with Rthro scaling")
if "description.HeadScale = 1.0" not in player_lifecycle:
    errors.append("Random human characters must use a proportionate head size for helmet fitting")
if "Instance.new(\"HumanoidDescription\")" in player_lifecycle:
    errors.append("Player character generation must not silently fall back to a generic default R15 body")
if "humanoid.Died" not in player_lifecycle or "LoadRandomCharacter" not in player_lifecycle:
    errors.append("Random human characters must respawn through the custom appearance pipeline")
if "spawningEnabled" not in player_lifecycle or "PlayerLifecycleService.EnableSpawning()" not in server_bootstrap:
    errors.append("Randomized character spawning must wait until world generation completes")
if "Players.CharacterAutoLoads = true" in player_lifecycle:
    errors.append("PlayerLifecycleService must not re-enable auto-spawn during world generation")
if "placeCharacterAtWorldSpawn" not in player_lifecycle or 'FindFirstChild("SwordmastersSpawn")' not in player_lifecycle or "character:PivotTo(spawn.CFrame * CFrame.new(0, 5, 0))" not in player_lifecycle:
    errors.append("PlayerLifecycleService must place characters safely above the dedicated world spawn")
if re.search(r"CampaignService|VehicleService|RadioService|MatchService", server_bootstrap):
    errors.append("Military services must not be started by the SWORDMASTERS server bootstrap")

client_bootstrap = read("src/client/Bootstrap.client.lua")
for name in ("InputController", "CameraController", "CharacterController", "AnimationController"):
    if f"{name}.Initialize()" not in client_bootstrap:
        errors.append(f"Client bootstrap does not initialize {name}")
if re.search(r"VehicleController|MatchController|WeaponController", client_bootstrap):
    errors.append("Military controllers must not be started by the SWORDMASTERS client bootstrap")

remote_names = read("src/shared/RemoteNames.lua")
remote_service = read("src/server/Services/RemoteService.lua")
for name in ("ClientRequest", "ServerNotice", "GetBootstrap", "SandboxRequest", "CombatRequest", "MagicRequest", "ObjectRequest"):
    if f"{name} =" not in remote_names:
        errors.append(f"Missing remote identifier: {name}")
    if name not in remote_service:
        errors.append(f"RemoteService does not create or configure {name}")


character_visual = read("src/server/Services/CharacterVisualService.lua")
mesh_armor = read("src/server/Services/MeshArmorService.lua")
visual_config = read("src/shared/Config/CharacterVisualConfig.lua")
quality_service = read("src/server/Services/CharacterQualityService.lua")
if "MeshArmorService.Initialize()" not in character_visual or "MeshArmorService.Apply(character)" not in character_visual:
    errors.append("Character appearance pipeline must initialize and apply the fitted mesh armor adapter")
for token in ("AssetService", "LoadAssetAsync(ASSET_ID)", "440469579", "ServerStorage", "EXCLUDED_NAME_FRAGMENTS", "CanCollide = false", "CanTouch = false", "CanQuery = false", "WeldConstraint", "SwordmastersMeshArmorApplied"):
    if token not in mesh_armor:
        errors.append(f"Sanitized Creator Store mesh armor integration is missing: {token}")
if "descendant:Clone()" not in mesh_armor or "loaded:Destroy()" not in mesh_armor:
    errors.append("Mesh armor loader must copy only approved geometry and discard the untrusted source model")
if "descendant:IsA(\"BasePart\")" not in mesh_armor or "ancestor:IsA(\"Tool\")" not in mesh_armor:
    errors.append("Mesh armor loader must exclude tools and copy geometry only")
if 'DefaultProfile = "Knight"' not in visual_config:
    errors.append("The default player visual profile must use visible knight armor")
ragdoll_service = read("src/server/Services/RagdollService.lua")
if "Enum.HumanoidRigType.R15" not in character_visual:
    errors.append("Character visual service must validate R15 rigs")
if "function addLayeredArmor" not in character_visual or "WeldConstraint" not in character_visual:
    errors.append("Character visuals must build welded, articulated armor geometry")
if "local function fittedShell" not in character_visual or "local function fittedPlate" not in character_visual or "local function fittedCurvedPlate" not in character_visual or "local function bodySize" not in character_visual:
    errors.append("Armor geometry must derive its size from the actual Robloxian 2.0 R15 body-part dimensions")
for detail in ("LeftPectoralDome", "RightPectoralDome", "SternumRidge", "LeftCuirassSideDome", "RightCuirassSideDome", "ElbowCop"):
    if detail not in character_visual:
        errors.append(f"Curved knight armor detail is missing: {detail}")
if "HelmetCrownShell" not in character_visual or "HelmetCrownShell" not in quality_service:
    errors.append("Helmet shell must be head-sized and included in character quality checks")
if "fabricBall" not in character_visual or "fabricCylinder" not in character_visual or "GambesonTorso" not in character_visual:
    errors.append("Characters must receive padded medieval fabric underclothing beneath the armor")
if "piece.Reflectance = piece.Material == Enum.Material.Metal and 0.08 or 0" not in character_visual or "piece.CastShadow = true" not in character_visual:
    errors.append("Metal armor must use a consistent polished, smooth finish")
if "local cloth = Color3.fromRGB(54, 38, 31)" not in character_visual or "part.Color = cloth" not in character_visual or "part.Color = trousers" not in character_visual:
    errors.append("Covered body segments must use dark cloth colors so skin cannot show through armor seams")
if "1.09, cloth" not in character_visual or "1.09, trousers" not in character_visual:
    errors.append("Underlayers must overlap body segments enough to reduce visible gaps at joints")
if "SWORDMASTERS_Gear_Underlayer_GambesonTorso" not in quality_service or "SWORDMASTERS_Gear_Underlayer_LeftLeatherBoot" not in quality_service:
    errors.append("Character QA must validate the medieval underclothing coverage")
if 'string.sub(child.Name, 1, 18) == "SWORDMASTERS_Gear_"' not in character_visual:
    errors.append("Changing visual profiles must remove old welded armor pieces before rebuilding them")
for armor_piece in ("BreastplateRidge", "Gorget", "Backplate", "PauldronTop", "Vambrace", "Gauntlet", "CuissFront", "KneeCop", "Greave", "SabatonShell", "HelmetVisor", "HelmetEyeSlit"):
    if armor_piece not in character_visual:
        errors.append(f"Detailed armor component is missing: {armor_piece}")
for profile in ("Wanderer", "Guard", "Knight", "Legendary"):
    if profile not in visual_config:
        errors.append(f"Missing character visual profile: {profile}")
if "function RagdollService.SetRagdoll" not in ragdoll_service:
    errors.append("Ragdoll service API is missing")
for token in ("setRagdollCollision", "PlatformStand", "state.Collisions", "Enum.HumanoidStateType.GettingUp"):
    if token not in ragdoll_service:
        errors.append(f"Ragdoll recovery is missing required behavior: {token}")
if "Enum.Material.Leather" in visual_config:
    errors.append("Character visual config uses an unsupported Leather material enum")
if "SwordmastersWeaponGrip" not in character_visual and "WeaponAttachments" not in visual_config:
    errors.append("Character weapon attachment points are not configured")
if "CharacterQualityService.Initialize()" not in server_bootstrap:
    errors.append("Character quality assurance service is not initialized")
if not (server_bootstrap.find("CharacterVisualService.Initialize()") < server_bootstrap.find("PlayerLifecycleService.EnableSpawning()")):
    errors.append("Character visual handlers must be connected before randomized spawning is enabled")
if "SwordmastersVisualProfile" not in quality_service or "os.clock() + 12" not in quality_service:
    errors.append("Character QA must wait for visual profile setup before validation")
if "HelmetVisor" not in quality_service or "HelmetCrownShell" not in quality_service:
    errors.append("Character QA must validate the detailed helmet geometry")
if "selectedProfileName" not in character_visual or "appliedCharacters[character]" not in character_visual:
    errors.append("Character visual profile switching/idempotency safeguards are missing")
if "SWORDMASTERS_Gear_" not in character_visual or "REQUIRED_ARMOR_PARTS" not in quality_service:
    errors.append("Layered armor must use a consistent gear namespace and runtime quality checks")
for token in ("armorPart.CanTouch", "armorPart.CanQuery", "armorPart.Anchored", "FindFirstChildOfClass(\"WeldConstraint\")", "child.CanCollide", "child.CanTouch", "child.CanQuery", "child.Anchored"):
    if token not in quality_service:
        errors.append(f"Character QA must validate armor safety and weld integrity: {token}")
if "Enum.Material.Leather" in character_visual or "Enum.Material.Leather" in visual_config:
    errors.append("Character visuals use an unsupported Leather material enum")
if "Lighting.Technology =" in read("src/server/Services/WorldFoundationService.lua"):
    errors.append("Server scripts must not write the restricted Lighting.Technology property")

map_config = read("src/shared/Config/MapConfig.lua")
if "TerrainChunkSize = 128" not in map_config:
    errors.append("World terrain must use the improved 128-stud detail grid")

world_foundation = read("src/server/Services/WorldFoundationService.lua")
if "StarterPlayer" in world_foundation or "CharacterRigType" in world_foundation:
    errors.append("World foundation must not access the non-scriptable/removed StarterPlayer rig setting")
if "removeCompetingSpawnLocations" not in world_foundation or "Workspace:GetDescendants()" not in world_foundation:
    errors.append("World foundation must remove competing template spawn locations")

world_quality = read("src/server/Services/WorldQualityService.lua")
for token in ("function WorldQualityService.Validate", "SwordmastersWorldGenerated", "SwordmastersWorldQuality", "SwordmastersFortressCount", "SwordmastersVillageBuildingCount", "SwordmastersRiverSegmentCount", "SwordmastersSpawnPlatform"):
    if token not in world_quality:
        errors.append(f"World quality assurance is missing required behavior: {token}")

world_generation = read("src/server/Services/WorldGenerationService.lua")
if "SwordmastersSpawnPlatform" not in world_generation or "spawn.CFrame = CFrame.new(spawnX, spawnY + MapConfig.Build.SpawnHeight, spawnZ)" not in world_generation:
    errors.append("World generation must place a solid spawn platform before player loading")
if "spawnCenter).Magnitude > 58" not in world_generation or "math.abs(z - roadCenterZ) > 18" not in world_generation:
    errors.append("Vegetation must not obstruct the player spawn or main road")
if "SwordmastersSpawnPlatform" not in world_quality or "spawn.Position.Y - spawn.Size.Y / 2" not in world_quality:
    errors.append("World quality checks must validate spawn platform clearance")
for token in ("MapConfig.WorldSize", "MapConfig.Build.TerrainChunkSize", "terrain:Clear()", "terrain:FillBlock", "math.noise", "SwordmastersWorldGenerated", "removeTemplateBaseplate", "generateVegetation", "generateMainRoad", "generateWaterFeatures", "generateRiver", "generateVillage", "generateRuinedFortress", "SwordmastersFortressCount", "RuinedStoneFortress", "SwordmastersLakeCount", "SwordmastersRiverSegmentCount", "HeartlandVillage", "MedievalCottage", "SwordmastersVillageBuildingCount", "ProceduralTree", "KingdomRoadSegment", "SwordmastersTreeCount", "SwordmastersBoulderCount", "% 2000000000"):
    if token not in world_generation:
        errors.append(f"World generation is missing required behavior: {token}")

if errors:
    print("SWORDMASTERS validation failed:")
    for error in errors:
        print(f" - {error}")
    sys.exit(1)

print("SWORDMASTERS structural validation passed.")
