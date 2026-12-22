# SWORDMASTERS Source Validation Report

**Date:** 2026-12-21  
**Branch:** `swordmasters/restart-foundation`  
**Latest validated branch head:** `461dc3773f06f01434a7dcd275fd7bdce28bd186`  
**Main branch at review:** `4c5b98962fe0d654ff120a629d53b8c54e2ac0b9`  
**GitHub Actions run:** `50935703496` — completed successfully

## Result

**Result: Structural validation passed.**

The automated workflow passed on the latest recorded source head. The workflow validates project configuration and source wiring, then installs the pinned Rojo CLI and Luau compiler, compiles all Luau source files, builds `default.project.json` into an `.rbxlx` place file, and uploads the build artifact. The Python validator checks required source files, R6 game configuration, world-generation checks, village and NPC checks, player limits, day/night service wiring, sandbox object validation, and persistence safeguards.

## Implemented source systems included in this pass

- R6 player lifecycle, character visuals, and quality checks.
- Seeded procedural world with four regions, lakes, river, wooden bridge, roads, main village, second hamlet, farmstead, ruined fortress, Stonehill Castle, and village smithy.
- Roblox Workspace streaming enabled through Rojo with a 64-stud minimum radius and 512-stud target radius; structural validation now enforces these settings.
- Four furnished cottage interiors, hinged doors with attached handles, open/close chest lids, and two server-validated usable bench seats per cottage; the ruined fortress keep now has a walk-through doorway, hinged door, interior floor, council table, and usable throne seat; a wooden bridge with rails and stone abutments crosses the generated river.
- Four peaceful village residents and one skittish traveler, all using R6 rigs, with pathfinding, role-based day/night routines, profession-specific conversations, and proximity prompts.
- Configurable 30-minute day/night cycle.
- Responsive medieval first-join menu and PC keyboard/mouse controls guide; Left Shift sprint, C crouch, M sandbox menu; server-allowlisted physical props, server-computed placement, owner-only pickup/drop, per-player/global limits, and owner-only cleanup.
- Versioned per-player prop save/restore with autosave, exit save, shutdown save, and input validation.
- Left Shift sprint, C crouch, M menu, E interactions, first-person cursor handling, and menu movement lock.
- Server-enforced maximum of four human players.

## Not tested in this environment

- Luau compilation or Roblox Studio execution.
- Actual character appearance, armor fit, and movement animation.
- Terrain rendering, streaming transitions, collisions, pathfinding, and NPC movement.\n- First-join menu usability and PC keyboard/mouse interactions.
- Hinge/door/chest physics, cottage bench seating, fortress entry, throne seating, and proximity-prompt behavior.
- DataStore availability, throttling, save/restore, and shutdown behavior in a published test place.
- Two-to-four-player multiplayer, network ownership, and performance.
- Custom uploaded armor FBX import. The FBX still needs to be imported/published in Roblox Studio and assigned a Roblox asset ID; the current procedural R6 armor remains the active visual fallback.

## Fetch-readiness decision

**Not fetch-ready as a finished game.** Passing CI confirms structural source checks only. The project still needs Studio runtime testing and further development of the remaining non-combat sandbox systems. Weapon-use and combat systems are outside this development pass.


## Follow-up validation note

GitHub Actions run `50930280033` completed successfully against branch head `81592a5cb7594abec99df76ed1c62d6a94036d4e`. The run passed structural validation, built the Roblox place with Rojo, and uploaded the `SWORDMASTERS-Rojo-build` artifact. This confirms the project can be serialized by Rojo; it still does not execute Luau or substitute for Roblox Studio runtime testing.


## Cottage seating follow-up

Added two anchored Roblox Seat instances to each generated cottage. Each has an E-key ProximityPrompt. The server verifies a living character is within range and the seat is unoccupied before calling Seat:Sit; the prompt is disabled while occupied. WorldQualityService verifies that every cottage has two configured seats and prompts. Structural validation and the Rojo place build passed on branch head 66f3b28a38b0feb25e2d870cafd0e21f494a0c76 (GitHub Actions run 50930878552). Actual seat behavior, character positioning, and prompt usability remain unverified until a Roblox Studio Play test.


## Fortress interior follow-up

The ruined fortress keep was changed from one solid inaccessible hall block into separate structural walls with a walk-through doorway, a server-configured hinged door, an interior floor, council table, and a throne Seat. The throne uses the same server-side proximity and occupancy checks as cottage benches. WorldQualityService now checks the keep interior, door hinge/prompt, and throne prompt. Structural validation and the Rojo place build passed on source head 66969f1cd3b6db2e0cff5b3737e83694541cafa7 (GitHub Actions run 50931026942). Roblox Studio collision, doorway clearance, hinge swing, and seating still need runtime verification.


## River bridge follow-up

Added a deterministic wooden bridge across the generated river near its x=0 crossing. It includes a collidable deck, two side rails, rail posts, and stone abutments placed at the banks. The bridge is included in runtime world-quality checks and structural validation. GitHub Actions run 50931403711 passed the project validator, Rojo place build, and artifact upload on branch head b473e7ee9dc38d52b487c212ec6b0e780defb833. The bridge still needs Roblox Studio verification for actual water height, bank alignment, collision, and player traversal.


## Heartland farmstead follow-up

Added a deterministic farmstead in the heartland with a timber barn, an E-operated hinged barn door, interior hay bales, a fenced soil plot, and 36 non-collidable wheat plants. The farm location is selected away from the village, fortress, river, road, and lakes; vegetation and boulder placement now exclude the farmstead footprint so trees and rocks do not spawn through its buildings or crop field. WorldQualityService checks the barn, crop field, crop count, and interactive door. GitHub Actions run 50931756591 passed structural validation, Rojo place serialization, and artifact upload on source head 7107e61a352ab336841b0325c0a6a1398542a283. Farm placement, terrain alignment, door movement, and crop visuals still need Studio runtime inspection.


## Village inn and market follow-up

The village now includes a separate furnished inn with an interior floor, hinged E-operated door, table, bed, hearth PointLight, and two usable server-validated bench seats. Two distinct market stalls with counters, awnings, posts, crates, and baskets sit beside the village square. Runtime world-quality checks verify the inn door and hinge, interior, two seat prompts, and both market stalls. GitHub Actions run 50932071505 passed structural validation, Rojo place build, and artifact upload on source head d992896dd37015ad15d902b9d6cc364ffa46d1b6. Actual building clearance, visual layout, lighting, prompt behavior, and player movement still require Studio testing.


## Peaceful civilian seating follow-up

Two public benches were added beside the village square. Peaceful civilians now occasionally pathfind to a nearby unoccupied public bench, sit briefly, and stand again; the skittish traveler is excluded from this behavior. The NPC seating search is restricted to the two public village-square benches rather than interior seats, avoiding attempts to path through closed building doors. WorldQualityService verifies both public benches and their prompts. GitHub Actions run 50932326035 passed structural validation, Rojo place build, and artifact upload on source head 44a6238dce6f55cbf784b831e8f4474adfda9748. Actual NPC pathfinding and seating behavior still require Studio runtime testing.


## Peaceful NPC sandbox spawning follow-up

The M-key sandbox menu now includes controls to spawn a peaceful villager or skittish traveler. The server validates the requested type, requires a living player character, raycasts for nearby ground, rejects water and steep surfaces, and enforces a maximum of four sandbox NPCs per player and twelve across the server. Player-owned sandbox NPCs are removed when their owner leaves; their death-respawn loop stops once the owner is no longer present. This does not add NPC combat or weapon behavior. GitHub Actions run 50932668462 passed structural validation, Rojo place build, and artifact upload on branch head 24f3eb02278af4af4316e49698ceba6aa0f28515. Actual spawning, pathfinding, respawn, cleanup, and multiplayer cap behavior still require Roblox Studio tests.


## Animated farmstead windmill follow-up

Added a timber windmill beside the farmstead with a server-driven HingeConstraint motor and four welded, non-collidable blades. The rotor hub is aligned with the anchored nacelle hinge and is server-owned when Roblox permits network ownership assignment. WorldQualityService verifies the motor constraint and all four welded blades. GitHub Actions run 50932869176 passed structural validation, Rojo place build, and artifact upload on source head 2b349b7ae9956b1f5bc1034e58ca5f135499a379. Windmill rotation, physics stability, and visual clearance still require Roblox Studio runtime testing.


## R6 civilian animation follow-up

Added server-loaded R6 idle, walk, sit, and jump animation tracks for generated civilians. The tracks respond to Humanoid.Running, Humanoid.Seated, and Humanoid.Jumping events; death stops the tracks. WorldQualityService checks that idle and walk tracks were successfully created for each generated civilian. GitHub Actions run 50933060564 passed structural validation, Rojo place build, and artifact upload on branch head 607f9c1e76e9f387cfddcc31cdc406d2aa837c45. Roblox Studio still needs to verify that the selected default animation assets are accessible and that NPC movement, sitting, and animation transitions look correct.


## Peaceful civilian routine follow-up

Peaceful villagers now use role-specific daytime market work targets, gather near the village square after dark based on the live day/night daylight attribute, and use a higher chance of sitting during evening routines. The traveler retains skittish behavior. Conversation prompts now display distinct profession-specific lines for the miller, herbalist, carpenter, baker, and traveler. WorldQualityService checks that each civilian has a runtime schedule state. Structural validation and the Rojo place build passed on source head ec06dd4127b9ba0f468694654f17698e4d4cd68b (GitHub Actions run 50933320099). The timing, pathfinding around stalls, night seating, and dialogue display still require Roblox Studio Play testing.


## Latest full-source validation

The latest recorded branch head, 8e045ac22ef3c9c3cf1730796fe50f97b8664f98, passed the complete GitHub Actions workflow (run 50933545046): project structure validation, pinned Rojo installation, Roblox place serialization, and build artifact upload. The main branch remained unchanged at 4c5b98962fe0d654ff120a629d53b8c54e2ac0b9. This is still not a Roblox Studio runtime test and does not make the game finished or fetch-ready.


## Bridge approach refinement

Lowered the wooden bridge deck to sit close to the surrounding bank surface, reducing the step at both approaches while retaining clearance above the generated river water. The validator and Rojo place build passed on source head 8e045ac22ef3c9c3cf1730796fe50f97b8664f98 (GitHub Actions run 50933545046). Bank alignment, water clearance, collision, and player traversal still require Roblox Studio runtime verification.


## Second settlement follow-up

Added NorthfieldHamlet as a second settlement, with three distinct cottage instances and a market stall. Its location is selected away from the main village, fortress, farmstead, river, road, and lakes. Vegetation and boulder placement now avoid the hamlet footprint. WorldQualityService checks the hamlet, its cottage count, market stall, and configured cottage entrance. GitHub Actions run 50933997921 passed structural validation, Rojo place build, and artifact upload on branch head d43acc3dd1d885fa120ce474e77454ba1e3e38a6. Actual settlement spacing, terrain transitions, and cottage accessibility remain to be inspected in Studio.

## Village smithy follow-up

Added a separate enterable VillageSmithy with a workbench, storage shelf, supply crate, and decorative illuminated furnace. The furnace is a visual environment feature only; no weapon crafting or combat system was added. The building uses the same server-configured hinged door system. The structural validator and runtime quality check verify its interior floor, workbench, door hinge/prompt, and furnace light.

## Stonehill Castle follow-up

Added a second large fortified landmark, StonehillCastle, with a cobblestone courtyard, curtain walls, four cylindrical corner towers with roofs and crenellations, a hinged gate, and a keep interior with a throne seat and council table. Vegetation and boulder placement exclude the castle footprint. WorldQualityService verifies the four towers, gate, keep interior, and throne prompt. The source and Rojo build passed in GitHub Actions run 50933997921. Castle terrain alignment, tower proportions, gate swing, and interior access still need Studio testing.


## World-generation performance instrumentation

WorldGenerationService now records total generation duration and generated BasePart count as Workspace attributes and prints both values to the server output. It warns when generation exceeds 120 seconds or the world exceeds 12,000 BaseParts. WorldQualityService requires valid nonzero metrics, and the release checklist requires recording them during Studio testing. The structural validator and Rojo build passed on source head 5700830b3f6354418cf8dff6a47b791f44bf19de (GitHub Actions run 50934322689). No actual performance measurements are claimed until a Studio server run is performed.

## PC-only medieval first-join menu

Added a parchment-style first-join menu with an Enter World action and a controls/help panel. The client locks movement while the menu is open and restores movement/cursor behavior when the player enters. The help panel documents the PC keyboard-and-mouse controls. Sprint is Left Shift, crouch is C, and the sandbox build menu is M. The validator checks menu bootstrap wiring and PC input bindings. Menu usability and actual input behavior still require Studio testing.


## Settlement road network follow-up

Added four cobblestone branch spurs from the main road toward the heartland village, farmstead, Northfield hamlet, and Stonehill Castle. The spurs are segmented, follow sampled terrain heights, and are placed outside settlement building footprints. Zero-length segments are skipped. WorldQualityService checks the road-connection count and generated road segments.

## World-generation performance metrics follow-up

WorldGenerationService now records total generation duration and generated BasePart count as Workspace attributes and prints both values. It warns when generation exceeds 120 seconds or the generated world exceeds 12,000 BaseParts. WorldQualityService verifies that both metrics were recorded. GitHub Actions run 50934587129 passed structural validation, Rojo place build, and artifact upload on source head 56f5617449ea3071d6ecdc0c586161974bb62cce. Actual generation time, terrain quality, memory, and frame performance must still be measured in Roblox Studio on representative hardware.


## Stage 21–30 source implementation status

The current development branch now contains source implementations for all ten Stage 21–30 world categories:

- **21 — World generation and terrain architecture:** deterministic terrain generation, four region types, generated world folders, spawn platform, and measured generation duration/BasePart count.
- **22 — Large medieval landscape:** two settlements, a farmstead, a ruined fortress, Stonehill Castle, lakes, river, forests, and highland terrain.
- **23 — Medieval village construction:** central square, cottages, enterable inn, smithy workshop, market stalls, public benches, and a second hamlet.
- **24 — Castle and fortress construction:** curtain walls, towers, gates, courtyards, keeps, and usable throne seats.
- **25 — Forests, mountains, rivers, and roads:** procedural vegetation and boulders, river bridge, main road, and four settlement road spurs.
- **26 — Enterable buildings and interiors:** cottage, inn, smithy, fortress keep, and castle keep spaces with server-configured doors.
- **27 — Furniture and environmental props:** beds, tables, benches, chests, hearths, crates, hay bales, wheat crops, and windmill.
- **28 — Building construction architecture:** shared procedural building-part construction and landmark assembly helpers.
- **29 — World streaming and environment optimization:** Workspace streaming configuration, generation yielding, part-count/time metrics, and performance warnings.
- **30 — World quality assurance:** runtime checks for required structures, prompts, hinges, seats, NPC setup, road branches, and generation metrics.

**These stages are not yet marked fully complete.** Roblox Studio runtime testing is still required for terrain/structure placement, door and seat physics, NPC animation and pathfinding, windmill rotation, streaming transitions, and performance on representative devices. Automated structural validation and Rojo serialization/build are not substitutes for those tests.


## Latest road network validation

The four settlement road branches now align to the same grid-centered Z coordinate used by the main cobblestone road. Each branch is checked individually for at least one generated segment, and WorldQualityService verifies all four named connections. Zero-length segments are skipped. GitHub Actions run 50934704007 passed structural validation and Rojo place build on source head 1bae951b472ed9e9f429ded9eff6f87b89706968. Actual road continuity, terrain contact, and clearance around building footprints still require Studio inspection.


## Luau syntax compilation follow-up

The GitHub Actions workflow now installs the pinned official Luau 0.751 compiler and runs luau-compile against every .lua file under src before building the Roblox place. This closes the previous gap where Rojo serialization could succeed without parsing each Luau source file. GitHub Actions run 50934891344 passed the project validator, Luau compilation, Rojo build, and artifact upload. This is syntax compilation, not Roblox runtime or type analysis against the full Roblox API.


## Roadmap gate — Stage 31–40

The exact 100-stage roadmap identifies Stage 31–40 as weapon architecture, weapon classes, attacks, blocking/parrying, damage, and combat integration/testing. These weapon-use and combat features are outside this development pass and are not implemented. The next independent non-combat batch in the roadmap is Stage 41–50 (general physics, object manipulation, and building/environment destruction), which can be assessed separately. Do not mark Stage 31–40 complete or treat the 100-stage roadmap as finished.


## Platform scope correction

The owner's master prompt specifies PC keyboard-and-mouse gameplay only, with no VR requirement. The temporary touch and gamepad bindings added during development were removed, and GameConfig.Platform and the menu documentation now match the PC-only scope. No touch, gamepad, or VR support is claimed.


## PC-only scope and final validation pass

Removed the temporary touch/gamepad bindings and restored the exact PC keyboard-and-mouse platform scope from the master prompt. The first-join menu now describes only PC controls; sprint, crouch, interaction, and sandbox access use Left Shift, C, E, and M. The CI workflow's pinned Luau 0.751 download now retries transient release-host errors. GitHub Actions run 50935703496 passed the Python validator, Luau compilation of every source file, Rojo place build, and artifact upload on branch head 461dc3773f06f01434a7dcd275fd7bdce28bd186.
