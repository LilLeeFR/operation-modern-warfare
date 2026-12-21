# SWORDMASTERS character pipeline

## Random human player characters
Players do not spawn with their personal Roblox avatar. Automatic default spawning is disabled. The Roblox experience's Avatar Type must be set to R6 in Roblox Studio. This is an experience-level setting and is not serialized as a `StarterPlayer.CharacterRigType` property by Rojo; the shared `GameConfig` independently requires `Enum.HumanoidRigType.R6`. Each spawn creates a fresh HumanoidDescription with a randomized natural skin tone and dark medieval cloth/trouser colors, then loads it through the normal player character pipeline. The generated character therefore uses Roblox's native classic six-part R6 body rather than an R15 bundle or a personal avatar. The same pipeline is used after death, and PlayerLifecycleService places each new character at the dedicated world spawn after world generation.

R6 has one Torso, one part per arm, and one part per leg; it does not expose R15 scale values or separate elbow, wrist, knee, ankle, hand, and foot body segments. The character appearance pipeline therefore avoids applying R15 scale values and builds armor around the six classic body parts. Randomized skin tone remains on the head, while torso, arms, and legs use dark medieval underlayer colors. The system does not copy a player's personal avatar accessories.

## Armor construction
The default Knight profile builds an original plate design around the six classic R6 body parts. Padded gambeson cloth, dark trousers, leather gloves and boots sit beneath the welded armor. Armor dimensions and offsets are calculated from each generated body-part size. The cuirass uses a fitted chest plate with restrained raised contours, side plates, a backplate and overlapping faulds. Front-facing vambraces, cuisses and greaves are fitted to each limb segment. The design avoids full-length metal tubes and oversized spherical chest shells; plate surfaces use compact block geometry with layered trim so the silhouette stays close to the avatar instead of ballooning outward. The character generator now uses a consistent full-body R6-compatible profile with only small height variation, so armor sizing is predictable. Covered torso, arm, hand, leg, and foot body segments are recolored to dark gambeson/trouser tones beneath the armor while the randomized face skin tone remains intact; enlarged cloth shells overlap at joints to reduce visible skin gaps. Steel pieces use a darker gunmetal palette and very low reflectance to avoid the bright plastic-white appearance. The set includes:
- Sculpted-looking chest and back plates, raised breastplate ridge, gorget, and overlapping front/back faulds.
- Layered pauldrons with upper rims, upper-arm straps, vambraces, raised vambrace ridges, wrist rims, and gauntlet plates.
- Separate thigh cuisses, raised greave ridges, knee cops, greave straps, and sabatons.
- A head-sized helmet shell, brow, face visor, narrow eye slit, chin plate, cheek guards, neck guard, rivets, and crest.
- Steel, shadowed steel, bright edge highlights, and leather-colored fabric straps.

Every armor and clothing shell is massless, non-collidable, non-touchable, non-queryable, and welded to its corresponding R6 body part. R6 arm and leg plates are grouped along each single limb part because the classic rig has no separate forearm, hand, thigh, shin, or foot segments. Character QA checks the torso tunic, sleeves, trousers, gloves, boots, and armor components. This avoids armor pieces interfering with character movement or physics. The geometry is procedurally assembled from smooth Roblox Parts with body-relative rounded shells and layered trim; it is an original SWORDMASTERS design, not a ripped Creator Store or Dark Souls asset, and it is not a custom sculpted mesh or PBR-textured asset pack. Runtime checks now compare the helmet shell against the generated Head dimensions and validate representative limb coverage. Exact visual fit, clipping, silhouette, and movement clearance still require Roblox Studio inspection and adjustment.

## NPC rig compatibility boundary

The current SWORDMASTERS server bootstrap does not yet start a medieval NPC factory. The legacy military AI module in this repository is not part of the SWORDMASTERS bootstrap and is not the NPC system described by the master specification. When the medieval NPC stages are implemented, their character factory must explicitly create R6 humanoid models, use the same R6 armor/appearance conventions where appropriate, and pass the R6 character quality checks. No NPC runtime conversion is claimed at this stage.

## Imported armor asset boundary

The developer-supplied FBX is not automatically a Roblox asset. It must be imported and published through Roblox Studio before a Roblox asset identifier exists. The current mesh adapter has R6 body-part mapping, but it still points to its prior third-party source and is not initialized by the SWORDMASTERS bootstrap. It must not be described as using the supplied FBX until the imported asset identifier is configured and its permissions, geometry, and fit are checked in Studio.

## Visual profiles
CharacterVisualConfig retains Wanderer, Guard, Knight, and Legendary armor palettes and body-shape profiles. The player default remains Knight armor. Randomized skin colors from the HumanoidDescription are preserved instead of being overwritten by a fixed character skin color. Weapon grip, back-carry, and hip-carry attachment points remain available.

## Ragdoll API
The server-side RagdollService.SetRagdoll(character, true) temporarily replaces non-root Motor6D articulation with constrained joints, enables collision on direct R6 body parts while ragdolled, and places the Humanoid in Physics/PlatformStand. Call with false to restore the original Motor6D enabled states, body-part collision flags, AutoRotate, and PlatformStand state, then remove temporary attachments and constraints. Repeated enable calls are idempotent. The service is not exposed to clients and is not yet wired to combat/death events; those systems are scheduled for later roadmap phases.

## Animation
Roblox's native R6 animation system and default character animation script remain the baseline. The client AnimationController ensures an Animator exists for the local character. Custom animation tracks and asset IDs are not fabricated; combat and NPC-specific animation integration remains in later roadmap stages.

## Studio QA
Verify multiple respawns produce different human-like R6 appearances, verify the personal avatar is not loaded, and inspect armor alignment from front, side, and back. Check that shoulder, elbow, wrist, hip, knee, and ankle joints remain clear during movement and jumping. Verify the helmet eye slit is visible and the armor does not clip through the head or body. Test ragdoll/restore on a disposable test rig. Source-level validation cannot replace these Studio runtime and visual checks.


## Visual correction after Studio inspection

The first imported Creator Store armor attempt produced a visibly oversized, mismatched white silhouette on the Robloxian 2.0 body. It is now disabled in the active character pipeline. The active design uses only body-relative SWORDMASTERS armor pieces, a darker gunmetal palette, reduced reflectance, flatter fitted plates, and smaller shoulder caps. The unused adapter source remains in the repository for reference but is not loaded or applied. Studio inspection is still required to confirm the revised silhouette and adjust any remaining offsets.


## Reference-inspired mesh armor rebuild

The active Knight appearance now uses a sanitized, free Creator Store mesh armor model (asset ID 125699725030648) instead of the previous procedural metal block/sphere plate assembly. The mesh loader copies only BasePart geometry and approved visual descendants, strips scripts and unrelated instances, caches the safe template in ServerStorage, and fits the pieces to the R6 body with a single uniform scale to preserve authored proportions. Each fitted piece is welded to the nearest R15 body segment and is non-collidable, non-touchable, non-queryable, and massless. The player remains covered by dark gambeson, trousers, gloves, and boots beneath the mesh armor.

The asset is third-party and its exact mesh hierarchy and visual fit cannot be confirmed by source validation alone. If Roblox blocks the asset, if the asset's model bounds include unrelated geometry, or if its authored proportions do not match Robloxian 2.0, the runtime warning and character QA flag will identify the failure; the final front/side/back silhouette and movement clearance still require a Studio Play test. The mesh adapter deliberately avoids independent X/Y/Z stretching because that distorted the previous imported armor.


## R6 conversion status

The active player character pipeline, procedural knight armor, runtime character validator, weapon grip/back/hip attachment mapping, and optional mesh armor fitter now target R6. The existing detailed R15 armor builder remains in the source as a compatibility fallback, but the configured SWORDMASTERS experience is R6. Ragdoll constraints are built from the rig's actual Motor6D joints and therefore use the R6 joint layout without hard-coded R15 limb names. The imported FBX supplied by the developer is not yet a Roblox asset ID; it must be imported through Roblox Studio and its resulting asset ID/permissions verified before the mesh armor loader can use it. Source validation does not prove the imported model's fit or appearance.

## Mesh asset access correction

A previous experimental mesh-armor loader referenced a Creator Store asset that Roblox denied this experience permission to load. That inaccessible asset is no longer part of the active character appearance pipeline. The active pipeline has been restored to the repository's fitted, welded procedural knight armor and its matching runtime character checks. This prevents the denied third-party asset from leaving the character in underclothing alone. The procedural appearance is a recovery baseline, not a claim that the reference-photo mesh quality has been achieved; a verified, accessible authored mesh asset or custom uploaded mesh is still needed for that level of sculpted detail.


## Dark steel knight silhouette refinement

The current procedural fallback has been revised to avoid the bright blue-white, inflated chest and full-length metal tube silhouette seen in the Studio screenshot. The active knight palette is neutral charcoal steel, dark brown-black gambeson and dark trousers. The chest now uses one restrained fitted cuirass face rather than two prominent rounded pectoral domes; arm and leg protection is built from separate front plates over cloth instead of full metal cylinders. Shoulder caps and knee cops are reduced. A long dark front/back tabard with gold edge strips and two leather belt pouches has been added, and the great-helm faceplate has ventilation perforations beneath the eye slit.

This is a source-level improvement to the existing procedural fallback, not a custom sculpted mesh replacement. The precise appearance, movement clearance, and tabard placement must still be checked in Roblox Studio. A close match to the supplied reference image requires authored mesh assets with verified experience permissions.
