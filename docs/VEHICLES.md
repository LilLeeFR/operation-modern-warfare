# Vehicles and transport

## Spawned battlefield vehicles
Each team base receives:
- Two tactical jeeps
- One military transport truck
- One armored personnel carrier
- One main battle tank
- One utility helicopter

The map's military bases provide the apron, hangar/garage, and helipad geometry used by the vehicle deployment system. Vehicles are recreated after the selected map is generated for a match.

## Controls
- Approach a team vehicle and use its proximity prompt to enter the driver or passenger seat.
- WASD controls ground driving and helicopter forward/yaw input through the VehicleSeat.
- Space exits the standard vehicle seat; E also exits through the vehicle controller.
- Helicopter altitude: Q ascends and Z descends.
- The vehicle HUD displays vehicle type and current speed.

## Architecture
- `src/shared/Config/VehicleConfig.lua`: vehicle health, speed, acceleration, turn rate, size, seat count, and spawn offsets.
- `src/server/Services/VehicleService.lua`: vehicle construction, server-owned movement, seat prompts, AI jeep drivers, damage, and wreck state.
- `src/client/Controllers/VehicleController.lua`: seated-state HUD and helicopter altitude input.
- `src/server/Services/CombatService.lua`: routes bullet and explosive damage to vehicles.
- `src/server/Services/PlayerSystemsService.lua`: spawns vehicles and assigns AI drivers during deployment.

## Current behavior and limits
Jeeps, trucks, APCs, tanks, and utility helicopters are spawned for both teams. Land vehicles use server-applied acceleration, steering, and speed limits. Helicopters use a server-side lift force and vertical input. Vehicles have health; damaged vehicles emit smoke, and destroyed vehicles disable seats/prompts and remain as wrecks. Passenger seats are available for configured transport capacity. One AI jeep driver per team is assigned to drive toward the opposing base.

Tank turrets and cannon are visual only; there is no tank weapon system yet. APC rear ramps and helicopter rotors are static. Helicopter flight is a basic vertical/forward/yaw model, not a full flight simulator. Fighter jets are configured but not spawned. AI vehicle navigation is direct steering without obstacle-aware path planning or stuck recovery.

## Verification
The vehicle code has not yet been run in Roblox Studio. Verify vehicle entry/exit, seat occupancy, steering, acceleration, helicopter lift and altitude, passenger capacity, collision behavior, damage, AI drivers, and performance in Studio before treating vehicles as runtime-verified.


## Vehicle training
The pre-match soldier training panel includes a vehicle handling course. It creates a dedicated training jeep, eight slalom markers and three checkpoint gates. Returning from training removes the training jeep and restores the saved player position. Training vehicles are only enterable while the player has the server-side `InTraining` state.
