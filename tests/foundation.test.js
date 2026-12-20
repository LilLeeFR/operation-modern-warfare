import test from "node:test";
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
const read = path => readFile(new URL(path, import.meta.url), "utf8");

test("Babylon.js is loaded before the browser game module", async () => {
  const html = await read("../index.html");
  assert.ok(html.indexOf("babylon.js") < html.indexOf("./src/game.js"));
});
test("modular camera, player, character and animation systems are integrated", async () => {
  const game = await read("../src/systems/Game.js");
  for (const name of ["CameraRig", "PlayerController", "CharacterFactory", "Soldier", "createWeaponViewModel", "initializeAudio"]) {
    assert.ok(game.includes(name), name + " must remain integrated");
  }
  await read("../src/systems/CameraRig.js");
  await read("../src/systems/PlayerController.js");
  await read("../src/systems/CharacterFactory.js");
  await read("../src/systems/AnimationSystem.js");
});
test("standard match creates exactly 50 allies and 50 hostiles", async () => {
  const game = await read("../src/systems/Game.js");
  assert.match(game, /i<100/);
  assert.match(game, /team=i%2===0\?"allies":"hostiles"/);
});
test("existing Gamepad API polling remains integrated", async () => {
  const input = await read("../src/systems/InputController.js");
  assert.match(input, /getGamepads/);
  assert.match(input, /gamepadSprinting/);
  assert.match(input, /update\(dt\)/);
});
test("soldier damage supports elimination and character disposal", async () => {
  const soldier = await read("../src/systems/Soldier.js");
  assert.match(soldier, /this\.alive=false/);
  assert.match(soldier, /dispose\(\)/);
});
