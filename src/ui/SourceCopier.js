// Main-menu "COPY ALL CODE" helper.
// Collects every project source file and puts the whole thing on the clipboard.
//
// Load order for each file:
//   1. the site you are playing on (exactly what is running), then
//   2. raw.githubusercontent.com on the main branch (for files the deployment excludes,
//      such as tests, package.json and the README).
// Nothing is dropped silently: if any file cannot be loaded, the output is clearly
// marked INCOMPLETE and the missing paths are listed.

const OWNER = "LilLeeFR";
const REPO = "operation-modern-warfare";
const BRANCH = "main";

export const SOURCE_FILES = [
  ".assetsignore",
  ".github/workflows/ci.yml",
  "README.md",
  "copy-source.html",
  "index.html",
  "package.json",
  "wrangler.jsonc",
  "src/game.js",
  "src/ui/SourceCopier.js",
  "src/systems/AchievementSystem.js",
  "src/systems/AnimationSystem.js",
  "src/systems/BallisticsSystem.js",
  "src/systems/Battlefield.js",
  "src/systems/BattlefieldAudioSystem.js",
  "src/systems/BattlefieldEffectsSystem.js",
  "src/systems/CameraRig.js",
  "src/systems/CharacterFactory.js",
  "src/systems/ClassSystem.js",
  "src/systems/DestructibleSystem.js",
  "src/systems/Game.js",
  "src/systems/InputController.js",
  "src/systems/InventorySystem.js",
  "src/systems/MapSystem.js",
  "src/systems/MissionSystem.js",
  "src/systems/PlayerController.js",
  "src/systems/PlayerProfile.js",
  "src/systems/ProgressionSystem.js",
  "src/systems/RagdollSystem.js",
  "src/systems/SettingsSystem.js",
  "src/systems/Soldier.js",
  "src/systems/TacticalAISystem.js",
  "src/systems/TrainingSystem.js",
  "src/systems/VehicleAISystem.js",
  "src/systems/VehicleSystem.js",
  "src/systems/VisualStyle.js",
  "src/systems/WeaponAttachmentSystem.js",
  "src/systems/WeaponSystem.js",
  "tests/foundation.test.js"
];

const TEXT_FILE = /\.(js|mjs|json|jsonc|html|css|md|yml|yaml|txt)$|^\.assetsignore$/i;

async function fetchText(url) {
  const response = await fetch(url, { cache: "no-store" });
  if (!response.ok) throw new Error("HTTP " + response.status);
  const text = await response.text();
  if (!text.trim()) throw new Error("empty response");
  // A static host may answer a missing path with the HTML shell; reject that for non-HTML files.
  return text;
}

async function loadFile(path) {
  const encoded = path.split("/").map(encodeURIComponent).join("/");
  const sources = [
    "./" + encoded,
    "https://raw.githubusercontent.com/" + OWNER + "/" + REPO + "/" + BRANCH + "/" + encoded
  ];
  const errors = [];
  for (const url of sources) {
    try {
      const text = await fetchText(url);
      const looksLikeShell = !path.endsWith(".html") && /^\s*<!doctype html/i.test(text);
      if (looksLikeShell) throw new Error("server returned the HTML page instead of the file");
      return text;
    } catch (error) {
      errors.push(error.message);
    }
  }
  throw new Error(errors.join(" | "));
}

// Also pick up any file added to main that is not in the built-in list.
async function discoverExtraFiles() {
  try {
    const response = await fetch("https://api.github.com/repos/" + OWNER + "/" + REPO + "/git/trees/" + BRANCH + "?recursive=1", { cache: "no-store" });
    if (!response.ok) return [];
    const tree = await response.json();
    if (tree.truncated || !Array.isArray(tree.tree)) return [];
    return tree.tree.filter(entry => entry.type === "blob" && TEXT_FILE.test(entry.path)).map(entry => entry.path);
  } catch (error) {
    return [];
  }
}

export async function buildSource(onProgress = () => {}) {
  const extra = await discoverExtraFiles();
  const paths = [...new Set([...SOURCE_FILES, ...extra])];
  const pieces = [];
  const missing = [];
  for (let i = 0; i < paths.length; i++) {
    const path = paths[i];
    try {
      const body = await loadFile(path);
      pieces.push("\n" + "=".repeat(78) + "\nFILE: " + path + "\n" + "=".repeat(78) + "\n\n" + body + "\n");
    } catch (error) {
      // Files that exist only in this list but not yet on main are reported, not hidden.
      missing.push(path + " (" + error.message + ")");
    }
    onProgress(i + 1, paths.length, path);
  }
  const header = "OPERATION: MODERN WARFARE — COMPLETE SOURCE\n"
    + "Repository: https://github.com/" + OWNER + "/" + REPO + "\n"
    + "Files included: " + pieces.length + " of " + paths.length + "\n"
    + (missing.length ? "*** INCOMPLETE — could not load:\n  " + missing.join("\n  ") + "\n" : "All files loaded.\n");
  return { text: header + pieces.join(""), loaded: pieces.length, total: paths.length, missing };
}

async function writeClipboard(textOrPromise) {
  // Safari only allows clipboard writes inside the original tap, so the async
  // loading is handed to ClipboardItem as a promise instead of being awaited first.
  if (window.ClipboardItem && navigator.clipboard?.write) {
    const blobPromise = Promise.resolve(textOrPromise).then(value => new Blob([value], { type: "text/plain" }));
    await navigator.clipboard.write([new window.ClipboardItem({ "text/plain": blobPromise })]);
    return;
  }
  await navigator.clipboard.writeText(await textOrPromise);
}

export function setupCopyButton(button, statusEl, fallbackEl) {
  let cached = null;
  const say = (message, color) => {
    statusEl.textContent = message;
    statusEl.style.color = color || "";
  };
  const showFallback = text => {
    fallbackEl.value = text;
    fallbackEl.hidden = false;
    fallbackEl.focus();
    fallbackEl.select();
    fallbackEl.setSelectionRange(0, text.length);
  };
  const summary = result => result.loaded + "/" + result.total + " files, " + result.text.length.toLocaleString() + " characters";

  button.addEventListener("click", async () => {
    button.disabled = true;
    const original = button.textContent;
    try {
      // Second tap after a clipboard refusal: copy the cached text immediately.
      if (cached) {
        try {
          await navigator.clipboard.writeText(cached.text);
          say("Copied " + summary(cached) + ".", "#8fe0a0");
          fallbackEl.hidden = true;
        } catch (error) {
          showFallback(cached.text);
          say("Clipboard blocked. The full text is selected below — use Copy.", "#ffb070");
        }
        return;
      }
      say("Collecting source…");
      let result = null;
      const collecting = buildSource((done, total) => say("Collecting source… " + done + "/" + total)).then(value => {
        result = value;
        return value.text;
      });
      try {
        await writeClipboard(collecting);
        cached = result;
        const flag = result.missing.length ? " INCOMPLETE — missing: " + result.missing.join("; ") : "";
        say((result.missing.length ? "Copied partial source: " : "Copied ") + summary(result) + "." + flag, result.missing.length ? "#ffb070" : "#8fe0a0");
        fallbackEl.hidden = true;
      } catch (error) {
        result = result || await collecting;
        cached = result;
        showFallback(result.text);
        say("Safari/your browser blocked the clipboard (" + summary(result) + "). Tap COPY ALL CODE again, or Copy the selected text below.", "#ffb070");
      }
    } catch (error) {
      say("Could not collect the source: " + error.message, "#ff8a70");
    } finally {
      button.disabled = false;
      button.textContent = original;
    }
  });
}