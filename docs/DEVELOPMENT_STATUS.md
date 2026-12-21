# Development Status

## Project
- Experience: OPERATION: MODERN WARFARE
- Engine: Roblox
- Language: Luau
- Repository: LilLeeFR/operation-modern-warfare
- Default branch: main
- Roadmap: exactly 100 stages, ten batches of ten

## Batch 1 — Foundation (Stages 1–10)

| Stage | Scope | Current status |
|---:|---|---|
| 1 | Roblox project architecture and repository setup | Implemented, committed, pushed, and verified on main |
| 2 | Roblox Studio and Rojo synchronization foundation | Rojo 7.8.1 CLI and Studio plugin installed by user; project connected and mapped folders visible in Studio |
| 3 | Core game initialization and service architecture | Server/client bootstraps and service modules implemented; basic Play startup reported successful |
| 4 | Shared modules and server/client communication | Shared config and server-created remotes implemented; no dedicated remote round-trip test recorded |
| 5 | Input architecture | ContextActionService sprint/crouch bindings implemented; user reports controls work |
| 6 | Camera system | First-person camera policy implemented; user reports expected first-person behavior |
| 7 | Player controller | Baseline R15 humanoid sprint/crouch controller implemented; user reports controls work |
| 8 | Character architecture | Character lifecycle and R15 validation scaffolding implemented; user reports character movement and respawn work |
| 9 | Animation foundation | Animator lifecycle and safe track-loading foundation implemented; animation assets not yet supplied |
| 10 | Integrated foundation testing | Basic Studio Play test passed per user report: project starts, player controls work, character respawns, and Output has no errors |

## Verification boundaries

Completed in this environment:
- Repository identity and push permissions checked.
- Project JSON parsed and validated.
- Required source files and Rojo mappings validated.
- Python structural validation and GitHub Actions validation passed.
- Luau source reviewed for API usage and module integration.

User-reported Roblox Studio checks:
- Rojo 7.8.1 server and Studio plugin connected successfully.
- Expected ReplicatedStorage, ServerScriptService, and StarterPlayer project folders appeared in Explorer.
- Play mode started.
- Output showed no errors.
- Player controls worked and character respawned.

Not independently performed by the assistant:
- Direct access to the user's Roblox Studio session or machine.
- Dedicated remote round-trip test.
- Animation playback with final animation assets.
- Xbox controller, touch, or mobile device test.
- Roblox publishing.

Batch 1 foundation is complete at the current scope. The checks above are basic integration checks, not proof of all future game systems or device compatibility.

## Batch 2 — Graphics and Characters (Stages 11–20)\n\n| Stage | Scope | Current status |\n|---:|---|---|\n| 11 | Roblox-inspired character proportions | Shared R15 proportion profile added and applied through HumanoidDescription with safe fallback. Requires Studio visual confirmation. |\n| 12 | Character body construction | Separate welded helmet, vest, shoulder gear, pouches, and backpack geometry added to R15 body parts. |\n| 13 | Materials and textures | Fabric material and consistent configurable color palette added; custom texture maps remain unprovided. |\n| 14 | Military uniforms | Server applies a consistent olive uniform BodyColors palette. |\n| 15 | Helmets and armor | Helmet shell, front mount, tactical vest, and equipment geometry added. |\n| 16 | Character animation | Named animation-track registration/play/stop API integrated; default Roblox Animate remains active until owned animation IDs are supplied. |\n| 17 | Ragdoll system | Server converts R15 Motor6D joints to constrained ragdoll joints on Humanoid death; Studio physics verification remains required. |\n| 18 | Weapon attachment points | WeaponGrip, WeaponBack, shoulder mounts, and radio mount Attachments added. |\n| 19 | Visual optimization | Cosmetic parts are massless and non-colliding/non-touching/non-queryable; cosmetic shadows disabled by default. |\n| 20 | Character quality assurance | Runtime R15 part, gear, and attachment checks added to player spawn pipeline; full visual and physics QA requires Studio. |\n\n### Batch 2 verification boundaries\n\nCompleted in the repository: shared character configuration; server-side appearance, ragdoll, and QA modules; integration into PlayerService; client animation-track API; character pipeline documentation; expanded structural validation.\n\nNot independently verified: Roblox Studio runtime and Luau type analysis after these changes; exact appearance fit; ragdoll physics; custom animation playback; target-device performance.\n\n## Batch 3 — Environments and Maps (Stages 21–30)

| Stage | Scope | Current status |
|---:|---|---|
| 21 | Terrain architecture | Theme-aware terrain preparation added for grass, sand, rock, snow, and coastal water; runtime terrain appearance still requires Studio confirmation. |
| 22 | Urban map | UrbanFront map definition and city block generation added, including separate wall/floor/roof geometry, road layout, windows, and cover. |
| 23 | Desert map | RedDunes theme adds sand terrain, dunes, desert structures, and a desert palette. |
| 24 | Forest map | PineRidge theme adds grass terrain, pine clusters, field bunkers, and forest palette. |
| 25 | Mountain map | Frostline theme adds rock/snow terrain, elevated outpost, and alpine palette. |
| 26 | Coastal map | Breakwater theme adds shoreline water, pier geometry, and coastal structures. |
| 27 | Industrial map | Ironworks theme adds storage tanks, pipework, factory stack, and industrial structures. |
| 28 | Military bases | Friendly and enemy base models added with command building, hangar/garage, apron, flag, and helipad marker. |
| 29 | Props, interiors, and destructible environmental objects | Buildings now use separate wall, floor, roof, window, door, and interior-divider parts; cover and selected props carry destructibility attributes. |
| 30 | Map optimization and testing | Deterministic seeded generation, grouped instances, non-colliding tree canopies, and generated-instance diagnostics added; structural validation extended. |

### Critical startup integration fix

The map service was present but was not called by the server bootstrap, so Studio continued to show only the baseplate. Batch 3 wires `MapService.Initialize()` into `Bootstrap.server.lua` after remote initialization and before player initialization. A structural validator now checks this integration.

### Batch 3 verification boundaries

Completed in the repository: six map definitions; terrain preparation; themed map builder; two base models; startup integration; map generation documentation; expanded structural validation.

Not independently verified: Roblox Studio terrain rendering, actual map appearance, spawn placement, building navigation, ragdoll interactions with map geometry, AI pathfinding, and performance under the intended 100-soldier battle. The generated maps are procedural blockout geometry rather than final mesh/texture art. Doors have destructibility attributes but do not yet have an interactive door controller.

## Exact roadmap — all 100 stages

### Phase 1 — Foundation
1. Roblox project architecture and repository setup.
2. Roblox Studio and Rojo synchronization foundation.
3. Core game initialization and service architecture.
4. Shared modules and server/client communication.
5. Input architecture.
6. Camera system.
7. Player controller.
8. Character architecture.
9. Animation foundation.
10. Integrated foundation testing.

### Phase 2 — Graphics and characters
11. Roblox-inspired character proportions.
12. Character body construction.
13. Materials and textures.
14. Military uniforms.
15. Helmets and armor.
16. Character animation.
17. Ragdoll system.
18. Weapon attachment points.
19. Visual optimization.
20. Character quality assurance.

### Phase 3 — Environments and maps
21. Terrain architecture.
22. Urban map.
23. Desert map.
24. Forest map.
25. Mountain map.
26. Coastal map.
27. Industrial map.
28. Military bases.
29. Props, interiors, and destructible environmental objects.
30. Map optimization and testing.

### Phase 4 — Weapons and combat
31. Weapon architecture.
32. Assault rifles.
33. SMGs and shotguns.
34. Machine guns.
35. Sniper rifles and DMRs.
36. Pistols and secondary weapons.
37. Rocket launchers and explosives.
38. Firing, recoil, and damage.
39. Attachments and gunsmith.
40. Weapon and combat testing.

### Phase 5 — Player and customization
41. Inventory.
42. Armor and equipment.
43. Uniforms and soldier customization.
44. Saved loadouts.
45. Class system.
46. Player progression.
47. Weapon unlocks and mastery.
48. Achievements and challenges.
49. Statistics and training facility.
50. Player systems testing.

### Phase 6 — AI
51. AI architecture.
52. Friendly AI.
53. Enemy AI.
54. Perception and detection.
55. Cover and navigation.
56. Squad coordination.
57. Commanders.
58. Squad commands and tactical communication.
59. Difficulty and adaptive behavior.
60. Full 50-versus-50 AI testing.

### Phase 7 — Destruction
61. Material damage.
62. Bullet penetration and surface impacts.
63. Wood and glass destruction.
64. Walls and buildings.
65. Explosions and environmental damage.
66. Persistent destruction and debris.
67. Craters and terrain damage.
68. Fire and environmental reactions.
69. AI navigation through damaged environments.
70. Destruction performance testing.

### Phase 8 — Vehicles and bases
71. Vehicle architecture.
72. Jeeps and trucks.
73. Tanks.
74. Armored personnel carriers.
75. Helicopters.
76. Vehicle damage and destruction.
77. AI vehicle operation.
78. Transport and passengers.
79. Base vehicle facilities and spawns.
80. Vehicle testing and training.

### Phase 9 — Modes and presentation
81. Teams and country selection.
82. Map selection and voting.
83. Deployment UI.
84. Conquest.
85. Team Deathmatch.
86. Capture the Flag and Domination.
87. Remaining objective modes.
88. Death and respawn.
89. Multiplayer-style UI, friendly markers, tactical map, and match-end presentation.
90. Full match integration testing.

### Phase 10 — Final systems and release
91. Day/night system.
92. Weather and environment.
93. Artillery and air support.
94. Dynamic events and frontlines.
95. Audio and communications.
96. Campaign and territory progression.
97. Saving and settings.
98. Controller and Roblox device compatibility.
99. Final graphics, performance, and integration testing.
100. Final quality assurance, GitHub synchronization, Roblox publishing, and release verification.

## Batch 4 — Weapons and combat (Stages 31–40)

| Stage | Scope | Current status |
|---:|---|---|
| 31 | Weapon architecture | Shared weapon definitions, per-player server weapon state, validated remotes, and client weapon controller added. |
| 32 | Assault rifles | M4A1, AK-12, and SCAR-H configured with distinct damage, rate, magazine, range, and spread values. |
| 33 | SMGs and shotguns | MP5, Vector, and M870 configured; shotgun uses multiple server raycast pellets with aggregated damage. |
| 34 | Machine guns | M249 and M240B configured with larger magazines and weapon-specific firing characteristics. |
| 35 | Sniper rifles and DMRs | M24 and MK14 configured with longer range and higher damage profiles. |
| 36 | Pistols and secondary weapons | M9 and M1911 configured and selectable from the loadout panel. |
| 37 | Rocket launchers and explosives | RPG-7 and fragmentation explosive profiles added with server-side impact and radius damage. Ballistic projectile travel and grenade throw arcs remain future work. |
| 38 | Firing, recoil, and damage | Server-enforced fire rate/ammunition, validated shot origin/direction, server raycasts, pellet spread, headshot multipliers, explosive area damage, and local viewmodel recoil added. |
| 39 | Attachments and gunsmith | Red-dot/4x optics, suppressor, compensator, vertical grip, and extended magazine definitions; loadout panel applies stat and visible attachment changes. |
| 40 | Weapon and combat testing | Structural validator and weapon documentation expanded. Roblox Studio runtime verification of all weapons and device inputs is still required. |

### Batch 4 implementation notes

Added:
- `src/shared/Config/WeaponConfig.lua`
- `src/server/Services/WeaponService.lua`
- `src/server/Services/CombatService.lua`
- `src/client/Controllers/WeaponController.lua`
- `src/client/Controllers/WeaponViewmodel.lua`
- `docs/WEAPONS_AND_COMBAT.md`

Updated:
- `src/shared/RemoteNames.lua`
- `src/server/Services/RemoteService.lua`
- `src/server/Bootstrap.server.lua`
- `src/client/Bootstrap.client.lua`
- `src/client/Controllers/InputController.lua`
- `scripts/validate_project.py`

The client has a weapon/ammo HUD, a selectable loadout and attachment panel, first-person procedural weapon geometry, and recoil movement. Mouse, keyboard, gamepad, and touch action bindings are included. The server owns weapon state and damage decisions.

### Batch 4 verification boundaries

Repository implementation and structural checks are in place. This does not establish that the Luau scripts compile or that every weapon behaves correctly in Studio. The user must verify firing, reload completion, weapon switching, attachments, damage, respawn, touch controls, and controller controls in Roblox Studio. Weapon visuals are procedural blockout geometry and still need authored models, textures, animations, sounds, muzzle effects, and impact effects. Launcher/explosive flight is currently impact-based rather than ballistic.

The user has authorized continuous development through the full roadmap. Studio runtime verification remains required before release claims.


## Phase 6 — AI (Stages 51–55 initial implementation)

| Stage | Scope | Current status |
|---:|---|---|
| 51 | AI architecture | Server-side AI service and shared AI configuration created and integrated with match deployment. |
| 52 | Friendly AI | Friendly NPCs spawn with team identity, regroup toward the player, and engage opposing AI/player targets. |
| 53 | Enemy AI | Enemy NPCs spawn and engage nearby opposing soldiers and the opposing human player. |
| 54 | Perception and detection | Configurable detection range and raycast line-of-sight checks gate attacks. |
| 55 | Cover and navigation | PathfindingService movement, MoveTo fallback, and basic local cover-seeking positions selected by raycast obstruction checks are implemented. Navigation through destroyed geometry remains future work. |

### Phase 6 verification boundaries

The first AI implementation creates 49 friendly and 50 enemy NPCs, uses server-side health/damage, staggers AI thinking, and replaces defeated NPCs after a delay. Structural validation checks the AI module and match integration. Roblox Studio runtime, NPC rig behavior, pathfinding quality, combat balance, and performance with 99 NPCs have not yet been independently verified. Squad leaders, medic/engineer roles, squad commands, tactical communications, adaptive difficulty, and full 50-versus-50 testing remain in progress.


## Phase 6 — AI (Stages 56–59 implementation update)

| Stage | Scope | Current status |
|---:|---|---|
| 56 | Squad coordination | Seven-person squad grouping, squad IDs, leader metadata, and temporary shared target information added. Dead agents are removed from their squad membership. |
| 57 | Commanders | Squad-leader identity and squad-level target sharing provide a coordination foundation; strategic commander decisions and objective tasking remain incomplete. |
| 58 | Squad commands and tactical communication | Server-validated Follow, Hold, Defend, Attack, and Regroup commands are exposed in the in-match soldier panel. Commands apply to the player's selected team. |
| 59 | Difficulty and adaptive behavior | Easy, Normal, Hard, and Expert profiles with damage/detection scaling are selectable through the in-match soldier panel. A performance-driven adaptive loop is not yet implemented. |

### Current Phase 6 verification
Repository integration was updated across AI service/config, remotes, player systems, client command panel, structural validator, and AI documentation. This is code-level integration only. Deployment diagnostics now verify the 49/50 team counts, model roots, Humanoids, and squad membership, and record AI think-cycle duration. The 99-NPC battle, squad movement, medic behavior, command UI, and performance have not been run in Roblox Studio. Stage 60 has code-level diagnostics but remains unverified until the full battle is run in Studio.


## Phase 7 — Destruction (Stages 61–68 implementation update)

| Stage | Scope | Current status |
|---:|---|---|
| 61 | Material damage | Server-side material health profiles and per-part damage attributes added for destructible map geometry. |
| 62 | Bullet penetration and surface impacts | Server raycasts create short-lived impact marks; bullets can continue through destructible parts that they destroy, with a bounded four-hit trace. |
| 63 | Wood and glass destruction | Glass, wood, and wood-plank materials have lower health thresholds and produce physical debris when destroyed. |
| 64 | Walls and buildings | Generated building wall segments, door headers, piers, and interior dividers are marked destructible; each segment can be damaged and removed independently. |
| 65 | Explosions and environmental damage | Explosive impacts damage nearby destructible geometry, produce debris, and can ignite nearby wood surfaces. |
| 66 | Persistent destruction and debris | Destroyed geometry remains absent for the current server session; debris is temporary and cleaned up automatically. |
| 67 | Craters and terrain damage | Explosions carve a small crater from Roblox Terrain where terrain exists. Generated ground is primarily a Part, so crater effects do not cut through that ground slab. |
| 68 | Fire and environmental reactions | Short-lived fire effects are added to nearby damaged wood; fire is intentionally temporary to control performance. |

### Phase 7 verification boundaries
Code-level destruction integration has been added to the server combat raycast and explosion path. Roblox Studio tests are still required for material thresholds, penetration, building stability after wall removal, terrain crater appearance, debris physics, and performance. AI pathfinding adaptation and destruction stress testing remain outstanding (Stages 69–70).


### Phase 7 — Destruction (Stages 69–70 implementation update)

| Stage | Scope | Current status |
|---:|---|---|
| 69 | AI navigation through damaged environments | Destruction increments a shared navigation revision; AI agents invalidate their cached destination when geometry changes so the next path request can recalculate around removed obstacles. |
| 70 | Destruction performance testing | Per-session counters now track impacts, explosions, and destroyed parts; debris generation is capped per blast. These are diagnostics and safeguards, not a completed Roblox Studio stress test. |

Stage 70 remains runtime-unverified. Studio testing is required to measure frame time, physics load, debris cleanup, and pathfinding behavior during sustained combat.


## Deployment menu follow-up
The main menu now keeps the player in the menu until the server confirms `InMatch = true`. PLAY opens map selection, map selection opens team selection, and BACK is visible during map/team selection. The client shows a deployment-in-progress message and returns an error message if the server does not confirm deployment within 15 seconds. The server's `CharacterAutoLoads = false` setup continues to prevent a character from spawning before a valid deployment request.


## Phase 8 — Vehicles and bases (Stages 71–72 initial implementation)

| Stage | Scope | Current status |
|---:|---|---|
| 71 | Vehicle architecture | Shared vehicle definitions, server vehicle creation/ownership, seat entry prompts, server-side driving loop, match deployment spawning, and a seated-driver HUD added. |
| 72 | Jeeps and trucks | Tactical jeeps and military transport trucks spawn at both team bases. Their VehicleSeats provide throttle/steering input and the server applies acceleration, steering, and speed limits. |
| 73 | Tanks | Vehicle configuration profile exists; tracked tank construction, turret, weapon and driving behavior are not yet implemented. |
| 74 | Armored personnel carriers | APC configuration profile exists; APC model, passenger capacity and transport behavior are not yet implemented. |
| 75 | Helicopters | Helicopter configuration profile exists; flight controls, rotor physics and air movement are not yet implemented. |

Vehicle code is repository-integrated but has not been run in Roblox Studio. Seat entry, collision stability, server physics, steering, and performance require runtime verification. Vehicle damage, AI driving, passenger transport, and base facility polish remain outstanding.


## Phase 8 — Vehicles and bases (Stage 76 implementation update)

| Stage | Scope | Current status |
|---:|---|---|
| 76 | Vehicle damage and destruction | Server-authoritative bullet and explosive damage now reduce vehicle health. Damaged vehicles emit smoke; destroyed vehicles disable their driver seat and entry prompt and remain as wrecks with fire effects. |

Vehicle damage has code-level integration only. Damage thresholds, seat ejection, wreck collision, and explosive balance require Studio testing.


## Phase 8 — Vehicles and bases (Stages 73–74 and 78 implementation update)

| Stage | Scope | Current status |
|---:|---|---|
| 73 | Tanks | Tank chassis profile, turret and main-cannon visual geometry added; tanks spawn at both bases. Weapon/turret operation remains incomplete. |
| 74 | Armored personnel carriers | APC hull and rear-ramp visual geometry added; APCs spawn at both bases. |
| 78 | Transport and passengers | Jeep, truck, tank, and APC passenger seat positions and team-validated ride prompts added. Driver and passenger seats share vehicle identity attributes; transport capacity still needs Studio verification. |

The helicopter and fighter-jet entries remain configuration profiles only. They are not yet spawned or flyable.


## Phase 8 — Vehicles and bases (Stage 75 implementation update)

| Stage | Scope | Current status |
|---:|---|---|
| 75 | Helicopters | Utility helicopters now spawn at both team bases with a server-driven lift force, forward movement, yaw steering, and Q/Z altitude controls. The helicopter includes a tail boom, fin, mast, and rotor blade geometry. |

Helicopter flight and collision behavior are not yet runtime-verified. Fighter aircraft, advanced flight dynamics, weapons, and AI pilots remain outstanding.


## Phase 8 — Vehicles and bases (Stage 77 implementation update)

| Stage | Scope | Current status |
|---:|---|---|
| 77 | AI vehicle operation | One friendly and one enemy AI soldier can be assigned to a team jeep. AI drivers steer toward the opposing base and leave the vehicle when they reach the target area. This is a basic direct-drive behavior, not advanced obstacle-aware vehicle tactics. |

AI vehicle operation requires Studio testing for seat occupancy, driving direction, stuck recovery, and interaction with the live battle.


## Phase 8 — Vehicles and bases (Stage 80 implementation update)

| Stage | Scope | Current status |
|---:|---|---|
| 80 | Vehicle testing and training | Added a vehicle handling course with slalom markers and checkpoint gates. The pre-match Training action spawns a dedicated training jeep; Return from Training removes it and restores the player's previous position. |

The vehicle course is a training foundation, not a substitute for Studio testing. Vehicle physics, AI driving and all vehicle types remain runtime-unverified.


## Phase 9 — Modes and presentation (Stages 81–83 initial implementation)

| Stage | Scope | Current status |
|---:|---|---|
| 81 | Teams and country selection | Deployment now includes a 12-country faction selector. The server validates the chosen country and records faction name/callsign and selected team on the player. |
| 82 | Map selection and voting | Six map choices remain selectable during deployment. Single-player map selection is implemented; multiplayer voting is not applicable to the current one-human server design. |
| 83 | Deployment UI | PLAY now leads through game mode, map, country/faction, and team selection. The server validates selections before creating the match and spawning the player. |

Eight game modes now have server-side match mechanics: capture-zone modes, Team Deathmatch scoring, flag capture, and alternating bomb plant/defuse rounds. Balance and Studio runtime verification remain outstanding.


## Phase 9 — Modes and presentation (Stages 86–87 implementation update)

| Stage | Scope | Current status |
|---:|---|---|
| 86 | Capture the Flag and Domination | Domination uses three capture zones with team-control scoring. Capture the Flag now has base flags, pickup/carry visuals, return-on-death, and capture scoring. |
| 87 | Headquarters, Frontline, and Hardpoint | Added active-zone rotation for Headquarters and Hardpoint, sequential frontline advancement, and Search & Destroy bomb plant/defuse rounds with alternating attacker/defender roles. |

Conquest, Domination, Headquarters, Frontline, and Hardpoint use server-controlled capture zones; Capture the Flag and Search & Destroy use separate flag and bomb-round mechanics. All modes still require objective-specific balancing and Roblox Studio runtime verification.


### Phase 9 — Match lifecycle
Match timer expiry and score limits now end the active match, set a winner/draw result, and show the client result panel. Returning to the main menu clears AI, vehicles, objective markers, and match attributes. Objective status in the HUD includes capture progress percentages.


## Match modes and lifecycle
The server match service tracks capture progress and zone ownership, awards Conquest/Domination/Headquarters/Frontline/Hardpoint objective points, and awards Team Deathmatch kill points. Match timers and score limits trigger a result state. The client shows live scores, timer, objective ownership/progress, and the result panel. Return-to-menu clears the active match AI, vehicles, and objective markers.

Capture the Flag uses base flags, player pickup/carry, return-on-death, and capture scoring. Search & Destroy uses alternating attacker/defender rounds, bomb planting, defusing, and timed detonation.


## Phase 9 — Death and respawn (Stage 88 implementation update)

| Stage | Scope | Current status |
|---:|---|---|
| 88 | Death camera and respawn | Added a scripted death camera, red vignette, local blur, five-second countdown, and camera restoration on character respawn. The server respawns players after five seconds while they are in a match or training. |

Death/respawn presentation and timing still require Roblox Studio runtime testing, including deaths during match-end transitions and training.


## Phase 9 — Integration QA (Stage 90 code-level update)

| Stage | Scope | Current status |
|---:|---|---|
| 90 | Full integration testing | Expanded GitHub structural validation across match, country, mode, AI, vehicle, destruction, deployment and client HUD integration. MatchService validates enabled mode durations, score limits and objective counts at server startup and publishes diagnostic attributes. Full multi-system Roblox Studio testing remains outstanding. |


## Phase 10 — Environment (Stages 91–92 implementation update)

| Stage | Scope | Current status |
|---:|---|---|
| 91 | Day/night cycle | Server-controlled 30-minute day/night cycle adjusts ClockTime, brightness, ambient light, and global shadows. |
| 92 | Dynamic weather | Clear, rain, fog, and sandstorm profiles update Atmosphere and Terrain Clouds. Rain/sandstorm particle effects and a weather HUD are client-side. Weather changes on a timed interval and is replicated to players. |

Day/night lighting, weather visibility, particle performance, and weather transitions require Roblox Studio testing on target devices.


## Phase 10 — Support systems (Stage 93 implementation update)

| Stage | Scope | Current status |
|---:|---|---|
| 93 | Artillery and air support | Added server-validated artillery and air-support requests with separate cooldowns. Artillery uses three delayed impacts; air support uses a procedural jet flyover with three strike payloads. Both apply area, vehicle, and destructible-environment damage and notify the player. |

Artillery targeting, damage balance, effects, and performance require Roblox Studio runtime testing.


Match combat characters now receive a replicated team attribute during character setup so artillery and other area effects can distinguish friendly and opposing casualties without incorrectly awarding a kill for self/friendly-fire deaths.


## Phase 10 — Dynamic events (Stage 94 implementation update)

| Stage | Scope | Current status |
|---:|---|---|
| 94 | Dynamic events and frontlines | Added timed supply drops that restore health and ammunition, opposing-team reinforcement waves with a per-team cap, and objective/frontline shifts. Events stop when the match ends or the player returns to the menu. |

Dynamic event timing, supply-drop placement, reinforcement balance, and objective changes require Roblox Studio runtime testing.


## Phase 10 — Audio and communications (Stage 95 implementation update)

| Stage | Scope | Current status |
|---:|---|---|
| 95 | Audio and communications | Added server-validated tactical radio callouts for enemy spotted, medic/ammo requests, regroup and defend, plus friendly AI contact reports. A timed radio HUD presents messages. Licensed/original weapon, vehicle, ambience, and radio voice audio assets are still required; no unlicensed audio has been added. |

Radio message delivery and UI require Studio verification. Audio asset integration remains incomplete pending licensed/original assets.


## Phase 10 — Campaign progression (Stage 96 implementation update)

| Stage | Scope | Current status |
|---:|---|---|
| 96 | Campaign system | Added a persistent DataStore campaign profile tracking operations completed, wins/losses, campaign points, conquered countries, and latest country/mode/result. Winning an operation records the opposing country as conquered; the main menu displays operation/win/country progress. |

Campaign persistence requires Studio API Services access and must be runtime-tested for save/load, retries, and server shutdown behavior.


## Phase 10 — Saving and settings (Stage 97 implementation update)

| Stage | Scope | Current status |
|---:|---|---|
| 97 | Saving and settings | Added persistent player settings for master volume, mouse sensitivity, crosshair visibility, and radio subtitles. Settings are sanitized, saved in the player profile DataStore, and applied by a client settings panel. Campaign progression uses its own persistent DataStore. |

Settings persistence and input/audio behavior require Studio verification across keyboard, mouse, and controller devices.


## Phase 10 — Device compatibility (Stage 98 implementation update)

| Stage | Scope | Current status |
|---:|---|---|
| 98 | Controller and device compatibility | Added on-screen touch buttons for sprint/crouch/fire/reload, Xbox sprint/crouch/fire/reload bindings, helicopter ascend/descend touch/gamepad bindings, and persistent sensitivity/volume/crosshair/subtitle settings. |

Roblox Studio device-emulation and physical Xbox/mobile testing remain required. Vehicle driving and camera behavior may still need per-device tuning.


## Phase 10 — Final performance and graphics (Stage 99 implementation update)

| Stage | Scope | Current status |
|---:|---|---|
| 99 | Graphics and performance optimization | Added server diagnostics for FPS/frame time, active AI, vehicles and debris, warning thresholds, and a client FPS display. Existing AI thinking is staggered, destruction debris is capped/cleaned, and weather/vehicle systems use bounded update loops. Final visual polish and device profiling remain incomplete. |

Performance counters are diagnostics, not proof of stable frame rates. Profile the complete 99-NPC battle and all effects in Roblox Studio on target hardware.


## Phase 10 — Release preparation (Stage 100 implementation update)

| Stage | Scope | Current status |
|---:|---|---|
| 100 | Final QA, GitHub sync, and release preparation | Updated project version metadata, README, current system documentation, and a detailed Roblox Studio release checklist. The source repository is synchronized on main. Public release is intentionally blocked until Studio runtime, persistence, performance, device, asset-license, and complete gameplay tests pass. |

**Roadmap implementation is at release-preparation stage, not release-ready.** All eight match modes are enabled, but several visual/audio assets and advanced AI/vehicle behaviors remain incomplete. Full Studio testing and publishing have not been completed.


## Character visual quality update
AI soldier generation now attempts proportioned R15 humanoid rigs, with welded combat helmets, plate carriers, backpacks, shoulder armor, team patches, and default R15 idle/walk/run animation tracks. A blockout fallback remains for rig-generation failures. This is a visual/animation foundation; bespoke uniforms, faces, weapons-in-hands, authored animations, and final asset polish remain outstanding.


AI soldier R15 rigs now include a visible procedural service rifle with receiver, barrel, stock, magazine, and optic details, in addition to helmet, plate carrier, backpack, shoulder armor, and team patch.


## AI role behavior update
Medic AI heals nearby injured friendly soldiers; Engineer AI seeks and repairs damaged friendly vehicles; Recon AI receives an extended detection radius; Support AI receives a modest damage multiplier. Full commander strategy, AI vehicle repair animations, resupply, and more advanced role tactics remain incomplete.


## Deployment menu reliability update
The deployment UI's mode, map, and country selectors now use scrollable lists so all available options remain reachable on shorter displays. Selection panels use viewport-relative sizing with maximum dimensions for desktop layouts. Duplicate module loading was removed from the menu controller. The server now disables automatic character loading immediately during bootstrap, before map generation or service initialization, so a player cannot appear in the battlefield before completing deployment. These changes are code-level only and still require Roblox Studio checks at desktop and mobile viewport sizes.


## Final-phase reliability fixes (Stages 91–100 follow-through)

Recent playtest feedback identified several concrete blockers. The following source fixes are now on `main`:

- Removed the unsupported `Lighting.Technology` write from `EnvironmentService`; Roblox scripts cannot change that Studio-controlled property. Existing clock, lighting, Atmosphere, and Clouds configuration remains in place.
- Routed master-volume control through a dedicated `SoundGroup` in `SettingsController`, rather than attempting to write a nonexistent `SoundService.Volume` property. Existing and subsequently-created Sound instances are assigned to the group.
- Added a short-lived local neon tracer for each client shot and immediate ammo HUD decrement. The server still owns ammo and damage; the client receives the authoritative weapon state after each fire request to reconcile accepted or rejected shots.
- Moved friendly and enemy deployment positions onto their base helipads, away from the command-building footprints. The generated SpawnLocations use those same safe positions.
- Extended `scripts/validate_project.py` with structural checks for these regressions.

These are code-level corrections, not a claim of successful Roblox Studio runtime verification. The next Studio playtest must confirm visible tracers, decrementing ammunition, safe deployment, correct weather/lighting, and the absence of the previous Output errors. Stage 100 remains open until the integrated match and release checklist are verified in Studio.

## AI combat presentation follow-through
Friendly and enemy NPCs now emit short-lived replicated shot tracers and muzzle flashes when they fire at a target with line of sight. Effects are created only on actual AI attack ticks and are cleaned up automatically by Debris. This improves battlefield readability without changing server-authoritative damage. Full-battle effect visibility and performance still require Roblox Studio verification.


## Phase 6 — AI commander follow-through (Stage 57)

The AI service now runs a server-side squad commander scheduler every 12 seconds. It assigns living friendly and enemy squads to active objectives, spreads squads across objectives to avoid every squad converging on one point, prioritizes neutral/enemy-held objectives for attacks, and assigns defensive positions when all active objectives are friendly-held. Squad members consume the assigned strategic position through their existing pathfinding movement. Friendly squad objective changes are surfaced through the tactical radio.

This is a functional strategic-order foundation, not a complete commander simulation. Reinforcement allocation, dynamic threat scoring, multi-squad maneuver plans, and full Studio verification remain outstanding. Static source checks confirm the scheduler and objective-order integration are present; live 50-versus-50 behavior has not been tested in Roblox Studio.


## Phase 6 — Squad command and tactical communication follow-through (Stage 58)

Friendly squad commands now have distinct movement behavior: Follow, Regroup, Support, and Protect use spaced formation slots around the player; Attack advances toward the nearest active hostile/neutral objective when no enemy is engaged; Hold, Defend, and Move retain their assigned positions; Enter Vehicle and Exit Vehicle call the vehicle service. Accepted orders produce tactical radio acknowledgements. Player-issued orders take precedence over the automated commander objective assignment.

The command and radio paths are integrated in source but have not been verified in a live Roblox Studio battle. In particular, vehicle boarding/dismount behavior and squad navigation under combat pressure still require runtime testing.


## Phase 6 — AI personalities and adaptive difficulty (Stage 59)

AI soldiers now receive one of six personality profiles: Aggressive, Defensive, Cautious, Supportive, ObjectiveFocused, or Recon. Profiles vary detection distance, engagement range/cadence, cover preference, and low-health retreat thresholds. Aggressive soldiers may attempt a lateral approach when line of sight is blocked; cautious/defensive profiles favor cover and earlier fallback. These profiles do not grant accuracy bonuses.

Adaptive difficulty now samples player health and team score differential, computes a bounded performance-pressure value, and smoothly adjusts AI damage/detection rather than switching abruptly between two fixed states. The adjustment is capped to conservative ranges and does not alter hit accuracy. Code integration is present; personality balance and adaptive fairness require Roblox Studio playtesting and have not been verified in a live 50-versus-50 match.


## Phase 6 — 50-versus-50 AI verification preparation (Stage 60)

Expanded the deployment diagnostics to verify the configured 49 friendly and 50 enemy NPCs (99 AI plus the human player), total NPC count, live model roots/Humanoids, role and personality assignments, squad membership/team consistency, and exactly one leader per squad. The service publishes pass/fail and count attributes and prints a structured Output summary.

**Stage 60 is not fully complete:** these checks are implemented but have not been executed in Roblox Studio, and they do not prove sustained 50-versus-50 combat performance. The full live-battle test must verify 100 total combatants, AI navigation/combat/respawns, squad behavior, and server/client performance under load. No Studio runtime result is claimed.


## Phase 7 — Destruction (Stage 61: material damage)

Implemented centralized material-specific durability and damage response in `DestructionService.lua`. Profiles now cover glass, wood, fabric, plastic, multiple metal types, concrete/brick/asphalt masonry, rock/stone, earth, sand, grass, and ice. Each profile defines gameplay health plus separate bullet and explosion damage multipliers. Per-part health is initialized once and tracked through server-owned attributes; explicit per-part max-health overrides remain supported. Added structural validation for the material profile table and documentation in `docs/DESTRUCTION_SYSTEM.md`.

**Verification:** GitHub source updates are committed. Automated structural validation is configured to check material profile integration; Luau compilation and Roblox Studio material-damage tests have not yet been performed. The material values are gameplay balance settings, not real-world structural ratings.


## Phase 7 — Destruction (Stages 62–63)

| Stage | Scope | Current status |
|---:|---|---|
| 62 | Bullet penetration and surface impacts | Added surface-aligned impact marks, per-material penetration resistance, weapon-family penetration-energy values, thickness estimation along the shot ray, energy depletion between penetrated surfaces, and server-authoritative ray continuation. |
| 63 | Wood and glass destruction | Glass now emits bounded short-lived wedge shards; wood emits elongated splinters. Tree trunks, coastal pier pieces, and the desert watchtower are marked destructible. Existing temporary wood ignition remains explosion-driven. |

**Verification boundary:** source integration and structural assertions have been added. The validator and Roblox Studio tests still need to run. Penetration thickness is an OBB-based gameplay approximation, not full ballistic physics. Wood/glass debris appearance, collision, and performance require Studio inspection.


## Phase 7 — Destruction (Stages 64–67)

| Stage | Scope | Current status |
|---:|---|---|
| 64 | Walls and buildings | Generated buildings track seven support pieces and a roof. Loss of enough supports triggers a controlled roof collapse, debris, and navigation revision updates. |
| 65 | Explosions and environmental damage | Explosions use distance falloff and raycast occlusion so intervening walls can shield destructible parts. Candidate parts and per-blast debris are bounded. |
| 66 | Persistent destruction and debris | Bullet marks persist in a capped match folder (240); debris settles, becomes non-colliding visual geometry, and persists under a capped pool (180). Destruction folders reset on service initialization. |
| 67 | Craters and terrain damage | Removed the solid ground slab that hid generated Terrain; explosion crater carving now acts on the visible Terrain surface. |

**Verification boundary:** structural checks are being expanded, but the building collapse threshold, explosion occlusion, debris appearance/caps, and crater carving have not been inspected in Roblox Studio. The roof collapse is a scripted structural rule, not a full building physics simulation.


## Phase 7 — Destruction (Stages 68–70)

| Stage | Scope | Current status |
|---:|---|---|
| 68 | Fire and environmental reactions | Explosion-ignited wood now takes ongoing burn damage, emits smoke, and can spread fire to nearby visible destructible wood. Active fires and spread queries are capped. Burning through a support updates collapse and navigation state. |
| 69 | AI navigation through damaged environments | Destruction increments the shared navigation revision; AI invalidates/recomputes paths when it detects a revision change and retries after blocked waypoints. Added a navigation refresh diagnostic counter. |
| 70 | Destruction performance testing | Added hard budgets for blast candidates, per-blast debris, persistent debris, impact marks, active fires, and fire-spread queries. Performance monitoring now tracks destruction workload alongside server FPS and frame time. |

**Stage 70 verification limitation:** the budget controls and telemetry are implemented, but no Roblox Studio MicroProfiler or full 100-combatant performance run has been performed. Do not treat configured caps as proof that the game meets its performance target.


### Phase 7 integration follow-through
Explosive damage to humanoids now also checks blast line of sight, preventing the separate character-damage pass from bypassing cover. The character overlap query is capped at 200 parts. Destruction service initialization is centralized in the server bootstrap and no longer repeated inside CombatService. The expanded structural validator checks these integration points.
