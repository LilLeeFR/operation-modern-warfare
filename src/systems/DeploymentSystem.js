export const FACTIONS = Object.freeze([
  { id: "united-states", name: "United States", flag: "🇺🇸", uniformStyle: "woodland", accent: "#4b78a8" },
  { id: "japan", name: "Japan", flag: "🇯🇵", uniformStyle: "woodland", accent: "#bc4148" },
  { id: "united-kingdom", name: "United Kingdom", flag: "🇬🇧", uniformStyle: "woodland", accent: "#4567a3" },
  { id: "germany", name: "Germany", flag: "🇩🇪", uniformStyle: "woodland", accent: "#d0ad42" },
  { id: "france", name: "France", flag: "🇫🇷", uniformStyle: "woodland", accent: "#4778b5" },
  { id: "russia", name: "Russia", flag: "🇷🇺", uniformStyle: "winter", accent: "#6f91b8" },
  { id: "china", name: "China", flag: "🇨🇳", uniformStyle: "woodland", accent: "#bd3c35" },
  { id: "canada", name: "Canada", flag: "🇨🇦", uniformStyle: "woodland", accent: "#bd4242" },
  { id: "australia", name: "Australia", flag: "🇦🇺", uniformStyle: "desert", accent: "#4d78a5" },
  { id: "italy", name: "Italy", flag: "🇮🇹", uniformStyle: "woodland", accent: "#4d9270" }
]);

export const MAP_IDS = Object.freeze(["urban", "desert", "forest", "mountain", "coastal", "industrial"]);
export const MISSION_IDS = Object.freeze(["secure", "sabotage", "recon"]);
export const SQUAD_ORDERS = Object.freeze(["advance", "hold", "flank", "defend", "regroup"]);
export const SQUAD_COMPOSITIONS = Object.freeze(["balanced", "assault", "recon", "support", "defensive"]);
export const SPAWN_LOCATIONS = Object.freeze(["base", "forward", "east"]);
export const CLASS_IDS = Object.freeze(["assault", "medic", "engineer", "support", "recon", "antiVehicle"]);
export const WEAPON_IDS = Object.freeze(["serviceRifle", "carbine", "smg", "pistol", "shotgun", "marksman", "sniper", "lmg", "rocketLauncher"]);
export const ARMOR_IDS = Object.freeze(["standard", "reinforced", "light"]);
export const UNIFORM_IDS = Object.freeze(["woodland", "desert", "urban", "snow"]);

export function getFactionVisual(factionId) {
  return FACTIONS.find(faction => faction.id === factionId) || FACTIONS[0];
}

export class DeploymentSystem {
  read(documentRef = document) {
    const value = id => documentRef.getElementById(id)?.value;
    const requestedCountry = value("countrySelect") || "united-states";
    const requestedOpponent = value("opponentSelect") || "russia";
    const playerFaction = FACTIONS.some(faction => faction.id === requestedCountry) ? requestedCountry : "united-states";
    let opponentFaction = FACTIONS.some(faction => faction.id === requestedOpponent) ? requestedOpponent : "russia";
    if (opponentFaction === playerFaction) opponentFaction = FACTIONS.find(faction => faction.id !== playerFaction)?.id || "russia";
    const mapId = value("mapSelect") || "urban";
    const missionType = value("missionSelect") || "secure";
    const spawnLocation = value("spawnSelect") || "base";
    const squadDoctrine = value("squadDoctrine") || "advance";
    const squadComposition = value("squadComposition") || "balanced";
    const classId = value("preClassSelect") || "assault";
    const weaponId = value("preWeaponSelect") || "serviceRifle";
    const armorId = value("preArmorSelect") || "standard";
    const uniformId = value("preUniformSelect") || "woodland";
    return Object.freeze({
      playerFaction,
      opponentFaction,
      mapId: MAP_IDS.includes(mapId) ? mapId : "urban",
      missionType: MISSION_IDS.includes(missionType) ? missionType : "secure",
      spawnLocation: SPAWN_LOCATIONS.includes(spawnLocation) ? spawnLocation : "base",
      squadDoctrine: SQUAD_ORDERS.includes(squadDoctrine) ? squadDoctrine : "advance",
      squadComposition: SQUAD_COMPOSITIONS.includes(squadComposition) ? squadComposition : "balanced",
      classId: CLASS_IDS.includes(classId) ? classId : "assault",
      weaponId: WEAPON_IDS.includes(weaponId) ? weaponId : "serviceRifle",
      armorId: ARMOR_IDS.includes(armorId) ? armorId : "standard",
      uniformId: UNIFORM_IDS.includes(uniformId) ? uniformId : "woodland"
    });
  }
}
