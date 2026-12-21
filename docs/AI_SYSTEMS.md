# AI Systems

## Battlefield AI

The server creates 49 friendly AI soldiers and 50 enemy AI soldiers when a player deploys. The human player is additional, giving 100 combatants when all configured NPCs are alive.

### Implemented AI foundation
- Server-created NPC soldier models with team attributes, health, team-colored helmets, and overhead identification.
- Friendly and enemy NPCs detect opposing AI soldiers and the opposing human player within a configurable range, using a 150-degree forward field of view and raycast line-of-sight checks. Squad-shared sightings can still be acted on for a limited time after another member reports contact.
- Raycast line-of-sight checks gate attacks.
- PathfindingService movement follows the full waypoint sequence, detects blocked paths, and recalculates after destruction revisions; Humanoid:MoveTo remains the fallback when path computation fails.
- Friendly soldiers regroup toward the player when no target is visible.
- Defeated NPCs are replaced after a delay.
- Staggered thinking reduces synchronized decision spikes. The server records each AI think-cycle duration as `workspace` attribute `OMW_AIThinkCycleSeconds`.
- Deployment diagnostics verify the configured 49/50 team counts, total NPC count, live model roots and Humanoids, valid role/personality assignments, squad membership/team consistency, and exactly one leader per squad. Results are published through `OMW_AIDiagnosticPassed`, count/leader attributes, and a structured Output line.

### Squad coordination and roles
- Soldiers are grouped into seven-person squads and assigned a squad ID, leader flag, and role.
- Squad members share recently detected targets for a limited time, allowing a sighting to spread beyond the first observer.
- Friendly AI can be ordered to Follow, Hold, Defend, Attack, Regroup, Move, Support, Protect, Enter Vehicle, or Exit Vehicle through the in-match soldier panel. Follow/Regroup/Support/Protect use spaced formation slots around the player; Attack advances toward the nearest active hostile/neutral objective when no enemy is currently engaged; Hold/Defend/Move retain their assigned positions; vehicle orders call the vehicle service. The server validates match/team state and command names, and tactical radio acknowledgements confirm accepted orders.
- When line of sight is blocked, soldiers sample nearby positions and path toward a position screened by a collidable obstacle, providing a basic cover-seeking behavior.
- Medic-role AI searches for nearby injured friendly NPCs, moves toward them, and restores a configured amount of health when close enough.
- Engineer-role AI locates damaged friendly vehicles, moves to them, and repairs nearby vehicle health. Recon-role AI has extended detection range; Support-role AI has a modest firepower multiplier and can resupply the human player when reserve ammunition is low.
- Squad leaders and squad membership are recorded. A server-side commander scheduler assigns each living squad an active objective every 12 seconds, balancing squad assignments across objectives and preferring neutral/enemy-held objectives for attacks. When all active objectives are friendly-held, squads are distributed to defend them. Orders are stored on the squad and consumed by each member's normal movement/pathfinding logic; friendly order changes are reported over the tactical radio. Player-issued squad commands take precedence over the automated strategic objective order.

### Difficulty
The server supports Easy, Normal, Hard, Expert, and Adaptive profiles. Normal is the match default. Adaptive difficulty samples player health and team score differential every 20 seconds, computes a bounded performance pressure, and smoothly adjusts AI damage and detection within conservative limits. It does not alter hit accuracy. These profiles are available through the AI service API; full difficulty balance still requires playtesting.

### Remaining limitations
NPCs now use proportioned R15 humanoid rigs with welded helmet, plate-carrier, backpack, shoulder armor, team patch, and visible service-rifle components. Default Roblox R15 idle/walk/run animation tracks are attempted with a safe blockout fallback if rig creation fails. These are still not final authored uniform meshes, custom facial details, or bespoke combat animations. Advanced commander decision-making (reinforcement allocation, multi-objective threat evaluation, and coordinated multi-squad maneuvers), deeper personality-specific squad tactics, weapon-specific ballistics, and complete friendly-fire awareness remain incomplete. Pathfinding quality, 99-NPC performance, and all command/role behaviors require Roblox Studio runtime testing. Path waypoint progression and blocked-path recovery were corrected in the current code, but still need in-game confirmation. The automated deployment diagnostics are not a substitute for a complete 50-versus-50 live battle test.

## AI combat presentation update
Friendly and enemy AI shots now create short-lived replicated neon tracers from the soldier's weapon-hand area toward the target, with a brief muzzle flash. These effects are server-created so nearby clients can see AI combat activity. They are deliberately short-lived to bound instance count during large battles. This is visual feedback only; server-side line-of-sight and damage validation remain authoritative. Verify tracer visibility, direction, and effect load during a full 99-NPC Studio battle.
