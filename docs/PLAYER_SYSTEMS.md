# Player systems — Stages 41–50

## Implemented
- Server-owned inventory with Medkit, Armor Plate, Ammo Crate, and Smoke Grenade consumables.
- Helmet, vest, and backpack equipment slots with validated selections and character attributes.
- Olive, Desert, and Urban uniform palettes applied to R15 BodyColors.
- Three saved loadout slots storing weapon, class, and uniform.
- Assault, Medic, Engineer, Recon, and Support classes with weapon-category restrictions, damage modifiers, and armor ratings.
- XP, levels, kill/death/shot statistics, weapon mastery counters, level-based weapon unlocks, and milestone achievements.
- Protected DataStore profile loading, periodic autosaving, and save-on-exit. If a profile load fails, the game uses temporary session defaults but blocks saving for that player session so it cannot overwrite existing progress. Successful loads and saves are logged.
- Client profile panel opened with K, with inventory, customization, loadouts, progression, achievements, and training controls.
- Generated training range with target dummies that reset after elimination.

## Controls
- K or the on-screen SOLDIER button: open/close player systems panel.
- G: existing gunsmith and weapon panel.
- Select a class, uniform, or equipment item in the player systems panel.
- Click an inventory item to use it.
- Save or load one of three loadout slots.
- Enter or leave the training range from the panel.

## Verification boundaries
Structural validation does not compile Luau or prove DataStore permissions, target-dummy behavior, character appearance, or client UI behavior. Studio runtime testing is required. DataStore access may be unavailable in Studio unless API access is enabled; the service falls back to a fresh session profile when loading fails.


## DataStore Studio testing
1. Publish the experience at least once.
2. In Studio, open File > Experience Settings > Security.
3. Enable Enable Studio Access to API Services and save.
4. Prefer a separate private test experience because Studio uses the experience's actual DataStore.
5. Start a fresh Play session and confirm Output reports a successful profile load (or that no saved profile exists).
6. Change a profile value, stop the session, then start another session and confirm the changed value is loaded.
7. Confirm Output reports a successful profile save when leaving or during the periodic autosave.

A blocked/failed load deliberately disables saves for that player session. This prevents temporary Studio permissions or service failures from replacing a real saved profile with defaults.


## Final-phase settings and persistence
- The settings panel has a separate radio audio bus volume. Sound instances tagged with the `OMW_AudioBus` attribute set to `Radio` are routed to the radio SoundGroup; other sounds use the master SoundGroup.
- The settings panel scales to the current viewport for smaller screens.
- Player profiles use schema version 2 and three bounded save attempts with backoff. Failed loads disable saving for that session.
- Actual voice and weapon/vehicle audio assets are not bundled; only original/licensed assets with verified provenance should be added.
