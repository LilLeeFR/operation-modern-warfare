# Owner-authored R6 Knight Armor Import

This project uses the owner's Blender-created knight armor, not a Creator Store substitute.

## Supplied source assets
- The user's corrected Blender generator is `roblox_knight_armor_v2_checked.py`; it saves `RobloxKnight_R6_Armor.blend` and exports `RobloxKnight_R6_Armor.fbx` beside the saved Blender project.
- Windows may append a duplicate suffix such as `(1)` when another file with the same name already exists. Use the actual FBX produced by the user's Blender run.
- The user's supplied model summary describes 17 meshes grouped as `Head`, `Torso`, `LeftArm`, `RightArm`, `Hips`, `HipScabbard`, and `BackScabbard`. The binary FBX itself has not been independently inspected in this development session.

## Import into the existing SWORDMASTERS place
1. In Roblox Studio, open the existing SWORDMASTERS place connected to the `swordmasters/restart-foundation` Rojo project.
2. Use **File → Import 3D** and select the supplied `RobloxKnight_R6_Armor(1).fbx`.
3. Inspect the preview for orientation, scale, missing materials, and separate armor pieces. Keep the original mesh proportions; do not replace the model with Toolbox armor.
4. Import the model, then place the resulting Model under **ServerStorage**.
5. Rename that Model exactly `SWORDMASTERS_R6_KnightArmorTemplate`.
6. Ensure the imported armor consists of separate mesh/BaseParts for the helmet, torso, arms, and legs where the source provides them. Keep the model's pivot centered on the armor's overall bounds.
7. Save the place. The R6 appearance pipeline checks for this exact ServerStorage model and attaches the named mesh groups to their intended R6 body segments using non-colliding, massless WeldConstraints:
   - `Head_*` → `Head`
   - `Torso_*`, `Hips_*`, `HipScabbard_*`, `BackScabbard_*` → `Torso`
   - `LeftArm_*` → `Left Arm`
   - `RightArm_*` → `Right Arm`
8. Press Play. Inspect front/back/side views, walk, sprint, crouch, jump, and respawn. Confirm no armor piece blocks movement or separates from the correct body segment.

## Runtime behavior
- If the named owner-authored model is present, it is preferred and applied to R6 characters. The loader uses the Blender generator's mesh-name prefixes rather than guessing a body part from each mesh's nearest center.
- If it is absent, the existing procedural armor remains as a temporary compatibility fallback and a warning is written to Output. That fallback is not a replacement for the owner's model.
- The source FBX is not automatically converted into a Roblox asset ID by Rojo. Studio import and saving the model into ServerStorage is a required one-time asset step.
- No third-party armor asset ID is used by this R6 pipeline.

## Fit corrections
If the imported model is rotated or offset in the Studio preview, correct the source import orientation/pivot in the imported model before naming it. Do not stretch X/Y/Z independently; the runtime uses one uniform scale factor to preserve the authored armor proportions.
