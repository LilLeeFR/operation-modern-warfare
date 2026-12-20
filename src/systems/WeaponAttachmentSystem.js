export class WeaponAttachmentSystem {
  constructor(scene, characterFactory) {
    this.scene = scene;
    this.factory = characterFactory;
    this.attached = new Set();
  }

  attach(character, weaponId = "service-rifle", mount = "rightHand") {
    const attachment = character?.attachments?.[mount];
    if (!attachment) return null;
    const root = new BABYLON.TransformNode("attached-" + weaponId, this.scene);
    root.parent = attachment;
    root.position.set(0, -0.08, 0.10);
    root.rotation.set(-0.12, 0, 0);
    const metal = this.factory.material("weapon-metal", new BABYLON.Color3(0.075, 0.085, 0.09), { metal: true });
    const polymer = this.factory.material("weapon-polymer", new BABYLON.Color3(0.12, 0.14, 0.13));
    const detail = this.factory.material("weapon-detail", new BABYLON.Color3(0.26, 0.28, 0.27));
    this.factory.box("weapon-receiver", { width: 0.12, height: 0.13, depth: 0.42 }, root,
      { x: 0, y: 0, z: 0.17 }, metal);
    this.factory.box("weapon-handguard", { width: 0.10, height: 0.11, depth: 0.30 }, root,
      { x: 0, y: 0.005, z: 0.51 }, polymer);
    this.factory.box("weapon-stock", { width: 0.105, height: 0.12, depth: 0.23 }, root,
      { x: 0, y: 0, z: -0.15 }, polymer);
    this.factory.box("weapon-magazine", { width: 0.09, height: 0.23, depth: 0.12 }, root,
      { x: 0, y: -0.16, z: 0.20 }, polymer);
    this.factory.box("weapon-optic", { width: 0.075, height: 0.10, depth: 0.10 }, root,
      { x: 0, y: 0.105, z: 0.22 }, detail);
    this.factory.cylinder("weapon-barrel", { height: 0.42, diameter: 0.035, tessellation: 8 }, root,
      { x: 0, y: 0.01, z: 0.72 }, metal).rotation.x = Math.PI / 2;
    root.getChildMeshes().forEach(mesh => {
      mesh.metadata = { weaponAttachment: true };
      mesh.isPickable = false;
    });
    root.metadata = { weaponId, attachment: mount };
    character.weaponRoot = root;
    this.attached.add(root);
    return root;
  }

  detach(character) {
    if (!character?.weaponRoot) return;
    this.attached.delete(character.weaponRoot);
    character.weaponRoot.dispose(false, false);
    character.weaponRoot = null;
  }

  dispose() {
    for (const root of this.attached) root.dispose(false, false);
    this.attached.clear();
  }
}
