# OPERATION: MODERN WARFARE

An independent, browser-based, single-player military FPS with a detailed Roblox-inspired visual direction. This is **not** a Roblox Studio project. The game is built with Babylon.js, HTML, CSS and JavaScript.

## Current development milestone

The project follows the exact 100-stage roadmap in ten-stage batches. Batch 1 establishes the modular browser/engine foundation, input and camera architecture, player controller, articulated character construction, animation foundation, and automated integration checks.

The current foundation includes:
- Babylon.js WebGL rendering in a full-screen browser canvas.
- First-person camera with keyboard movement, mouse look, sprint and jump input.
- A procedural battlefield blockout with roads, cover, outposts, a watchtower, trees, crates and sandbag walls.
- A 50-allied / 50-opposing soldier formation (100 soldiers total).
- Separate soldier body parts, team uniforms, armor, helmets, boots, gloves and basic limb animation.
- Prototype target selection, movement and line-of-sight attacks for both teams.
- Basic hitscan interaction, headshot damage multiplier, health and elimination state, ammunition and reload.
- Player health, kill and objective HUD callbacks.
- Existing Xbox-compatible Gamepad API polling remains integrated; complete controller settings and remapping are later roadmap work.

This is a foundation prototype, not a claim that the complete 100-stage FPS is finished. Advanced coordinated AI, complete weapon families, detailed maps, destruction, vehicles, game modes, full controller configuration, progression, campaign and final compatibility QA remain scheduled for later batches.

## Run locally

Requirements: Node.js 20+ and an internet connection for the Babylon.js CDN runtime.

```sh
npm install
npm test
npm start
```

Open the local URL printed by the static server. On desktop, click **Deploy** to enter pointer lock and use WASD, mouse, Shift, Space and R. Xbox gamepad polling is available where the browser exposes a connected controller.

## Cloudflare

The repository uses the existing Cloudflare Worker named `operation-modern-warfare`. The `wrangler.jsonc` file configures static asset delivery from the repository root, matching the existing Workers Builds deployment command `npx wrangler deploy`.

The current Worker address is:

https://operation-modern-warfare.copsshow209.workers.dev

## Roadmap and quality policy

There are exactly 100 stages, completed in ten-stage batches. Each batch is checked and synchronized to GitHub and Cloudflare before development pauses for the user's `continue` instruction. Features are reported as implemented, tested, partially tested or blocked. Unverified capabilities are never described as complete.

## Asset licensing

The current foundation uses original procedural Babylon.js geometry and materials. External assets must be recorded with their source, creator and license before being added.
