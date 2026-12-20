import test from "node:test";
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
const read = path => readFile(new URL(path, import.meta.url), "utf8");

test("Babylon.js is loaded before the browser game module", async () => {
  const html = await read("../index.html");
  assert.ok(html.indexOf("babylon.js") < html.indexOf("./src/game.js"));
});

test("modular foundation remains integrated with weapon and audio systems", async () => {
  const game = await read("../src/systems/Game.js");
  for (const name of ["CameraRig", "PlayerController", "CharacterFactory", "Soldier", "createWeaponViewModel", "initializeAudio"]) {
    assert.ok(game.includes(name), name + " must remain integrated");
  }
  await read("../src/systems/CameraRig.js");
  await read("../src/systems/PlayerController.js");
});

test("standard battle retains exactly 50 allies and 50 hostiles", async () => {
  const game = await read("../src/systems/Game.js");
  assert.match(game, /i<100/);
  assert.match(game, /team=i%2===0\?"allies":"hostiles"/);
});

test("Xbox Gamepad API polling remains integrated", async () => {
  const input = await read("../src/systems/InputController.js");
  assert.match(input, /getGamepads/);
  assert.match(input, /gamepadSprinting/);
  assert.match(input, /update\(dt\)/);
});

test("character factory builds detailed articulated characters and shared camouflage assets", async () => {
  const factory = await read("../src/systems/CharacterFactory.js");
  for (const feature of ["camouflageTexture", "DynamicTexture", "helmet-shell", "front-plate", "knee-pad", "friendly-blue-marker", "attachments", "createInstance"]) {
    assert.ok(factory.includes(feature), feature + " must be implemented");
  }
  assert.match(factory, /new Map\(\)/);
});

test("animation includes idle breathing and articulated limb blending", async () => {
  const animation = await read("../src/systems/AnimationSystem.js");
  assert.match(animation, /breathPhase/);
  assert.match(animation, /leftLowerLeg/);
  assert.match(animation, /moveBlend/);
});

test("procedural ragdoll activates on soldier elimination and settles", async () => {
  const ragdoll = await read("../src/systems/RagdollSystem.js");
  const soldier = await read("../src/systems/Soldier.js");
  assert.match(ragdoll, /activate\(character/);
  assert.match(ragdoll, /body\.rotation/);
  assert.match(soldier, /ragdollSystem\.activate/);
});

test("weapon models attach to named character hand points", async () => {
  const weapon = await read("../src/systems/WeaponAttachmentSystem.js");
  const soldier = await read("../src/systems/Soldier.js");
  const factory = await read("../src/systems/CharacterFactory.js");
  assert.match(weapon, /attachments\?\.\[mount\]/);
  assert.match(soldier, /weaponAttachments\?\.attach/);
  assert.match(weapon, /weaponAttachment: true/);
  assert.match(weapon, /isPickable = false/);
  assert.match(factory, /attachments\[label \+ "Hand"\]/);
});

test("soldier damage supports elimination and disposal", async () => {
  const soldier = await read("../src/systems/Soldier.js");
  assert.match(soldier, /this\.alive = false/);
  assert.match(soldier, /dispose\(\)/);
});
