export class CharacterFactory {
  constructor(scene) {
    this.scene = scene;
    this.materials = new Map();
  }
  material(key, color) {
    if (this.materials.has(key)) return this.materials.get(key);
    const material = new BABYLON.StandardMaterial("character-" + key, this.scene);
    material.diffuseColor = color;
    material.specularColor = new BABYLON.Color3(0.16, 0.16, 0.16);
    material.specularPower = 48;
    this.materials.set(key, material);
    return material;
  }
  create(team, position) {
    const root = new BABYLON.TransformNode(team + "-soldier-root", this.scene);
    root.position.copyFrom(position);
    const uniform = team === "allies"
      ? this.material("ally-uniform", new BABYLON.Color3(0.13, 0.28, 0.39))
      : this.material("enemy-uniform", new BABYLON.Color3(0.39, 0.20, 0.14));
    const armor = this.material("armor", new BABYLON.Color3(0.075, 0.095, 0.105));
    const skin = this.material("skin", new BABYLON.Color3(0.55, 0.40, 0.29));
    const boots = this.material("boots", new BABYLON.Color3(0.055, 0.06, 0.055));
    const teamMark = team === "allies"
      ? this.material("ally-mark", new BABYLON.Color3(0.10, 0.48, 1))
      : this.material("enemy-mark", new BABYLON.Color3(0.78, 0.19, 0.12));
    const parts = [];
    const makeBox = (name, size, parent, x, y, z, material, hitMultiplier = 1) => {
      const mesh = BABYLON.MeshBuilder.CreateBox(name, size, this.scene);
      mesh.parent = parent;
      mesh.position.set(x, y, z);
      mesh.material = material;
      mesh.metadata = { soldier: true, hitMultiplier };
      parts.push(mesh);
      return mesh;
    };
    makeBox("soldier-torso", { width: 0.66, height: 0.86, depth: 0.36 }, root, 0, 1.35, 0, uniform);
    makeBox("soldier-vest", { width: 0.69, height: 0.53, depth: 0.39 }, root, 0, 1.42, -0.015, armor);
    makeBox("soldier-head", { width: 0.39, height: 0.43, depth: 0.39 }, root, 0, 2.02, 0, skin, 2);
    makeBox("soldier-helmet", { width: 0.46, height: 0.19, depth: 0.47 }, root, 0, 2.27, 0, armor);
    makeBox("soldier-face-shield", { width: 0.31, height: 0.10, depth: 0.035 }, root, 0, 2.02, 0.202, armor);
    makeBox("soldier-belt", { width: 0.72, height: 0.12, depth: 0.40 }, root, 0, 0.91, 0, armor);
    makeBox("soldier-shoulder-mark", { width: 0.13, height: 0.18, depth: 0.08 }, root, team === "allies" ? -0.39 : 0.39, 1.72, -0.22, teamMark);
    const pivots = {};
    for (const side of [-1, 1]) {
      const label = side < 0 ? "left" : "right";
      const arm = new BABYLON.TransformNode(label + "-arm-pivot", this.scene);
      arm.parent = root;
      arm.position.set(side * 0.43, 1.70, 0.015);
      pivots[label + "Arm"] = arm;
      makeBox(label + "-arm", { width: 0.19, height: 0.64, depth: 0.21 }, arm, 0, -0.32, 0, uniform);
      makeBox(label + "-glove", { width: 0.21, height: 0.16, depth: 0.23 }, arm, 0, -0.68, 0, armor);
      const leg = new BABYLON.TransformNode(label + "-leg-pivot", this.scene);
      leg.parent = root;
      leg.position.set(side * 0.19, 0.86, 0);
      pivots[label + "Leg"] = leg;
      makeBox(label + "-leg", { width: 0.24, height: 0.66, depth: 0.28 }, leg, 0, -0.33, 0, uniform);
      makeBox(label + "-boot", { width: 0.27, height: 0.16, depth: 0.38 }, leg, 0, -0.68, 0.045, boots);
    }
    const rifle = makeBox("soldier-rifle", { width: 0.12, height: 0.13, depth: 0.78 }, root, 0.43, 1.18, 0.39, armor);
    rifle.rotation.x = -0.08;
    makeBox("soldier-rifle-stock", { width: 0.13, height: 0.16, depth: 0.22 }, root, 0.43, 1.20, -0.08, armor);
    return { root, parts, pivots };
  }
  dispose() {
    for (const material of this.materials.values()) material.dispose();
    this.materials.clear();
  }
}
