# Player systems — Stages 41–50

## Implemented
- Server-owned inventory with Medkit, Armor Plate, Ammo Crate, and Smoke Grenade consumables.
- Helmet, vest, and backpack equipment slots with validated selections and character attributes.
- Olive, Desert, and Urban uniform palettes applied to R15 BodyColors.
- Three saved loadout slots storing weapon, class, and uniform.
- Assault, Medic, Engineer, Recon, and Support classes with weapon-category restrictions, damage modifiers, and armor ratings.
- XP, levels, kill/death/shot statistics, weapon mastery counters, level-based weapon unlocks, and milestone achievements.
- Protected DataStore profile loading, periodic autosaving, and save-on-exit, with session defaults if persistence is unavailable.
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
