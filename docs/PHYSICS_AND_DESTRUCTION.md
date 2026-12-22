# Stages 41–50 — Physics and Destruction

## Scope
This batch adds physical object interaction and medieval-world destruction without activating the legacy military destruction modules.

## Physics architecture
- `src/shared/Config/PhysicsConfig.lua` centralizes grab distance, mass limits, hold distance/height, constraint force, throw speed, push/pull impulse, and request throttling.
- `src/server/Services/PhysicsService.lua` owns all physics requests. It validates player aim, raycast range, object ownership, object mass, and object state on the server.
- `src/client/Controllers/PhysicsController.lua` provides keyboard input and sends aim updates while an object is held.
- Dedicated `PhysicsRequest` and `PhysicsState` remotes are created by the existing remote service and initialized through the existing bootstraps.
- Only sandbox props created by the current player are eligible for grab, throw, push, or pull. Existing owner-only sandbox permissions are preserved.
- Grabbing uses server-created AlignPosition and AlignOrientation constraints; release restores collision and mass settings; throwing and push/pull use server-applied impulses. Network ownership is returned to the server.

## Controls
- **G** — grab the aimed movable sandbox prop; press again to release.
- **H** — throw the held prop.
- **Z** — push an aimed prop.
- **X** — pull an aimed prop toward the player.

## World destruction
- `src/server/Services/WorldDestructionService.lua` assigns server-owned durability to generated building parts based on material.
- Wooden furniture and structural pieces, glass windows, and selected stone/masonry pieces are destructible.
- Medieval weapons apply bounded damage to up to three destructible world parts per swing.
- Broken parts create material-specific wood splinters, glass shards, or stone fragments.
- Structural parts are assigned support/roof roles from their generated names. Support loss is tracked per building; crossing the configured threshold releases roof parts into a controlled physics collapse.
- Debris is capped and automatically cleaned up after a 90-second visual lifetime. All destruction and collapse changes are server-owned and replicate to players in the server.
- Stable IDs are generated for destructible building parts. Destroyed-part IDs are merged into a versioned DataStore record for the world seed; new servers restore destroyed pieces and reconstruct a limited amount of recent rubble. DataStore failures are caught and reported without preventing the world from loading.

## Performance and security safeguards
- Grab range and object mass are capped.
- Physics requests are rate-limited.
- Only server-marked sandbox props can be manipulated.
- Owner-only prop rules remain enforced.
- Damage is limited to server-marked parts inside the generated Buildings folder.
- Per-hit damage is capped and duplicate rapid hits on the same part are throttled.
- Debris count and lifetime are bounded.
- Collapse logic operates only on tagged structural pieces.

## Automated checks
<badge color="success">Passed</badge> GitHub Actions run `50946314130` on commit `6c5b46fc1a95078b44d903dde3b72132f988dd13`:
- `scripts/validate_project.py` passed.
- `scripts/validate_melee.py` passed.
- `scripts/validate_physics.py` passed.
- Every Luau source file compiled with the pinned Luau compiler.
- Rojo built the Roblox place and uploaded `SWORDMASTERS-Rojo-build` (artifact ID `17499832035`).

## Roblox Studio acceptance still required
- Grab, move, release, throw, push, and pull each sandbox prop.
- Verify held props do not pull the player, clip through walls, or remain attached after death/respawn.
- Test owner-only restrictions with a second player.
- Damage wooden furniture, glass, wood walls, and stone/masonry parts with melee weapons.
- Verify support loss releases the roof and that collapse/debris replicate to all players.
- Test persistence across server shutdown/rejoin with Studio API Services enabled, debris caps, and performance with four players.
- Measure actual physics performance with MicroProfiler and the Developer Console.

## Completion status
Stages 41–50 have source implementation underway, including versioned DataStore persistence for destroyed building parts. Do not mark the batch complete until CI passes on the latest branch head and Roblox Studio solo/multiplayer acceptance tests have been performed. Tests requiring the user's Studio session remain unverified until then.
