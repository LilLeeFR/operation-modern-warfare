#!/usr/bin/env python3
"""Structural validation for the Rojo project; does not replace Studio testing."""
from __future__ import annotations
import json
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
PROJECT_FILE = ROOT / "default.project.json"
REQUIRED_FILES = [
    "src/shared/Config/GameConfig.lua", "src/shared/Config/CharacterConfig.lua",
    "src/shared/Config/MapConfig.lua", "src/shared/Config/WeaponConfig.lua",
    "src/shared/Config/PlayerSystemsConfig.lua", "src/shared/Config/AIConfig.lua", "src/shared/Config/VehicleConfig.lua", "src/shared/Config/CountryConfig.lua", "src/shared/Config/GameModeConfig.lua", "src/shared/Config/EnvironmentConfig.lua", "src/shared/Config/SettingsConfig.lua",
    "src/shared/RemoteNames.lua", "src/shared/Util/Logger.lua",
    "src/server/Bootstrap.server.lua", "src/server/Services/RemoteService.lua",
    "src/server/Services/PlayerService.lua", "src/server/Services/WeaponService.lua",
    "src/server/Services/CombatService.lua", "src/server/Services/DestructionService.lua", "src/server/Services/PlayerSystemsService.lua", "src/server/Services/AIService.lua", "src/server/Services/VehicleService.lua", "src/server/Services/MatchService.lua", "src/server/Services/EnvironmentService.lua", "src/server/Services/SupportService.lua", "src/server/Services/DynamicEventService.lua", "src/server/Services/RadioService.lua", "src/server/Services/CampaignService.lua", "src/server/Services/PerformanceService.lua",
    "src/server/Services/CharacterAppearanceService.lua",
    "src/server/Services/RagdollService.lua", "src/server/Services/CharacterQualityService.lua",
    "src/server/Services/MapService.lua", "src/server/Services/MapBuilder.lua",
    "src/server/Services/TerrainService.lua", "src/client/Bootstrap.client.lua",
    "src/client/Controllers/InputController.lua", "src/client/Controllers/PlayerController.lua",
    "src/client/Controllers/WeaponController.lua", "src/client/Controllers/WeaponViewmodel.lua",
    "src/client/Controllers/PlayerSystemsController.lua", "src/client/Controllers/MainMenuController.lua", "src/client/Controllers/VehicleController.lua", "src/client/Controllers/MatchController.lua", "src/client/Controllers/DeathController.lua", "src/client/Controllers/EnvironmentController.lua", "src/client/Controllers/SettingsController.lua", "src/client/Controllers/PerformanceController.lua",
    "src/client/Controllers/CameraController.lua",
    "src/client/Controllers/CharacterController.lua", "src/client/Controllers/AnimationController.lua",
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
        if not path.read_text(encoding="utf-8").strip():
            fail(f"required source file is empty: {relative}")
    try:
        assert tree["ReplicatedStorage"]["Shared"]["$path"] == "src/shared"
        assert tree["ServerScriptService"]["Server"]["$path"] == "src/server"
        assert tree["StarterPlayer"]["StarterPlayerScripts"]["Client"]["$path"] == "src/client"
    except (KeyError, AssertionError):
        fail("Rojo service mappings do not match expected source folders")

    bootstrap = (ROOT / "src/server/Bootstrap.server.lua").read_text(encoding="utf-8")
    for required in ("MapService.Initialize()", "PlayerSystemsService.Initialize()", "CombatService.Initialize()"):
        if required not in bootstrap:
            fail(f"server bootstrap missing initialization: {required}")
    map_config = (ROOT / "src/shared/Config/MapConfig.lua").read_text(encoding="utf-8")
    for map_id in ("UrbanFront", "RedDunes", "PineRidge", "Frostline", "Breakwater", "Ironworks"):
        if map_id not in map_config:
            fail(f"configured battlefield is missing: {map_id}")
    map_builder = (ROOT / "src/server/Services/MapBuilder.lua").read_text(encoding="utf-8")
    for theme in ("Urban", "Desert", "Forest", "Mountain", "Coastal", "Industrial"):
        if theme not in map_builder:
            fail(f"map builder is missing theme support: {theme}")
    map_service = (ROOT / "src/server/Services/MapService.lua").read_text(encoding="utf-8")
    for required in ("ReplicatedStorage.Shared.Config.MapConfig", "script.Parent.MapBuilder", "script.Parent.TerrainService", "MapBuilder.Build("):
        if required not in map_service:
            fail(f"map service is not connected to themed generation: {required}")
    weapon_config = (ROOT / "src/shared/Config/WeaponConfig.lua").read_text(encoding="utf-8")
    for weapon in ("M4A1", "AK12", "MP5", "M870", "M249", "M24", "M9", "RPG7"):
        if weapon not in weapon_config:
            fail(f"weapon definition missing: {weapon}")
    combat = (ROOT / "src/server/Services/CombatService.lua").read_text(encoding="utf-8")
    for required in ("OnServerEvent", "workspace:Raycast", "TakeDamage", "WeaponService.CanFire", "GetPartBoundsInRadius", "DestructionService.ApplyImpact", "DestructionService.ApplyExplosion"):
        if required not in combat:
            fail(f"server-authoritative combat check missing: {required}")
    country_config = (ROOT / "src/shared/Config/CountryConfig.lua").read_text(encoding="utf-8")
    for country in ("UnitedStates", "UnitedKingdom", "Canada", "Mexico", "Brazil", "Argentina", "France", "Germany", "Italy", "Russia", "Turkey", "Egypt", "SaudiArabia", "Nigeria", "SouthAfrica", "India", "China", "Japan", "Indonesia", "Australia"):
        if country not in country_config:
            fail(f"country faction missing: {country}")
    if country_config.count(" = {DisplayName = ") != 20 or "CampaignOrder = {" not in country_config:
        fail("country selector must contain exactly twenty campaign factions")
    map_config = (ROOT / "src/shared/Config/MapConfig.lua").read_text(encoding="utf-8")
    if map_config.count("Description = ") < 6:
        fail("deployment maps need tactical descriptions")
    mode_config = (ROOT / "src/shared/Config/GameModeConfig.lua").read_text(encoding="utf-8")
    for mode in ("Conquest", "TeamDeathmatch", "CaptureTheFlag", "Domination", "SearchAndDestroy", "Headquarters", "Frontline", "Hardpoint"):
        if mode not in mode_config:
            fail(f"game mode missing: {mode}")
    player_systems_controller = (ROOT / "src/client/Controllers/PlayerSystemsController.lua").read_text(encoding="utf-8")
    for direction in ("Up", "Down", "Left", "Right"):
        if f"Enum.KeyCode.DPad{direction}" not in player_systems_controller:
            fail(f"valid gamepad D-pad binding missing: {direction}")
    if "Enum.KeyCode.ButtonDPad" in player_systems_controller:
        fail("invalid ButtonDPad KeyCode enum remains in player systems controller")
    main_menu = (ROOT / "src/client/Controllers/MainMenuController.lua").read_text(encoding="utf-8")
    for required in ("createBattlefieldBackdrop", "ViewportFrame", "FirstJoinLoadingScreen", "SKIP INTRO", "FriendlyRifleman"):
        if required not in main_menu:
            fail(f"cinematic menu/loading presentation missing: {required}")
    if "CAMPAIGN OPERATION" not in main_menu or "CampaignSync" not in main_menu:
        fail("campaign progress is not displayed in the main menu")
    for required in ("ModeSelection", "CountrySelection", "selectedMode", "selectedCountry", "GameModeConfig", "CountryConfig"):
        if required not in main_menu:
            fail(f"deployment selection UI missing: {required}")
    vehicle_config = (ROOT / "src/shared/Config/VehicleConfig.lua").read_text(encoding="utf-8")
    for vehicle in ("Jeep", "Truck", "APC", "Tank", "Helicopter", "FighterJet"):
        if vehicle not in vehicle_config:
            fail(f"vehicle configuration missing: {vehicle}")
    vehicle_service = (ROOT / "src/server/Services/VehicleService.lua").read_text(encoding="utf-8")
    for required in ("SpawnForMatch", "SpawnTrainingVehicle", "RemoveTrainingVehicle", "AssignAIDrivers", "AIDriver", "AITarget", "VehicleSeat", "ThrottleFloat", "SteerFloat", "ProximityPrompt", "OMW_Vehicle", "ApplyDamage", "ApplyExplosion", "VehicleDestroyed", "PassengerSeat_", "VehicleRequest", "VerticalInput", "VectorForce"):
        if required not in vehicle_service:
            fail(f"vehicle service missing integration: {required}")
    player_systems = (ROOT / "src/server/Services/PlayerSystemsService.lua").read_text(encoding="utf-8")
    if "SelectedMode" not in player_systems or "FactionName" not in player_systems:
        fail("selected mode and country are not applied to the player")
    if "VehicleService.SpawnForMatch()" not in player_systems or "VehicleService.AssignAIDrivers()" not in player_systems or "VehicleService.SpawnTrainingVehicle(player)" not in player_systems:
        fail("vehicle spawning is not connected to deployment")
    vehicle_controller = (ROOT / "src/client/Controllers/VehicleController.lua").read_text(encoding="utf-8")
    if "humanoid.Seated" not in vehicle_controller or 'vehicleRequest:FireServer("Vertical"' not in vehicle_controller:
        fail("vehicle HUD is not connected to the seated state")
    destruction = (ROOT / "src/server/Services/DestructionService.lua").read_text(encoding="utf-8")
    for required in ("OMW_Destructible", "OMW_Health", "OMW_MaxHealth", "BulletImpact", "FillBall", "DestructionDebris", "EnvironmentalFire", "OMW_NavigationRevision", "OMW_DestroyedPartCount"):
        if required not in destruction:
            fail(f"destruction system missing integration: {required}")
    for required in ("MATERIAL_PROFILES", "BulletMultiplier", "ExplosionMultiplier", "OMW_MaterialClass", "getOrInitializeHealth", "Enum.Material.Glass", "Enum.Material.Wood", "Enum.Material.Concrete", "Enum.Material.Metal", "Enum.Material.Rock"):
        if required not in destruction:
            fail(f"material damage profile missing: {required}")
    for required in ("PenetrationResistance", "getPenetrationThickness", "function DestructionService.ApplyImpact(result, damage, direction, penetrationEnergy)", "BulletImpact", "Enum.PartType.Cylinder"):
        if required not in destruction:
            fail(f"material penetration or surface impact system missing: {required}")
    for required in ("GlassShard", "WoodSplinter", "Instance.new(\"WedgePart\")", "CanCollide = not isGlass"):
        if required not in destruction:
            fail(f"wood/glass destruction effects missing: {required}")
    for required in ("MAX_PERSISTENT_DEBRIS", "MAX_PERSISTENT_IMPACT_MARKS", "OMW_ImpactMarks", "OMW_ImpactMarkCount", "OMW_DestructionDebrisCount", "task.delay(2"):
        if required not in destruction:
            fail(f"persistent destruction limits missing: {required}")
    for required in ("trunk:SetAttribute(\"OMW_Destructible\", true)", "pier:SetAttribute(\"OMW_Destructible\", true)", "watchtower:SetAttribute(\"OMW_Destructible\", true)"):
        if required not in map_builder:
            fail(f"wooden environment destructibility missing: {required}")
    for weapon_id in ("M4A1", "AK12", "SCARH", "MP5", "Vector", "M870", "M249", "M240B", "M24", "MK14", "M9", "M1911"):
        if not any(line.strip().startswith(f"{weapon_id} = ") and "Penetration=" in line for line in weapon_config.splitlines()):
            fail(f"weapon penetration value missing: {weapon_id}")
    if "stats.Penetration" not in combat or "penetrationEnergy" not in combat or "energySpent" not in combat:
        fail("server combat raycasts are not integrated with material penetration")
    for required in ("blastVisibility", "workspace:Raycast(impactPosition,offset", "overlap.MaxParts=200"):
        if required not in combat:
            fail(f"explosive humanoid damage occlusion missing: {required}")
    if "DestructionService.Initialize()" in combat:
        fail("destruction service should initialize once through server bootstrap")
    map_builder = (ROOT / "src/server/Services/MapBuilder.lua").read_text(encoding="utf-8")
    for required in ("northWall:SetAttribute", "southWall:SetAttribute", "westWall:SetAttribute", "eastWall:SetAttribute"):
        if required not in map_builder:
            fail(f"map destructible wall marking missing: {required}")
    for required in ("OMW_Structure", "OMW_SupportCount", "OMW_StructuralRole", "OMW_StructureCollapsed"):
        if required not in map_builder and required not in destruction:
            fail(f"building structural integrity integration missing: {required}")
    if 'makePart(root, "BattlefieldGround"' in map_builder:
        fail("solid ground slab still covers deformable terrain")
    terrain_service = (ROOT / "src/server/Services/TerrainService.lua").read_text(encoding="utf-8")
    if "Terrain:FillBlock" not in terrain_service or "Terrain:FillBall" not in destruction:
        fail("terrain crater path is not connected to generated terrain")
    for required in ("updateStructureAfterPartDestroyed", "OMW_SupportCount", "OMW_StructureCollapsed", "remainingSupports"):
        if required not in destruction:
            fail(f"building structural collapse logic missing: {required}")
    for required in ("visibilityParams", "workspace:Raycast(position, offset", "OMW_ExplosionOccludedPartCount", "overlap.MaxParts = 200"):
        if required not in destruction:
            fail(f"explosion occlusion/budget logic missing: {required}")
    for required in ("MAX_ACTIVE_FIRES", "MAX_FIRE_SPREAD_PARTS", "OMW_EnvironmentalSmoke", "OMW_DestructionActiveFires", "fireDamage", "spreadResult"):
        if required not in destruction:
            fail(f"environmental fire behavior missing: {required}")
    ai_service = (ROOT / "src/server/Services/AIService.lua").read_text(encoding="utf-8")
    if "OMW_NavigationRevision" not in ai_service:
        fail("AI navigation does not respond to destruction revisions")
    if "OMW_AINavigationRefreshCount" not in ai_service or "LastNavigationRevision" not in ai_service:
        fail("AI navigation refresh diagnostics are missing")
    performance_service = (ROOT / "src/server/Services/PerformanceService.lua").read_text(encoding="utf-8")
    for required in ("OMW_ImpactMarks", "OMW_DestructionActiveFires", "OMW_DestructionExplosionCandidateCount", "impactMarkCount", "activeFires"):
        if required not in performance_service:
            fail(f"destruction performance diagnostics missing: {required}")
    weapon_controller = (ROOT / "src/client/Controllers/WeaponController.lua").read_text(encoding="utf-8")
    for required in ("WeaponViewmodel.SetWeapon", "request:FireServer(\"Sync\")", "Gunsmith"):
        if required not in weapon_controller:
            fail(f"weapon client integration missing: {required}")
    if not (ROOT / "docs/WEAPONS_AND_COMBAT.md").is_file():
        fail("weapon and combat documentation is missing")
    player_config = (ROOT / "src/shared/Config/PlayerSystemsConfig.lua").read_text(encoding="utf-8")
    for required in ("Assault", "Medic", "Engineer", "Recon", "Support", "WeaponUnlockLevels", "Achievements"):
        if required not in player_config:
            fail(f"player systems configuration missing: {required}")
    player_service = (ROOT / "src/server/Services/PlayerSystemsService.lua").read_text(encoding="utf-8")
    for required in ("DataStoreService", "CanEquipWeapon", "AwardKill", "SaveLoadout", "Training", "UseItem", "profileLoadSucceeded", "UpdateAsync", "Profile save skipped", "Profile loaded successfully"):
        if required not in player_service:
            fail(f"player systems service missing integration: {required}")
    player_controller = (ROOT / "src/client/Controllers/PlayerSystemsController.lua").read_text(encoding="utf-8")
    for required in ("PlayerSystemsRequest", "SaveLoadout", "SelectClass", "UseItem", "Training"):
        if required not in player_controller:
            fail(f"player systems UI missing integration: {required}")
    bootstrap = (ROOT / "src/server/Bootstrap.server.lua").read_text(encoding="utf-8")
    if bootstrap.index("PlayerSystemsService.Initialize()") > bootstrap.index("CombatService.Initialize()"):
        fail("player systems must initialize before combat")
    player_service = (ROOT / "src/server/Services/PlayerService.lua").read_text(encoding="utf-8")
    if "PlayerSystemsService.ApplyCharacter(player)" not in player_service:
        fail("saved customization is not applied after character appearance")
    remote_service = (ROOT / "src/server/Services/RemoteService.lua").read_text(encoding="utf-8")
    for remote in ("PlayerSystemsRequest", "PlayerSystemsState"):
        if f"RemoteNames.{remote}" not in remote_service:
            fail(f"player systems remote is missing: {remote}")
    if not (ROOT / "docs/PLAYER_SYSTEMS.md").is_file():
        fail("player systems documentation is missing")
    ai_service = (ROOT / "src/server/Services/AIService.lua").read_text(encoding="utf-8")
    for required in ("PathfindingService", "StartMatch", "DetectionRange", "AttackInterval", "workspace:Raycast", "IssueCommand", "SquadLeader", "EnterVehicle", "ExitVehicle", "Protect", "Support", "Move", "MedicRange", "OMW_AIDifficulty", "CreateHumanoidModelFromDescription", "PlateCarrier", "CombatHelmet", "ServiceRifle", "RifleBarrel", "AnimationId", "VehicleService.FindDamagedVehicle", "VehicleService.RepairNearby", "VehicleService.ExitAIDrivers", "ReconDetectionMultiplier", "SupportDamageMultiplier", "SupportResupplyFraction", "SupportResupplyCooldown", "WeaponService.AddReserveAmmo", "Adaptive", "lastAdaptiveUpdate"):
        if required not in ai_service:
            fail(f"AI service missing integration: {required}")
    if not (ROOT / "docs/AI_SYSTEMS.md").is_file():
        fail("AI systems documentation is missing")
    player_systems = (ROOT / "src/server/Services/PlayerSystemsService.lua").read_text(encoding="utf-8")
    if "AIService.StartMatch(player)" not in player_systems:
        fail("AI service is not connected to match deployment")
    remote_names = (ROOT / "src/shared/RemoteNames.lua").read_text(encoding="utf-8")
    remote_service = (ROOT / "src/server/Services/RemoteService.lua").read_text(encoding="utf-8")
    player_controller = (ROOT / "src/client/Controllers/PlayerSystemsController.lua").read_text(encoding="utf-8")
    for required in ("AICommandRequest",):
        if required not in remote_names or required not in remote_service or required not in player_systems or required not in player_controller:
            fail(f"AI command remote integration missing: {required}")
    if "VehicleRequest" not in remote_names or "VehicleRequest" not in remote_service or "VehicleRequest" not in vehicle_service or "VehicleRequest" not in vehicle_controller:
        fail("vehicle control remote integration is missing")
    if "MatchState" not in remote_names or "MatchState" not in remote_service:
        fail("match state remote is missing")
    match_service = (ROOT / "src/server/Services/MatchService.lua").read_text(encoding="utf-8")
    for required in ("StartMatch", "RecordKill", "ReturnToMenu", "ValidateConfiguration", "GetSnapshot", "createFlag", "tickFlags", "plantBomb", "tickBomb", "finishBombRound", "OMW_MatchConfigValid", "Objective_", "TimeRemaining", "ScoreLimit", "MatchEnded", "Frontline", "Hardpoint"):
        if required not in match_service:
            fail(f"match system missing integration: {required}")
    game_modes = (ROOT / "src/shared/Config/GameModeConfig.lua").read_text(encoding="utf-8")
    for mode in ("Conquest", "TeamDeathmatch", "CaptureTheFlag", "Domination", "SearchAndDestroy", "Headquarters", "Frontline", "Hardpoint"):
        if mode not in game_modes:
            fail(f"game mode configuration missing: {mode}")
    if "CaptureTheFlag = {Enabled = true" not in game_modes or "SearchAndDestroy = {Enabled = true" not in game_modes:
        fail("CTF and Search & Destroy mechanics are not enabled")
    if "MatchService.StartMatch(player, modeId, teamName)" not in player_systems or "MatchService.RecordKill(agent.Team)" not in ai_service or 'MatchService.RecordKill(player:GetAttribute("Team"))' not in player_systems or "MatchService.ReturnToMenu()" not in player_systems:
        fail("match scoring or lifecycle is not connected")
    for required in ("getObjectivePositions", "objectiveColorFor", "allZonesActive", "dominationOwned", "frontlineCapture", "ownFlagIsHome", "FriendlyFactionName", "Position = zone.Position", "HoldDuration = 5", "BombRole"):
        if required not in match_service:
            fail(f"Phase 9 match objective integration missing: {required}")
    for required in ("respawnTokens", "task.delay(5", "player:LoadCharacter()", "applyBaseFactionVisual"):
        if required not in player_systems:
            fail(f"server respawn or national base integration missing: {required}")
    if "NationalInsignia" not in ai_service or "FactionCountry" not in ai_service:
        fail("AI soldiers are not assigned selected national faction identity")
    if 'isPlayerFriendly and "●" or "HOSTILE"' not in ai_service or "OMW_PlayerTeam" not in ai_service or "MaxDistance = 220" not in ai_service:
        fail("player-relative friendly blue-dot and hostile-only overhead markers are missing")
    for required in ("mapSelectionLabel", "deploymentSummary", "MAP BALLOT", "selectedMap", "aboutPanel", 'button(mainPanel, "ABOUT     /     OPERATION BRIEF"', "CHOOSE GAME MODE"):
        if required not in main_menu:
            fail(f"map ballot/deployment summary UI missing: {required}")
    if main_menu.count('button(mainPanel, "') != 3:
        fail("main menu must contain exactly PLAY, LOADOUT, and ABOUT buttons")
    match_controller = (ROOT / "src/client/Controllers/MatchController.lua").read_text(encoding="utf-8")
    for required in ("TacticalMap", "mapPoint", "renderTacticalMap", "ButtonSelect", "FriendlyFactionName", "ownFlagTeam", "ownerLabel", "playerTeam"):
        if required not in match_controller:
            fail(f"tactical map or faction-aware HUD integration missing: {required}")
    campaign_service = (ROOT / "src/server/Services/CampaignService.lua").read_text(encoding="utf-8")
    for required in ("GetDataStore", "GetAsync", "UpdateAsync", "RecordResult", "ConqueredCountries", "CompletedOperations", "CampaignPoints"):
        if required not in campaign_service:
            fail(f"campaign persistence missing integration: {required}")
    if "task.spawn(CampaignService.RecordResult, player, winner)" not in match_service or "CampaignService.Initialize()" not in bootstrap or "CampaignService.SendProgress(player)" not in player_systems:
        fail("campaign service is not connected to match and menu flow")
    if "EnemyCountry" not in player_systems or "CampaignOrder" not in (ROOT / "src/shared/Config/CountryConfig.lua").read_text(encoding="utf-8"):
        fail("campaign country progression is missing")
    radio_service = (ROOT / "src/server/Services/RadioService.lua").read_text(encoding="utf-8")
    for required in ("SendPlayerCallout", "PLAYER_CALLOUTS", "MatchState", "InMatch"):
        if required not in radio_service:
            fail(f"radio system missing integration: {required}")
    if "RadioService.SendPlayerCallout(player, payload)" not in player_systems or 'RadioService.Send(player, "SQUAD"' not in ai_service or "RadioService.Initialize()" not in bootstrap:
        fail("radio callouts are not integrated")
    dynamic_events = (ROOT / "src/server/Services/DynamicEventService.lua").read_text(encoding="utf-8")
    for required in ("StartMatch", "StopMatch", "spawnSupplyDrop", "SpawnReinforcements", "AdvanceObjective", "SUPPLY DROP INBOUND"):
        if required not in dynamic_events:
            fail(f"dynamic event system missing integration: {required}")
    if "DynamicEventService.StartMatch(player)" not in player_systems or "DynamicEventService.StopMatch(player)" not in player_systems or "DynamicEventService.Initialize()" not in bootstrap:
        fail("dynamic events are not integrated with match lifecycle")
    support_service = (ROOT / "src/server/Services/SupportService.lua").read_text(encoding="utf-8")
    for required in ("RequestArtillery", "RequestAirSupport", "createSupportJet", "OMW_AirSupportJet", "STRIKE_COUNT", "DestructionService.ApplyExplosion", "VehicleService.ApplyExplosion", "INCOMING ARTILLERY", "COOLDOWN"):
        if required not in support_service:
            fail(f"artillery support missing integration: {required}")
    if "SupportService.RequestArtillery(player)" not in player_systems or "SupportService.RequestAirSupport(player)" not in player_systems or "SupportService.Initialize()" not in bootstrap:
        fail("artillery support is not integrated")
    player_systems_controller = (ROOT / "src/client/Controllers/PlayerSystemsController.lua").read_text(encoding="utf-8")
    if "REQUEST ARTILLERY SUPPORT" not in player_systems_controller or "REQUEST AIR SUPPORT" not in player_systems_controller or "Notification" not in player_systems_controller:
        fail("artillery request UI or notification is missing")
    performance_service = (ROOT / "src/server/Services/PerformanceService.lua").read_text(encoding="utf-8")
    for required in ("OMW_ServerFPS", "OMW_ServerFrameTimeMs", "OMW_ActiveAICount", "OMW_ActiveVehicleCount", "OMW_DestructionDebrisCount"):
        if required not in performance_service:
            fail(f"performance diagnostics missing: {required}")
    if "PerformanceService.Initialize()" not in bootstrap:
        fail("performance service is not initialized")
    performance_controller = (ROOT / "src/client/Controllers/PerformanceController.lua").read_text(encoding="utf-8")
    if "OMW_ClientFPS" not in performance_controller or "RenderStepped" not in performance_controller:
        fail("client performance diagnostics are missing")
    if "PerformanceController.Initialize()" not in (ROOT / "src/client/Bootstrap.client.lua").read_text(encoding="utf-8"):
        fail("performance controller is not initialized")
    settings_controller = (ROOT / "src/client/Controllers/SettingsController.lua").read_text(encoding="utf-8")
    for required in ("MasterVolume", "MouseSensitivity", "Crosshair", "Subtitles", "UpdateSettings"):
        if required not in settings_controller:
            fail(f"settings UI missing integration: {required}")
    if "SettingsConfig" not in player_systems or "UpdateSettings" not in player_systems or "Settings=table.clone(p.Settings)" not in player_systems:
        fail("settings are not saved in the player profile")
    input_controller = (ROOT / "src/client/Controllers/InputController.lua").read_text(encoding="utf-8")
    for required in ("SetPosition", "ACTION_SPRINT", "ACTION_CROUCH", "ButtonL3", "ButtonB"):
        if required not in input_controller:
            fail(f"touch/controller input support missing: {required}")
    vehicle_controller = (ROOT / "src/client/Controllers/VehicleController.lua").read_text(encoding="utf-8")
    if "OMW_HelicopterUp" not in vehicle_controller or "OMW_HelicopterDown" not in vehicle_controller or "ButtonR1" not in vehicle_controller:
        fail("touch/controller helicopter flight inputs are missing")
    if "SettingsController.Initialize()" not in (ROOT / "src/client/Bootstrap.client.lua").read_text(encoding="utf-8"):
        fail("settings controller is not initialized")
    environment_service = (ROOT / "src/server/Services/EnvironmentService.lua").read_text(encoding="utf-8")
    for required in ("DayLengthSeconds", "SetWeather", "SetClockTime", "Lighting.ClockTime", "Atmosphere", "Clouds", "EnvironmentState"):
        if required not in environment_service:
            fail(f"environment service missing integration: {required}")
    environment_controller = (ROOT / "src/client/Controllers/EnvironmentController.lua").read_text(encoding="utf-8")
    if "WeatherParticles" not in environment_controller or "EnvironmentState" not in environment_controller:
        fail("environment client effects are missing")
    if "EnvironmentService.Initialize()" not in bootstrap:
        fail("environment service is not initialized")
    death_controller = (ROOT / "src/client/Controllers/DeathController.lua").read_text(encoding="utf-8")
    for required in ("DeathVignette", "BlurEffect", "CameraType.Scriptable", "RESPAWNING IN"):
        if required not in death_controller:
            fail(f"death presentation missing integration: {required}")
    match_controller = (ROOT / "src/client/Controllers/MatchController.lua").read_text(encoding="utf-8")
    if "MatchState" not in match_controller or "MatchResult" not in match_controller or "ReturnToMenu" not in match_controller or '"Radio"' not in match_controller:
        fail("match HUD or result flow is missing")
    if "MatchService.Initialize()" not in bootstrap:
        fail("match service is not initialized")
    if "MatchController.Initialize()" not in (ROOT / "src/client/Bootstrap.client.lua").read_text(encoding="utf-8"):
        fail("match controller is not initialized by the client bootstrap")
    game_config = (ROOT / "src/shared/Config/GameConfig.lua").read_text(encoding="utf-8")
    remote_service = (ROOT / "src/server/Services/RemoteService.lua").read_text(encoding="utf-8")
    if 'ProjectVersion = "0.7.0-alpha"' not in game_config or 'projectVersion="0.7.0-alpha"' not in remote_service:
        fail("project version metadata is inconsistent")
    if not (ROOT / "docs/RELEASE_CHECKLIST.md").is_file():
        fail("release checklist is missing")
    if not (ROOT / "docs/MATCH_MODES.md").is_file():
        fail("match mode documentation is missing")
    server_bootstrap = (ROOT / "src/server/Bootstrap.server.lua").read_text(encoding="utf-8")
    if "VehicleService.Initialize()" not in server_bootstrap:
        fail("vehicle service is not initialized by the server bootstrap")
    if "DestructionService.Initialize()" not in server_bootstrap or server_bootstrap.index("DestructionService.Initialize()") > server_bootstrap.index("CombatService.Initialize()"):
        fail("destruction service must initialize before combat in the server bootstrap")
    if not (ROOT / "docs/VEHICLES.md").is_file():
        fail("vehicle system documentation is missing")
    vehicle_service = (ROOT / "src/server/Services/VehicleService.lua").read_text(encoding="utf-8")
    for required in ("ValidateFleet", "OMW_VehicleFleetValidationPassed", "OMW_VehicleSpawnPadFallbacks", "VehicleDamageMultiplier", "MainRotorMotor", "TankTurretMotor", "TurretAim", "PathfindingService", "AIStuckTime", "VehicleTrainingCheckpoint", "OccupiedSeats"):
        if required not in vehicle_service:
            fail(f"Phase 8 vehicle service missing integration: {required}")
    if "VehicleService.ValidateFleet()" not in vehicle_service or "VehicleService.ValidateFleet()" not in vehicle_service[vehicle_service.find("function VehicleService.SpawnForMatch()"):]:
        fail("vehicle fleet validation is not run after match vehicle spawning")
    vehicle_config = (ROOT / "src/shared/Config/VehicleConfig.lua").read_text(encoding="utf-8")
    for required in ("ReverseSpeed", "BrakeDeceleration", "RotorRPM", "TrackWidth"):
        if required not in vehicle_config:
            fail(f"vehicle handling profile missing: {required}")
    if "VehicleSpawnPads" not in map_builder or "OMW_VehicleFacility" not in map_builder:
        fail("base vehicle spawn pads or maintenance facility markers are missing")
    if "VehicleSpawn_" not in vehicle_service:
        fail("vehicle service does not use named base spawn pads")
    if "for index, spawn in vehicleSpawns" not in map_builder or '"VehicleSpawn_" .. spawn.Type .. "_" .. index' not in map_builder:
        fail("map vehicle spawn pad names do not match configured fleet indices")
    if "VehicleTrainingComplete" not in vehicle_service or "CheckpointIndex" not in vehicle_service:
        fail("vehicle training checkpoint completion is not wired")
    if "TurretAim" not in vehicle_controller or "OccupiedSeats" not in vehicle_controller or "VehicleHealth" not in vehicle_controller:
        fail("vehicle HUD/tank turret controller integration is missing")
    if "validContext" not in vehicle_service or "targetDirection:Cross(forward).Y" not in vehicle_service:
        fail("vehicle control context validation or AI steering direction correction is missing")
    if vehicle_service.count("if healthRatio <= 0.2 then throttle *= 0.35 end") != 1:
        fail("severe vehicle damage throttle penalty must be applied exactly once")
    if "definition.MaxSpeed end\n    local forward" not in vehicle_service:
        fail("vehicle reverse-speed conditional is not properly closed before movement update")
    vehicle_docs = (ROOT / "docs/VEHICLES.md").read_text(encoding="utf-8")
    for required in ("VehicleSpawnPads", "Tank turret rotation", "VehicleTrainingCheckpoint", "Verification status"):
        if required not in vehicle_docs:
            fail(f"vehicle documentation missing: {required}")
    main_menu = (ROOT / "src/client/Controllers/MainMenuController.lua").read_text(encoding="utf-8")
    for required in ("finishDeployment", 'GetAttributeChangedSignal("InMatch")', "DEPLOYING ", "backButton.Visible = true"):
        if required not in main_menu:
            fail(f"deployment menu is missing integration: {required}")
    if (ROOT / "index.html").exists():
        fail("legacy browser entrypoint remains in repository root")
    environment_service = (ROOT / "src/server/Services/EnvironmentService.lua").read_text(encoding="utf-8")
    if "Lighting.Technology" in environment_service:
        fail("environment service attempts to write the restricted Lighting.Technology property")
    settings_controller = (ROOT / "src/client/Controllers/SettingsController.lua").read_text(encoding="utf-8")
    for required in ("SoundGroup", "OMW_MasterVolume", "masterSoundGroup.Volume"):
        if required not in settings_controller:
            fail(f"master volume is not routed through a SoundGroup: {required}")
    weapon_controller = (ROOT / "src/client/Controllers/WeaponController.lua").read_text(encoding="utf-8")
    for required in ("drawTracer", "OMW_LocalBulletTracer", "currentState.ammo -= 1"):
        if required not in weapon_controller:
            fail(f"weapon feedback missing: {required}")
    if "sendState(player,stateRemote)" not in combat[combat.find('elseif action=="Fire"'):]:
        fail("server does not reconcile weapon state after fire requests")
    if "Vector3.new(-210, 5, -182)" not in player_systems or "Vector3.new(210, 5, 238)" not in player_systems:
        fail("player deployment positions are not set to the open base helipads")
    if "Vector3.new(-210, 2, -182)" not in map_builder or "Vector3.new(210, 2, 238)" not in map_builder:
        fail("map spawn pads are not positioned on the open base helipads")
    environment_config = (ROOT / "src/shared/Config/EnvironmentConfig.lua").read_text(encoding="utf-8")
    environment_controller = (ROOT / "src/client/Controllers/EnvironmentController.lua").read_text(encoding="utf-8")
    for required in ("colorCorrection", "OMW_ClockTime", 'stateRemote:FireAllClients("Clock"', "weatherIds"):
        if required not in environment_service:
            fail(f"day/night synchronization missing: {required}")
    for required in ("Storm =", "DayLengthSeconds", "WeatherChangeInterval"):
        if required not in environment_config:
            fail(f"environment configuration missing: {required}")
    for required in ("OMW_LocalLightningFlash", 'weatherId == "Storm"', 'kind == "Clock"', "WeatherParticles"):
        if required not in environment_controller:
            fail(f"client weather presentation missing: {required}")
    for required in ("overlap.MaxParts = 200", "rayParams", "workspace:Raycast(position +"):
        if required not in support_service:
            fail(f"artillery line-of-sight or query budget missing: {required}")
    for required in ("activeSupplyDrop", "EnvironmentService.SetWeather", "weatherIds", "% 4 + 1"):
        if required not in dynamic_events:
            fail(f"dynamic weather/event lifecycle missing: {required}")
    settings_config = (ROOT / "src/shared/Config/SettingsConfig.lua").read_text(encoding="utf-8")
    for required in ("RadioVolume", "MasterVolume"):
        if required not in settings_config or required not in player_systems:
            fail(f"radio/master audio setting persistence missing: {required}")
    for required in ("OMW_RadioVolume", "OMW_AudioBus", "ResponsiveScale", "radioVolumeLabel"):
        if required not in settings_controller:
            fail(f"radio mixer or responsive settings UI missing: {required}")
    for required in ("loadSucceeded", "CountryConfig.Countries[country]", "#profile.ConqueredCountries < 20", "for attempt = 1, 3"):
        if required not in campaign_service:
            fail(f"campaign persistence/country progression protection missing: {required}")
    for required in ("cloneProfileValue", "Version=2", "for attempt = 1, 3", "RadioVolume"):
        if required not in player_systems:
            fail(f"versioned retry-safe player profile persistence missing: {required}")
    for required in ("OMW_ActiveCombatantCount", "OMW_PerformanceTier"):
        if required not in performance_service:
            fail(f"server performance telemetry missing: {required}")
    if "SERVER " not in performance_controller or "OMW_PerformanceTier" not in performance_controller:
        fail("client performance HUD does not include server status")
    if not (ROOT / "docs/RELEASE_CHECKLIST.md").is_file():
        fail("final release checklist missing")
    if 'ProjectVersion = "0.7.0-alpha"' not in game_config or 'projectVersion="0.7.0-alpha"' not in remote_service:
        fail("final alpha version metadata is inconsistent")
    # Visual quality and controller usability follow-through.
    visual_ai = (ROOT / "src/server/Services/AIService.lua").read_text(encoding="utf-8")
    for required in ("HelmetGoggles", "MagazinePouch_", "MedicPatch", "EngineerToolRoll", "SupportAmmoPouch", "ReconWrap", "jumpTrack", "fallTrack", "weaponReadyTrack", "LastManeuverAt"):
        if required not in visual_ai:
            fail(f"AI soldier visual/animation upgrade missing: {required}")
    visual_viewmodel = (ROOT / "src/client/Controllers/WeaponViewmodel.lua").read_text(encoding="utf-8")
    for required in ("LeftSleeve", "RightSleeve", "SetAiming", "MuzzleFlash", "equipStartedAt", "reloadStartedAt", "aimAlpha"):
        if required not in visual_viewmodel:
            fail(f"first-person weapon presentation missing: {required}")
    input_controller = (ROOT / "src/client/Controllers/InputController.lua").read_text(encoding="utf-8")
    for required in ("ButtonL3", "ButtonB", "ButtonR2", "ButtonL2", "ButtonX", "ACTION_AIM", "inVehicle()", "ContextActionResult.Pass"):
        if required not in input_controller:
            fail(f"core Xbox infantry/vehicle input routing missing: {required}")
    vehicle_controller = (ROOT / "src/client/Controllers/VehicleController.lua").read_text(encoding="utf-8")
    for required in ("VEHICLE_EXIT", "BindActionAtPriority", "ButtonB", "ButtonR1", "ButtonL1"):
        if required not in vehicle_controller:
            fail(f"Xbox vehicle controls missing: {required}")
    soldier_ui = (ROOT / "src/client/Controllers/PlayerSystemsController.lua").read_text(encoding="utf-8")
    for required in ("CategoryTabs", '"PROFILE"', '"LOADOUT"', '"INVENTORY"', '"SQUAD"', '"TRAINING"', "ButtonR3", "DPadUp", "ResponsiveScale"):
        if required not in soldier_ui:
            fail(f"organized soldier menu/controller integration missing: {required}")
    for required in ("selectGuiObject", "focusFirstButton", "OMW_MenuBack", "UIStroke", "TweenService"):
        if required not in main_menu:
            fail(f"main menu presentation/gamepad navigation missing: {required}")
    if "GuiService.SelectedObject =" in main_menu:
        fail("main menu must not force a visible GUI selection outline")
    if "SelectionImageObject" in main_menu:
        fail("main menu must not assign the unsupported GuiService selection image property")
    if "WorldBoundary" not in map_builder or "DistantMountainRidge" not in map_builder:
        fail("battlefield mountain perimeter and invisible collision boundary are missing")
    if 'existingMap:GetAttribute("WorldBoundaryVersion") == 1' not in map_service:
        fail("map service must rebuild outdated maps to apply the world boundary")
    if main_menu.count('button(mainPanel, "') != 3:
        fail("redesigned main menu must preserve exactly PLAY, LOADOUT, and ABOUT")
    settings_ui = (ROOT / "src/client/Controllers/SettingsController.lua").read_text(encoding="utf-8")
    for required in ("OMW_SettingsToggle", "OMW_SettingsBack", "ButtonStart", "GuiService.SelectedObject"):
        if required not in settings_ui:
            fail(f"settings gamepad navigation missing: {required}")
    gunsmith_ui = (ROOT / "src/client/Controllers/WeaponController.lua").read_text(encoding="utf-8")
    for required in ("OMW_GunsmithBack", "GuiService.SelectedObject", "WeaponViewmodel.Flash", "WeaponViewmodel.Reload", "SetAiming", 'GetAttributeChangedSignal("InVehicle")', "OMW_GunsmithMenu"):
        if required not in gunsmith_ui:
            fail(f"gunsmith/controller presentation or vehicle-safe input missing: {required}")
    for required in ("FacadeCornerTrim", "BuildingSectorSign", "RooftopHVAC", "ExteriorSecurityLight", "SandbagCover", "SupplyCrate", "RadioMast"):
        if required not in map_builder:
            fail(f"battlefield visual detail missing: {required}")
    for required in ("FrontGrille", "HeadlampGlow", "WheelRim", "LandingSkidL", "FactionDoorMark"):
        if required not in vehicle_service:
            fail(f"vehicle visual detail missing: {required}")
    for required in ("OMW_CinematicBloom", "OMW_SunRays", "ShadowSoftness", "EnvironmentSpecularScale"):
        if required not in environment_service:
            fail(f"cinematic environment presentation missing: {required}")
    player_appearance = (ROOT / "src/server/Services/CharacterAppearanceService.lua").read_text(encoding="utf-8")
    for required in ("CombatGoggles", "HelmetCommsEarCup", "LeftKneePad", "LeftCombatBoot", "LeftTacticalGlove", "SlungServiceRifle", "FactionShoulderPatch"):
        if required not in player_appearance:
            fail(f"player soldier appearance upgrade missing: {required}")
    player_movement = (ROOT / "src/client/Controllers/PlayerController.lua").read_text(encoding="utf-8")
    for required in ("HipHeight", "CameraOffset", "BindToRenderStep", "pose(\"LeftKnee\"", "pose(\"RightKnee\"", "pose(\"Waist\""):
        if required not in player_movement:
            fail(f"player crouch/sprint animation presentation is missing: {required}")
    print(f"PASS: Rojo JSON and {len(REQUIRED_FILES)} required source files validated.")
    print("PASS: map pipeline, weapon definitions, and server-authoritative combat integration validated.")
    print("NOTE: Structural validation is not Luau analysis or Roblox Studio runtime testing.")

if __name__ == "__main__":
    main()
