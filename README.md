# OPERATION: MODERN WARFARE

A browser-based, single-player 3D tactical FPS built with Babylon.js. The visual direction is an original, detailed, Roblox-inspired game aesthetic; this project is not made in Roblox Studio.

## Run
Open `index.html` through a local static web server, or deploy the repository as a Cloudflare Pages project. Babylon.js currently loads from the official CDN, so an internet connection is required for the engine.

## Current foundation
- Babylon.js engine and responsive full-screen rendering.
- First-person camera, pointer-lock mouse look, WASD movement, sprint, jump, fire and reload inputs.
- Six selectable, seeded procedural battlefields: urban operations, desert stronghold, forest outpost, mountain pass, coastal defense, and industrial complex.
- Large 320-by-320 terrain meshes with map-specific height variation, procedural ground textures, road networks, fog and distinct environmental palettes.
- Enterable multi-room-style military buildings with separate collision walls, door openings, interior floors, consoles, display panels, roof slabs and windows.
- A forward operating base layout with command building, barracks, depot, perimeter defenses, radio mast, sandbag positions and helipad.
- Map-specific scenery including desert bunkers and rock fields, dense forest canopies and field shelters, mountain rock formations and observation posts, coastal water and pier, and industrial factories, storage tanks and pipelines.
- 49 allied AI soldiers plus the human player, facing 50 opposing AI soldiers with articulated Roblox-inspired body proportions, layered uniforms and armor, helmets, face details, pouches, boots, and team-specific procedural camouflage.
- Shared geometry templates and cached materials/textures to reduce duplicate GPU resources across the 100-character formation.
- Procedural idle breathing, blended movement cycles, articulated elbows/knees, and a staged procedural fall/ragdoll-style elimination pose.
- Character hand, back, and chest attachment points, with a modular service-rifle attachment system.
- A small blue friendly identification marker above allied soldiers.
- Team combat AI: allied units engage hostiles; hostile units engage allied units and the player, with basic line-of-sight checks and player damage.
- Eight switchable weapon profiles: service rifle, carbine, compact SMG, pistol, shotgun, marksman rifle, precision sniper rifle, and squad LMG.
- Per-weapon magazines/reserves, distinct fire cadence, damage, effective range, spread, recoil, reload timing, and shotgun pellet patterns.
- Hitscan ballistic traces with spread, range damage falloff, aiming accuracy, collision-based cover blocking, impact marks, and preserved friendly fire.
- Animated first-person recoil and muzzle flashes with synthesized gunfire/reload audio.
- Functional optic, muzzle and magazine attachment selections, including iron/red-dot/scope sights, suppressor/compensator, and extended magazine geometry.
- Timed frag grenades with ballistic arcs, bounce response, fuse, line-of-sight blast blocking and radial damage.
- Keyboard/mouse weapon selection, aiming and grenade inputs, plus Xbox bumper weapon cycling, LT aiming and Y grenade support.
- Player health HUD, kill tracking, remaining-hostile objectives, and mission completion state.
- Xbox-compatible Gamepad API controls with live connect/disconnect detection, left-stick movement, right-stick aiming, A jump, RT fire, X reload, and L3 sprint.
- Dedicated CameraRig, PlayerController, CharacterFactory, AnimationSystem, RagdollSystem and WeaponAttachmentSystem modules.
- HUD with team counts, objective, weapon and ammunition.

## Development status
This is an early playable foundation, not a finished FPS. Advanced projectile simulation with drag and penetration, per-weapon reload animations, network multiplayer, squad-level tactics, advanced pathfinding and cover use, physically simulated ragdoll physics, destructible environments, expanded mission systems, controller remapping/settings, mobile touch controls, and production QA remain future work.

No build step is required. Serve the repository root over HTTP for browser module loading.

## Player systems (Batch 5)
- Eight-slot inventory with item quantities, validated add/remove operations, equipment snapshots and three armor configurations.
- Six player classes with distinct health and ammunition role modifiers.
- Versioned browser profile storage with schema validation, safe serialization and recovery to defaults on malformed data.
- XP and level progression with level-gated weapon unlocks, kill/hit/shot tracking and training rewards.
- Saved default loadout for class, weapon, armor and uniform selection.
- Interactive five-target training lane, hit tracking and training completion feedback.

- Added achievement milestones for first elimination, confirmed-hit totals, veteran eliminations and training qualification, plus challenge progress.
- Added a functional inventory panel with medkit healing and frag-grenade use, plus uniform selection and a compact statistics/achievement/challenge summary.

## Advanced AI (Batch 6)
- Central tactical AI coordinator groups the 100 soldiers into 20 squads, assigns squad roles and leaders, shares recent enemy sightings, and tracks squad morale.
- Friendly squad commands include advance, hold, flank, defend and regroup.
- AI perception uses periodic spatial buckets and line-of-sight checks; units investigate shared last-known enemy positions.
- Suppression and low-health behavior can trigger searches for nearby hard cover; medics provide limited nearby squad healing.
- A bounded navigation occupancy grid and A* waypoint routing help units navigate around static obstacles.
- Adaptive combat accuracy responds to team casualty balance and player health.

## Advanced combat and weapons (Batch 7)
- Player weapons now use simulated projectiles with per-weapon muzzle velocity, gravity, drag, range limits and short-lived visible tracers rather than resolving every shot instantly.
- Ballistic rounds can penetrate a limited number of low-resistance surfaces (glass, wood and similar materials); dense structures and metal stop rounds unless explicit material resistance metadata allows penetration.
- Added an unlockable shoulder-launched rocket with a visible projectile, ballistic flight, line-of-sight radial blast damage and friendly-fire behavior.
- First-person reloads animate the weapon dip and return, and the HUD reports reload progress and active projectile count.
- Removed duplicate tactical-order event registration and corrected duplicate weapon-status element IDs discovered during integration review.


## Advanced battlefield systems (Batch 8)
- Map cover, sandbags, crates and building wall sections have durability and ballistic resistance. Projectile damage disables destroyed cover collision and pickability, with capped short-lived debris.
- Six explosive barrels across the battlefield can be shot or caught in explosions; their destruction triggers a line-of-sight blast that can set off nearby barrels.
- Three drivable vehicles (recon buggy, armored transport and light patrol) can be entered/exited with V or Xbox B, driven with WASD or the left stick, damaged and disabled by projectiles and explosions.
- Vehicles and the command capture marker follow the selected map's procedural terrain height.
- Mission completion now requires clearing the hostile force and capturing the command point while it is not contested. Capture HUD updates are change-driven rather than written every frame.
- New battlefield modules own cleanup, with a fixed vehicle count and bounded transient debris.


## Final release, settings and performance (Batch 10)
- Added persistent graphics presets and adaptive render-resolution scaling to balance image quality against frame time.
- Added in-game settings for graphics quality, adaptive resolution, Xbox controller look sensitivity, stick deadzone, and inverted vertical look.
- Controller settings are validated, applied immediately, and saved to the player profile.
- Corrected player max-health initialization so medkits can reliably restore health.
- Victory now records wins and completed objectives and awards a completion XP bonus plus kill-based XP. Profile statistics include wins and damage taken.
- Final automated coverage checks settings validation, scaling adaptation, controller configuration, health and progression accounting.

## Advanced AI, mission scenarios and battlefield atmosphere (Batch 9)
- Friendly and hostile squads share short-lived last-known enemy positions so unseen teammates investigate together; squad morale reacts to casualties and suppression.
- The light patrol is an AI-driven hostile vehicle that follows a route, pursues the player when close, attacks with line-of-sight checks, and can be disabled by combat damage. The recon buggy and armored transport remain player-drivable.
- Choose Secure Sector, Sabotage, or Recon before deployment. Sabotage requires destroying three communications relay consoles as well as clearing hostiles; Recon requires holding the command zone to upload intelligence; Secure Sector retains the capture-point objective.
- Map-aware weather uses bounded rain, dust, or ash particles. Procedural ambient wind/rain audio is created through Web Audio after deployment and disposed with the game.
- All new systems are modular, have explicit cleanup, and are covered by integration tests.
