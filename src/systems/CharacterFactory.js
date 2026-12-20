import { getFactionVisual } from "./DeploymentSystem.js";

export class CharacterFactory {
  constructor(scene) {
    this.scene = scene;
    this.materials = new Map();
    this.textures = new Map();
    this.templates = new Map();
    this.createdCharacters = 0;
  }

  material(key, color, options = {}) {
    if (this.materials.has(key)) return this.materials.get(key);
    const material = new BABYLON.StandardMaterial("character-" + key, this.scene);
    material.diffuseColor = color;
    material.specularColor = options.metal
      ? new BABYLON.Color3(0.48, 0.50, 0.52)
      : new BABYLON.Color3(0.10, 0.11, 0.10);
    material.specularPower = options.metal ? 72 : 28;
    if (options.emissive) {
      material.emissiveColor = options.emissive;
      material.disableLighting = true;
    }
    this.materials.set(key, material);
    return material;
  }

  camouflageTexture(team, style = "woodland") {
    const textureKey = team + "-" + style;
    if (this.textures.has(textureKey)) return this.textures.get(textureKey);
    const texture = new BABYLON.DynamicTexture(
      "uniform-camouflage-" + team + "-" + style,
      { width: 128, height: 128 },
      this.scene,
      false
    );
    const context = texture.getContext();
    const palettes = {
      woodland: ["#344b42", "#53604a", "#6b684f", "#293b37", "#77715a"],
      desert: ["#8a7654", "#b39b70", "#675b45", "#c1aa7b", "#514a3a"],
      winter: ["#6d7779", "#a7afb0", "#46565e", "#d0d2cb", "#59636a"],
      urban: ["#454c50", "#697174", "#30383d", "#858783", "#555d60"]
    };
    const palette = palettes[style] || palettes.woodland;
    context.fillStyle = palette[0];
    context.fillRect(0, 0, 128, 128);
    let seed = team === "allies" ? 9173 : 4127;
    const random = () => {
      seed = (seed * 1664525 + 1013904223) >>> 0;
      return seed / 4294967296;
    };
    for (let i = 0; i < 240; i++) {
      context.fillStyle = palette[Math.floor(random() * palette.length)];
      const width = 4 + Math.floor(random() * 18);
      const height = 3 + Math.floor(random() * 12);
      context.globalAlpha = 0.55 + random() * 0.4;
      context.fillRect(
        Math.floor(random() * 128),
        Math.floor(random() * 128),
        width,
        height
      );
    }
    context.globalAlpha = 1;
    texture.update(false);
    texture.wrapU = BABYLON.Texture.WRAP_ADDRESSMODE;
    texture.wrapV = BABYLON.Texture.WRAP_ADDRESSMODE;
    this.textures.set(textureKey, texture);
    return texture;
  }

  uniformMaterial(team, style = "woodland") {
    const key = team + "-" + style + "-uniform";
    if (this.materials.has(key)) return this.materials.get(key);
    const material = this.material(key, new BABYLON.Color3(1, 1, 1));
    material.diffuseTexture = this.camouflageTexture(team, style);
    material.specularColor = new BABYLON.Color3(0.08, 0.09, 0.08);
    material.specularPower = 22;
    return material;
  }

  template(kind, dimensions, material) {
    const key = kind + ":" + JSON.stringify(dimensions) + ":" + material.name;
    if (this.templates.has(key)) return this.templates.get(key);
    let mesh;
    if (kind === "box") {
      mesh = BABYLON.MeshBuilder.CreateBox("character-template-" + this.templates.size, dimensions, this.scene);
    } else if (kind === "sphere") {
      mesh = BABYLON.MeshBuilder.CreateSphere("character-template-" + this.templates.size, dimensions, this.scene);
    } else {
      mesh = BABYLON.MeshBuilder.CreateCylinder("character-template-" + this.templates.size, dimensions, this.scene);
    }
    mesh.material = material;
    mesh.isVisible = false;
    mesh.isPickable = false;
    mesh.alwaysSelectAsActiveMesh = false;
    this.templates.set(key, mesh);
    return mesh;
  }

  part(kind, name, dimensions, parent, position, material, hitMultiplier = 1) {
    const source = this.template(kind, dimensions, material);
    const mesh = source.createInstance(name);
    mesh.parent = parent;
    mesh.position.set(position.x || 0, position.y || 0, position.z || 0);
    mesh.isPickable = true;
    mesh.metadata = { soldier: true, hitMultiplier };
    return mesh;
  }

  box(name, dimensions, parent, position, material, hitMultiplier = 1) {
    return this.part("box", name, dimensions, parent, position, material, hitMultiplier);
  }

  sphere(name, dimensions, parent, position, material, hitMultiplier = 1) {
    return this.part("sphere", name, dimensions, parent, position, material, hitMultiplier);
  }

  cylinder(name, dimensions, parent, position, material, hitMultiplier = 1) {
    return this.part("cylinder", name, dimensions, parent, position, material, hitMultiplier);
  }

  create(team, position, factionId = "united-states", uniformStyleOverride = null) {
    const root = new BABYLON.TransformNode(team + "-soldier-root", this.scene);
    root.position.copyFrom(position);
    root.rotationQuaternion = null;

    const faction = getFactionVisual(factionId);
    const uniform = this.uniformMaterial(team, uniformStyleOverride || faction.uniformStyle);
    const armor = this.material("armor", new BABYLON.Color3(0.075, 0.09, 0.085));
    const armorEdge = this.material("armor-edge", new BABYLON.Color3(0.16, 0.18, 0.17));
    const skin = this.material("skin", new BABYLON.Color3(0.55, 0.40, 0.29));
    const boots = this.material("boots", new BABYLON.Color3(0.055, 0.06, 0.055));
    const fabricDark = this.material("fabric-dark", new BABYLON.Color3(0.19, 0.23, 0.20));
    const lens = this.material("goggle-lens", new BABYLON.Color3(0.08, 0.15, 0.16), {
      emissive: new BABYLON.Color3(0.015, 0.025, 0.028)
    });
    const teamMark = this.material(
      team + "-" + faction.id + "-mark",
      BABYLON.Color3.FromHexString(faction.accent)
    );
    const parts = [];
    const pivots = {};
    const attachments = {};

    const body = new BABYLON.TransformNode("soldier-body-pivot", this.scene);
    body.parent = root;
    body.position.set(0, 1.31, 0);
    pivots.body = body;

    // Torso, plate carrier and layered protective panels.
    this.box("soldier-torso", { width: 0.62, height: 0.78, depth: 0.36 }, body, { y: 0 }, uniform);
    this.box("soldier-vest", { width: 0.68, height: 0.57, depth: 0.405 }, body, { y: -0.015, z: 0.018 }, armor);
    this.box("soldier-front-plate", { width: 0.46, height: 0.36, depth: 0.035 }, body, { y: 0.035, z: 0.228 }, armorEdge);
    this.box("soldier-back-plate", { width: 0.46, height: 0.38, depth: 0.035 }, body, { y: 0.02, z: -0.222 }, armorEdge);
    this.box("soldier-belt", { width: 0.70, height: 0.13, depth: 0.41 }, body, { y: -0.43 }, armor);
    for (const side of [-1, 1]) {
      this.box("vest-magazine-pouch", { width: 0.13, height: 0.20, depth: 0.12 }, body,
        { x: side * 0.22, y: -0.13, z: 0.245 }, fabricDark);
      this.box("belt-utility-pouch", { width: 0.15, height: 0.15, depth: 0.13 }, body,
        { x: side * 0.29, y: -0.43, z: 0.015 }, armor);
    }
    this.box("radio-pack", { width: 0.34, height: 0.48, depth: 0.19 }, body,
      { y: 0.02, z: -0.29 }, fabricDark);
    this.cylinder("radio-antenna", { height: 0.32, diameter: 0.018, tessellation: 6 }, body,
      { x: 0.12, y: 0.38, z: -0.30 }, armorEdge);

    // Head and helmet are separate articulated assemblies.
    const head = new BABYLON.TransformNode("soldier-head-pivot", this.scene);
    head.parent = body;
    head.position.set(0, 0.52, 0.015);
    pivots.head = head;
    this.box("soldier-head", { width: 0.39, height: 0.43, depth: 0.37 }, head, { y: 0 }, skin, 2);
    for (const side of [-1, 1]) {
      this.sphere("soldier-eye", { diameter: 0.045, segments: 6 }, head,
        { x: side * 0.082, y: 0.045, z: 0.19 }, armor, 2);
      this.box("helmet-ear-protector", { width: 0.10, height: 0.15, depth: 0.12 }, head,
        { x: side * 0.22, y: 0.08, z: -0.005 }, armor);
    }
    this.box("soldier-nose", { width: 0.055, height: 0.07, depth: 0.055 }, head,
      { y: -0.015, z: 0.205 }, skin, 1.5);
    this.box("soldier-helmet-brim", { width: 0.49, height: 0.055, depth: 0.49 }, head,
      { y: 0.205, z: 0.005 }, armor);
    this.sphere("soldier-helmet-shell", { diameter: 0.47, segments: 8 }, head,
      { y: 0.255, z: -0.015 }, armor);
    this.box("helmet-front-mount", { width: 0.11, height: 0.10, depth: 0.055 }, head,
      { y: 0.22, z: 0.23 }, armorEdge);
    this.box("soldier-goggle-band", { width: 0.40, height: 0.045, depth: 0.035 }, head,
      { y: 0.10, z: 0.20 }, fabricDark);
    this.box("soldier-goggle-lens", { width: 0.29, height: 0.065, depth: 0.025 }, head,
      { y: 0.10, z: 0.222 }, lens);

    // Articulated arms with elbow and hand attachment pivots.
    for (const side of [-1, 1]) {
      const label = side < 0 ? "left" : "right";
      const arm = new BABYLON.TransformNode(label + "-arm-pivot", this.scene);
      arm.parent = body;
      arm.position.set(side * 0.39, 0.29, 0.005);
      pivots[label + "Arm"] = arm;
      this.sphere(label + "-shoulder-pad", { diameter: 0.29, segments: 8 }, arm,
        { y: -0.03 }, armor);
      this.cylinder(label + "-upper-arm", { height: 0.39, diameterTop: 0.20, diameterBottom: 0.18, tessellation: 8 },
        arm, { y: -0.24 }, uniform);
      this.box(label + "-shoulder-patch", { width: 0.13, height: 0.12, depth: 0.025 }, arm,
        { x: side * 0.11, y: -0.08, z: 0.145 }, teamMark);

      const forearm = new BABYLON.TransformNode(label + "-forearm-pivot", this.scene);
      forearm.parent = arm;
      forearm.position.set(0, -0.43, 0.015);
      pivots[label + "Forearm"] = forearm;
      this.cylinder(label + "-forearm", { height: 0.36, diameterTop: 0.16, diameterBottom: 0.19, tessellation: 8 },
        forearm, { y: -0.18 }, uniform);
      this.box(label + "-glove", { width: 0.18, height: 0.15, depth: 0.19 }, forearm,
        { y: -0.40, z: 0.025 }, armor);
      attachments[label + "Hand"] = new BABYLON.TransformNode(label + "-hand-attachment", this.scene);
      attachments[label + "Hand"].parent = forearm;
      attachments[label + "Hand"].position.set(0, -0.40, 0.08);
    }

    // Separate legs, knee protection and boots.
    for (const side of [-1, 1]) {
      const label = side < 0 ? "left" : "right";
      const leg = new BABYLON.TransformNode(label + "-leg-pivot", this.scene);
      leg.parent = root;
      leg.position.set(side * 0.18, 0.89, 0);
      pivots[label + "Leg"] = leg;
      this.cylinder(label + "-thigh", { height: 0.43, diameterTop: 0.26, diameterBottom: 0.22, tessellation: 8 },
        leg, { y: -0.22 }, uniform);
      this.box(label + "-knee-pad", { width: 0.25, height: 0.18, depth: 0.10 }, leg,
        { y: -0.43, z: 0.13 }, armor);
      const lowerLeg = new BABYLON.TransformNode(label + "-lower-leg-pivot", this.scene);
      lowerLeg.parent = leg;
      lowerLeg.position.set(0, -0.45, 0);
      pivots[label + "LowerLeg"] = lowerLeg;
      this.cylinder(label + "-shin", { height: 0.37, diameterTop: 0.20, diameterBottom: 0.17, tessellation: 8 },
        lowerLeg, { y: -0.18 }, uniform);
      this.box(label + "-boot", { width: 0.27, height: 0.16, depth: 0.39 }, lowerLeg,
        { y: -0.39, z: 0.055 }, boots);
    }

    attachments.back = new BABYLON.TransformNode("back-weapon-attachment", this.scene);
    attachments.back.parent = root;
    attachments.back.position.set(0, 1.48, -0.39);
    attachments.chest = new BABYLON.TransformNode("chest-weapon-attachment", this.scene);
    attachments.chest.parent = body;
    attachments.chest.position.set(0.34, -0.05, 0.20);

    // Friendly identification is deliberately a small blue marker above the head.
    if (team === "allies") {
      const markerMaterial = this.material("friendly-marker", new BABYLON.Color3(0.08, 0.42, 1), {
        emissive: new BABYLON.Color3(0.05, 0.25, 1)
      });
      const marker = this.sphere("friendly-blue-marker", { diameter: 0.105, segments: 8 }, root,
        { y: 2.82 }, markerMaterial);
      marker.metadata = { friendlyMarker: true };
      marker.isPickable = false;
    }

    const character = { root, body, parts: [], pivots, attachments, team };
    for (const node of root.getChildMeshes()) {
      if (node.metadata?.soldier) parts.push(node);
    }
    character.parts = parts;
    this.createdCharacters++;
    return character;
  }

  dispose() {
    for (const source of this.templates.values()) source.dispose();
    for (const texture of this.textures.values()) texture.dispose();
    for (const material of this.materials.values()) material.dispose();
    this.templates.clear();
    this.textures.clear();
    this.materials.clear();
  }
}
