# SWORDMASTERS Development Status

## Active branch and project identity

- Repository: `LilLeeFR/operation-modern-warfare`
- Active development branch: `swordmasters/restart-foundation`
- Protected working boundary: do not push or merge this development work to `main`.
- Project: SWORDMASTERS, a PC keyboard-and-mouse medieval fantasy sandbox for Roblox.
- Target player rig: R6.
- Maximum human players per server: four.
- Roadmap: exactly 100 stages in ten batches.

## Implemented foundation

- Rojo project structure, server/client bootstraps, shared configuration, server-created remotes, and a server-enforced four-player cap.
- R6 player character loading, respawn flow, armor visuals, and character quality checks.
- Seeded 4,096-by-4,096-stud world with four regions, lakes, river, roads, village, cottages, farmstead, ruined fortress, and castle.
- Furnished and enterable interiors, hinged doors/chest lids, usable seats, peaceful R6 residents and a skittish traveler with basic routines.
- M-key sandbox prop spawning, server-computed placement, owner-only pickup/drop, limits, and per-player DataStore persistence.
- Day/night cycle, sprint, crouch, streaming configuration, structural validation, pinned Luau compiler, and Rojo build workflow.

## Stages 31–40 — medieval weapons and combat

Source implementation added:
- Dedicated medieval weapon configuration for training sword, shortsword, longsword, greatsword, battle axe, warhammer, mace, spear, halberd, lance, oak shield, kite shield, longbow, and crossbow.
- Server-created Roblox Tools for weapons, server-authoritative melee overlap hit queries, ranged raycasts, server cooldown checks, and server-owned damage.
- Shields are secondary/off-hand equipment attached to the R6 left arm, so a sword or other primary weapon can remain equipped at the same time.
- Front-facing shield blocking, a short parry window, and armor-profile damage reduction.
- PC input: Tool activation attacks, F blocks while a shield is equipped, number keys select common weapons, and V cycles all configured weapons.
- Dedicated melee remotes and client/server bootstrap integration.
- The R6 appearance pipeline prefers the owner's imported Blender model named `SWORDMASTERS_R6_KnightArmorTemplate`; its mesh pieces are uniformly scaled and welded to the nearest R6 body segment. The separate legacy mesh-armor loader also now requires this same owner-supplied model and no longer loads a Creator Store armor asset.

## Owner-authored Blender R6 armor

The supplied FBX was exported by Blender 5.3.1 and includes separate named mesh pieces for torso, hips, and both arms. Import `RobloxKnight_R6_Armor(1).fbx` once through Roblox Studio's 3D Importer, then place the imported Model in ServerStorage as `SWORDMASTERS_R6_KnightArmorTemplate`. See `docs/ROBLOX_KNIGHT_ARMOR_IMPORT.md`. The supplied `.blend1` is the Blender backup. No Toolbox or Creator Store armor substitute is used.

## Verification and remaining work

- Structural validator: passed.
- Medieval weapons/owner-armor integration validator: passed.
- Luau compilation: passed for all source files.
- Rojo place serialization: passed.
- GitHub Actions run: `50938026743`, successful on source commit `ce18eb50d27bbfad07d1598cab3f09516f09e413`.
- Build artifact: `SWORDMASTERS-Rojo-build` (artifact ID `17495514304`).
- Latest branch head: `c0496002f3e27013c90daf059ed083688d276e0b`.
- `main` remains unchanged at `4c5b98962fe0d654ff120a629d53b8c54e2ac0b9`.
- Roblox Studio Play tests have not been performed here. R6 mesh alignment, attack timing, shield positioning/block/parry feel, bow/crossbow feel, character animations, NPC combat integration, and multiplayer behavior still require Studio verification and refinement.
- The owner's FBX has not yet been imported into the actual Roblox place's ServerStorage. Until that one-time Studio import and runtime fit check are complete, the existing procedural armor fallback remains active.
- This is not a fetch-ready finished batch. Do not mark Stages 31–40 complete until Studio acceptance tests pass and discovered issues are fixed.

Legacy military modules remain inactive and are not the SWORDMASTERS medieval combat system.
