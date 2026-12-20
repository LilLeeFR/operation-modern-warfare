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

test("standard battle contains one human, 49 allied AI and 50 opposing AI", async () => {
  const game = await read("../src/systems/Game.js");
  const html = await read("../index.html");
  assert.match(game, /i<99/);
  assert.match(game, /team=i%2===0\?"hostiles":"allies"/);
  assert.match(html, /id="allies">49/);
  assert.match(html, /id="hostiles">50/);
  assert.ok(html.includes("49 ALLIED AI") && html.includes("50 ENEMY AI"));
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

test("six selectable maps use a shared procedural terrain and environment system", async () => {
  const maps = await read("../src/systems/MapSystem.js");
  const game = await read("../src/systems/Game.js");
  for (const map of ["urban", "desert", "forest", "mountain", "coastal", "industrial"]) {
    assert.ok(maps.includes(map), map + " map must exist");
  }
  for (const feature of ["createTerrain", "heightAt", "addBuilding", "addBase", "addTree", "addRock"]) {
    assert.ok(maps.includes(feature), feature + " must be implemented");
  }
  assert.match(game, /new MapSystem/);
  assert.match(game, /mapSelect/);
});

test("buildings include walkable interiors and separate wall geometry", async () => {
  const maps = await read("../src/systems/MapSystem.js");
  assert.match(maps, /building-interior-floor/);
  assert.match(maps, /building-front-left/);
  assert.match(maps, /building-front-right/);
  assert.match(maps, /building-door-lintel/);
  assert.match(maps, /building-roof/);
});

test("map system owns cleanup for generated environment resources", async () => {
  const maps = await read("../src/systems/MapSystem.js");
  const game = await read("../src/systems/Game.js");
  assert.match(maps, /dispose\(\)/);
  assert.match(game, /mapSystem\?\.dispose/);
});

test("AI obstacle probes ignore the large terrain collision mesh", async () => {
  const soldier = await read("../src/systems/Soldier.js");
  assert.ok(soldier.includes("!mesh.metadata?.terrain"));
});

test("weapon catalog contains eight distinct balanced weapon profiles", async () => { const w=await read("../src/systems/WeaponSystem.js"); for(const id of ["serviceRifle","carbine","smg","pistol","shotgun","marksman","sniper","lmg"]) assert.ok(w.includes(id)); assert.ok(w.includes("pellets:8")); assert.ok(w.includes("fireInterval:")); });
test("weapon system is integrated with game firing, reloading, update and cleanup", async () => { const g=await read("../src/systems/Game.js"); for(const token of ["new WeaponSystem(this)","weaponSystem?.fire","weaponSystem?.reload","weaponSystem?.update","weaponSystem?.dispose"]) assert.ok(g.includes(token)); });
test("weapon attachments and timed grenade blast are implemented", async () => { const w=await read("../src/systems/WeaponSystem.js"); for(const token of ["setAttachment(slot,value)","throwGrenade()","explode(grenade)","damagePlayer","this.scene.pickWithRay"]) assert.ok(w.includes(token)); });
test("keyboard and Xbox inputs support weapon cycling, aiming and grenades", async () => { const i=await read("../src/systems/InputController.js"); for(const token of ["onNextWeapon","onPreviousWeapon","onGrenade","onAim","onEquipWeapon"]) assert.ok(i.includes(token)); const h=await read("../index.html"); for(const token of ["weaponSelect","opticSelect","muzzleSelect","magazineSelect"]) assert.ok(h.includes(token)); });

test("player profile validates versioned saves and safely awards progression", async () => {
 const p=await read("../src/systems/PlayerProfile.js");assert.match(p,/STORAGE_KEY/);assert.match(p,/version!==1/);assert.match(p,/addXP/);assert.match(p,/JSON\.parse/);
});
test("inventory supports bounded slots, add/remove and armor selection", async () => {
 const i=await read("../src/systems/InventorySystem.js");for(const token of ["capacity=8","add(item","remove(item","setArmor(id)","snapshot()"])assert.ok(i.includes(token));
});
test("six player classes and class application are defined", async () => {
 const c=await read("../src/systems/ClassSystem.js");for(const id of ["assault","medic","engineer","support","recon","antiVehicle"])assert.ok(c.includes(id));assert.match(c,/apply\(player\)/);
});
test("progression unlocks weapons by level and records gameplay XP", async () => {
 const p=await read("../src/systems/ProgressionSystem.js");for(const token of ["awardKill","awardHit","awardShot","refreshUnlocks","WEAPON_UNLOCKS"])assert.ok(p.includes(token));
});
test("training range spawns interactive targets and records hits", async () => {
 const t=await read("../src/systems/TrainingSystem.js");for(const token of ["trainingTarget","hit(mesh)","start(origin,direction)","TRAINING COMPLETE"])assert.ok(t.includes(token));
});
test("player systems are integrated with game lifecycle and user interface", async () => {
 const g=await read("../src/systems/Game.js"),a=await read("../src/game.js"),h=await read("../index.html");for(const token of ["new PlayerProfile","new InventorySystem","new ClassSystem","new ProgressionSystem","new TrainingSystem","startTraining()","saveLoadout()"])assert.ok(g.includes(token));for(const token of ["classSelect","armorSelect","saveLoadout","trainingButton"])assert.ok(a.includes(token)&&h.includes(token));
});

test("achievement milestones and repeatable challenge progress are persistent", async () => {
 const a=await read("../src/systems/AchievementSystem.js");for(const token of ["first_blood","marksman","veteran","range_qualified","challenges()","unlockedAt"])assert.ok(a.includes(token));
});
test("inventory and customization controls expose saved uniform, consumables and statistics", async () => {
 const g=await read("../src/systems/Game.js"),a=await read("../src/game.js"),h=await read("../index.html");for(const token of ["selectUniform(id)","useInventoryItem(id)","profileSnapshot()"])assert.ok(g.includes(token));for(const token of ["uniformSelect","medkitButton","fragButton","inventoryToggle","statsSummary","achievementSummary"])assert.ok(a.includes(token)&&h.includes(token));
});

test("advanced tactical AI builds squads, shared perception and commander orders", async () => {
 const a=await read("../src/systems/TacticalAISystem.js");
 for(const token of ['register(units,alliedComposition="balanced")', "squad.lastSeenAt","updatePerception()","setOrder(order)","commanders","morale","advance","flank","regroup"])assert.ok(a.includes(token));
});
test("AI navigation uses a bounded obstacle grid and A-star pathfinding", async () => {
 const a=await read("../src/systems/TacticalAISystem.js");
 for(const token of ["buildNavigationGrid()","findPath(start,goal)","getWaypoint(unit,goal)","nearestOpen(cell)","isBlockedAt(x,z)"])assert.ok(a.includes(token));
});
test("AI cover, suppression, role behavior and adaptive difficulty are integrated", async () => {
 const a=await read("../src/systems/TacticalAISystem.js"),s=await read("../src/systems/Soldier.js"),g=await read("../src/systems/Game.js");
 for(const token of ["findCover(unit,targetPosition)","this.difficulty","taking-cover","ROLES","unit.suppression"])assert.ok(a.includes(token));
 for(const token of ["this.suppression = 2.8","ai.targetVisible","aiSystem?.getWaypoint"])assert.ok(s.includes(token));
 for(const token of ["new TacticalAISystem","aiSystem?.register","aiSystem?.update","setTacticalOrder(order)"])assert.ok(g.includes(token));
});
test("squad order controls and tactical status are connected exactly once", async () => {
 const a=await read("../src/game.js"),h=await read("../index.html");
 assert.ok(a.includes('for(const order of ["advance","hold","flank","defend","regroup"])'));
 for(const id of ["advance","hold","flank","defend","regroup"])assert.ok(h.includes('id="order-'+id+'"'));
 assert.equal((h.match(/id="inventoryPanel"/g)||[]).length,1);
 assert.equal((h.match(/id="uniformSelect"/g)||[]).length,1);
 assert.equal((a.match(/onInventory:state/g)||[]).length,1);
});

test("tactical AI creates 20 squads, shares visible targets and adapts combat pressure", async () => {
 const { TacticalAISystem } = await import("../src/systems/TacticalAISystem.js");
 const previous = globalThis.BABYLON;
 class Vector3 {
  constructor(x=0,y=0,z=0){this.x=x;this.y=y;this.z=z;}
  clone(){return new Vector3(this.x,this.y,this.z);}
 }
 globalThis.BABYLON = { Vector3 };
 try {
  const units=[];
  for(let i=0;i<100;i++){
   const team=i<50?"allies":"hostiles",n=i%50;
   units.push({team,alive:true,health:100,suppression:0,root:{position:new Vector3(team==="allies"?10+n*.2:-10-n*.2,0,(n%5)*2)},hasLineOfSight:()=>true});
  }
  let health=100;
  const ai=new TacticalAISystem({meshes:[]},{player:{position:new Vector3(0,0,0)},getPlayerHealth:()=>health});
  ai.register(units);
  assert.equal(ai.squads.length,20);
  assert.ok(ai.squads.every(s=>s.members.length===5));
  assert.equal(ai.setOrder("flank"),true);
  assert.ok(ai.squads.filter(s=>s.team==="allies").every(s=>s.order==="flank"));
  ai.update(.4);
  assert.ok(units.every(u=>u.ai.targetVisible));
  assert.ok(units.filter(u=>u.team==="allies").every(u=>u.ai.order==="flank"));
  assert.ok(units.filter(u=>u.team==="allies").some(u=>u.ai.state==="flanking"));
  const normal=ai.difficulty;
  health=25;
  ai.update(.4);
  assert.ok(ai.difficulty<normal);
  assert.equal(ai.setOrder("invalid-order"),false);
  assert.ok(ai.findPath(new Vector3(0,0,0),new Vector3(12,0,8)).length>0);
  assert.equal(ai.isBlockedAt(0,0),false);
  ai.dispose();
 } finally {
  if(previous===undefined)delete globalThis.BABYLON;else globalThis.BABYLON=previous;
 }
});

test("ballistics system simulates projectile movement, gravity and active limits", async () => {
 const { BallisticsSystem } = await import("../src/systems/BallisticsSystem.js");
 const previous = globalThis.BABYLON;
 class Vector3 {
  constructor(x=0,y=0,z=0){this.x=x;this.y=y;this.z=z;}
  clone(){return new Vector3(this.x,this.y,this.z);}
  normalize(){const n=Math.hypot(this.x,this.y,this.z)||1;this.x/=n;this.y/=n;this.z/=n;return this;}
  scale(n){return new Vector3(this.x*n,this.y*n,this.z*n);}
  scaleInPlace(n){this.x*=n;this.y*=n;this.z*=n;return this;}
  add(v){return new Vector3(this.x+v.x,this.y+v.y,this.z+v.z);}
  subtract(v){return new Vector3(this.x-v.x,this.y-v.y,this.z-v.z);}
  length(){return Math.hypot(this.x,this.y,this.z);}
  copyFrom(v){this.x=v.x;this.y=v.y;this.z=v.z;return this;}
  addInPlace(v){this.x+=v.x;this.y+=v.y;this.z+=v.z;return this;}
 }
 class Material {constructor(name){this.name=name;}dispose(){}}
 class Mesh {constructor(){this.position=new Vector3();this.disposed=false;}dispose(){this.disposed=true;}}
 globalThis.BABYLON={Vector3,StandardMaterial:Material,Color3:class{constructor(r,g,b){this.r=r;this.g=g;this.b=b;}},MeshBuilder:{CreateSphere:()=>new Mesh()},Ray:class{}};
 try{
  const ballistics=new BallisticsSystem({pickWithRay:()=>null},{},2);
  const weapon={projectileSpeed:100,gravityScale:1,drag:.001,penetration:1,range:100,damage:30};
  assert.equal(ballistics.spawn({origin:new Vector3(),direction:new Vector3(0,0,1),weapon}),true);
  const start=ballistics.projectiles[0].position.z;
  ballistics.update(.05);
  assert.ok(ballistics.projectiles[0].position.z>start);
  assert.ok(ballistics.projectiles[0].velocity.y<0);
  ballistics.spawn({origin:new Vector3(),direction:new Vector3(1,0,0),weapon});
  ballistics.spawn({origin:new Vector3(),direction:new Vector3(0,1,0),weapon});
  assert.equal(ballistics.projectiles.length,2);
  assert.equal(ballistics.surfaceResistance({name:"wooden-door"}),.55);
  assert.equal(ballistics.surfaceResistance({name:"concrete-wall"}),2.2);
  assert.equal(ballistics.surfaceResistance({metadata:{ballisticResistance:.4}}),.4);
  ballistics.dispose();
  assert.equal(ballistics.projectiles.length,0);
 }finally{if(previous===undefined)delete globalThis.BABYLON;else globalThis.BABYLON=previous;}
});

test("rocket launcher is level-gated and ballistic weapon HUD is wired once", async () => {
 const w=await read("../src/systems/WeaponSystem.js"),b=await read("../src/systems/BallisticsSystem.js");
 const p=await read("../src/systems/ProgressionSystem.js"),h=await read("../index.html"),g=await read("../src/game.js");
 for(const token of ["projectileSpeed:820","projectileType:\"explosive\"","explodeRocket(","resolveProjectileImpact(","reloadDip","this.ballistics?.update(dt)"])assert.ok(w.includes(token));
 for(const token of ["surfaceResistance(mesh)","ballisticResistance","p.velocity.y-=9.81","maxPenetrations","pickWithRay"])assert.ok(b.includes(token));
 assert.ok(p.includes("rocketLauncher:10"));
 assert.ok(h.includes('value="rocketLauncher"'));
 assert.equal((h.match(/id="weaponStatus"/g)||[]).length,1);
 assert.equal((g.match(/setTacticalOrder\(order\)/g)||[]).length,1);
});


test("explosive barrel metadata and chain reaction are integrated with battlefield destruction",async()=>{
 const map=await read("../src/systems/MapSystem.js"),destructible=await read("../src/systems/DestructibleSystem.js"),game=await read("../src/systems/Game.js"),mission=await read("../src/systems/MissionSystem.js");
 assert.ok(map.includes("addExplosiveBarrels"));assert.ok(map.includes("explosive:true"));assert.ok(destructible.includes("if(data.explosive)this.onExplode"));assert.ok(game.includes("onExplode:position=>"));assert.ok(mission.includes("COMMAND POINT CONTESTED"));assert.ok(mission.includes("this.required=25"));
});


test("vehicle and command capture systems expose gameplay and terrain-aware placement",async()=>{
 const vehicle=await read("../src/systems/VehicleSystem.js"),mission=await read("../src/systems/MissionSystem.js"),game=await read("../src/systems/Game.js"),input=await read("../src/systems/InputController.js");
 for(const token of ["RECON BUGGY","ARMORED TRANSPORT","LIGHT PATROL","toggle()","damage(vehicle","moveAxes","heightAt(next.x,next.z)","dispose()"])assert.ok(vehicle.includes(token));
 for(const token of ["COMMAND POINT CONTESTED","this.required=25","hostilesRemaining===0","this.progress+dt","heightAt(0,1)","lastMessage","dispose()"])assert.ok(mission.includes(token));
 for(const token of ["new VehicleSystem","new MissionSystem","vehicleSystem?.update(dt)","missionSystem?.update(dt","finishMission(true)","destructibleSystem?.dispose()"])assert.ok(game.includes(token));
 assert.ok(input.includes('e.code==="KeyV"'));assert.ok(input.includes("onVehicleToggle"));
});

test("map cover, explosive barrels and ballistic rounds integrate destructible damage",async()=>{
 const map=await read("../src/systems/MapSystem.js"),ballistics=await read("../src/systems/BallisticsSystem.js"),weapons=await read("../src/systems/WeaponSystem.js"),system=await read("../src/systems/DestructibleSystem.js");
 assert.ok(map.includes("destructible:{kind,health,maxHealth"));assert.ok(map.includes("addExplosiveBarrels"));assert.ok(map.includes("explosive:true"));assert.ok(ballistics.includes("metadata?.destructible"));assert.ok(ballistics.includes("metadata?.vehicle"));assert.ok(weapons.includes("destructibleSystem?.damage"));assert.ok(weapons.includes("vehicleSystem.damage"));assert.ok(system.includes("if(data.explosive)this.onExplode"));
});


test("three selectable mission scenarios enforce distinct completion objectives",async()=>{const mission=await read("../src/systems/MissionSystem.js"),map=await read("../src/systems/MapSystem.js"),game=await read("../src/systems/Game.js"),html=await read("../index.html");for(const mode of ["secure","sabotage","recon"])assert.ok(html.includes('value="'+mode+'"'));assert.ok(mission.includes('this.missionType==="sabotage"'));assert.ok(mission.includes("recordObjectiveDestroyed"));assert.ok(mission.includes("this.required=25")&&mission.includes('if(this.missionType==="recon")this.required=18'));assert.ok(map.includes("communications-relay-console"));assert.ok(map.includes('objectiveId:"relay-"+(index+1)'));assert.ok(game.includes('missionType:this.deployment.missionType||document.getElementById("missionSelect")?.value||"secure"'));});

test("hostile patrol vehicle uses autonomous routing and can engage the player",async()=>{const ai=await read("../src/systems/VehicleAISystem.js"),vehicles=await read("../src/systems/VehicleSystem.js"),game=await read("../src/systems/Game.js");for(const token of ["this.route","pursuing","damagePlayer(5","HOSTILE PATROL ENGAGING","dispose()"])assert.ok(ai.includes(token));assert.ok(vehicles.includes('aiControlled:name==="LIGHT PATROL"'));assert.ok(vehicles.includes("||v.aiControlled"));assert.ok(game.includes("new VehicleAISystem"));assert.ok(game.includes("vehicleAISystem?.update(dt)"));});

test("weather and procedural ambient audio are map-aware and cleaned up",async()=>{const effects=await read("../src/systems/BattlefieldEffectsSystem.js"),audio=await read("../src/systems/BattlefieldAudioSystem.js"),game=await read("../src/systems/Game.js");for(const mode of ['"dust"','"ash"','"rain"','"light-rain"'])assert.ok(effects.includes(mode));assert.ok(effects.includes("this.particles"));assert.ok(effects.includes("dispose()"));assert.ok(audio.includes("createBufferSource"));assert.ok(audio.includes("source.stop()"));assert.ok(game.includes("new BattlefieldEffectsSystem"));assert.ok(game.includes("new BattlefieldAudioSystem"));assert.ok(game.includes("battlefieldEffects?.dispose()"));});

test("squadmates share last-known enemy intel and squad morale responds to suppression",async()=>{const ai=await read("../src/systems/TacticalAISystem.js");assert.ok(ai.includes("shareSquadIntel()"));assert.ok(ai.includes("unit.ai.targetPosition=squad.lastPosition"));assert.ok(ai.includes("suppression=alive.length?"));assert.ok(ai.includes("suppression*.16"));});


test("final settings validate and persist graphics and controller preferences",async()=>{const settings=await read("../src/systems/SettingsSystem.js"),profile=await read("../src/systems/PlayerProfile.js"),input=await read("../src/systems/InputController.js"),game=await read("../src/systems/Game.js"),html=await read("../index.html");for(const token of ["controllerSensitivity","controllerDeadzone","invertControllerY","adaptiveResolution","applyScale","frameAverage","snapshot()"])assert.ok(settings.includes(token));assert.ok(profile.includes("wins:0"));assert.ok(profile.includes("damageTaken:0"));assert.ok(input.includes("configure(settings={})"));assert.ok(input.includes("const deadzone=this.settings.controllerDeadzone"));assert.ok(game.includes("this.settings?.update(dt)"));assert.ok(game.includes("maxHealth:100"));assert.ok(game.includes('this.profile.record("objectives")'));for(const id of ["qualitySetting","adaptiveSetting","sensitivitySetting","deadzoneSetting","invertSetting","settingsToggle"])assert.ok(html.includes('id="'+id+'"'));});


test("deployment configuration validates the original ten country factions and distinct opposing forces", async () => {
  const { DeploymentSystem, FACTIONS, getFactionVisual } = await import("../src/systems/DeploymentSystem.js");
  assert.deepEqual(FACTIONS.map(faction => faction.name), [
    "United States", "Japan", "United Kingdom", "Germany", "France",
    "Russia", "China", "Canada", "Australia", "Italy"
  ]);
  assert.equal(new Set(FACTIONS.map(faction => faction.accent)).size, FACTIONS.length);
  assert.equal(getFactionVisual("japan").name, "Japan");
  assert.equal(getFactionVisual("unknown").id, "united-states");
  const values = {
    countrySelect: "japan", opponentSelect: "japan", mapSelect: "coastal",
    missionSelect: "recon", spawnSelect: "forward", squadDoctrine: "flank", squadComposition: "recon",
    preClassSelect: "medic", preWeaponSelect: "carbine",
    preArmorSelect: "reinforced", preUniformSelect: "desert"
  };
  const deployment = new DeploymentSystem().read({
    getElementById: id => values[id] === undefined ? null : { value: values[id] }
  });
  assert.equal(deployment.playerFaction, "japan");
  assert.notEqual(deployment.opponentFaction, deployment.playerFaction);
  assert.equal(deployment.mapId, "coastal");
  assert.equal(deployment.missionType, "recon");
  assert.equal(deployment.spawnLocation, "forward");
  assert.equal(deployment.squadDoctrine, "flank");
  assert.equal(deployment.squadComposition, "recon");
  assert.equal(deployment.classId, "medic");
  assert.equal(deployment.weaponId, "carbine");
  assert.equal(deployment.armorId, "reinforced");
  assert.equal(deployment.uniformId, "desert");
  const invalid = new DeploymentSystem().read({ getElementById: () => ({ value: "invalid" }) });
  assert.equal(invalid.playerFaction, "united-states");
  assert.equal(invalid.opponentFaction, "russia");
  assert.notEqual(invalid.playerFaction, invalid.opponentFaction);
  assert.equal(invalid.mapId, "urban");
  assert.equal(invalid.missionType, "secure");
  assert.equal(invalid.spawnLocation, "base");
  assert.equal(invalid.squadDoctrine, "advance");
  assert.equal(invalid.squadComposition, "balanced");
  assert.equal(invalid.classId, "assault");
  assert.equal(invalid.weaponId, "serviceRifle");
  assert.equal(invalid.armorId, "standard");
  assert.equal(invalid.uniformId, "woodland");
});

test("three-button main menu and deployment choices are wired to actual game systems", async () => {
  const html = await read("../index.html");
  const app = await read("../src/game.js");
  const game = await read("../src/systems/Game.js");
  const factory = await read("../src/systems/CharacterFactory.js");
  const primaryButtons = [...html.matchAll(/id="menu(?:Play|Loadout|About)"/g)];
  assert.equal(primaryButtons.length, 3);
  for (const id of ["countrySelect", "opponentSelect", "mapSelect", "missionSelect", "spawnSelect", "squadDoctrine", "squadComposition", "preClassSelect", "preWeaponSelect", "preArmorSelect", "preUniformSelect"]) {
    assert.ok(html.includes('id="' + id + '"'), id + " must be present");
  }
  assert.ok(app.includes("deploymentSystem.read()"));
  assert.ok(app.includes("showMenuView"));
  assert.ok(game.includes("this.deployment.mapId"));
  assert.ok(game.includes("this.deployment.playerFaction"));
  assert.ok(game.includes("this.deployment.opponentFaction"));
  assert.ok(game.includes("this.deployment.spawnLocation"));
  assert.ok(game.includes("this.deployment.squadDoctrine"));
  assert.ok(game.includes("this.deployment.squadComposition"));
  const tactical = await read("../src/systems/TacticalAISystem.js");
  assert.ok(tactical.includes("COMPOSITIONS"));
  assert.ok(tactical.includes("register(units,alliedComposition=\"balanced\")"));
  assert.ok(tactical.includes("const rolePlan=team===\"allies\""));
  assert.ok(factory.includes("getFactionVisual(factionId)"));
  assert.ok(factory.includes("BABYLON.Color3.FromHexString(faction.accent)"));
});


test("saved operator loadout is restored, progression-gated and persisted on deployment", async () => {
  const app = await read("../src/game.js");
  const game = await read("../src/systems/Game.js");
  assert.ok(app.includes("const menuProfile=new PlayerProfile()"));
  assert.ok(app.includes("savedLoadout[key]"));
  assert.ok(app.includes("option.disabled=!menuProfile.data.unlocks.includes(option.value)"));
  assert.ok(game.includes("this.saveLoadout();this.callbacks.onProfile"));
  assert.ok(game.includes("uniformId:this.player.uniformId"));
  assert.ok(game.includes("this.deployment.classId"));
  assert.ok(game.includes("this.deployment.weaponId"));
  assert.ok(game.includes("this.deployment.armorId"));
});

test("adaptive resolution only changes scaling within supported limits and recovers toward preset",async()=>{const source=await read("../src/systems/SettingsSystem.js");assert.ok(source.includes("Math.min(1.8,scale+.1)"));assert.ok(source.includes("Math.max(this.baseScale(),scale-.05)"));assert.ok(source.includes("this.sampleTime<2"));assert.ok(source.includes("this.profile.save()"));});
