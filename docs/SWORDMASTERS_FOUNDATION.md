# SWORDMASTERS Foundation

## Project identity

SWORDMASTERS is a PC keyboard-and-mouse medieval fantasy physics sandbox built for Roblox with Luau and Rojo.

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

All gameplay-changing remotes are created by the server. Future handlers must validate player permissions, argument types, distance, rate limits, and server-owned state. Never accept client-authoritative damage or world-reset commands.

## Current controls

- WASD: movement (Roblox default controls)
- Mouse: camera (Roblox default controls)
- Left Shift: sprint
- M: reserved for the sandbox menu in a later phase
- C: reserved for crouch in a later phase

Sprint is implemented in this foundation. Menu, crouch, combat, magic, and object manipulation are not yet implemented.

## Verification limits

Source and project configuration are committed through GitHub. Roblox Studio Play/Start Server tests, Luau runtime checks, multiplayer tests, and performance profiling still require the user's local Studio session.


## World generation foundation — Batch 3

The initial world generator uses the seeded MapConfig to build a 4,096-by-4,096-stud terrain field in 256-stud cells. It clears the template terrain, removes the default Baseplate part, generates deterministic height variation with Roblox terrain noise, applies broad regional surface-material differences, and moves the spawn point onto the generated terrain. Generation yields periodically between rows to avoid doing the entire build in one uninterrupted loop. Player auto-spawning is held until terrain and the initial environment pass are complete, then existing players are loaded onto the generated spawn point.

This is an early world-generation foundation. It now also carves three seeded lake basins, fills them with terrain water, and places a deterministic main cobblestone road, forest and heartland trees, and highland/frontier boulders using region-weighted placement. It now includes one procedural heartland village with a central square and four cottage structures, plus a ruined stone fortress landmark with towers, curtain walls, a gate, and a keep. These are functional procedural structures rather than bespoke art assets. Detailed interiors, authored castles, caves, and additional landmarks remain outstanding. The generated terrain and props must be inspected in Roblox Studio for seams, slopes, tree alignment, spawn safety, collisions, and performance.


## World quality checks

`WorldQualityService` runs after the initial world build and checks that the world folders, spawn point, generated-state flag, vegetation, lakes, village buildings, and fortress landmark exist. It reports a `SwordmastersWorldQuality` attribute of `Passed` or `NeedsReview`. This is a structural runtime check; it does not replace visual inspection, collision testing, or performance profiling in Roblox Studio.
