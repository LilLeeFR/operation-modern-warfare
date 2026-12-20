export class AnimationSystem {
  constructor() {
    this.phase = Math.random() * Math.PI * 2;
    this.blend = 0;
  }
  update(character, deltaSeconds, moving) {
    if (!character?.pivots) return;
    this.phase += deltaSeconds * 7.5;
    const target = moving ? 1 : 0;
    this.blend += (target - this.blend) * Math.min(1, deltaSeconds * 9);
    const swing = Math.sin(this.phase) * 0.42 * this.blend;
    character.pivots.leftLeg.rotation.x = swing;
    character.pivots.rightLeg.rotation.x = -swing;
    character.pivots.leftArm.rotation.x = -swing * 0.55;
    character.pivots.rightArm.rotation.x = swing * 0.55;
    character.root.position.y = moving ? Math.abs(Math.sin(this.phase * 2)) * 0.025 : 0;
  }
}
