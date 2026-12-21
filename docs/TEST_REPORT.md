# SWORDMASTERS Source Validation Report

**Date:** 2026-12-21  
**Branch:** `swordmasters/restart-foundation`  
**Validated branch head:** `1fcbbaa8f7746e58f18843fd7089e8d4cdb0488a`  
**Main branch at review:** `4c5b98962fe0d654ff120a629d53b8c54e2ac0b9`  
**GitHub Actions run:** `50920239827` — completed successfully

## Result

<badge>Structural validation passed</badge>

The automated workflow passed on the exact development branch head. The validation covers project configuration, required source files, bootstrap wiring, R6 project settings, world-generation checks, village and NPC checks, player limits, day/night service wiring, sandbox object validation, and persistence safeguards.

## Implemented source systems included in this pass

- R6 player lifecycle, character visuals, and quality checks.
- Seeded procedural world with four regions, water features, a road, village, and ruined fortress.
- Four furnished cottage blockouts, hinged doors with attached handles, and open/close chest lids.
- Four peaceful village residents and one skittish traveler, all using R6 rigs, with pathfinding and proximity conversations.
- Configurable 30-minute day/night cycle.
- M-key sandbox menu, server-allowlisted physical props, server-computed placement, owner-only pickup/drop, per-player/global limits, and owner-only cleanup.
- Versioned per-player prop save/restore with autosave, exit save, shutdown save, and input validation.
- Left Shift sprint, C crouch, M menu, E interactions, first-person cursor handling, and menu movement lock.
- Server-enforced maximum of four human players.

## Not tested in this environment

- Luau compilation or Roblox Studio execution.
- Actual character appearance, armor fit, and movement animation.
- Terrain rendering, collisions, pathfinding, and NPC movement.
- Hinge/door/chest physics and proximity-prompt behavior.
- DataStore availability, throttling, save/restore, and shutdown behavior in a published test place.
- Two-to-four-player multiplayer, network ownership, and performance.
- Custom uploaded armor FBX import. The FBX still needs to be imported/published in Roblox Studio and assigned a Roblox asset ID; the current procedural R6 armor remains the active visual fallback.

## Fetch-readiness decision

**Not fetch-ready as a finished game.** Passing CI confirms structural source checks only. The project still needs Studio runtime testing and further development of the remaining non-combat sandbox systems. Weapon-use and combat systems are outside this development pass.
