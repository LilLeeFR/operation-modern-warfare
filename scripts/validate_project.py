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
    else:
        if "CharacterRigType" in tree["StarterPlayer"].get("$properties", {}):
            errors.append("CharacterRigType is an experience setting and must not be serialized as a Rojo StarterPlayer property")
        workspace_properties = tree.get("Workspace", {}).get("$properties", {})
        if workspace_properties.get("StreamingEnabled") is not True:
            errors.append("Workspace.StreamingEnabled must be true for the large generated world")
        if workspace_properties.get("StreamingMinRadius") != 64:
            errors.append("Workspace.StreamingMinRadius must be 64 studs")
        if workspace_properties.get("StreamingTargetRadius") != 512:
            errors.append("Workspace.StreamingTargetRadius must be 512 studs")

required = [
    "src/server/Bootstrap.server.lua",
    "src/server/Services/RemoteService.lua",
    "src/server/Services/PlayerLifecycleService.lua",
    "src/server/Services/PlayerLimitService.lua",
    "src/server/Services/WorldFoundationService.lua",
    "src/server/Services/WorldGenerationService.lua",
    "src/server/Services/WorldQualityService.lua",
    "src/server/Services/CharacterVisualService.lua",
    "src/server/Services/RagdollService.lua",
    "src/server/Services/CharacterQualityService.lua",
    "src/server/Services/SandboxService.lua",
    "src/server/Services/BuildingInteractionService.lua",
    "src/server/Services/NPCService.lua",
    "src/server/Services/DayNightService.lua",
    "src/shared/Config/CharacterVisualConfig.lua",
    "docs/SWORDMASTERS_CHARACTERS.md",
    "src/client/Bootstrap.client.lua",
    "src/client/Controllers/InputController.lua",
    "src/client/Controllers/CameraController.lua",
    "src/client/Controllers/CharacterController.lua",
    "src/client/Controllers/AnimationController.lua",
    "src/client/Controllers/PlayerController.lua",
    "src/client/Controllers/SandboxController.lua",
    "src/client/Controllers/CursorController.lua",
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
if 'Platform = "CrossPlatform"' not in game_config:
    errors.append("GameConfig must identify keyboard, touch, and gamepad input targets")
if "ExpectedRigType = Enum.HumanoidRigType.R6" not in game_config:
    errors.append("Shared character configuration must expect R6 rigs")

server_bootstrap = read("src/server/Bootstrap.server.lua")
for name in ("RemoteService", "PlayerLimitService", "PlayerLifecycleService", "WorldFoundationService", "WorldGenerationService", "WorldQualityService", "CharacterVisualService", "RagdollService"):
    if f"{name}.Initialize()" not in server_bootstrap:
        errors.append(f"Server bootstrap does not initialize {name}")
if "Players.CharacterAutoLoads = false" not in server_bootstrap:
    errors.append("Automatic Roblox avatar spawning must remain disabled")
player_limit = read("src/server/Services/PlayerLimitService.lua")
if "GameConfig.MaximumPlayers" not in player_limit or "player:Kick" not in player_limit:
    errors.append("Server must enforce the configured four-player world limit")
if not (server_bootstrap.find("PlayerLimitService.Initialize()") < server_bootstrap.find("PlayerLifecycleService.Initialize()")):
    errors.append("Player limit enforcement must be connected before player lifecycle loading")
player_lifecycle = read("src/server/Services/PlayerLifecycleService.lua")
if "LoadCharacterWithHumanoidDescriptionAsync" not in player_lifecycle:
    errors.append("Players must load randomized human descriptions instead of personal avatars")
if 'local description = Instance.new("HumanoidDescription")' not in player_lifecycle:
    errors.append("Player characters must use a fresh HumanoidDescription for randomized R6 appearances")
if "description.HeadColor = skin" not in player_lifecycle or "description.TorsoColor = cloth" not in player_lifecycle:
    errors.append("Randomized R6 skin and medieval clothing colors are missing")
if "ROBLOXIAN_2_BUNDLE_ID" in player_lifecycle or 'GetService("AssetService")' in player_lifecycle:
    errors.append("The R6 player pipeline must not depend on an R15 Robloxian 2.0 bundle")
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
world_entry_controller = read("src/client/Controllers/WorldEntryController.lua")
for token in ("SWORDMASTERS", "THE SHATTERED KINGDOM", "ENTER THE KINGDOM", "CONTROLS & HELP", "PlayerController.SetMenuLocked(true)", "CursorController.SetMenuOpen(\"WorldEntry\", true)", "KEYBOARD, TOUCH", "GAMEPAD INPUTS"):
    if token not in world_entry_controller:
        errors.append(f"Medieval world entry menu is missing required behavior: {token}")
if "WorldEntryController.Initialize()" not in client_bootstrap:
    errors.append("The medieval world entry menu must be initialized by the client bootstrap")
for token in ("GuiService.SelectedObject = closeButton", "GuiService.SelectedObject = button"):
    if token not in world_entry_controller:
        errors.append(f"World entry gamepad focus is missing: {token}")
input_controller = read("src/client/Controllers/InputController.lua")
for token in ("SwordmastersSprint", "SwordmastersCrouch", "true, GameConfig.Input.Sprint", "Enum.KeyCode.ButtonL3", "Enum.KeyCode.ButtonR3", "SetTitle", "SetPosition"):
    if token not in input_controller:
        errors.append(f"Touch/gamepad movement input is missing: {token}")
touch_sandbox_controller = read("src/client/Controllers/SandboxController.lua")
for token in ('Enum.KeyCode.ButtonY', 'SetTitle("SwordmastersSandboxMenu", "BUILD")', 'SetPosition("SwordmastersSandboxMenu"', "GuiService.SelectedObject = descendant"):
    if token not in touch_sandbox_controller:
        errors.append(f"Touch/gamepad build menu access is missing: {token}")
if "PlayerController.Initialize()" not in client_bootstrap or "SandboxController.Initialize()" not in client_bootstrap:
    errors.append("Player movement and sandbox menu controllers must be initialized by the client bootstrap")
for name in ("InputController", "CameraController", "CharacterController", "AnimationController", "CursorController", "PlayerController", "SandboxController"):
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
visual_config = read("src/shared/Config/CharacterVisualConfig.lua")
quality_service = read("src/server/Services/CharacterQualityService.lua")
if 'DefaultProfile = "Knight"' not in visual_config:
    errors.append("The default player visual profile must use visible knight armor")
ragdoll_service = read("src/server/Services/RagdollService.lua")
if "Enum.HumanoidRigType.R6" not in character_visual or "addLayeredArmorR6" not in character_visual:
    errors.append("Character visual service must build armor for the configured R6 rig")
if "function addLayeredArmor" not in character_visual or "WeldConstraint" not in character_visual:
    errors.append("Character visuals must build welded, articulated armor geometry")
if "local function fittedShell" not in character_visual or "local function fittedPlate" not in character_visual or "local function fittedCurvedPlate" not in character_visual or "local function bodySize" not in character_visual:
    errors.append("Armor geometry must derive its size from the actual Robloxian 2.0 R15 body-part dimensions")
for detail in ("SternumRidge", "ElbowCop", "TabardFront", "TabardBack", "GoldEdge"):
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
for armor_piece in ("Breastplate", "Gorget", "Backplate", "PauldronTop", "Vambrace", "CuissFront", "KneeCop", "Greave", "HelmetVisor", "HelmetEyeSlit", "TabardFront", "LeatherPouch"):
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
if "Enum.HumanoidRigType.R6" not in quality_service or "REQUIRED_R6_PARTS" not in quality_service:
    errors.append("Character quality assurance must validate the native R6 body layout")
if "R6Part" not in visual_config or '"Right Arm"' not in visual_config or '"Torso"' not in visual_config:
    errors.append("Weapon grip, back-carry, and hip-carry attachments must include R6 part mappings")
mesh_armor = read("src/server/Services/MeshArmorService.lua")
if "Enum.HumanoidRigType.R6" not in mesh_armor or '"Right Arm"' not in mesh_armor:
    errors.append("Optional imported mesh armor fitting must support R6 body parts")
appearance_service = read("src/server/Services/CharacterAppearanceService.lua")
if 'Expected a complete R15 character' in appearance_service:
    errors.append("Character appearance service must not reject R6 characters")
if "SandboxService.Initialize()" not in server_bootstrap or "BuildingInteractionService.Initialize()" not in server_bootstrap or "NPCService.Initialize()" not in server_bootstrap or "DayNightService.Initialize()" not in server_bootstrap:
    errors.append("Sandbox props and interactive building doors must be initialized by the server bootstrap")
if not (server_bootstrap.find("WorldGenerationService.Initialize()") < server_bootstrap.find("NPCService.Initialize()") < server_bootstrap.find("WorldQualityService.Initialize()")):
    errors.append("Village NPCs must spawn after world generation and before final world quality validation")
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
day_night = read("src/server/Services/DayNightService.lua")
for token in ("EnvironmentConfig.DayLengthSeconds", "RunService.Heartbeat", "Lighting.ClockTime", "Lighting.Ambient", "SwordmastersDaylight"):
    if token not in day_night:
        errors.append(f"Day-night cycle is missing required behavior: {token}")
if "StarterPlayer" in world_foundation or "CharacterRigType" in world_foundation:
    errors.append("World foundation must not access the non-scriptable/removed StarterPlayer rig setting")
if "removeCompetingSpawnLocations" not in world_foundation or "Workspace:GetDescendants()" not in world_foundation:
    errors.append("World foundation must remove competing template spawn locations")

world_quality = read("src/server/Services/WorldQualityService.lua")
if "Workspace.StreamingEnabled" not in world_quality:
    errors.append("World quality assurance must verify that workspace streaming is enabled")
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
for token in ("MapConfig.WorldSize", "MapConfig.Build.TerrainChunkSize", "terrain:Clear()", "terrain:FillBlock", "math.noise", "SwordmastersWorldGenerated", "removeTemplateBaseplate", "generateVegetation", "generateMainRoad", "generateWaterFeatures", "generateRiver", "generateVillage", "generateRuinedFortress", "SwordmastersFortressCount", "RuinedStoneFortress", "SwordmastersLakeCount", "SwordmastersRiverSegmentCount", "HeartlandVillage", "MedievalCottage", "SwordmastersVillageBuildingCount", "ProceduralTree", "KingdomRoadSegment", "SwordmastersTreeCount", "SwordmastersBoulderCount", "SwordmastersVillageCenter", "% 2000000000"):
    if token not in world_generation:
        errors.append(f"World generation is missing required behavior: {token}")


sandbox_service = read("src/server/Services/SandboxService.lua")
for token in ("MAX_OBJECTS_PER_PLAYER = 20", "MAX_OBJECTS_TOTAL = 80", "REQUEST_INTERVAL", "OwnerUserId", "ObjectKind", "CanSetNetworkOwnership", "SetNetworkOwner(nil)", 'action == "Spawn"', 'action == "GetStatus"', 'action == "ClearOwned"', "payload.Confirmed ~= true", "SandboxCarryPrompt", "SandboxCarryWeld", "HeldByUserId", "CharacterRemoving", "findDropPosition", "DataStoreService:GetDataStore", "UpdateAsync", "GetAsync", "SAVE_INTERVAL = 60", "SAVE_RETRIES = 3", "game:BindToClose", "Version = 1", "MAX_SAVED_COORDINATE", "NPCService.SpawnSandboxCivilian", "NPCService.GetSandboxCount", "NpcOwnedCount", 'action == "SpawnVillager"'):
    if token not in sandbox_service:
        errors.append(f"Server sandbox validation is missing required protection or behavior: {token}")
for kind in ("WoodenCrate", "StoneBlock", "Barrel"):
    if kind not in sandbox_service:
        errors.append(f"Sandbox prop allowlist is missing: {kind}")
sandbox_controller = read("src/client/Controllers/SandboxController.lua")
for token in ("SwordmastersSandboxMenu", "GameConfig.Input.Menu", "SandboxRequest", "SandboxState", "SpawnCrate", "SpawnStone", "SpawnBarrel", "SpawnVillager", "SpawnTraveler", "PeacefulNPCCount", "YOUR PEACEFUL NPCS", "CONFIRM CLEAR"):
    if token not in sandbox_controller:
        errors.append(f"Sandbox menu is missing required control or feedback: {token}")
player_controller = read("src/client/Controllers/PlayerController.lua")
for token in ("Enum.HumanoidRigType.R6", "RootJoint", '"Left Shoulder"', '"Right Shoulder"', "SetMenuLocked", "menuLocked"):
    if token not in player_controller:
        errors.append(f"R6 player controller is missing required movement behavior: {token}")
movement_controller = read("src/client/Controllers/InputController.lua")
for token in ("PlayerController.SetSprinting(true)", "PlayerController.SetSprinting(false)", "PlayerController.SetCrouching(true)", "PlayerController.SetCrouching(false)"):
    if token not in movement_controller:
        errors.append(f"R6 movement input is missing: {token}")
world_generation = read("src/server/Services/WorldGenerationService.lua")
for token in ("VillageSquareBenchNorth", "VillageSquareBenchSouth", "VillageSquareBenchNorthBack", "VillageSquareBenchSouthBack"):
    if token not in world_generation:
        errors.append(f"Village generation is missing public seating: {token}")
for token in ("generateCastle", "StonehillCastle", "SwordmastersCastleCount", "generateSettlementRoads", "RoadConnections", "RoadToVillage", "RoadToFarmstead", "RoadToHamlet", "RoadToCastle", "SwordmastersRoadConnectionCount", "local roadCellZ = math.floor((0 + MapConfig.WorldSize.Y / 2) / MapConfig.Build.TerrainChunkSize)", "local roadZ = -MapConfig.WorldSize.Y / 2 + roadCellZ * MapConfig.Build.TerrainChunkSize + MapConfig.Build.TerrainChunkSize / 2", "generationStartedAt = os.clock()", "SwordmastersWorldGenerationSeconds", "SwordmastersWorldBasePartCount", "CastleCourtyard", "CastleCornerTower", "CastleTowerShaft", "CastleKeepInteriorFloor", "CastleKeepThroneSeat"):
    if token not in world_generation:
        errors.append(f"World generation is missing the stonehill castle: {token}")
for token in ("generateHamlet", "NorthfieldHamlet", "SwordmastersHamletCount", "HamletMarketStall", "hamletCenter"):
    if token not in world_generation:
        errors.append(f"World generation is missing the second hamlet: {token}")
for token in ("createVillageSmithy", "VillageSmithy", "SmithyInteriorFloor", "SmithyWorkBench", "SmithyFurnaceGlow", "createVillageInn", "VillageInn", "InnInteriorFloor", "InnTableTop", "InnBenchLeft", "VillageMarketStall_West", "VillageMarketStall_East", "SwordmastersVillageBuildingCount"):
    if token not in world_generation:
        errors.append(f"Village generation is missing the inn/market feature: {token}")
for token in ("generateFarmstead", "HeartlandFarmstead", "farmsteadCenter", "FarmsteadBarn", "WheatField", "WheatCropStalk", "CropFenceRail", "SwordmastersFarmCropCount", "FarmsteadWindmill", "WindmillRotorHub", "WindmillMotor", "WindmillBlade"):
    if token not in world_generation:
        errors.append(f"World generation is missing the farmstead feature: {token}")
for token in ("generateRiverBridge", "RiverStoneBridge", "BridgeDeck", "BridgeRailLeft", "BridgeRailRight"):
    if token not in world_generation:
        errors.append(f"World generation is missing the river bridge feature: {token}")
building_interactions = read("src/server/Services/BuildingInteractionService.lua")
for token in ("ProximityPrompt", "HingeConstraint", "Enum.ActuatorType.Servo", "SwordmastersDoorOpen", "MaxActivationDistance = 10", "OpenCloseChest", "InteractiveChestHinge", "DoorHandleWeld", "configureSeat", "UseInteriorSeat", "SwordmastersUsableSeat", "seat:Sit(humanoid)"):
    if token not in building_interactions:
        errors.append(f"Interactive building doors are missing required behavior: {token}")
for token in ("InteriorTableTop", "BedMattress", "StorageChestBase", "HearthStoneBase", "addInteriorSeat", 'Instance.new("Seat")', "SwordmastersUsableSeat", "KeepInteriorFloor", "KeepFrontLeftWall", "KeepFrontRightWall", "KeepThroneSeat", "KeepCouncilTable"):
    if token not in world_generation:
        errors.append(f"Generated cottage interiors are missing: {token}")
world_quality = read("src/server/Services/WorldQualityService.lua")
for token in ("MedievalCottage", "InteriorTableTop", "BedMattress", "StorageChestBase", "HearthStoneBase", "four R6 village civilians", "SwordmastersNPCType", "Enum.HumanoidRigType.R6", "TalkToVillager", "VillagerTunic", "interactive hinged storage chest", "interactive hinged cottage door", "two usable cottage bench seats", "interactive enterable fortress keep door", "usable fortress throne seat", "SwordmastersClockTime", "SwordmastersDaylight", "enterable furnished village inn and two market stalls", "enterable village smithy with interior work area and furnace light", "second village hamlet with three cottages and market stall", "stonehill castle with courtyard, four towers, interactive gate, and keep interior", "two usable village square benches", "generated river bridge with deck and rails", "four connected settlement road spurs", "settlement road connection RoadToVillage", "settlement road connection RoadToFarmstead", "settlement road connection RoadToHamlet", "settlement road connection RoadToCastle", "heartland farmstead, wheat field, and interactive barn door", "animated four-blade farmstead windmill"):
    if token not in world_quality:
        errors.append(f"World quality checks do not verify required world feature: {token}")
npc_service = read("src/server/Services/NPCService.lua")
for token in ("RestingAtVillageSquare", "WorkingAtMarket", "SwordmastersDaylight", "SwordmastersNPCSchedule"):
    if token not in npc_service:
        errors.append(f"Peaceful NPC daily schedule is missing: {token}")
for token in ("ROLE_DIALOGUE", "Miller", "Herbalist", "Carpenter", "Baker", "Traveler"):
    if token not in npc_service:
        errors.append(f"Peaceful NPC role dialogue is missing: {token}")
for token in ("findNearbyVillageSeat", "trySitAtVillageSeat", "seat:Sit(humanoid)", "(isNight and 0.65 or 0.12)", "VillageSquareBench", "SpawnSandboxCivilian", "MAX_SANDBOX_CIVILIANS_TOTAL = 12", "MAX_SANDBOX_CIVILIANS_PER_PLAYER = 4", "SwordmastersNPCSource", "SwordmastersNPCOwnerUserId", "RaycastParams.new()", "Players.PlayerRemoving", "applyCivilianAnimations", "180435571", "180426354", "178130996", "SwordmastersAnimationsReady"):
    if token not in npc_service:
        errors.append(f"Peaceful NPC seating behavior is missing: {token}")
for token in ("CreateHumanoidModelFromDescriptionAsync", "Enum.HumanoidRigType.R6", "PathfindingService:CreatePath", "MoveToFinished:Wait()", "ProximityPrompt", "SwordmastersNPCType", "Civilian", "SwordmastersVillageCenter", "VillagerTunic", "VillagerLeftSleeve", "VillagerRightSleeve", "VillagerLeftTrousers", "VillagerRightTrousers", "VillagerApron", "humanoid.Died", "task.delay(8", "SwordmastersNPCBehavior", "Skittish", "fleeingFrom"):
    if token not in npc_service:
        errors.append(f"Peaceful R6 civilian service is missing required behavior: {token}")

if errors:
    print("SWORDMASTERS validation failed:")
    for error in errors:
        print(f" - {error}")
    sys.exit(1)

print("SWORDMASTERS structural validation passed.")
