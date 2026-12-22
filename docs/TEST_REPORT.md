# SWORDMASTERS Source Validation Report

**Date:** 2026-12-21  
**Branch:** `swordmasters/restart-foundation`  
**Latest validated source commit:** `6c5b46fc1a95078b44d903dde3b72132f988dd13`  
**GitHub Actions run:** `50946314130` — completed successfully  
**Main branch:** remains unchanged at `4c5b98962fe0d654ff120a629d53b8c54e2ac0b9`

## Result
Automated source validation, medieval combat integration checks, Luau compilation, and Rojo place serialization passed. This confirms that the project compiles and can be serialized into a Roblox place file. It does not execute the game in Roblox Studio and does not establish runtime acceptance.

## Existing foundation
The project retains its R6 player lifecycle and character pipeline, seeded procedural world and regions, village/hamlet/farmstead/fortress/castle environments, enterable furnished interiors, hinged doors/chest lids, usable seats, peaceful village residents and traveler, 30-minute day/night cycle, sandbox prop placement/pickup, per-player persistence safeguards, sprint/crouch, and four-player server limit.

## Stages 31–40 source checks
- 14 medieval weapon definitions are present.
- Server-created weapon Tools, server attack cooldowns, melee hitbox queries, and melee line-of-sight checks are wired.
- Bow/crossbow use server-simulated arrow projectiles, server raycast collision, and server-side damage. Longbow and crossbow have separate flight profiles.
- Off-hand shield attachment, front-facing block checks, parry timing, and armor-rating damage reduction are wired.
- PC controls and dedicated server/client remotes are integrated.
- The R6 appearance flow now invokes the owner's Blender armor loader and uses the named ServerStorage template when available. The loader maps the Blender generator's Head, Torso, LeftArm, RightArm, Hips, HipScabbard, and BackScabbard name prefixes to the intended R6 body segments instead of relying on nearest-part guesses. The procedural visual fallback is temporary until the one-time import. The actual binary FBX is not currently available in this development session for independent inspection.

## Build verification
Successful GitHub Actions run `50946314130`:
- `scripts/validate_project.py` passed.
- `scripts/validate_melee.py` passed.
- `scripts/validate_physics.py` passed.
- Pinned Luau compiler compiled every `.lua` source file.
- Rojo built `build/SWORDMASTERS.rbxlx`.
- Uploaded artifact: `SWORDMASTERS-Rojo-build` (ID `17499832035`).

## Stages 41–50 physics/destruction source checks
- Dedicated server-authoritative physics service and PC controller are integrated.
- Grab/release uses server-created alignment constraints and enforces range, mass, and owner-only permissions.
- Throw, push, and pull use server-applied impulses.
- Generated wood, glass, and masonry parts receive server-owned durability.
- Melee weapon hitboxes can damage destructible building parts; structural support loss can release roof pieces into a controlled collapse.
- Material-specific debris is bounded by a count cap and lifetime; debris telemetry prunes expired references.
- `scripts/validate_physics.py` passed in CI.
- Physics grab and prompt-based carry are cross-checked so both systems cannot hold the same prop simultaneously.
- Destroyed building-part IDs are persisted through a versioned, seed-scoped DataStore record; recent rubble is reconstructed on new servers.

## Not yet tested in Roblox Studio
- Obtain/import the actual owner-exported FBX into ServerStorage and verify actual armor fit. The Blender generator script and text mesh summary are available, but the binary FBX itself has not been independently inspected in this session.
- Front/back/side alignment, movement, sprint, crouch, jump, and respawn with the imported armor.
- Every melee weapon's visual orientation, reach, cooldown, and hit behavior.
- Physics grab/move/release/throw/push/pull controls, owner-only restrictions, and object behavior after death/respawn.
- Furniture/wood/glass/stone destruction, structural collapse, debris replication, and four-player physics performance.
- Bow/crossbow aim, projectile trajectory, collision, and damage.
- Shield position, block direction, parry timing, and armor damage reduction.
- NPC damage/death, two-to-four-player replication, and server performance.
- Full game behavior, persistence, map streaming, pathfinding, and all existing interactions.

## Fetch-readiness
**Not fetch-ready as a finished game.** CI success is source/build verification only. The owner must import the supplied Blender FBX into the existing Roblox Studio place and run the listed acceptance checks. Any issues found must be corrected before Stages 31–40 can be marked complete.
