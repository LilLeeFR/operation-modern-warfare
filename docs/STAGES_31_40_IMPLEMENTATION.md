# Stages 31–40 — Weapons and Combat Batch

## Scope
This batch follows the owner's exact 100-stage roadmap: weapon architecture; swords; heavy weapons; polearms; bows/crossbows; shields and armor interactions; attack handling; blocking/parrying; damage integration; and testing.

## Source changes currently committed
- `src/shared/Config/MeleeWeaponConfig.lua`: game-balance definitions for training sword, shortsword, longsword, greatsword, battle axe, warhammer, mace, spear, halberd, lance, oak shield, kite shield, longbow, and crossbow.
- `src/server/Services/MeleeCombatService.lua`: server-created Tools, server-side attack validation and hit queries, server-side ranged raycast damage, front-facing shield block checks, parry timing, and armor-rating damage reduction.
- `src/client/Controllers/MeleeWeaponController.lua`: PC Tool activation, F shield block, quick weapon selection, and V cycling through configured weapons.
- `src/shared/RemoteNames.lua` and `src/server/Services/RemoteService.lua`: dedicated melee request/state remotes.
- Server and client bootstraps now initialize the dedicated medieval weapon systems.
- `CharacterVisualService` now prefers the owner's imported Blender R6 armor model from ServerStorage and applies a single uniform scale with per-piece body-segment welds. Existing procedural armor remains only as a temporary fallback if the owner model has not yet been imported.

## Owner-authored armor
The supplied FBX is the source model. Import it through Roblox Studio's 3D Importer and place the resulting model in ServerStorage as `SWORDMASTERS_R6_KnightArmorTemplate`. The .blend1 is a Blender backup, not the FBX import target. Follow `docs/ROBLOX_KNIGHT_ARMOR_IMPORT.md`. No Toolbox armor is substituted.

## Verification status
- GitHub source writes: committed to `swordmasters/restart-foundation`.
- Luau compiler / Rojo build / structural validator: pending confirmation from the branch's GitHub Actions run.
- Roblox Studio Play tests: not performed in this environment.
- R6 mesh fit, attack feel, shield block/parry behavior, ranged projectile presentation, and multiplayer replication: not yet runtime-verified.
- This report deliberately does not mark Stages 31–40 complete until compilation, automated checks, and Studio acceptance checks are verified and any failures are fixed.
