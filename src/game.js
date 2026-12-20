import { Game } from "./systems/Game.js";
import { DeploymentSystem } from "./systems/DeploymentSystem.js";
import { PlayerProfile } from "./systems/PlayerProfile.js";
const boot=document.getElementById("boot");
const startButton=document.getElementById("startButton");
const bootMessage=document.getElementById("bootMessage");
const loadingBar=document.getElementById("loadingBar");
const hud=document.getElementById("hud");
const canvas=document.getElementById("renderCanvas");
let game;
const deploymentSystem=new DeploymentSystem();
const menuProfile=new PlayerProfile();
const savedLoadout=menuProfile.data.loadouts.default||{};
for(const [id,key] of [["preClassSelect","classId"],["preWeaponSelect","weaponId"],["preArmorSelect","armorId"],["preUniformSelect","uniformId"]]){const el=document.getElementById(id);if(el&&savedLoadout[key])el.value=savedLoadout[key];}
const preWeapon=document.getElementById("preWeaponSelect");
if(preWeapon){for(const option of preWeapon.options)option.disabled=!menuProfile.data.unlocks.includes(option.value);if(preWeapon.selectedOptions[0]?.disabled)preWeapon.value=menuProfile.data.unlocks[0]||"serviceRifle";}
function setProgress(value,message){loadingBar.style.width=value+"%";if(message)bootMessage.textContent=message;}
async function initialize(deployment){
 try{
  if(!window.BABYLON)throw new Error("Babylon.js did not load. Check your internet connection and refresh.");
  setProgress(15,"Building the rendering engine…");
  game=new Game(canvas,{onProgress:setProgress,onCounts:(a,h)=>{document.getElementById("allies").textContent=a;document.getElementById("hostiles").textContent=h;},onNotice:showNotice,onControllerStatus:connected=>showNotice(connected?"Xbox controller connected":"Controller disconnected"),onPlayerHealth:value=>{const el=document.getElementById("health");if(el)el.textContent=value;},onKills:value=>{const el=document.getElementById("kills");if(el)el.textContent=value;},onObjective:value=>{const el=document.getElementById("objectiveText");if(el)el.textContent=value;},onVehicleStatus:value=>{const el=document.getElementById("vehicleStatus");if(el)el.textContent=value;},onTacticalStatus:value=>{const el=document.getElementById("tacticalStatus");if(el)el.textContent=value;},
   onProfile:state=>{const el=document.getElementById("profileLevel");if(el)el.textContent="LV "+state.level;const stats=document.getElementById("statsSummary");if(stats&&state.stats)stats.textContent="K "+state.stats.kills+" · H "+state.stats.hits+" · XP "+state.xp;const ach=document.getElementById("achievementSummary");if(ach&&state.achievements)ach.textContent=state.achievements.filter(a=>a.unlocked).map(a=>a.name).join(" · ")||"No achievements yet";const challenges=document.getElementById("challengeSummary");if(challenges&&state.challenges)challenges.textContent=state.challenges.map(c=>c.name+" "+c.progress+"/"+c.target).join(" | ");const select=document.getElementById("weaponSelect");if(select){for(const option of select.options)option.disabled=!state.unlocks.includes(option.value);if(game?.weaponSystem)select.value=game.weaponSystem.definition.id;}},
   onInventory:state=>{const slots=document.getElementById("inventorySlots");if(slots)slots.textContent=state.slots.map(s=>s.item?s.item.toUpperCase()+" ×"+s.quantity:"— EMPTY —").join("  |  ");},

   onTrainingProgress:(hits,total)=>{const el=document.getElementById("trainingProgress");if(el)el.textContent=hits+" / "+total+" TARGETS";},
   onWeapon:state=>{const name=document.getElementById("weapon");if(name)name.textContent=state.name;const ammo=document.getElementById("ammo");if(ammo)ammo.textContent=state.ammo+" / "+state.reserve;const cls=document.getElementById("weaponClass");if(cls)cls.textContent=state.className;const grenades=document.getElementById("grenadeCount");if(grenades)grenades.textContent=state.grenades;const status=document.getElementById("weaponStatus");if(status)status.textContent=state.reloading?"RELOADING · "+Math.round(state.reloadProgress*100)+"%":"BALLISTIC PROJECTILES ACTIVE";const select=document.getElementById("weaponSelect");if(select&&game.weaponSystem&&select.value!==game.weaponSystem.definition.id)select.value=game.weaponSystem.definition.id;},
   onAim:value=>{const cross=document.getElementById("crosshair");if(cross)cross.classList.toggle("aiming",value);},
   onFactionInfo:data=>{const el=document.getElementById("factionInfo");if(el&&data)el.textContent=data.player.flag+" "+data.player.name+"  VS  "+data.opponent.flag+" "+data.opponent.name;}
  },deployment);
  await game.initialize();
  setProgress(100,"Battlefield ready. Deploy when you are ready.");
  startButton.disabled=false;startButton.textContent="DEPLOY";
  syncSettingsUI();
  const loadout={classId:game.classSystem.id,weaponId:game.weaponSystem.definition.id,armorId:game.inventory.equipment.armor,uniformId:game.player.uniformId};
  for(const [id,key] of [["preClassSelect","classId"],["preWeaponSelect","weaponId"],["preArmorSelect","armorId"],["preUniformSelect","uniformId"],["classSelect","classId"],["weaponSelect","weaponId"],["armorSelect","armorId"],["uniformSelect","uniformId"]]){const el=document.getElementById(id);if(el)el.value=loadout[key];}
 }catch(error){bootMessage.textContent="Initialization failed: "+error.message;startButton.textContent="RETRY DEPLOYMENT";startButton.disabled=false;game?.dispose();game=null;console.error(error);throw error;}
}
function showNotice(message){const el=document.getElementById("notice");el.textContent=message;el.style.opacity="1";clearTimeout(showNotice.timer);showNotice.timer=setTimeout(()=>el.style.opacity="0",1600);}
startButton.addEventListener("click",async()=>{
 if(startButton.disabled)return;
 startButton.disabled=true;
 try{
  const deployment=deploymentSystem.read();
  bootMessage.textContent="Validating deployment orders…";
  if(!game)await initialize(deployment);
  await game.start();
  boot.style.display="none";hud.style.display="block";canvas.focus();
 }catch(error){
  bootMessage.textContent="Deployment could not start: "+error.message;
  startButton.disabled=false;
  console.error(error);
 }
});
document.getElementById("classSelect")?.addEventListener("change",e=>game?.selectClass(e.target.value));
document.getElementById("armorSelect")?.addEventListener("change",e=>game?.selectArmor(e.target.value));
document.getElementById("saveLoadout")?.addEventListener("click",()=>game?.saveLoadout());
document.getElementById("trainingButton")?.addEventListener("click",()=>game?.startTraining());
document.getElementById("uniformSelect")?.addEventListener("change",e=>game?.selectUniform(e.target.value));
document.getElementById("medkitButton")?.addEventListener("click",()=>game?.useInventoryItem("medkit"));
document.getElementById("fragButton")?.addEventListener("click",()=>game?.useInventoryItem("frag"));
document.getElementById("inventoryToggle")?.addEventListener("click",()=>{const p=document.getElementById("inventoryPanel");if(p)p.hidden=!p.hidden;});
document.getElementById("settingsToggle")?.addEventListener("click",()=>{const p=document.getElementById("settingsPanel");if(p){p.hidden=!p.hidden;if(!p.hidden)syncSettingsUI();}});
document.getElementById("closeSettings")?.addEventListener("click",()=>{const p=document.getElementById("settingsPanel");if(p)p.hidden=true;});
function syncSettingsUI(){const s=game?.settings?.data;if(!s)return;const set=(id,value)=>{const el=document.getElementById(id);if(el)el.type==="checkbox"?el.checked=!!value:el.value=String(value);};set("qualitySetting",s.quality);set("adaptiveSetting",s.adaptiveResolution);set("sensitivitySetting",s.controllerSensitivity);set("deadzoneSetting",s.controllerDeadzone);set("invertSetting",s.invertControllerY);document.getElementById("sensitivityValue").textContent=s.controllerSensitivity.toFixed(1)+"×";document.getElementById("deadzoneValue").textContent=s.controllerDeadzone.toFixed(2);}
function updateSetting(key,value){if(!game?.settings)return;game.settings.set(key,value);game.input?.configure(game.settings.data);}
document.getElementById("qualitySetting")?.addEventListener("change",e=>updateSetting("quality",e.target.value));
document.getElementById("adaptiveSetting")?.addEventListener("change",e=>updateSetting("adaptiveResolution",e.target.checked));
document.getElementById("sensitivitySetting")?.addEventListener("input",e=>{updateSetting("controllerSensitivity",Number(e.target.value));document.getElementById("sensitivityValue").textContent=Number(e.target.value).toFixed(1)+"×";});
document.getElementById("deadzoneSetting")?.addEventListener("input",e=>{updateSetting("controllerDeadzone",Number(e.target.value));document.getElementById("deadzoneValue").textContent=Number(e.target.value).toFixed(2);});
document.getElementById("invertSetting")?.addEventListener("change",e=>updateSetting("invertControllerY",e.target.checked));
for(const order of ["advance","hold","flank","defend","regroup"])document.getElementById("order-"+order)?.addEventListener("click",()=>game?.setTacticalOrder(order));
for(const id of ["weaponSelect","opticSelect","muzzleSelect","magazineSelect"]){const el=document.getElementById(id);el?.addEventListener("change",()=>{if(!game?.weaponSystem)return;if(id==="weaponSelect")game.weaponSystem.equip(game.weaponSystem.order.indexOf(el.value));else if(id==="opticSelect")game.weaponSystem.setAttachment("optic",el.value);else if(id==="muzzleSelect")game.weaponSystem.setAttachment("muzzle",el.value);else game.weaponSystem.setAttachment("magazine",el.value);});}
window.addEventListener("beforeunload",()=>game?.dispose());

const menuViews=["menuHome","deploymentPanel","loadoutPanel","aboutPanel"];
function showMenuView(id){
 for(const viewId of menuViews){const view=document.getElementById(viewId);if(view)view.hidden=viewId!==id;}
}
document.getElementById("menuPlay")?.addEventListener("click",()=>showMenuView("deploymentPanel"));
document.getElementById("menuLoadout")?.addEventListener("click",()=>showMenuView("loadoutPanel"));
document.getElementById("menuAbout")?.addEventListener("click",()=>showMenuView("aboutPanel"));
document.getElementById("deploymentBack")?.addEventListener("click",()=>showMenuView("menuHome"));
document.getElementById("loadoutBack")?.addEventListener("click",()=>showMenuView("menuHome"));
document.getElementById("aboutBack")?.addEventListener("click",()=>showMenuView("menuHome"));
document.getElementById("loadoutDone")?.addEventListener("click",()=>{
 const loadout=menuProfile.data.loadouts.default;
 loadout.classId=document.getElementById("preClassSelect").value;
 loadout.weaponId=document.getElementById("preWeaponSelect").value;
 loadout.armorId=document.getElementById("preArmorSelect").value;
 loadout.uniformId=document.getElementById("preUniformSelect").value;
 menuProfile.save();
 showMenuView("menuHome");
});
document.getElementById("countrySelect")?.addEventListener("change",event=>{
 const opponent=document.getElementById("opponentSelect");
 if(opponent&&opponent.value===event.target.value){
  const alternative=[...opponent.options].find(option=>option.value!==event.target.value);
  if(alternative)opponent.value=alternative.value;
 }
});

