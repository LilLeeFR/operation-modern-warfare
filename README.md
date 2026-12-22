# SWORDMASTERS

A PC-only medieval fantasy physics sandbox built as a genuine Roblox experience using Luau, Roblox Studio, and Rojo, designed for keyboard-and-mouse gameplay.

## Project status

**Foundation restart — 0.1.0-alpha.** The project is being rebuilt in the existing repository. The active restart branch is `swordmasters/restart-foundation`. The previous military code remains in repository history and inactive source files for now; the server and client bootstraps no longer start those systems.

This is an actively developed source-level build, not a finished or fetch-ready game. The latest branch includes an R6 player pipeline, procedural world with lakes, river, wooden bridge, road network, village inn, two market stalls, an enterable smithy workshop, a second three-cottage hamlet, a barn, wheat field, and animated windmill farmstead, furnished cottage interiors, and an enterable fortress keep plus Stonehill Castle, hinged doors and chest lids, usable public and interior bench seats, four peaceful R6 village residents with daytime market routines and evening village-square routines, plus one skittish traveler with daytime market work and nighttime village-square resting behavior, and M-menu spawning for additional peaceful villagers and travelers with visible per-player and world NPC limits, a 30-minute day-night cycle, a basic sandbox build menu, owner-only physics-prop pickup/drop with per-player DataStore persistence, and interactive hinged doors and chest lids. Roblox Studio runtime, multiplayer, visual, and performance verification remain outstanding.

## Core direction

- Huge medieval fantasy sandbox world.
- Enterable buildings and interactive interiors.
- Peaceful village civilians with R6 rigs, simple pathfinding, role labels, and proximity conversations.
- R6 player armor visuals and character customization.
- Server-validated physical prop placement, owner-only pickup/drop, and per-player prop persistence.
- Sandbox build menu opened with M; E interacts with doors, chest lids, bench seats, villagers, and owned props.
- Physics sandbox controls: G grabs/releases your spawned prop, H throws it, Z pushes it, and X pulls it. Medieval weapons can damage destructible building parts.
- Sprint with Left Shift and crouch with C.
- Solo and shared multiplayer worlds, maximum four human players.
- PC keyboard-and-mouse controls only. No VR.

The game is sandbox-first. It will not use mandatory quests, RPG progression, NPC relationships, or player-memory systems.

## Requirements

- Roblox Studio: https://www.roblox.com/create
- Rojo 7.x CLI and Rojo Studio plugin: https://rojo.space/
- Git

## Open and synchronize

Before testing, confirm the Roblox experience's Avatar Type is set to **R6** in Roblox Studio's experience settings. This is an experience-level setting; it is not a serializable `StarterPlayer.CharacterRigType` property in Rojo.

1. Open a terminal in the repository folder.
2. Run `rojo serve default.project.json`.
3. Open the Roblox Studio place and connect the Rojo plugin.
4. Confirm the SWORDMASTERS folders appear in Explorer.
5. Press **Play** and inspect Output for errors.

To build a place file locally:
`rojo build default.project.json --output build/SWORDMASTERS.rbxlx`

## Validation

Run:
`python3 scripts/validate_project.py`

See [`docs/TEST_REPORT.md`](docs/TEST_REPORT.md) for the latest automated validation result and outstanding Studio tests. See [`docs/PHYSICS_AND_DESTRUCTION.md`](docs/PHYSICS_AND_DESTRUCTION.md) for the physics/destruction batch and controls.

This checks project JSON, required files, service wiring, remote identifiers, persistence safeguards, and project identity. It is not Luau static analysis and does not replace Roblox Studio runtime testing.

## Development rules

- Server authority for NPC spawning, prop manipulation, player limits, and saved sandbox state.
- Sandbox prop spawning uses an allowlist, server-computed placement, per-player/global caps, request throttling, and owner-only cleanup.
- Treat all client remote requests as untrusted.
- Track asset sources and licenses.
- Do not commit secrets or credentials.
- Do not claim Studio tests or publishing were completed unless they actually were.

## Roadmap

The authoritative development plan is exactly 100 stages in ten batches. The stage order is defined in the SWORDMASTERS development prompt supplied by the project owner. Stop after every ten completed stages and wait for the user's `continue`.
