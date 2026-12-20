export class PlayerController {
  constructor(cameraRig, input) {
    this.cameraRig = cameraRig;
    this.input = input;
    this.health = 100;
    this.team = "allies";
    this.alive = true;
  }
  enable() {
    this.input.enable();
    this.cameraRig.attach();
  }
  disable() {
    this.input.dispose();
    this.cameraRig.detach();
  }
  dispose() {
    this.input.dispose();
    this.cameraRig.detach();
  }
}
