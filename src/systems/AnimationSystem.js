export class AnimationSystem {
  constructor() {
    this.phase = Math.random() * Math.PI * 2;
    this.moveBlend = 0;
    this.breathPhase = Math.random() * Math.PI * 2;
  }

  update(character, deltaSeconds, moving) {
    if (!character?.pivots || character.ragdollActive) return;
    const dt = Math.min(Math.max(deltaSeconds, 0), 0.05);
    this.phase += dt * (moving ? 9.2 : 3.0);
    this.breathPhase += dt * 1.8;
    const target = moving ? 1 : 0;
    this.moveBlend += (target - this.moveBlend) * Math.min(1, dt * 8);
    const swing = Math.sin(this.phase) * 0.48 * this.moveBlend;
    const idleBreath = Math.sin(this.breathPhase) * 0.008;

    character.pivots.leftLeg.rotation.x = swing;
    character.pivots.rightLeg.rotation.x = -swing;
    character.pivots.leftArm.rotation.x = -0.12 - swing * 0.55;
    character.pivots.rightArm.rotation.x = -0.18 + swing * 0.55;
    character.pivots.leftForearm.rotation.x = -0.20;
    character.pivots.rightForearm.rotation.x = -0.28;
    character.pivots.leftLowerLeg.rotation.x = Math.max(0, -swing) * 0.42;
    character.pivots.rightLowerLeg.rotation.x = Math.max(0, swing) * 0.42;
    character.body.position.y = 1.31 + idleBreath + Math.abs(Math.sin(this.phase * 2)) * 0.018 * this.moveBlend;
    character.pivots.head.rotation.x = Math.sin(this.breathPhase * 0.7) * 0.012;
  }
}
