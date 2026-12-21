# Visual Quality and Controller Upgrade — 0.7.0-alpha

This is a visual-presentation and usability pass over the existing Roblox project. It does not replace maps, weapons, AI, vehicles, progression, or match systems.

## Soldier presentation and animation

- AI soldiers continue to use proportioned R15 rigs, now with four varied friendly uniform palettes and four hostile palettes.
- Added layered tactical equipment: helmet goggles/NVG mount, comms headset, plate details, magazine and utility pouches, knee pads, boots, gloves, and role-specific medic/engineer/support/recon equipment.
- Added jump and fall state animations, speed-aware idle/walk/run blending, a weapon-ready pose when an AI has line of sight, and animation cleanup on death.
- AI combat presentation now smooths facing turns and includes occasional tactical lateral movement rather than remaining completely stationary while firing.
- The R15 blockout fallback remains if Roblox cannot generate an R15 model. The new gear is procedural Roblox geometry, not a custom skinned soldier mesh or authored uniform texture set.

## First-person weapon presentation

- Added visible first-person sleeves and gloves, additional receiver/rail/trigger/stock detail, and smoother equip transitions.
- Added camera-relative sway, movement bob, sprint lowering, crouch offset, aim-down-sights blending, reduced aim sway, and aim FOV changes.
- Reloads now animate the weapon and magazine; firing now triggers a short local muzzle flash and light in addition to recoil and the existing tracer.
- The player R15 character also receives layered goggles/comms, belt pouches, shoulder straps, knee pads, boots, gloves, a faction shoulder patch, and a procedural slung service rifle for third-person presentation.
- Player crouch and sprint now blend procedural R15 torso, shoulder, hip, knee, and ankle poses on the local character; stance is reset cleanly for menus and vehicle entry.
- These are procedural viewmodel/character details and use standard Roblox animation assets. Authored weapon models, hand IK, bespoke reload/locomotion animation packs, and licensed weapon audio are still outstanding.

## Battlefield and vehicle detail

- Generated buildings now include corner trim, sector signs, roof edges, rooftop HVAC/vents, and warm exterior security lights.
- Bases now include sandbag cover, supply crates, fuel drums, and a radio mast. These props were moved away from named vehicle spawn pads.
- Vehicles now have extra grilles, lights, side glass, handles, faction markings, wheel rims/hubs, and helicopter landing skids. Visual-only details are excluded from query hits so they do not interfere with weapon raycasts.
- Lighting now adds restrained bloom and sun rays, softer shadows, and environment diffuse/specular contribution on top of the existing day/night color grading.

## Menus and input

- Main menu buttons have a more consistent tactical visual style, hover/selection feedback, and controller focus navigation. The main menu remains exactly PLAY, LOADOUT, and ABOUT.
- The soldier command center is reorganized into PROFILE, LOADOUT, INVENTORY, SQUAD, and TRAINING tabs.
- Settings, gunsmith, match-result, and main-menu buttons now provide stronger visual/focus feedback and responsive sizing where supported.
- Player crouch now lowers the Humanoid hip height and camera offset rather than only reducing walk speed.
- Xbox infantry mapping: L3 sprint, B crouch/back, RT fire, LT aim, X reload, Y gunsmith, View/Select tactical map, R3 soldier command center, Start settings, and D-pad consumables (up medkit, right armor plate, down ammo crate, left smoke grenade). A remains Roblox jump.
- Vehicle mapping: left stick drives/flys through Roblox vehicle-seat controls, right stick aims the tank turret/camera, B exits, and RB/LB control helicopter vertical movement.
- Context-sensitive menu/vehicle actions use explicit action priorities so B closes the active panel or exits a vehicle before falling back to crouch.

## Verification boundaries

The repository's Python validator checks that these systems remain wired into the source. GitHub structural validation is not Luau static analysis and does not prove that animations load, meshes look correct, gamepad focus behaves as intended, vehicles drive correctly, or the 99-AI match remains performant. Those require Roblox Studio runtime testing on desktop and a physical Xbox controller. No custom licensed animation, mesh, texture, or audio asset IDs were invented or added.
