# Vehicles and transport

## Battlefield fleet

Each team base receives two tactical jeeps, one military transport truck, one armored personnel carrier, one main battle tank, and one utility helicopter. Spawn transforms are authored as named pads beneath each base's `VehicleSpawnPads` folder; the server uses those pads and retains a safe apron-offset fallback.

The fleet is created by the server after the active map and bases exist. Every vehicle publishes its type, team, health, operational state, speed, seat capacity, and occupied-seat count as model attributes. The server owns vehicle physics and validates the player occupying the driver seat before accepting flight or turret input.

## Vehicle roles and controls

- **Jeep:** fast light transport with four seats, roll cage, headlights, mirrors, and bumper.
- **Truck:** slower six-seat logistics transport with cargo bed/rails and mirrors.
- **APC:** armored eight-seat transport with a rear ramp visual and dedicated passenger seats.
- **Tank:** tracked chassis with two crew seats and a camera-aimed traversing turret. The cannon is visual only; tank firing is not implemented.
- **Utility helicopter:** six-seat air transport with server-side lift, forward/yaw control, Q/Z altitude input, and an animated main rotor.

Approach a vehicle and use its proximity prompt to enter an available driver or passenger seat. WASD provides throttle/steering through the VehicleSeat; E or Space exits. Helicopter altitude uses Q/Z and the corresponding touch/gamepad actions. Tank turret yaw follows the seated driver's camera direction. The HUD shows vehicle speed, hull health, and occupied/capacity seats.

## Vehicle architecture

- `src/shared/Config/VehicleConfig.lua`: vehicle dimensions, class, health, speed, acceleration, reverse speed, braking, seats, and spawn offsets.
- `src/server/Services/VehicleService.lua`: construction, server-owned movement, prompts, seat accounting, validated input, fleet validation, AI driving, damage, repairs, and wreck state.
- `src/client/Controllers/VehicleController.lua`: seated HUD, helicopter controls, and tank turret aim requests.
- `src/server/Services/MapBuilder.lua`: base vehicle spawn pads and maintenance-facility markers.
- `src/server/Services/CombatService.lua`: routes bullet and explosive damage to vehicles.
- `src/server/Services/PlayerSystemsService.lua`: spawns match vehicles and assigns AI drivers during deployment.

## Handling, damage, and AI

Ground vehicles use server-applied acceleration, reverse limits, braking, steering, and health-based mobility degradation. Helicopters use a server-side lift force and vertical input; this is a basic arcade flight model, not a flight simulator. The helicopter main rotor rotates through a Motor6D.

Vehicle component damage multipliers distinguish the windshield, engine hood, lower hull, wheels, tank turret, and cannon. Damage creates smoke; severe damage limits mobility; destruction disables seats and prompts and leaves a burning wreck. Repair systems can restore non-destroyed vehicles.

One AI jeep driver per team receives a PathfindingService route toward the opposing base. The driver follows waypoints, steers around immediate obstacles, reverses when stuck, and attempts a new route after a prolonged stall. This remains a limited transport behavior, not a full tactical vehicle crew or combat-driving system.

Passenger seats expose team-validated entry prompts and update occupied-seat counts. The server fleet validator checks both teams' expected vehicle types, primary roots, and seat counts, publishing `OMW_VehicleFleetValidationPassed` and a diagnostic message.

## Bases and training

Each base has a named set of invisible vehicle spawn pads, a vehicle apron, a hangar marked for air service, and a garage door marked for ground-vehicle maintenance. The vehicle training course includes slalom markers and three ordered checkpoints. Driving the training jeep through all checkpoints advances the player's `VehicleTrainingCheckpoint` attribute from 0 through 3 and sets `VehicleTrainingComplete` after the final gate.

## Known limitations

- Tank turret rotation is implemented, but the cannon does not fire and has no ammunition/reload system.
- APC ramp geometry is static; no animated ramp or dedicated boarding animation exists.
- Helicopter flight remains simplified; no weapon systems, advanced aerodynamic model, or AI pilot is implemented.
- AI vehicle driving is currently limited to one jeep per team and does not provide full squad transport, combat maneuvers, or robust multi-vehicle coordination.
- Spawn pads and base facility markers are procedural blockout geometry, not finished art assets.
- Fleet validation is a structural runtime diagnostic, not a substitute for physical playtesting.

## Verification status

Source integration and GitHub structural checks are the available verification. Roblox Studio runtime testing has not been performed by the assistant. In Studio, verify spawn locations, seat entry/exit, all seat counts, driving/braking/collision, tank turret aim, helicopter lift/rotor, damage and repair, AI route/stuck recovery, training checkpoints, and server/client performance before treating these systems as runtime-verified.
