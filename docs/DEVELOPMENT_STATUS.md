# SWORDMASTERS Development Status

## Active branch and project identity

- Repository: `LilLeeFR/operation-modern-warfare`
- Active development branch: `swordmasters/restart-foundation`
- Protected working boundary: do not push or merge this development work to `main`.
- Project: SWORDMASTERS, a PC keyboard-and-mouse medieval fantasy sandbox for Roblox.
- Target player rig: R6.
- Maximum human players per server: four, enforced by PlayerLimitService.
- Roadmap: 100 stages in ten batches, following the project owner's master prompt.

## Implemented in the current source branch

- Rojo project structure, server/client bootstraps, shared configuration, server-created remotes, and a server-enforced four-player cap.
- R6 player character loading, respawn flow, armor visuals, and character quality checks.
- Seeded procedural 4,096-by-4,096-stud world with four regions, lakes, river, road, vegetation, a village, and a ruined fortress.
- Four furnished cottage blockouts with doors, beds, tables, benches, storage props, and hearths.
- Configurable 30-minute day-night cycle with changing clock time, brightness, and ambient lighting.
- Server-configured hinged cottage doors with E-key proximity prompts and distance/cooldown checks.
- Four peaceful R6 village residents plus one skittish traveler with role labels, tunic/sleeve/trouser overlays, simple pathfinding wander behavior, and proximity conversations.
- M-key sandbox menu with an allowlist of physical props, server-computed placement, request throttling, per-player/global limits, owner-only cleanup, E-key pickup/drop, and versioned per-player DataStore save/restore.
- Left Shift sprint and C crouch routed through the player controller with R6 Motor6D pose handling.
- Structural checks for project configuration, service wiring, R6 characters, world generation, furnished cottages, peaceful civilians, sandbox limits, door interactions, and movement input.

## Remaining safe development work

- More detailed building interiors, usable containers, and furniture interactions.
- Additional peaceful NPC roles, schedules, local routines, and population management.
- Expanded non-combat sandbox interactions, inventory/storage behavior, and additional object manipulation tools.
- Additional world-building systems and safe environmental interactions.
- Shared-world state persistence and lifecycle, plus robust multiplayer state handling. Per-player sandbox prop persistence is implemented but not Studio-tested.
- Additional world regions, landmarks, polish, optimization, and original art/animation assets.
- Complete Roblox Studio visual, physics, network, DataStore, and performance verification.

Weapon-use and combat systems are not part of this development pass. Legacy military modules remain inactive and must not be treated as SWORDMASTERS gameplay.

## Verification boundary

GitHub Actions structural validation checks required files and source wiring. It does not compile or execute Luau, simulate Roblox physics, verify animations, or test multiplayer. Roblox Studio Play/Start Server tests, visual inspection, and performance profiling are still required before any release or fetch-ready handoff.
