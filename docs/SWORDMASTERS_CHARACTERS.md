# SWORDMASTERS character pipeline

## Random human player characters
Players do not spawn with their personal Roblox avatar. Automatic default spawning is disabled. The server retrieves the official Robloxian 2.0 bundle (bundle ID 311) through AssetService, finds its bundled UserOutfit, and obtains the corresponding HumanoidDescription through Players:GetHumanoidDescriptionFromOutfitIdAsync. Each spawn clones that description, preserving the actual Robloxian 2.0 body-part meshes, then randomizes natural skin tone and applies dark medieval underlayer colors. The pipeline explicitly avoids substituting a generic R15 body if the bundle lookup fails; it logs the failure and retries. The same pipeline is used after death, so each life receives a newly randomized Robloxian 2.0 character. The world spawn remains controlled by PlayerLifecycleService after world generation.

The Robloxian 2.0 body mesh identity is retained while the scale values stay close to the bundle's standard proportions. BodyTypeScale and ProportionScale are kept at zero rather than using Rthro-style scaling. The head retains a full size for helmet fitting. Torso and limb base colors are set to dark medieval cloth tones so small seam gaps do not expose bright skin; procedural gambeson, trousers, gloves, and boots are built over the body. The system does not copy a player's real-world identity or personal avatar accessories.

## Armor construction
The default Knight profile now builds an original, upgraded plate design around the actual Robloxian 2.0 R15 body segments. Padded gambeson cloth, dark trousers, leather gloves and boots sit beneath the welded armor. Armor dimensions and offsets are calculated from each generated body-part size instead of assuming one fixed avatar scale. The cuirass now has paired rounded pectoral domes, a raised sternum ridge, curved side shells and rounded overlapping faulds; curved vambraces, elbow cops, cuisses and greaves replace several flat front-facing plates. Rounded shell layers cover the upper arms, forearms, thighs, shins, hands, feet, and helmet base, while shaped front/back plates and raised trim provide the visible knight silhouette. The character generator now uses a consistent full-body R15 proportion profile with only small height variation, so armor sizing is predictable. Covered torso, arm, hand, leg, and foot body segments are recolored to dark gambeson/trouser tones beneath the armor while the randomized face skin tone remains intact; enlarged cloth shells overlap at joints to reduce visible skin gaps. Steel pieces use smooth surfaces with a restrained metallic reflectance for a cleaner polished finish. The set includes:
- Sculpted-looking chest and back plates, raised breastplate ridge, gorget, and overlapping front/back faulds.
- Layered pauldrons with upper rims, upper-arm straps, vambraces, raised vambrace ridges, wrist rims, and gauntlet plates.
- Separate thigh cuisses, raised greave ridges, knee cops, greave straps, and sabatons.
- A head-sized helmet shell, brow, face visor, narrow eye slit, chin plate, cheek guards, neck guard, rivets, and crest.
- Steel, shadowed steel, bright edge highlights, and leather-colored fabric straps.

Every armor and clothing shell is massless, non-collidable, non-touchable, non-queryable, and welded to its corresponding R15 body part. Character QA checks the torso tunic, sleeves, trousers, gloves, boots, and armor components. This avoids armor pieces interfering with character movement or physics. The geometry is procedurally assembled from smooth Roblox Parts with body-relative rounded shells and layered trim; it is an original SWORDMASTERS design, not a ripped Creator Store or Dark Souls asset, and it is not a custom sculpted mesh or PBR-textured asset pack. Runtime checks now compare the helmet shell against the generated Head dimensions and validate representative limb coverage. Exact visual fit, clipping, silhouette, and movement clearance still require Roblox Studio inspection and adjustment.

## Visual profiles
CharacterVisualConfig retains Wanderer, Guard, Knight, and Legendary armor palettes and body-shape profiles. The player default remains Knight armor. Randomized skin colors from the HumanoidDescription are preserved instead of being overwritten by a fixed character skin color. Weapon grip, back-carry, and hip-carry attachment points remain available.

## Ragdoll API
The server-side RagdollService.SetRagdoll(character, true) temporarily replaces non-root Motor6D articulation with constrained joints, enables collision on direct R15 body parts while ragdolled, and places the Humanoid in Physics/PlatformStand. Call with false to restore the original Motor6D enabled states, body-part collision flags, AutoRotate, and PlatformStand state, then remove temporary attachments and constraints. Repeated enable calls are idempotent. The service is not exposed to clients and is not yet wired to combat/death events; those systems are scheduled for later roadmap phases.

## Animation
Roblox's R15 animation system and default character animation script remain the baseline. The client AnimationController ensures an Animator exists for the local character. Custom animation tracks and asset IDs are not fabricated; combat and NPC-specific animation integration remains in later roadmap stages.

## Studio QA
Verify multiple respawns produce different human-like R15 appearances, verify the personal avatar is not loaded, and inspect armor alignment from front, side, and back. Check that shoulder, elbow, wrist, hip, knee, and ankle joints remain clear during movement and jumping. Verify the helmet eye slit is visible and the armor does not clip through the head or body. Test ragdoll/restore on a disposable test rig. Source-level validation cannot replace these Studio runtime and visual checks.


## Imported mesh armor adapter (Batch 3 visual-quality follow-up)

The character appearance pipeline now attempts to load the free Creator Store model **European Warrior (Medieval Armor)** (asset 440469579) through `AssetService:LoadAssetAsync`. This requires **Experience Settings → Security → Allow Loading Third Party Assets**.

Security and compatibility behavior:
- The imported source model is treated as untrusted geometry. The loader copies only BasePart geometry, excludes named weapon/preview objects and geometry nested in Tools, and destroys the original loaded model.
- No Script, LocalScript, ModuleScript, Tool, or other source instance is copied into the character. The loaded model is sandboxed by Roblox as an additional safeguard.
- Imported geometry is cached in ServerStorage, scaled against the actual character bounds, and welded to the nearest R15 body segment so it can follow limb articulation.
- If the asset cannot load, has too little usable geometry, or cannot map across enough body segments, the existing procedural armor remains active. The server logs a warning rather than preventing the player from spawning.
- Runtime attributes `SwordmastersMeshArmorApplied` and `SwordmastersMeshArmorPieceCount` report whether mesh geometry was successfully fitted.

Important verification limits:
- Automated repository validation can verify the integration's source structure, not the actual appearance or fit of a Creator Store model.
- The imported asset's precise mesh layout, proportions, and visual result still require a Roblox Studio Play test. Do not treat the mesh armor as visually approved until the character has been inspected in Studio.
