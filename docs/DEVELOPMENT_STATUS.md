# SWORDMASTERS Development Status

## Active branch and project identity
- Repository: `LilLeeFR/operation-modern-warfare`
- Active development branch: `swordmasters/restart-foundation`
- Do not push or merge development work to `main`.
- PC keyboard-and-mouse medieval fantasy sandbox for Roblox.
- Target player rig: R6.
- Maximum human players per server: four.
- Roadmap: exactly 100 stages in ten batches; stop after each accepted ten-stage batch for the owner's `continue`.

## Existing foundation
- Rojo project structure, server/client bootstraps, shared configuration, server-created remotes, and a server-enforced four-player cap.
- R6 player character loading, respawn flow, character visuals, and quality checks.
- Seeded 4,096-by-4,096-stud world with four regions, lakes, river, roads, village, cottages, farmstead, ruined fortress, and castle.
- Furnished and enterable interiors, hinged doors/chest lids, usable seats, peaceful R6 residents and a skittish traveler with basic routines.
- M-key sandbox prop spawning, server-computed placement, owner-only pickup/drop, limits, and per-player DataStore persistence.
- Day/night cycle, sprint, crouch, streaming configuration, structural validation, pinned Luau compiler, and Rojo build workflow.

## Stages 31–40 — weapons and combat
- 14 medieval weapon entries: training sword, shortsword, longsword, greatsword, battle axe, warhammer, mace, spear, halberd, lance, oak shield, kite shield, longbow, and crossbow.
- Server-created Tools, server-enforced cooldowns, melee overlap checks, server line-of-sight checks, server-simulated arrow projectiles, server collision/damage, and armor-rating damage reduction.
- Longbow and crossbow use distinct projectile speed and gravity profiles; ranged aim follows the client camera direction after server validation.
- Secondary/off-hand shield equipment attaches to the R6 left arm and can be used with a primary weapon. Front-facing block and parry timing are server-checked.
- PC controls: Tool activation attacks; F blocks with an equipped shield; number keys select common weapons; V cycles the configured weapon list.
- Dedicated melee remotes and server/client bootstrap integration are present.

## Owner-authored Blender R6 armor
- The user's Blender armor generator source and model summary are available in the project context. They describe separately named Head, Torso, LeftArm, RightArm, Hips, HipScabbard, and BackScabbard mesh groups. The actual binary FBX is not currently available in the repository/library for independent inspection.
- The R6 appearance pipeline actively calls the Blender armor loader. It prefers the owner's model named `SWORDMASTERS_R6_KnightArmorTemplate` in ServerStorage and uses the Blender generator's named mesh groups to attach Head, torso, arms, hips, and scabbards to their intended R6 body segments. Procedural armor is only a temporary fallback if the model has not been imported.
- The imported pieces are uniformly scaled, welded to R6 body segments, and cleaned up on profile refresh. A one-time Output warning identifies the missing import.
- Follow `docs/ROBLOX_KNIGHT_ARMOR_IMPORT.md` for the required Studio import. No Creator Store armor substitute is used.

## Latest automated verification
- GitHub Actions run: `50945389550`, successful on commit `965479f9636fdacb94eaef538fadb335272af92c`.
- This run includes structural checks, the medieval combat/armor integration validator, Luau compilation, and Rojo place serialization.
- Structural validation: passed.
- Expanded melee/owner-armor integration validation: passed.
- Luau compilation for every source file: passed.
- Rojo place serialization: passed.
- Build artifact: `SWORDMASTERS-Rojo-build`, artifact ID `17496901983`.
- `main` remains unchanged at `4c5b98962fe0d654ff120a629d53b8c54e2ac0b9`.

## Remaining acceptance work
- The actual binary FBX is not currently available to this development session for independent mesh inspection, and it has not been imported into the actual Roblox Studio place.
- Roblox Studio Play tests have not been performed here. R6 mesh fit, movement/respawn, each weapon, arrow trajectories, melee wall occlusion, shield placement/block/parry, NPC damage/death, multiplayer replication, and performance remain unverified.
- This batch is not fetch-ready until the owner completes the one-time FBX import and Studio acceptance tests, and discovered defects are fixed.


## Stages 41–50 — physics and destruction (source implementation underway)
- Added shared physics interaction tuning and dedicated PhysicsRequest/PhysicsState remotes.
- Added server-authoritative grabbing with AlignPosition/AlignOrientation, validated aim/range/mass/ownership, release, throwing, pushing, and pulling for the player's own spawned sandbox props.
- Added PC controls: G grab/release, H throw, Z push, X pull.
- Added server-side material durability for generated wood, glass, and stone/masonry building parts; medieval weapon hitboxes can damage up to three world parts per swing.
- Added material-specific debris, bounded debris count/lifetime, support/roof role classification, and controlled roof release when structural supports are destroyed.
- Added stable generated-part IDs and versioned DataStore persistence for destroyed building parts, with limited recent rubble restoration on new servers and protection against concurrent-save races.
- Added `scripts/validate_physics.py` and a CI workflow step.
- Latest CI run `50946314130` passed all structural, melee/armor, physics/destruction, Luau compilation, and Rojo build checks. Artifact `17499832035` was produced.
- Roblox Studio physics behavior, structural collapse, and four-player replication remain untested; stages 41–50 are not complete or fetch-ready.

Legacy military modules remain inactive and are not the SWORDMASTERS medieval combat system.
