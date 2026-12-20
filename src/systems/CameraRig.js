export class CameraRig {
  constructor(scene, canvas) {
    this.camera = new BABYLON.UniversalCamera("player-camera", new BABYLON.Vector3(0, 2, -12), scene);
    this.camera.minZ = 0.08;
    this.camera.fov = 0.92;
    this.camera.inertia = 0.12;
    this.camera.angularSensibility = 3200;
    this.camera.speed = 0.35;
    this.camera.checkCollisions = true;
    this.camera.applyGravity = true;
    this.camera.ellipsoid = new BABYLON.Vector3(0.42, 0.9, 0.42);
    this.camera.keysUp = [87];
    this.camera.keysDown = [83];
    this.camera.keysLeft = [65];
    this.camera.keysRight = [68];
    this.canvas = canvas;
    scene.activeCamera = this.camera;
  }
  setSprint(enabled) {
    this.camera.speed = enabled ? 0.62 : 0.35;
  }
  attach() {
    this.camera.attachControl(this.canvas, true);
  }
  detach() {
    this.camera.detachControl();
  }
}
