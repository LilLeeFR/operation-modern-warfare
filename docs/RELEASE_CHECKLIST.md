# Release checklist

Do not publish a public release until every applicable item below has been verified in Roblox Studio.

## Project and deployment
- [ ] Open the latest `main` branch through Rojo 7.8.1 and confirm all source modules sync.
- [ ] Run `python3 scripts/validate_project.py` and confirm GitHub Actions passes on the exact release commit.
- [ ] Confirm the place is configured for R15 and maximum player count is one.
- [ ] Confirm Studio Access to API Services is enabled for persistence tests.
- [ ] Confirm the experience is private during testing and that no credentials/secrets are committed.

## Match and gameplay
- [ ] Complete a full 60-minute match and verify timer/score-limit match end and return-to-menu cleanup.
- [ ] Test Conquest, Team Deathmatch, Capture the Flag, Domination, Search & Destroy, Headquarters, Frontline, and Hardpoint.
- [ ] Verify country/faction selection, map selection, team selection, and loadout lock after deployment.
- [ ] Verify 49 friendly and 50 enemy AI spawn correctly, respawn, fight, capture objectives, and remain within performance budgets.
- [ ] Verify squad commands, medic behavior, cover seeking, difficulty profiles, and friendly-fire consequences.
- [ ] Verify player death camera, five-second respawn, ammo reset, and consumable reset.

## Vehicles and support
- [ ] Test every vehicle type, entry/exit, passenger seats, ground driving, helicopter lift/altitude, collision, damage, and wreck behavior.
- [ ] Test AI jeep drivers and vehicle training.
- [ ] Test artillery targeting, warning time, area damage, destruction, and friendly-fire effects.
- [ ] Test supply drops, resupply, reinforcement waves, and frontline shifts.

## Environment and presentation
- [ ] Test the full 30-minute day/night cycle, twilight lighting, all five weather profiles, storm lightning, fog visibility, and local weather particles.
- [ ] Test radio callouts/subtitles and verify tagged radio sounds route through the independent radio volume bus; add only original/licensed audio assets with documented sources.
- [ ] Verify campaign progression can record all twenty countries, not only a partial country list.
- [ ] Verify player and campaign DataStore save retries, failed-load protection, rejoin persistence, and shutdown behavior.
- [ ] Test settings panel scaling and every interaction on desktop, tablet, and phone viewport sizes.
- [ ] Inspect AI soldier proportions, every role-specific gear layout, friendly/enemy uniform colors, and idle/walk/run/jump/fall/weapon-ready animations in Roblox Studio.
- [ ] Inspect first-person weapon alignment for every weapon category, aim-down-sights alignment, muzzle flash placement, reload/magazine movement, sprint lowering, and camera sway.
- [ ] Inspect new building trim, sector signs, rooftop equipment, base props, vehicle details, headlight effects, and helicopter skids on every map theme.
- [ ] Navigate every main-menu, soldier-menu, gunsmith, and settings control using keyboard/mouse, touch, and Xbox GUI focus navigation.
- [ ] Physically test the full Xbox mapping: L3 sprint, B crouch/back/vehicle exit, RT fire, LT aim, X reload, Y gunsmith, View tactical map, R3 soldier menu, Start settings, D-pad consumables, RB/LB helicopter vertical controls, and analog vehicle steering.
- [ ] Verify all meshes, textures, uniforms, animations, weapon effects, UI, and sounds.
- [ ] Confirm every third-party asset is properly licensed and documented; use original/licensed audio only.
- [ ] Test keyboard/mouse, Xbox controller, and touch controls on supported devices.
- [ ] Profile client FPS and server frame time with all 99 AI soldiers, vehicles, weather, destruction, and support effects active; record MicroProfiler captures and confirm the 100-combatant target stays within the agreed budget.
- [ ] Confirm the performance HUD client/server FPS and server Healthy/Watch/Critical tier agree with MicroProfiler observations.

## Persistence
- [ ] Verify player profile save/load across rejoin.
- [ ] Verify settings persist.
- [ ] Verify campaign wins, losses, points, and conquered countries persist.
- [ ] Test DataStore failures, retry behavior, and server shutdown saves.

## Release
- [ ] Resolve all Studio Output errors and warnings.
- [ ] Complete the full QA pass on the exact commit intended for release.
- [ ] Verify GitHub Actions structural validation on the exact release commit and separately complete every Roblox Studio runtime test above.
- [ ] Keep the experience private until all blocking runtime, device, persistence, performance, and asset-license checks pass.
- [ ] Build and archive the release place file.
- [ ] Publish only after all blocking tests pass.
- [ ] Record the release version and commit SHA.
