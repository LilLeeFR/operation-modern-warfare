# AI Systems

## Initial battlefield AI implementation

The server creates 49 friendly AI soldiers and 50 enemy AI soldiers when a player deploys. The human player is additional, giving a 100-combatant match when all configured NPCs are alive.

### Implemented foundations
- Server-created NPC soldier models with team attributes, health, team-colored helmets, and overhead identification.
- Friendly and enemy teams identify nearby opposing AI soldiers and the opposing human player.
- Detection uses a configurable range.
- NPCs use Roblox PathfindingService to move toward targets and fall back to Humanoid:MoveTo when path computation fails.
- Combat requires a raycast line of sight and applies server-side damage on a configurable fire interval.
- Friendly soldiers regroup toward the player when they have no visible opponent.
- Defeated AI soldiers are replaced after a delay.
- AI thinking is staggered to avoid launching all agent decisions simultaneously.

### Current limitations
This is the first functional AI layer, not the finished squad system. NPCs currently use welded blockout bodies, not final soldier rigs or authored animations. Weapon-specific ballistics, cover selection, suppression, medic/engineer roles, squad leaders, tactical commands, communication, adaptive difficulty, and full battle balancing remain to be implemented. Pathfinding and 99-NPC performance must be tested in Roblox Studio before treating this system as production-ready.

### Configuration
Tune counts, detection, movement, health, attack cadence, and spawn radius in `src/shared/Config/AIConfig.lua`.
