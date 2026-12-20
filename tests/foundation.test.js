import test from "node:test";
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";

const read = path => readFile(new URL(path, import.meta.url), "utf8");

test("Babylon.js is loaded before the browser game module", async () => {
  const html = await read("../index.html");
  assert.ok(html.indexOf("babylon.js") < html.indexOf("./src/game.js"));
});

test("camera, player, character and animation systems are modular and integrated", async () => {
  const game = await read("../src/systems/Game.js");
  for (const name of ["CameraRig", "PlayerController", "CharacterFactory", "Soldier"]) {
    assert.ok(game.includes(name), name + " must be integrated");
  }
  await read("../src/systems/CameraRig.js");
  await read("../src/systems/PlayerController.js");
  await read("../src/systems/CharacterFactory.js");
  await read("../src/systems/AnimationSystem.js");
});

test("standard formation creates exactly 50 allies and 50 hostiles", async () => {
  const game = await read("../src/systems/Game.js");
  assert.match(game, /createFormation\("allies", 50/);
  assert.match(game, /createFormation\("hostiles", 50/);
});

test("existing Gamepad API polling remains integrated", async () => {
  const input = await read("../src/systems/InputController.js");
  assert.match(input, /getGamepads/);
  assert.match(input, /gamepadSprinting/);
  assert.match(input, /update\(dt\)/);
});

test("soldier damage is bounded and transitions to eliminated", async () => {
  const soldier = await read("../src/systems/Soldier.js");
  assert.match(soldier, /Math\.max\(0, this\.health - amount\)/);
  assert.match(soldier, /this\.alive = false/);
});
