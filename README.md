# OPERATION: MODERN WARFARE

A single-player, Roblox-engine military FPS project. The game is developed in Luau for Roblox Studio and synchronized from this repository with Rojo.

## Repository status

This repository has been reset to a Roblox project while retaining Git history. The current foundation establishes the project tree, shared configuration, server/client bootstrap, secure remote scaffolding, first-person camera defaults, R15 character lifecycle handling, and baseline movement input.

**Important:** This source foundation is not yet a complete playable FPS. Weapons, maps, AI, vehicles, match modes, art assets, and production persistence are developed in later roadmap stages.

## Requirements

- Roblox Studio (Windows or macOS): https://www.roblox.com/create
- Rojo 7.x command-line tool and the Rojo Studio plugin: https://rojo.space/
- Git

## Open and synchronize

1. Clone this repository:
   `git clone https://github.com/LilLeeFR/operation-modern-warfare.git`
2. Open the cloned folder in a terminal.
3. Install Rojo 7.x and ensure the `rojo` command is on your PATH.
4. In Roblox Studio, create or open a **Baseplate** place.
5. Start the Rojo server from the repository root:
   `rojo serve default.project.json`
6. In Studio, open the Rojo plugin and connect to the local Rojo server.
7. Confirm the Explorer contains ReplicatedStorage/Shared, ReplicatedStorage/Remotes, ServerScriptService/Server, and StarterPlayer/StarterPlayerScripts/Client.
8. Press **Play** and inspect the Output window for the startup message.

To create a place file for manual inspection:
`rojo build default.project.json --output build/OperationModernWarfare.rbxlx`

The `build` directory is generated locally and is not committed.

## Character setup

The foundation expects Roblox's standard **R15** character. In Studio, open Game Settings / Avatar and set the experience avatar type to R15. Custom military character meshes, clothing, rigs, and animation assets are added in the character and graphics phases.

## Controls in the foundation

- WASD / left stick: Roblox default character movement.
- Mouse / right stick: Roblox default camera look (first-person locked).
- Left Shift / gamepad L3: hold to sprint.
- C / gamepad B: hold to crouch.
- Roblox default jump input remains enabled.

Reload, interaction, squad commands, and tactical-map actions are reserved for later gameplay stages and are not advertised as implemented here.

## Validation

Run:
`python3 scripts/validate_project.py`

This validates project JSON, mapped source paths, required foundation files, and basic repository invariants. GitHub Actions runs the same check on pushes and pull requests. It is a structural check, not a substitute for Luau analysis or Roblox Studio runtime testing.

## Development rules

- Server authority for damage, ammunition, scoring, progression, and persistence.
- Treat every client remote request as untrusted and validate it on the server.
- Keep modules small and systems separated.
- Never commit secrets or private credentials.
- Record external asset source and license before adding third-party assets.
- Do not mark Studio-only tests as passed until they are performed in Studio.

## Roadmap

The authoritative roadmap contains exactly 100 stages in ten batches. See [docs/DEVELOPMENT_STATUS.md](docs/DEVELOPMENT_STATUS.md). Development proceeds continuously through the remaining roadmap phases; the user can request changes or pause at any time.
