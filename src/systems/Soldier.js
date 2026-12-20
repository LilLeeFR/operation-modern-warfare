import { AnimationSystem } from "./AnimationSystem.js";

export class Soldier {
  constructor(scene, options) {
    this.scene = scene;
    this.team = options.team;
    this.position = options.position;
    this.alive = true;
    this.health = 100;
    this.target = options.player;
    this.playerDamage = options.playerDamage || (() => {});
    this.cooldown = Math.random() * 1.2;
    this.animation = new AnimationSystem();
    this.character = options.factory.create(this.team, options.position);
    this.root = this.character.root;
    this.parts = this.character.parts;
    this.parts.forEach(mesh => { mesh.metadata.unit = this; });
    this.ragdollSystem = options.ragdollSystem;
    this.weaponAttachments = options.weaponAttachments;
    this.weaponAttachments?.attach(this.character, "service-rifle", "rightHand");
  }

  findTarget(units) {
    let best = null;
    let bestDistance = Infinity;
    for (const other of units) {
      if (!other.alive || other.team === this.team) continue;
      const dx = other.root.position.x - this.root.position.x;
      const dz = other.root.position.z - this.root.position.z;
      const distance = dx * dx + dz * dz;
      if (distance < bestDistance) {
        best = other;
        bestDistance = distance;
      }
    }
    if (this.team === "hostiles" && this.target) {
      const dx = this.target.position.x - this.root.position.x;
      const dz = this.target.position.z - this.root.position.z;
      const distance = dx * dx + dz * dz;
      if (distance < bestDistance) {
        best = { isPlayer: true, position: this.target.position, alive: true };
      }
    }
    return best;
  }

  hasLineOfSight(target, distance) {
    const from = this.root.position.add(new BABYLON.Vector3(0, 1.45, 0));
    const to = target.isPlayer
      ? target.position.add(new BABYLON.Vector3(0, -0.15, 0))
      : target.root.position.add(new BABYLON.Vector3(0, 1.35, 0));
    const direction = to.subtract(from).normalize();
    const ray = new BABYLON.Ray(from, direction, Math.max(0, distance - 0.8));
    const hit = this.scene.pickWithRay(
      ray,
      mesh => mesh.metadata?.unit !== this &&
        (mesh.checkCollisions === true || mesh.metadata?.soldier === true)
    );
    return !hit?.hit || hit.pickedMesh?.metadata?.unit === target;
  }

  update(dt, units) {
    if (!this.alive) return;
    this.cooldown -= dt;
    const target = this.findTarget(units);
    if (!target) {
      this.animation.update(this.character, dt, false);
      return;
    }
    const targetPosition = target.isPlayer ? target.position : target.root.position;
    const dx = targetPosition.x - this.root.position.x;
    const dz = targetPosition.z - this.root.position.z;
    const distance = Math.hypot(dx, dz);
    if (distance > 0.01) this.root.rotation.y = Math.atan2(dx, dz);
    const desiredRange = target.isPlayer ? 13 : 11;
    let moving = false;
    if (distance > desiredRange) {
      const speed = this.team === "hostiles" ? 2.0 : 1.75;
      const step = Math.min(distance - desiredRange, speed * dt);
      const nx = dx / distance;
      const nz = dz / distance;
      const nextX = this.root.position.x + nx * step;
      const nextZ = this.root.position.z + nz * step;
      if (!this.blockedAt(nextX, nextZ)) {
        this.root.position.x = nextX;
        this.root.position.z = nextZ;
        moving = true;
      } else {
        const side = this.root.rotation.y + Math.PI / 2;
        const sx = Math.cos(side) * step;
        const sz = -Math.sin(side) * step;
        if (!this.blockedAt(this.root.position.x + sx, this.root.position.z + sz)) {
          this.root.position.x += sx;
          this.root.position.z += sz;
          moving = true;
        }
      }
    } else if (distance < desiredRange - 3) {
      const step = Math.min(desiredRange - distance, 1.1 * dt);
      this.root.position.x -= dx / distance * step;
      this.root.position.z -= dz / distance * step;
      moving = true;
    }
    this.animation.update(this.character, dt, moving);
    if (distance < 34 && this.cooldown <= 0 && this.hasLineOfSight(target, distance)) {
      this.cooldown = 1.05 + Math.random() * 0.55;
      const accuracy = target.isPlayer ? 0.28 : 0.58;
      if (Math.random() < accuracy) {
        if (target.isPlayer) this.playerDamage(7 + Math.floor(Math.random() * 5));
        else target.damage(9 + Math.floor(Math.random() * 7));
      }
    }
  }

  blockedAt(x, z) {
    const origin = new BABYLON.Vector3(x, 0.85, z);
    return this.scene.meshes.some(mesh =>
      mesh.checkCollisions && !mesh.metadata?.terrain &&
      mesh.getBoundingInfo && mesh.intersectsPoint(origin)
    );
  }

  damage(amount) {
    if (!this.alive) return;
    this.health -= amount;
    if (this.health <= 0) {
      this.health = 0;
      this.alive = false;
      const direction = new BABYLON.Vector3(
        this.root.position.x - (this.target?.position?.x || 0),
        0,
        this.root.position.z - (this.target?.position?.z || 0)
      );
      if (this.ragdollSystem) this.ragdollSystem.activate(this.character, direction);
      else this.root.setEnabled(false);
    }
  }

  dispose() {
    this.weaponAttachments?.detach(this.character);
    this.root.dispose(false, false);
  }
}
