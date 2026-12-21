# OPERATION: MODERN WARFARE

A single-player Roblox military FPS built in Luau for Roblox Studio and synchronized from this repository with Rojo.

## Current development status

**Current source version: `0.7.0-alpha` — final roadmap implementation is committed, but public release remains blocked on Roblox Studio runtime, device, persistence, performance, and asset-license verification.**

The project now contains integrated systems for:
- Battlefield map generation, team deployment, country/faction selection, and eight enabled match modes.
- Server-authoritative weapons, ammunition, combat damage, progression, loadouts, and player settings.
- 49 friendly and 50 enemy AI soldiers, squad roles/commands, basic cover seeking, medic behavior, and AI jeep drivers.
- Jeeps, trucks, APCs, tanks, utility helicopters, passenger seats, vehicle damage, and a vehicle training course.
- Conquest/objective scoring, Team Deathmatch kill scoring, match timers, match results, and return-to-menu flow.
- Dynamic day/night, weather, artillery support, supply drops, reinforcement waves, frontline shifts, and tactical radio callouts.
- Persistent player profiles and campaign progression, plus server/client performance diagnostics.

**Visual quality follow-through:** the 0.7.0-alpha pass adds more detailed AI soldier gear and uniform variation, movement/combat animation states, first-person weapon sway/aim/reload/muzzle effects, more detailed bases and vehicles, cinematic lighting, organized menu tabs, and expanded Xbox mappings. See [Visual Quality and Controller Upgrade](docs/VISUAL_QUALITY.md). These remain source-level improvements pending Studio and physical-controller verification.

**Visual quality follow-through:** the 0.7.0-alpha pass adds more detailed AI soldier gear and uniform variation, movement/combat animation states, first-person weapon sway/aim/reload/muzzle effects, more detailed bases and vehicles, cinematic lighting, organized menu tabs, and expanded Xbox mappings. See [Visual Quality and Controller Upgrade](docs/VISUAL_QUALITY.md). These remain source-level improvements pending Studio and physical-controller verification.

**This is still a development build, not a released or fully verified game.** All eight match modes have initial mechanics, but the complete game still needs Studio runtime testing and additional high-quality authored assets. AI soldiers now use proportioned R15 rigs with combat gear and default movement animations, but final authored uniforms, weapon/vehicle meshes, bespoke animations, effects, and licensed/original audio are still needed. Several AI and vehicle behaviors are foundational implementations. Full Roblox Studio runtime, performance, controller, and mobile verification remains outstanding.

See [docs/DEVELOPMENT_STATUS.md](docs/DEVELOPMENT_STATUS.md) for the 100-stage status, [docs/MATCH_MODES.md](docs/MATCH_MODES.md) for mode rules, and [docs/RELEASE_CHECKLIST.md](docs/RELEASE_CHECKLIST.md) for release gates.

## Requirements

- Roblox Studio: https://www.roblox.com/create
- Rojo 7.x CLI and Rojo Studio plugin: https://rojo.space/
- Git

## Open and synchronize

1. Clone this repository:
   `git clone https://github.com/LilLeeFR/operation-modern-warfare.git`
2. Open the cloned repository folder in a terminal.
3. Start Rojo from the repository root:
   `rojo serve default.project.json`
4. In Roblox Studio, create or open a Baseplate place and connect the Rojo plugin to the local server.
5. Confirm the Rojo project tree is mounted in Explorer.
6. Press **Play** and inspect Output for startup errors.

To build a place file for manual inspection:
`rojo build default.project.json --output build/OperationModernWarfare.rbxlx`

The `build` directory is generated locally and is not committed.

## Studio setup

- Use an R15 avatar rig.
- Enable **Studio Access to API Services** for DataStore testing.
- Keep the experience private while testing.
- Do not publish a public release until the release checklist is complete.

## Controls

- WASD / left stick: move; mouse / right stick: look.
- Left Shift / gamepad L3 / touch button: sprint.
- C / gamepad B / touch button: crouch.
- Mouse button / gamepad trigger / touch button: fire.
- R / gamepad X / touch button: reload.
- K / gamepad menu: player systems panel.
- E: interact or exit a vehicle; Space also exits vehicle seats.
- Q / Z: helicopter up/down; gamepad shoulder buttons and touch buttons are available while piloting.
- P: open settings; Escape closes the settings panel.
- 1–4: use numbered consumable hotbar slots.

Some controls and vehicle behaviors may need Studio/device-specific tuning.

## Validation

Run:
`python3 scripts/validate_project.py`

GitHub Actions runs the structural validator on pushes. This checks project JSON, required files, system wiring, configuration, and documentation. It is not Luau static analysis and does not replace Roblox Studio runtime testing.

## Development and asset rules

- Server authority for damage, ammunition, scoring, progression, campaign, and persistence.
- Treat client remote requests as untrusted and validate them on the server.
- Do not commit secrets or private credentials.
- Record the source and license for every third-party asset.
- Use only original or properly licensed audio.
- Do not claim Studio tests or publishing were completed unless they actually were.

## Roadmap

The authoritative roadmap contains exactly 100 stages in ten phases. Development is continuing through the remaining work; see [docs/DEVELOPMENT_STATUS.md](docs/DEVELOPMENT_STATUS.md).
