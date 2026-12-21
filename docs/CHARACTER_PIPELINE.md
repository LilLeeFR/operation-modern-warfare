# Character Graphics and Rig Pipeline

This batch adds a server-owned R15 appearance pass, military gear geometry, named weapon mount attachments, death ragdoll constraints, client animation-track management, and structural character QA.

## Current implementation
- R15 remains the required Roblox rig. Roblox avatar scaling is not forcibly overwritten, so supported avatar scaling remains intact.
- BodyColors establish the initial olive uniform palette. Helmet, vest, shoulder pieces, magazine pouches, and backpack are separate welded cosmetic parts.
- Gear is non-colliding, non-touching, non-queryable, and massless by default to avoid disturbing movement and first-person camera behavior.
- Named Attachments (WeaponGrip, WeaponBack, shoulder mounts, and radio mount) provide stable future equipment connection points.
- On Humanoid death, Motor6D joints are replaced with constrained ragdoll joints. This is a foundation, not a final authored death-animation package.
- Roblox's default Animate character script remains responsible for default locomotion until original animation assets and IDs are supplied. The client animation controller supports named custom tracks without inventing asset IDs.

## Asset requirements
No third-party mesh, texture, clothing template, or animation asset IDs were fabricated. The current equipment is assembled from Roblox Parts and materials. Replace or supplement these procedural pieces with licensed meshes, SurfaceAppearance maps, and owned animation assets in later art passes.

## Studio verification checklist
1. Connect Rojo and confirm new modules appear under Server/Services and Shared/Config.
2. Press Play and inspect the character for helmet, vest, shoulder pieces, pouches, and backpack.
3. Confirm movement, sprint, crouch, and first-person camera still behave as in Batch 1.
4. In a temporary Studio test, set the local Humanoid health to zero and inspect the death ragdoll.
5. Inspect Output for errors and confirm character respawn recreates gear and attachments.

This checklist requires the user's Roblox Studio session. Repository checks do not prove visual quality, ragdoll physics, animation playback, or device performance.
