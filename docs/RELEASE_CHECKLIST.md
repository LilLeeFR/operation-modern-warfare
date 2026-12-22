# SWORDMASTERS release and fetch-readiness checklist

Do not call the project finished or fetch-ready until every applicable source and Studio test is complete.

## Source and branch integrity
- [ ] Confirm all new commits are on `swordmasters/restart-foundation`.
- [ ] Confirm `main` has not been modified by this development work.
- [ ] Run `python3 scripts/validate_project.py`.
- [ ] Run pinned Luau 0.751 `luau-compile` against every `.lua` source file under `src`.
- [ ] Confirm GitHub Actions passes on the exact branch head.
- [ ] Confirm Rojo 7.x builds the project without mapping errors.
- [ ] Confirm the Roblox experience Avatar Type is set to R6 in Studio and the server supports up to four players.
- [ ] Confirm Workspace streaming is enabled with the configured minimum and target radii; inspect region transitions with multiple clients.
- [ ] Record world-generation duration and BasePart count from server output; investigate generation above 120 seconds or more than 12,000 generated BaseParts.
- [ ] Publish a private test experience and enable Studio Access to API Services for DataStore tests.

## Roblox Studio runtime
- [ ] Start a clean Play session and confirm there are no Output errors or repeated warnings.
- [ ] Verify the medieval first-join menu appears, locks movement, opens its controls panel, and enters the world correctly.
- [ ] Verify the entry menu scales on desktop and iPad, and gamepad focus can activate Enter and Controls.
- [ ] Verify touch SPRINT/CROUCH buttons and gamepad L3/R3 movement actions work without conflicting with jump or camera controls.
- [ ] Verify the sandbox menu opens through M, gamepad Y, and its touch BUILD button.
- [ ] Confirm generated terrain, spawn platform, lakes, river, wooden bridge, road, main village, Northfield hamlet, farmstead, ruined fortress, and Stonehill Castle appear correctly.
- [ ] Inspect barn door hinge operation, fenced crop field collision, crop placement, and windmill rotation/clearance in Studio.
- [ ] Verify the second hamlet's three cottages and market stall are separate from the main village and have accessible entrances.
- [ ] Cross the river bridge in Studio and verify deck height, bank approaches, rail clearance, and collision.
- [ ] Follow each settlement road spur to confirm it connects to the main road without running through building footprints.
- [ ] Check terrain seams, slopes, water placement, spawn clearance, and collision.
- [ ] Confirm the randomized R6 character loads, respawns, and retains armor visuals.
- [ ] Inspect armor fit during idle, walking, sprinting, crouching, jumping, and respawn.
- [ ] Verify Left Shift sprint and C crouch on the R6 rig.
- [ ] Verify M opens/closes the sandbox menu and all buttons are selectable and usable.
- [ ] Spawn each approved prop; verify placement, collisions, physics, and owner attribution.
- [ ] Verify the per-player and global prop caps, request throttling, and owner-only clear behavior.
- [ ] Verify the M menu spawns peaceful villagers and skittish travelers only on safe nearby ground, enforces four sandbox NPCs per player and twelve total, displays both counters, and removes a player's spawned NPCs when they leave.
- [ ] Verify saved props restore after rejoin and are limited to validated owner-owned prop types and positions.
- [ ] Test DataStore unavailable, throttled, and shutdown-save behavior without losing the last valid save.
- [ ] Verify cottage and inn doors open and close with E, remain attached to their hinges, and cannot be triggered from too far away.
- [ ] Verify the inn interior floor, table, bed, hearth light, and two E-prompt bench seats.
- [ ] Verify both market stalls appear without blocking the village square or cottage entrances.
- [ ] Verify the smithy door, interior workbench, and furnace light; confirm it is decorative and does not expose unfinished crafting controls.
- [ ] Verify villagers visit their market work spots during daylight and gather near the public benches after dark.
- [ ] Verify peaceful villagers sit on an unoccupied public square bench, stand again, and do not get stuck.
- [ ] Verify R6 villagers play idle, walking, jumping, and seated animations without sliding or getting stuck.
- [ ] Verify the two interior bench seats show E prompts, seat a living player, and become unavailable while occupied.
- [ ] Verify the fortress keep has a walk-through entry, working hinged door, accessible interior floor, and usable throne seat.
- [ ] Verify Stonehill Castle has four correctly proportioned towers, a walk-through courtyard gate, and an accessible keep interior with usable throne.
- [ ] Test two to four players and verify one player's clear action never deletes another player's props.
- [ ] Profile terrain generation, prop physics, and client/server performance.

## Still-required game systems
- [ ] Complete enterable interiors, furniture interactions, and containers.
- [ ] Implement and test peaceful civilian/NPC simulation and population limits.
- [ ] Expand and test non-combat sandbox interactions, storage behavior, and additional object manipulation tools.
- [ ] Add and test further safe environmental and building interactions.
- [ ] Verify per-player sandbox prop persistence in Studio and implement shared-world state persistence/lifecycle.
- [ ] Complete remaining non-combat sandbox systems from the owner's 100-stage prompt.

## Release decision
- [ ] Resolve all blocking Studio runtime and physics issues.
- [ ] Record the tested commit SHA and Studio test results.
- [ ] Keep the experience private until the release checks are complete.

A passing structural validator is not a substitute for Studio runtime, multiplayer, visual, or performance testing. Weapon-use and combat features are outside this development pass.
