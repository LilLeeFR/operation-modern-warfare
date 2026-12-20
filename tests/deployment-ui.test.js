import test from "node:test";
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";

test("actual menu event handlers navigate between PLAY, LOADOUT and ABOUT views", async () => {
  const html = await readFile(new URL("../index.html", import.meta.url), "utf8");
  const elements = new Map();
  const ids = [...html.matchAll(/id="([^"]+)"/g)].map(match => match[1]);
  assert.equal(new Set(ids).size, ids.length, "HTML element IDs must be unique");
  for (const id of ids) {
    const opening = html.match(new RegExp("<[^>]+id=\"" + id + "\"[^>]*>"))?.[0] || "";
    const select = html.match(new RegExp("<select[^>]*id=\"" + id + "\"[^>]*>([\\s\\S]*?)</select>"));
    const options = select ? [...select[1].matchAll(/<option value="([^"]+)"/g)].map(match => ({ value: match[1], disabled: false })) : [];
    const listeners = new Map();
    const element = {
      id, value: options[0]?.value || "", options, style: {}, hidden: opening.includes(" hidden"),
      disabled: false, textContent: "", type: "text",
      classList: { toggle() {} },
      addEventListener(type, callback) {
        if (!listeners.has(type)) listeners.set(type, []);
        listeners.get(type).push(callback);
      },
      dispatch(type, event = {}) {
        for (const callback of listeners.get(type) || []) callback({ target: this, ...event });
      },
      click() { this.dispatch("click"); },
      focus() {}
    };
    Object.defineProperty(element, "selectedOptions", {
      get() { return options.filter(option => option.value === element.value); }
    });
    elements.set(id, element);
  }

  const storage = new Map();
  const previous = {
    document: globalThis.document,
    window: globalThis.window,
    localStorage: globalThis.localStorage
  };
  globalThis.document = { getElementById: id => elements.get(id) || null };
  globalThis.window = { addEventListener() {} };
  globalThis.localStorage = { getItem(key) { return storage.get(key) || null; }, setItem(key, value) { storage.set(key, value); } };

  try {
    await import("../src/game.js?deployment-ui-test");
    const home = elements.get("menuHome");
    const deployment = elements.get("deploymentPanel");
    const loadout = elements.get("loadoutPanel");
    const about = elements.get("aboutPanel");

    elements.get("menuPlay").click();
    assert.equal(home.hidden, true);
    assert.equal(deployment.hidden, false);

    elements.get("deploymentBack").click();
    assert.equal(home.hidden, false);
    assert.equal(deployment.hidden, true);

    elements.get("menuLoadout").click();
    assert.equal(loadout.hidden, false);
    elements.get("preClassSelect").value = "medic";
    elements.get("preWeaponSelect").value = "carbine";
    elements.get("preArmorSelect").value = "reinforced";
    elements.get("preUniformSelect").value = "desert";
    elements.get("loadoutDone").click();
    const saved = JSON.parse(storage.values().next().value);
    assert.equal(saved.loadouts.default.classId, "medic");
    assert.equal(saved.loadouts.default.weaponId, "carbine");
    assert.equal(saved.loadouts.default.armorId, "reinforced");
    assert.equal(saved.loadouts.default.uniformId, "desert");
    assert.equal(loadout.hidden, true);
    assert.equal(home.hidden, false);

    elements.get("menuAbout").click();
    assert.equal(about.hidden, false);
    elements.get("aboutBack").click();
    assert.equal(about.hidden, true);
    assert.equal(home.hidden, false);

    const country = elements.get("countrySelect");
    const opponent = elements.get("opponentSelect");
    country.value = "russia";
    opponent.value = "russia";
    country.dispatch("change");
    assert.notEqual(country.value, opponent.value);
  } finally {
    if (previous.document === undefined) delete globalThis.document;
    else globalThis.document = previous.document;
    if (previous.window === undefined) delete globalThis.window;
    else globalThis.window = previous.window;
    if (previous.localStorage === undefined) delete globalThis.localStorage;
    else globalThis.localStorage = previous.localStorage;
  }
});
