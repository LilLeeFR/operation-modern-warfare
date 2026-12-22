# Stages 31–40 — Weapons and Combat Batch

## Scope
This is the current implementation record for the 10-stage medieval weapons/combat batch. It does not mark the batch fully accepted until Roblox Studio tests and the owner's armor import are completed.

## Implemented source systems
- `src/shared/Config/MeleeWeaponConfig.lua`: training sword, shortsword, longsword, greatsword, battle axe, warhammer, mace, spear, halberd, lance, oak shield, kite shield, longbow, and crossbow.
- `src/server/Services/MeleeCombatService.lua`: server-created Roblox Tools; server-enforced attack cooldowns; melee overlap hit queries; server line-of-sight checks to prevent hitting through solid walls; server-simulated arrow projectiles; server-side projectile collision and damage; front-facing shield block checks; parry timing; and armor-rating damage reduction.
- `src/client/Controllers/MeleeWeaponController.lua`: Tool activation, camera-direction aiming for ranged weapons, F shield block, number-key quick selection, and V cycling through configured weapons.
- Longbow and crossbow have different projectile speeds and gravity profiles.
- Shields are secondary/off-hand equipment attached to the R6 left arm, so a primary sword or other weapon can remain equipped.
- Dedicated melee remotes are registered and initialized by the existing server/client bootstraps.

## Owner-authored Blender R6 armor
- The supplied `RobloxKnight_R6_Armor(1).fbx` was exported by Blender 5.3.1 and contains separately named mesh pieces for torso, hips, and both arms.
- Import it through Roblox Studio's 3D Importer and place the resulting Model in ServerStorage as `SWORDMASTERS_R6_KnightArmorTemplate`. See `docs/ROBLOX_KNIGHT_ARMOR_IMPORT.md`.
- The R6 character appearance pipeline now actually calls the imported Blender armor application function. If the imported model exists, it is applied instead of procedural armor; if missing, procedural armor is explicitly treated as a temporary fallback and a one-time Output warning explains the required import.
- Imported armor pieces are attached with non-colliding, massless welds and uniform scaling. The imported folder is cleaned up on profile refresh to avoid duplicates.
- The legacy mesh-armor loader no longer loads a Creator Store substitute and uses the same owner-supplied model name.

## Automated verification
<badge color="success">Passed</badge> GitHub Actions run `50938657077` on commit `6f8d6249ac423859c8337135b4562e483f3af84a`:
- Existing project structural validator passed.
- Expanded medieval combat/Blender armor integration validator passed.
- Every Luau source file compiled with the pinned Luau compiler.
- Rojo successfully built the Roblox place.
- Build artifact: `SWORDMASTERS-Rojo-build`, artifact ID `17496901983`.

## Roblox Studio acceptance still required
1. Import the owner's FBX into ServerStorage under the exact model name above.
2. Inspect armor alignment from front/back/sides and verify walk, sprint, crouch, jump, and respawn.
3. Test all 14 configured weapon entries, melee line-of-sight, arrow trajectory/collision, damage, cooldowns, off-hand shield placement, block direction, and parry timing.
4. Test NPC damage/death behavior, two-to-four-player replication, and performance.
5. Review the visual quality of generated weapon meshes and combat feedback.

## Completion decision
The source implementation and automated CI/build checks pass, but actual Roblox Studio Play testing has not been performed here and the owner's FBX has not yet been imported into the live place. Stages 31–40 therefore remain **not yet complete and not fetch-ready**. Continue with Studio acceptance and fix any issues it reveals before handoff.
