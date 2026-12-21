# SWORDMASTERS character pipeline

## R15 rig standard
Player and humanoid NPC presentation is based on Roblox R15 rigs. The runtime visual service checks the rig type and waits for UpperTorso before applying attachment-based armor. It refuses to silently apply R15 offsets to an incompatible rig.

## Visual profiles
`CharacterVisualConfig` defines body proportions, body colors, armor families, and material palettes for Wanderer, Guard, Knight, and Legendary profiles. The server applies the Knight profile on player character spawn by default, with the Guard, Wanderer, and Legendary profiles available for later character/NPC configuration. NPC systems can call `CharacterVisualService.ApplyProfile(model, "Guard")`, `"Knight"`, or `"Legendary"` when those NPCs are introduced.

The current armor geometry is built from Roblox instances and standard/custom R15 accessory attachment points. Each profile now receives a chest piece, paired shoulder plates, a waist belt, and paired forearm bracers. Guard, Knight, and Legendary profiles also receive a simple metallic helmet accessory. Profile changes remove and replace SWORDMASTERS-generated accessories while preserving unrelated player accessories. These additions create a more complete armor silhouette, but remain procedural block-based geometry—not bespoke high-detail meshes, layered clothing, texture maps, or custom animation assets. They require Studio visual review and likely proportion/offset tuning before they can be called finished.

## Ragdoll API
The server-side `RagdollService.SetRagdoll(character, true)` temporarily replaces non-root Motor6D articulation with constrained joints, enables collision on direct R15 body parts while ragdolled, and places the Humanoid in Physics/PlatformStand. Call with `false` to restore the original Motor6D enabled states, body-part collision flags, AutoRotate, and PlatformStand state, then remove temporary attachments and constraints. Repeated enable calls are idempotent. The service is not exposed to clients and is not yet wired to combat/death events; those systems are scheduled for later roadmap phases.

## Animation
Roblox's R15 animation system and default character animation script remain the baseline. The client AnimationController ensures an Animator exists for the local character. Custom animation tracks and asset IDs are not fabricated; combat and NPC-specific animation integration remains in later stages.

## Spawn and rig safeguards
Set the experience avatar type to R15 in Roblox Studio's Avatar settings; the runtime character pipeline checks the resulting rig and refuses to apply R15-only armor offsets to an incompatible rig. The world foundation removes competing template SpawnLocations so Roblox cannot select an old baseplate spawn. The player lifecycle also places each newly loaded character above the dedicated SWORDMASTERS world spawn. These are runtime safeguards and still require a fresh Roblox Studio Play test.

## Studio QA
Verify all four profiles on R15 rigs, check accessory alignment while walking and jumping, verify no accessory collision or mass issues, and test ragdoll/restore on a disposable test rig. Ragdoll physics and attachment alignment must be visually checked in Roblox Studio before production use.
