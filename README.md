# OPERATION: MODERN WARFARE

A browser-based, single-player 3D tactical FPS built with Babylon.js. The visual direction is an original, detailed, Roblox-inspired game aesthetic; this project is not made in Roblox Studio.

## Run
Open `index.html` through a local static web server, or deploy the repository as a Cloudflare Pages project. Babylon.js currently loads from the official CDN, so an internet connection is required for the engine.

## Current foundation
- Babylon.js engine and responsive full-screen rendering.
- First-person camera, pointer-lock mouse look, WASD movement, sprint, jump, fire and reload inputs.
- A low-poly military battlefield with asphalt roads and markings, multi-window outposts, a watchtower, perimeter barriers, supply crates, trees, sandbag walls, and concrete cover.
- 50 allied and 50 opposing soldiers with separated character parts, team targeting, movement, combat cooldowns, hit points, and simple walk animation.
- Team combat AI: allied units engage hostiles; hostile units engage allied units and the player, with basic line-of-sight checks and player damage.
- First-person rifle viewmodel with animated recoil, muzzle flashes, synthesized gunfire/reload audio, ammunition handling, headshots, and friendly-fire hits.\n- Player health HUD, kill tracking, remaining-hostile objectives, and mission completion state.\n- Xbox-compatible Gamepad API controls with live connect/disconnect detection, left-stick movement, right-stick aiming, A jump, RT fire, X reload, and L3 sprint.
- HUD with team counts, objective, weapon and ammunition.

## Development status
This is the initial foundation milestone, not a finished FPS. This remains an early playable foundation rather than a finished FPS. Full weapon ballistics, squad-level tactics, advanced pathfinding and cover use, polished character models, advanced animation, sound, mission systems, controller support, mobile touch controls, and production QA remain future work.

No build step is required. Serve the repository root over HTTP for browser module loading.
