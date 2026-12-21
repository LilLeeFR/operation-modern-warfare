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


## Stage 64 — Walls and buildings
Generated buildings now identify seven structural support pieces (four exterior wall segments plus the front piers/header) and a roof component. When support loss reaches the configured threshold, the structure is marked collapsed and the roof is removed into bounded debris. Destroyed wall segments increment the navigation revision so AI routes can be refreshed. This is a controlled structural-collapse rule, not a full finite-element building simulation.

## Stage 65 — Explosions and environmental damage
Explosion damage now uses radial falloff and a server raycast from the blast center to each candidate destructible part. Intervening geometry blocks damage to parts behind it. Candidate parts and per-blast debris are bounded to control worst-case work. Wood ignition remains time-limited and is applied only to visible, eligible nearby wood parts.

## Stage 66 — Persistent destruction and debris
Bullet impact marks are retained in a dedicated match folder, with a hard cap of 240 marks. Destruction debris has a hard cap of 180 pieces; pieces receive a short physical settling window, then become anchored, non-colliding visual debris. The oldest pieces are removed when caps are reached. Both folders are cleared when the destruction service initializes for a new match, preventing prior-match residue from leaking into the next match.

## Stage 67 — Terrain craters
The generated terrain is now exposed instead of being covered by a solid ground slab. Explosion crater carving therefore modifies the visible Roblox Terrain surface, not hidden terrain beneath a Part. The crater is carved using a bounded radius and remains within the Terrain system's normal replication/physics behavior. Roblox Studio verification is still required to inspect crater depth, edges, and navigation safety.


## Stage 68 — Fire and environmental reactions
Explosion-ignited destructible wood now burns for a limited duration, takes ongoing durability damage, emits smoke, and can spread to nearby visible destructible wood. Fire spread uses a small spatial query, line-of-sight checks, a maximum of two new ignitions per spread pulse, and a hard cap of 12 active fires. Burning through a structural support also updates the building collapse state and AI navigation revision. This is a bounded environmental hazard system; it does not yet apply direct burn damage to characters.

## Stage 69 — AI navigation through damaged environments
Every destroyed structural part and roof-collapse event increments `OMW_NavigationRevision`. AI movement checks that revision before reusing a path and recomputes paths when the map has changed; blocked-path callbacks also invalidate the current goal for a fresh route attempt. The AI service exposes a navigation-refresh counter for Studio diagnostics. This makes the navigation system respond to destruction, but it does not guarantee every damaged building remains traversable in all layouts.

## Stage 70 — Destruction performance controls
Destruction workloads are bounded: up to 200 candidate parts per explosion query, 12 debris pieces per blast, 180 persistent debris pieces, 240 persistent impact marks, 12 active fires, and 8 candidates per fire-spread query. Debris becomes anchored/non-colliding after settling. Server performance diagnostics sample debris, impact marks, active fires, blast candidate count, server FPS, and frame time and emit warnings when budgets are approached. These are guardrails and telemetry, not measured proof of stable performance under a full match.

Explosion damage to humanoids also checks blast line of sight before applying damage, so intervening map geometry can protect soldiers. The combat overlap query is capped at 200 parts. Destruction initialization is performed once by the server bootstrap rather than being repeated by the combat service.
