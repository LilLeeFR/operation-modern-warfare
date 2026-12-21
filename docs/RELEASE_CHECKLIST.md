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
- [ ] Test Conquest, Team Deathmatch, Domination, Headquarters, Frontline, and Hardpoint.
- [ ] Confirm Capture the Flag and Search & Destroy remain disabled until their full mechanics are finished.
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
- [ ] Test day/night transitions and all weather profiles.
- [ ] Test radio callouts and subtitles.
- [ ] Verify all meshes, textures, uniforms, animations, weapon effects, UI, and sounds.
- [ ] Confirm every third-party asset is properly licensed and documented; use original/licensed audio only.
- [ ] Test keyboard/mouse, Xbox controller, and touch controls on supported devices.
- [ ] Profile client FPS and server frame time with all 99 AI soldiers, vehicles, weather, destruction, and effects active.

## Persistence
- [ ] Verify player profile save/load across rejoin.
- [ ] Verify settings persist.
- [ ] Verify campaign wins, losses, points, and conquered countries persist.
- [ ] Test DataStore failures, retry behavior, and server shutdown saves.

## Release
- [ ] Resolve all Studio Output errors and warnings.
- [ ] Complete the full QA pass on the exact commit intended for release.
- [ ] Build and archive the release place file.
- [ ] Publish only after all blocking tests pass.
- [ ] Record the release version and commit SHA.
