import { InputController } from "./InputController.js";
import { Battlefield } from "./Battlefield.js";
import { Soldier } from "./Soldier.js";
import { CharacterFactory } from "./CharacterFactory.js";
import { CameraRig } from "./CameraRig.js";
import { PlayerController } from "./PlayerController.js";

export class Game {
  constructor(canvas, callbacks = {}) {
    this.canvas = canvas;
    this.callbacks = callbacks;
    this.engine = null;
    this.scene = null;
    this.cameraRig = null;
    this.playerController = null;
    this.camera = null;
    this.input = null;
    this.player = { health: 100, team: "allies" };
    this.soldiers = [];
    this.running = false;
    this.lastShot = 0;
    this.lastPlayerHit = 0;
    this.ammo = 30;
    this.reserve = 120;
    this.kills = 0;
    this.disposed = false;
    this.lastCounts = "";
  }

  async initialize() {
    this.engine = new BABYLON.Engine(this.canvas, true, {
      preserveDrawingBuffer: false, stencil: true, adaptToDeviceRatio: true
    });
    this.engine.setHardwareScalingLevel(Math.min(1.5, window.devicePixelRatio > 1 ? 1.25 : 1));
    this.scene = new BABYLON.Scene(this.engine);
    this.scene.clearColor = new BABYLON.Color4(0.48, 0.61, 0.69, 1);
    this.scene.collisionsEnabled = true;
    this.scene.gravity = new BABYLON.Vector3(0, -0.32, 0);
    const hemi = new BABYLON.HemisphericLight("sky-light", new BABYLON.Vector3(0, 1, 0), this.scene);
    hemi.intensity = 0.78;
    hemi.groundColor = new BABYLON.Color3(0.22, 0.25, 0.24);
    const sun = new BABYLON.DirectionalLight("sun", new BABYLON.Vector3(-0.45, -1, 0.3), this.scene);
    sun.position = new BABYLON.Vector3(40, 65, -30);
    sun.intensity = 1.15;

    this.cameraRig = new CameraRig(this.scene, this.canvas);
    this.camera = this.cameraRig.camera;
    this.battlefield = new Battlefield(this.scene);
    this.battlefield.build();
    this.characterFactory = new CharacterFactory(this.scene);
    this.input = new InputController(this.canvas, this.camera, {
      onFire: () => this.fire(),
      onReload: () => this.reload(),
      onSprint: enabled => this.cameraRig.setSprint(enabled),
      onJump: () => this.jump(),
      onNotice: message => this.callbacks.onNotice?.(message)
    });
    this.playerController = new PlayerController(this.cameraRig, this.input);
    this.spawnTeams();
    this.scene.onBeforeRenderObservable.add(() => this.update());
    this.resizeHandler = () => this.engine?.resize();
    window.addEventListener("resize", this.resizeHandler);
    this.callbacks.onProgress?.(88, "Finishing the soldier formation…");
    await new Promise(resolve => requestAnimationFrame(resolve));
    this.engine.runRenderLoop(() => {
      if (!this.disposed) this.scene.render();
    });
  }

  spawnTeams() {
    const createFormation = (team, count, side) => {
      for (let index = 0; index < count; index++) {
        const column = index % 10;
        const row = Math.floor(index / 10);
        const position = new BABYLON.Vector3(side * (13 + column * 2.25), 0, -13 + row * 5.5);
        this.soldiers.push(new Soldier(this.scene, {
          team,
          position,
          factory: this.characterFactory,
          player: this.camera,
          playerDamage: amount => this.damagePlayer(amount)
        }));
      }
    };
    createFormation("allies", 50, -1);
    createFormation("hostiles", 50, 1);
    this.refreshCounts();
  }

  refreshCounts() {
    const allies = this.soldiers.filter(unit => unit.team === "allies" && unit.alive).length;
    const hostiles = this.soldiers.filter(unit => unit.team === "hostiles" && unit.alive).length;
    const key = allies + ":" + hostiles;
    if (key !== this.lastCounts) {
      this.lastCounts = key;
      this.callbacks.onCounts?.(allies, hostiles);
      this.callbacks.onObjective?.(hostiles === 0 ? "SECTOR SECURED" : `Eliminate remaining hostiles: ${hostiles}`);
    }
    if (this.running && hostiles === 0) this.finishMission(true);
  }

  async start() {
    if (this.running) return;
    this.running = true;
    this.playerController.enable();
    this.callbacks.onNotice?.("Sector is active. Move out.");
  }

  jump() {
    if (this.camera.position.y <= 2.15) this.camera.cameraDirection.y = 0.19;
  }

  update() {
    if (!this.running) return;
    const deltaSeconds = Math.min(this.engine.getDeltaTime() / 1000, 0.05);
    this.input.update(deltaSeconds);
    for (const unit of this.soldiers) unit.update(deltaSeconds, this.soldiers);
    this.camera.speed = (this.input.sprinting || this.input.gamepadSprinting) ? 0.62 : 0.35;
    this.refreshCounts();
    if (this.player.health <= 0) this.finishMission(false);
  }

  damagePlayer(amount) {
    if (!this.running || this.player.health <= 0) return;
    const now = performance.now();
    if (now - this.lastPlayerHit < 420) return;
    this.lastPlayerHit = now;
    this.player.health = Math.max(0, this.player.health - amount);
    this.callbacks.onPlayerHealth?.(this.player.health);
    this.callbacks.onNotice?.("UNDER FIRE");
  }

  fire() {
    if (!this.running || this.ammo <= 0) return;
    const now = performance.now();
    if (now - this.lastShot < 115) return;
    this.lastShot = now;
    this.ammo--;
    const ammo = document.getElementById("ammo");
    if (ammo) ammo.textContent = this.ammo + " / " + this.reserve;
    const ray = this.scene.createPickingRay(
      this.canvas.width / 2, this.canvas.height / 2,
      BABYLON.Matrix.Identity(), this.camera, false
    );
    const hit = this.scene.pickWithRay(ray, mesh => mesh.metadata?.soldier === true);
    if (hit?.hit && hit.pickedMesh?.metadata?.unit) {
      const unit = hit.pickedMesh.metadata.unit;
      const wasAlive = unit.alive;
      const multiplier = hit.pickedMesh.metadata.hitMultiplier || 1;
      unit.damage(Math.round(34 * multiplier));
      if (wasAlive && !unit.alive) {
        this.kills++;
        this.callbacks.onKills?.(this.kills);
      }
      this.callbacks.onNotice?.(unit.team === "hostiles"
        ? (unit.alive ? "HOSTILE HIT" : "HOSTILE ELIMINATED")
        : "FRIENDLY FIRE");
      this.refreshCounts();
    }
  }

  finishMission(victory) {
    if (!this.running) return;
    this.running = false;
    this.playerController.disable();
    this.callbacks.onMissionEnd?.(victory, this.kills);
    this.callbacks.onNotice?.(victory ? "MISSION COMPLETE — SECTOR SECURED" : "MISSION FAILED");
  }

  reload() {
    if (this.ammo === 30 || this.reserve <= 0) return;
    const amount = Math.min(30 - this.ammo, this.reserve);
    this.ammo += amount;
    this.reserve -= amount;
    const ammo = document.getElementById("ammo");
    if (ammo) ammo.textContent = this.ammo + " / " + this.reserve;
    this.callbacks.onNotice?.("Magazine reloaded");
  }

  dispose() {
    if (this.disposed) return;
    this.disposed = true;
    this.engine?.stopRenderLoop();
    this.playerController?.dispose();
    for (const soldier of this.soldiers) soldier.dispose();
    this.characterFactory?.dispose();
    window.removeEventListener("resize", this.resizeHandler);
    this.scene?.dispose();
    this.engine?.dispose();
  }
}
