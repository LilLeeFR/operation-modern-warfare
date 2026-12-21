# Destruction system

## Authority and architecture
- `src/server/Services/DestructionService.lua` owns material durability, impact marks, debris, environmental ignition, and terrain crater requests.
- `src/server/Services/CombatService.lua` forwards server-confirmed raycast impacts and explosions to the destruction service.
- Generated buildings mark individual structural pieces as destructible. Building models also carry a grouping attribute for their descendants.
- AI navigation reads `workspace.OMW_NavigationRevision` and can refresh paths after structural changes.

## Stage 61 — Material damage
The service uses one centralized profile table. Each supported material profile defines gameplay health, bullet-damage multiplier, explosion-damage multiplier, and a material class. Profiles currently cover glass, wood, soft/synthetic materials, several metals, masonry, stone, and earth/ice surfaces. Per-part `OMW_MaxHealth` overrides are retained. Initial health is stored on the server as `OMW_Health`; material classification and last applied damage are exposed as attributes for diagnostics and future visual feedback.

These durability numbers are gameplay tuning values, not physical engineering measurements. Materials without a profile are not given an invented durability value.

## Existing destruction behavior
- Bullet impacts create short-lived surface marks.
- Destructible parts are removed when their health reaches zero.
- Destruction debris is bounded per blast and automatically cleaned up.
- Explosions apply distance-scaled damage to nearby marked geometry.
- Explosions can briefly ignite wood and request a small Roblox Terrain crater.
- Structural changes increment `OMW_NavigationRevision`.

## Known limitations
- The generated battlefield ground is currently a BasePart slab, so Terrain crater operations do not deform that slab.
- The current generated buildings are procedural blockout geometry, not modular fracture meshes.
- Runtime behavior, visual readability, and performance still require Roblox Studio testing. Structural validation is not a substitute for a live combat test.


## Stage 62 — Penetration and surface impacts
Impact marks are oriented to the struck surface. Material profiles now carry penetration resistance, and weapon definitions supply a weapon-family penetration-energy budget. The server estimates thickness along the ray through the struck part, spends energy against that material, and continues the ray only when sufficient energy remains or the destructible part has been destroyed. The combat ray excludes passed-through parts and continues beyond their estimated thickness. This is a gameplay approximation; it is not a full physical ballistic simulation.

## Stage 63 — Wood and glass destruction
Glass destruction creates short-lived, non-colliding wedge shards; wood destruction creates elongated splinter debris. Debris remains bounded by the per-blast cap and is automatically cleaned up. Generated tree trunks, coastal pier boards/supports, and the desert watchtower are now explicitly marked destructible. Wood can also ignite briefly when damaged by explosions.
