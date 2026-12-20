export class RagdollSystem {
  constructor() {
    this.active = new Map();
  }

  activate(character, impulse = new BABYLON.Vector3(0, 0, 1)) {
    if (!character || character.ragdollActive) return;
    character.ragdollActive = true;
    const length = Math.hypot(impulse.x, impulse.z) || 1;
    this.active.set(character, {
      elapsed: 0,
      vx: (impulse.x / length) * 0.9,
      vz: (impulse.z / length) * 0.9,
      side: impulse.x >= 0 ? 1 : -1,
      initialBodyY: character.body.position.y
    });
    character.root.getChildMeshes().forEach(mesh => { mesh.isPickable = false; });
  }

  update(deltaSeconds) {
    const dt = Math.min(Math.max(deltaSeconds, 0), 0.05);
    for (const [character, state] of this.active) {
      state.elapsed += dt;
      const t = Math.min(1, state.elapsed / 1.15);
      const ease = 1 - Math.pow(1 - t, 3);
      const body = character.body;
      const pivots = character.pivots;
      body.position.y = state.initialBodyY - 0.70 * ease;
      body.rotation.x = 0.95 * ease;
      body.rotation.z = state.side * 0.22 * ease;
      pivots.head.rotation.x = -0.32 * ease;
      pivots.leftArm.rotation.z = -state.side * 0.85 * ease;
      pivots.rightArm.rotation.z = -state.side * 0.55 * ease;
      pivots.leftArm.rotation.x = -0.25 + 0.55 * ease;
      pivots.rightArm.rotation.x = -0.20 + 0.40 * ease;
      pivots.leftLeg.rotation.x = 0.32 * ease;
      pivots.rightLeg.rotation.x = -0.18 * ease;
      character.root.position.x += state.vx * dt * (1 - ease);
      character.root.position.z += state.vz * dt * (1 - ease);
      state.vx *= Math.max(0, 1 - dt * 4);
      state.vz *= Math.max(0, 1 - dt * 4);
      if (state.elapsed >= 1.35) {
        body.position.y = 0.61;
        body.rotation.x = 0.95;
        body.rotation.z = state.side * 0.22;
        this.active.delete(character);
      }
    }
  }

  clear() {
    this.active.clear();
  }
}
