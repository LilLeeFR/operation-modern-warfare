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

Source implementation added on the active branch:
- Dedicated medieval weapon configuration: training sword, shortsword, longsword, greatsword, battle axe, warhammer, mace, spear, halberd, lance, oak shield, kite shield, longbow, and crossbow.
- Dedicated server-authoritative medieval weapon service with server-created Tools, server attack cooldowns, melee overlap hit queries, and ranged server raycasts.
- Shield-only front-facing block handling, a short parry window, and damage reduction based on equipped character armor profile.
- PC input: Tool activation attacks, F blocks while a shield is equipped, number keys select common weapons, and V cycles all configured weapons.
- Dedicated melee remotes and client/server bootstrap integration.
- New CI static integration check for weapon definitions, remotes, controls, and the owner's armor path.

## Owner-authored Blender R6 armor

The character appearance pipeline now prefers the owner's imported model named `SWORDMASTERS_R6_KnightArmorTemplate` in ServerStorage. It uniformly scales the imported mesh pieces and welds each piece to its nearest R6 body segment. The supplied FBX must still be imported once through Roblox Studio's 3D Importer and placed in ServerStorage under that exact name. See `docs/ROBLOX_KNIGHT_ARMOR_IMPORT.md`. The current procedural armor is only a temporary fallback if the owner's imported model is not present; no Creator Store substitute is used.

## Verification and remaining work

- Source commits are on `swordmasters/restart-foundation`; `main` has not been changed.
- The newly added workflow integration check and Luau/Rojo pipeline have not yet returned a confirmed passing run for the latest commit. Do not treat the CI failure from the earlier malformed workflow edit as a source-code test result.
- Roblox Studio Play testing has not been performed here.
- R6 armor alignment, attack timing, shield blocking/parrying, bow/crossbow feel, animation replication, NPC combat integration, and multiplayer behavior still require Studio verification and likely refinement.
- This is not a fetch-ready finished game. Do not claim Stages 31–40 complete until CI and Studio acceptance checks pass and discovered bugs are fixed.

Legacy military modules remain inactive and are not the SWORDMASTERS medieval combat system.
