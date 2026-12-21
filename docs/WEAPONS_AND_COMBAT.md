# Weapons and combat foundation

## Included weapon families
The current weapon configuration includes assault rifles (M4A1, AK-12, SCAR-H), SMGs (MP5, Vector), shotgun (M870), machine guns (M249, M240B), sniper rifle (M24), DMR (MK14), pistols (M9, M1911), launcher (RPG-7), and fragmentation grenade.

## Current controls
- Mouse 1 / gamepad RT / on-screen FIRE: fire.
- R: reload; gamepad X / on-screen RELOAD: reload.
- 1–5: quick equip M4A1, MP5, M249, M24, or M9.
- G / gamepad Y / on-screen LOADOUT: open the loadout and gunsmith panel.
- The panel can select any configured weapon and equip an optic, muzzle, underbarrel, or magazine attachment.

## Architecture
- `src/shared/Config/WeaponConfig.lua`: weapon and attachment definitions.
- `src/server/Services/WeaponService.lua`: per-player weapon state, ammunition, reload, equip, and attachment validation.
- `src/server/Services/CombatService.lua`: server-validated remote requests, fire-rate enforcement, server raycasts, pellet spread, headshot multipliers, and explosive area damage.
- `src/client/Controllers/WeaponController.lua`: input, loadout UI, HUD, and state synchronization.
- `src/client/Controllers/WeaponViewmodel.lua`: local first-person weapon geometry and recoil motion.

## Security and limitations
The server owns ammunition, reloads, fire-rate checks, hit detection, and damage. Client shot origins are checked against the character head and direction vectors are validated. This is a baseline single-player combat foundation, not a final competitive anti-cheat system.

The current weapon visuals are procedural Roblox Parts, not finished authored weapon meshes or texture assets. The launcher and grenade currently use raycast impact placement with an explosive radius; full ballistic projectile flight, grenade cooking/throw arcs, reload animations, shell ejection, muzzle flash, impact decals, sound design, and weapon-specific animation assets remain future polish work. Attachments currently modify stats and visible first-person geometry; they are not a complete production gunsmith progression/unlock system.

## Verification
Run `python scripts/validate_project.py` from the repository root. The structural validator does not compile Luau or replace Roblox Studio Play tests. Verify every weapon family, reload, attachment changes, mobile controls, controller input, damage, and respawn behavior in Studio before treating combat as runtime-verified.


## Destructible environments
The server-side `DestructionService` tracks health for marked parts using material-specific defaults. Generated building wall segments and interior dividers are marked destructible. Bullet impacts create temporary surface marks; a bounded ray trace can continue through a destructible part only when the impact destroys it. Glass and wood use lower health thresholds and produce debris on destruction. Explosive impacts damage nearby marked geometry, can ignite nearby wood briefly, and carve a small Roblox Terrain crater. Debris and impact marks are cleaned up automatically. Generated map ground is currently a Part, not Terrain, so crater carving does not deform that ground slab.

Destruction is authoritative on the server. This implementation is an initial destruction layer: it does not yet fracture a building into structural chunks, persist damage across server restarts, or guarantee that a building remains physically stable after multiple supports are removed. Studio runtime and performance testing remain necessary.


## Recent playtest reliability changes
- Local bullet tracers now provide visible shot feedback, and the ammo HUD decrements immediately while waiting for the server-authoritative state response.
- CombatService now sends the authoritative weapon state after every syntactically valid Fire request, including rejected shots, so the client can reconcile its displayed ammo.
- These changes still require Studio confirmation for single-shot and automatic weapons, hit registration, reloads, and all supported input devices.


## Stage 61 — Material-specific durability
The server destruction service now uses centralized material profiles for Glass, Wood, Fabric, Plastic, Metal, CorrodedMetal, DiamondPlate, Concrete, Brick, Rock, Slate, Granite, Marble, Asphalt, Cobblestone, Pavement, Sandstone, Sand, Ground, Grass, and Ice. Each profile defines gameplay durability, bullet-damage response, explosive-damage response, and a material class. Health is initialized once per destructible part and tracked through server-owned `OMW_MaxHealth`, `OMW_Health`, `OMW_MaterialClass`, and `OMW_LastDamage` attributes. Explicit per-part health overrides remain supported. These are gameplay balance values, not real-world material specifications.


## Stage 62 — Bullet penetration and surface impacts
Impact marks are now thin, surface-aligned cylinders with material-sensitive appearance rather than floating spherical dots. Material profiles include penetration resistance. Each weapon has a configured penetration-energy value; the server estimates the struck part's thickness along the shot direction, applies the appropriate resistance cost, and only continues the authoritative ray when the weapon has enough remaining energy or has destroyed the struck destructible part. Penetration energy is reduced between successive surfaces in the same pellet path. Weapon penetration values are intentionally differentiated by weapon family; final balance and edge cases need Studio testing.
