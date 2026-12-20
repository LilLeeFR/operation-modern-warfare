// Phantom-Forces-inspired look: bright hazy daylight, flat-ish lighting, slightly
// punchy contrast, pale sky. Applied on top of the existing scene so no other system
// has to change. Every lookup is guarded, so a missing light never breaks startup.
export function applyVisualStyle(scene) {
  if (!scene || !window.BABYLON) return false;
  const B = window.BABYLON;

  scene.clearColor = new B.Color4(0.66, 0.76, 0.86, 1);

  const sky = scene.getLightByName("sky-light");
  if (sky) {
    sky.intensity = 0.98;
    sky.diffuse = new B.Color3(1, 0.99, 0.95);
    sky.groundColor = new B.Color3(0.36, 0.37, 0.34);
  }
  const sun = scene.getLightByName("sun");
  if (sun) {
    sun.intensity = 1.3;
    sun.diffuse = new B.Color3(1, 0.95, 0.84);
  }

  const grading = scene.imageProcessingConfiguration;
  if (grading) {
    grading.isEnabled = true;
    grading.contrast = 1.14;
    grading.exposure = 1.04;
    grading.toneMappingEnabled = false;
  }

  // Lighter, bluer haze so distant buildings fade like the Roblox shooter maps.
  if (scene.fogMode !== B.Scene.FOGMODE_NONE && scene.fogColor) {
    scene.fogColor = new B.Color3(0.7, 0.78, 0.86);
  }
  return true;
}