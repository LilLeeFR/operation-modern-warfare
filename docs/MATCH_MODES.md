# Match modes and deployment

## Deployment flow
The main menu PLAY flow asks the player to select a game mode, battlefield map, country/faction, and team. The server validates every selection before setting the match state, spawning the player, creating AI, or spawning vehicles.

## Enabled modes

### Conquest
Three capture sectors are placed across the central battlefield. Friendly and enemy player/AI presence changes each sector's capture progress. Captured sectors generate points for their owner.

### Team Deathmatch
The two teams score from confirmed kills. The first team to the configured score limit wins; the match timer also ends the game and compares scores.

### Domination
Uses three simultaneously capturable control zones. Each owned zone adds points over time. This shares the capture-zone engine with Conquest, with a different duration and score limit.

### Headquarters
Three headquarters locations rotate as the active capture objective. Holding the active HQ generates points; the active location changes on a timed interval after control is established.

### Frontline
Three objectives are advanced in sequence. Capturing the active objective advances the frontline toward the next location.

### Hardpoint
The active control zone rotates on a timed interval. Only the active hardpoint generates score.

## Not yet enabled

### Capture the Flag
The mode definition and menu entry exist, but flag pickup, carrying, return, and capture rules are not implemented. The mode is disabled in the menu and rejected by the server until those rules are complete.

### Search & Destroy
The mode definition and menu entry exist, but bomb planting, defusing, round resets, and attacker/defender round logic are not implemented. The mode is disabled in the menu and rejected by the server until those rules are complete.

## Match lifecycle and scoring
The server owns the match timer, score, capture progress, objective ownership, and winner determination. Match state is sent to the client for the HUD. Reaching the score limit or running out of time ends the match. The result panel displays the winner/draw and score. Returning to the main menu clears the match AI, vehicles, objective markers, and match attributes.

Team Deathmatch kill points are recorded for confirmed opposing-team kills from both player combat and AI combat. Friendly kills do not award team score.

## Runtime verification
These modes have not yet been tested in Roblox Studio. Verify capture balance with 99 NPCs, objective movement, score limits, match timer, respawn handling, match-end cleanup, and menu return before release.


## Configuration diagnostics
At server startup, MatchService validates every enabled mode's duration, score limit, and objective count. It publishes `OMW_MatchConfigValid` and `OMW_EnabledModeCount`. `MatchService.GetSnapshot()` exposes a read-only diagnostic table of the active match's mode, active state, timer, team scores, and objective count for server-side QA.


## Dynamic battlefield events
Every few minutes during an active match, the server cycles through a supply drop, an opposing-team reinforcement wave, and a frontline/objective shift. Supply drops restore player health and fully resupply the currently equipped weapon. Reinforcement waves are capped by the AI configuration. Events are cancelled when the match ends or the player returns to the menu.
