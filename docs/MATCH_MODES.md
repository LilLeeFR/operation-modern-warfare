# Match modes, factions, and deployment

## Deployment and faction selection

The PLAY flow lets the player choose one of twenty national factions, one of six described maps, one of eight enabled modes, and a team side. In this single-human experience, the map ballot is the player's own map selection rather than a multiplayer vote. The server validates all selections before starting the match.

The selected nation is assigned to the player's chosen side; the opposing nation is selected from the campaign order. Both base flags, base faction attributes, AI soldier insignia, player attributes, match HUD, and end-of-match report receive the selected faction identity. Friendly/enemy combat teams remain separate from country identity so blue/red team rules remain consistent.

## Enabled game modes

### Conquest

Three capture sectors are placed between the two base positions on the selected battlefield. All three are active simultaneously. Friendly and enemy player/AI presence changes capture progress; each owned sector generates one point per second.

### Team Deathmatch

The two teams score from confirmed opposing-team kills. Player combat and AI combat both report kills to the server match service. Friendly kills do not award points. The first team to the configured score limit wins; the match timer also ends the game and compares scores.

### Domination

Three control zones are active simultaneously. A team earns one point per second only while it controls a majority of the zones, rather than receiving a separate point for each individual zone.

### Headquarters

Three HQ locations are available, but only one is active at a time. Holding the active HQ generates points. The next location rotates after the current location has been captured and its rotation interval has elapsed.

### Frontline

The three sectors are arranged between the bases and ordered from the selected player's side toward the opposing base. Only the active sector can be captured. Capturing it advances the frontline; an opposing capture pushes it back. Completing a full push awards a point and resets the sectors for another push.

### Hardpoint

Only one control zone is active at a time. The active hardpoint rotates on a timed interval, and only its owner scores while it is active.

### Capture the Flag

Each team has a base flag. Players can take the opposing flag and carry it toward their own base. A capture scores only while the carrier's own flag is at home. A teammate can touch their own base flag to return it while an enemy is carrying it. A carried flag returns when its carrier is eliminated or leaves the match.

### Search & Destroy

Attacker and defender roles alternate between rounds. Attackers plant at the defending base; defenders hold the defuse prompt to disarm the device. Defusing requires a five-second hold. The bomb detonates after its timer if not defused, while an unplanted round ends in a defender win when its timer expires. When the player is defending, the opposing AI side automatically plants after the opening window; when the player attacks, planting is player-prompt driven.

## Match lifecycle and presentation

The server owns match timers, score, capture progress, objective ownership, flag state, bomb state, and winner determination. It sends objective world positions and base positions to the client. The HUD shows the selected factions, score, mode, timer, objective status, and radio subtitles.

The tactical map can be toggled with M, the controller View/Select button, or the on-screen map button. It plots the two bases, objective locations and ownership, and the player's position. It does not reveal unobserved enemy positions.

A match ends when a score limit is reached or the timer expires. The result panel identifies the winning faction, map, mode, score, and reason. Returning to the main menu clears match AI, vehicles, objective markers, and match attributes.

## Death and respawn

During an active match, the client displays a scripted death camera, red vignette, blur, and five-second countdown. The server then reloads the character and returns them to their team's base spawn. Respawn is cancelled if the match ends or the player leaves before the timer completes. Training respawn behavior is separate.

## Runtime verification

These systems have source-level integration and structural checks, but have not been tested in Roblox Studio by the assistant. Verify all twenty country choices, map generation for all six maps, faction visuals, all eight mode rules, capture balance with 99 AI soldiers, CTF return/capture conditions, S&D plant/defuse timing, Frontline direction for both sides, tactical-map placement, five-second respawn, match-end cleanup, and menu return. Objective balance, UI scale, and runtime performance still require Studio playtesting.
