# Stages 31–40 — Weapons and Combat Batch

## Scope
This batch follows the owner's exact 100-stage roadmap: weapon architecture; swords; heavy weapons; polearms; bows/crossbows; shields and armor interactions; attack handling; blocking/parrying; damage integration; and testing.

## Source implementation
- `src/shared/Config/MeleeWeaponConfig.lua`: game-balance definitions for training sword, shortsword, longsword, greatsword, battle axe, warhammer, mace, spear, halberd, lance, oak shield, kite shield, longbow, and crossbow.
- `src/server/Services/MeleeCombatService.lua`: server-created Tools, server-side attack cooldowns and hit queries, server-side ranged raycasts, secondary/off-hand shield equipment, front-facing shield block checks, parry timing, and armor-rating damage reduction.
- `src/client/Controllers/MeleeWeaponController.lua`: PC Tool activation, F shield block, number-key quick selection, and V cycling through configured weapons.
- `src/shared/RemoteNames.lua` and `src/server/Services/RemoteService.lua`: dedicated melee request/state remotes.
- Server and client bootstraps initialize the dedicated medieval weapon systems.
- `CharacterVisualService` prefers the owner's imported Blender R6 armor model from ServerStorage, preserves imported mesh-piece names, and attaches mesh pieces to R6 body segments using uniform scaling and non-colliding welds.
- `MeshArmorService` no longer loads a Creator Store substitute; it also requires the owner's imported Blender model.

## Owner-authored armor
The supplied `RobloxKnight_R6_Armor(1).fbx` was exported by Blender 5.3.1 and contains separately named mesh pieces for torso, hips, and both arms. Import it through Roblox Studio's 3D Importer and place the resulting model in ServerStorage as `SWORDMASTERS_R6_KnightArmorTemplate`. Follow `docs/ROBLOX_KNIGHT_ARMOR_IMPORT.md`. The `.blend1` is the supplied Blender backup. No Toolbox armor is substituted.

## Automated verification
<badge color="success">Passed</badge> GitHub Actions run `50938026743` on commit `ce18eb50d27bbfad07d1598cab3f09516f09e413`:
- Existing SWORDMASTERS structural validator passed.
- New medieval weapon and owner-armor integration validator passed.
- All Luau source files compiled.
- Rojo successfully built the Roblox place.
- Build artifact `SWORDMASTERS-Rojo-build` was uploaded (artifact ID `17495514304`).

## Studio verification still required
- Import the owner's FBX into ServerStorage under the exact model name.
- Inspect R6 armor fit from front, back, and sides; verify movement, sprint, crouch, jumping, and respawn.
- Test each weapon, damage, cooldowns, shield off-hand placement, block direction, parry window, and ranged hit registration.
- Test solo and two-to-four-player behavior, network replication, and performance.
- Review animation feedback and polish.

## Completion decision
The source implementation and automated build checks pass, but Roblox Studio runtime acceptance has not yet been performed and the owner's FBX has not yet been imported into the live place. Therefore Stages 31–40 are **not yet marked complete or fetch-ready**. Continue with Studio verification and fix any discovered defects before handoff.
