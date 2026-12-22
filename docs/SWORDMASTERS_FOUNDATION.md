# SWORDMASTERS Foundation

## Project identity

SWORDMASTERS is a PC-only medieval fantasy physics sandbox built for Roblox with Luau and Rojo. The intended controls are keyboard and mouse; VR, touch, and gamepad support are not part of the master specification.

The restart branch is `swordmasters/restart-foundation`. The original repository and its history are preserved. Military gameplay is no longer started by either bootstrap.

## Architecture

- `src/shared/Config`: frozen shared game, world, and environment configuration.
- `src/shared/RemoteNames.lua`: canonical remote identifiers.
- `src/server/Bootstrap.server.lua`: server composition root.
- `src/server/Services`: server-owned lifecycle, world foundation, and networking services.
- `src/client/Bootstrap.client.lua`: client composition root.
- `src/client/Controllers`: input, camera, character, and animation controllers.

## Runtime folders

The server creates `Workspace.SWORDMASTERS_World` with folders for environment, buildings, interactables, NPCs, spawned objects, and destruction debris. These folders are stable integration points for later stages.

## Networking rules

The server enforces the four-human-player cap before player lifecycle loading. All gameplay-changing remotes are created by the server. Handlers validate player permissions, argument types, distance, rate limits, and server-owned state. Never accept client-authoritative world-reset commands.

## Current controls

- WASD: movement (Roblox default controls)
- Mouse: first-person camera; Ctrl toggles manual cursor unlock
- Left Shift: sprint
- C: crouch
- M: open/close sandbox build menu
- E: open/close cottage doors and chest lids, sit on interior benches, talk to villagers, and pick up/put down owned props

The R6 player pipeline, first-join medieval world entry menu with controls help, sprint/crouch movement, cursor/menu handling, sandbox menu, owner-only prop placement and carrying, hinged doors/chest lids, proximity-prompt bench seating, peaceful NPC conversations, R6 idle/walk/sit animations, day/night civilian schedules with daytime market work and nighttime village-square rest, including public-bench sitting, capped sandbox spawning of peaceful villagers/travelers with visible per-player and world counters, and per-player prop persistence are implemented in source.

## Verification limits

Source and project configuration are committed through GitHub. GitHub Actions validates project structure and required source wiring, but it does not compile or execute Luau. Roblox Studio Play/Start Server tests, DataStore tests, visual/physics checks, multiplayer tests, and performance profiling still require a local Studio session.


## World generation foundation — Batch 3

The initial world generator uses the seeded MapConfig to build a 4,096-by-4,096-stud terrain field in 128-stud cells. It clears the template terrain, removes the default Baseplate part, generates deterministic height variation with Roblox terrain noise, assigns coherent noise-based biome regions using the configured biome weights, applies region-specific terrain surface materials, and moves the spawn point onto a dedicated anchored cobblestone platform above the terrain. Generation yields periodically between rows to avoid doing the entire build in one uninterrupted loop. Player auto-spawning is held until terrain and the initial environment pass are complete, then existing players are loaded onto the generated spawn point.

This is an early world-generation foundation. It now also carves three lake basins and a winding river, fills them with terrain water, builds a wooden road bridge across the river, and places a deterministic main cobblestone road with branch spurs toward the village, farmstead, hamlet, and castle, forest and heartland trees, and highland/frontier boulders using coherent biome placement. It now includes two settlements: a heartland village with a central square, four cottage structures, a furnished enterable inn, two market stalls, a separate enterable smithy workshop, and public village-square benches, plus a Northfield hamlet with three cottages and a market stall, a heartland farmstead with a barn, fenced wheat field, and animated four-blade windmill, a ruined stone fortress landmark with towers, curtain walls, a gate, and an enterable keep, plus Stonehill Castle with four corner towers, a walled courtyard, an interactive gate, and a throne room. These are functional procedural structures rather than bespoke art assets. The cottages now contain a basic interior blockout with a table, usable bench seats, bed, storage chest, and hearth; their doors open through E-key proximity prompts, and players can use E prompts to sit on the benches. The village also has a separate enterable inn with its own hinged door, interior floor, table, bed, two usable benches, and warm hearth light, plus two open market stalls. Stonehill Castle adds a separate courtyard and tower layout. The ruined fortress keep now uses separate structural walls with a real doorway, an interactive hinged door, an interior floor, council table, and usable throne seat rather than one solid inaccessible hall block. Detailed interactive interiors in additional buildings, authored castles, caves, and additional landmarks remain outstanding. Terrain generation uses a finer 128-stud grid than the initial pass. Village and fortress footprints are flattened before their structures are placed. The player lifecycle service no longer re-enables automatic character loading during generation; the bootstrap enables spawning only after world creation and spawn-platform placement complete. The bridge deck is positioned close to the bank surface to reduce the approach step. Settlement road spurs align to the grid-centered main road and route from the edges of each settlement;  deck height, river clearance, abutments, and approach collisions must still be inspected in Roblox Studio. The generated terrain and props must still be inspected in Roblox Studio for seams, slopes, river continuity, tree alignment, spawn safety, collisions, and performance.


## World quality checks

`WorldQualityService` runs after the initial world build and checks that the world folders, spawn point, generated-state flag, vegetation, lakes, village buildings, and fortress landmark exist. It reports a `SwordmastersWorldQuality` attribute of `Passed` or `NeedsReview`. This is a structural runtime check; it does not replace visual inspection, collision testing, or performance profiling in Roblox Studio.


## Implemented sandbox interactions — current branch

The M-key sandbox menu is initialized by the client bootstrap. It offers three server-approved physical props: wooden crate, stone block, and barrel, plus peaceful villager and skittish traveler spawn controls. The server computes placement from the character position and a downward world raycast; clients cannot submit arbitrary CFrames, sizes, materials, or owner IDs. Requests are rate-limited, the server caps each player at 20 spawned props and the world at 80, and the clear action only deletes that player's objects after a second confirmation click. Props are unanchored physical assemblies and remain server-owned for simulation. Each prop has an E-key carry prompt; only its owner can pick it up and put it down. Held props are welded to the owner's character, then returned to server network ownership when placed or when the character is removed.

Generated cottage doors and storage-chest lids are configured after world generation. Doors and chest lids receive server-created hinge constraints and E-key proximity prompts. Door handles are welded to the moving door panels. The server checks the character, health, distance, and a per-player interaction cooldown before changing the hinge target. These are basic open/close interactions, not a full building-interior or inventory system. Chests currently open and close but do not yet store player inventory. Bench seats use server-side proximity validation before seating the player's Humanoid.

Sprint and crouch input are routed through the shared player controller. R6 crouch/sprint posing uses R6 Motor6D names; R15 pose handling remains as a compatibility path. The configured experience rig is R6.

## Remaining completion boundary

This branch is not the finished 100-stage game. More detailed interiors across additional buildings, usable container inventories, more detailed peaceful NPC roles and schedules, advanced object manipulation, shared-world state persistence, shared-world lifecycle, and complete multiplayer testing remain unfinished. Per-player sandbox prop persistence is implemented in source but still requires Studio DataStore verification. Weapon-use and combat development is outside the work that can be completed here. Structural checks do not prove that Roblox physics, prompts, animation, or multiplayer behave correctly in Studio.


## Day-night environment

`DayNightService` advances the world clock through a complete 24-hour cycle using `EnvironmentConfig.DayLengthSeconds` (30 minutes by default). It smoothly updates clock time, brightness, ambient lighting, and workspace time/daylight attributes. The service does not change the configured rendering technology. Visual lighting quality and time-of-day appearance still require Studio inspection.


## Player-owned sandbox prop persistence

The sandbox service stores each player's approved spawned-prop kinds and server-observed positions in a versioned DataStore key. It restores at most 20 validated props per player, rejects unknown kinds and out-of-bounds/non-finite coordinates, autosaves every 60 seconds, retries save operations, saves on player exit, and attempts a final save during server shutdown. This is per-player prop persistence, not a shared persistent world snapshot. Studio testing requires **Enable Studio Access to API Services** and a published test experience; DataStore availability and failure/rejoin behavior have not been runtime-tested here.


## Large-world streaming configuration

The Rojo project config enables `Workspace.StreamingEnabled` and sets a 64-stud minimum streaming radius with a 512-stud target radius. This delegates client-side world-region streaming to Roblox instead of requiring every generated terrain region and environmental prop to remain resident at full detail for every player. The 4,096-by-4,096-stud generated world remains the intended map size; streaming does not shrink or replace it. Streaming behavior, NPC replication at region boundaries, and terrain/structure visibility transitions must be checked in Roblox Studio with multiple clients before release.
