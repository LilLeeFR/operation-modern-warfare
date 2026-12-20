import { InputController } from "./InputController.js";
import { MapSystem } from "./MapSystem.js";
import { Soldier } from "./Soldier.js";
import { CharacterFactory } from "./CharacterFactory.js";
import { CameraRig } from "./CameraRig.js";
import { PlayerController } from "./PlayerController.js";
import { RagdollSystem } from "./RagdollSystem.js";
import { WeaponAttachmentSystem } from "./WeaponAttachmentSystem.js";
import { WeaponSystem } from "./WeaponSystem.js";
import { PlayerProfile } from "./PlayerProfile.js";
import { InventorySystem } from "./InventorySystem.js";
import { ClassSystem } from "./ClassSystem.js";
import { ProgressionSystem } from "./ProgressionSystem.js";
import { TrainingSystem } from "./TrainingSystem.js";
import { AchievementSystem } from "./AchievementSystem.js";
import { TacticalAISystem } from "./TacticalAISystem.js";
import { DestructibleSystem } from "./DestructibleSystem.js";
import { VehicleSystem } from "./VehicleSystem.js";
import { MissionSystem } from "./MissionSystem.js";
import { VehicleAISystem } from "./VehicleAISystem.js";
import { BattlefieldEffectsSystem } from "./BattlefieldEffectsSystem.js";
import { BattlefieldAudioSystem } from "./BattlefieldAudioSystem.js";
import { SettingsSystem } from "./SettingsSystem.js";
import { getFactionVisual } from "./DeploymentSystem.js";
export class Game{
 constructor(canvas,callbacks={},deployment={}){
  this.canvas=canvas;this.callbacks=callbacks;this.deployment=deployment||{};this.engine=null;this.scene=null;this.camera=null;this.player=null;
  this.soldiers=[];this.running=false;this.lastShot=0;this.lastPlayerHit=0;this.ammo=30;this.reserve=120;this.disposed=false;
  this.lastAllyCount=-1;this.lastHostileCount=-1;this.kills=0;this.weaponRoot=null;this.muzzleFlash=null;this.muzzleFlashTimer=0;this.weaponKick=0;this.audioContext=null;
 }
 async initialize(){
  this.engine=new BABYLON.Engine(this.canvas,true,{preserveDrawingBuffer:false,stencil:true,adaptToDeviceRatio:true});
  this.engine.setHardwareScalingLevel(Math.min(1.5,window.devicePixelRatio>1?1.25:1));
  this.scene=new BABYLON.Scene(this.engine);this.scene.clearColor=new BABYLON.Color4(.48,.61,.69,1);
  this.scene.collisionsEnabled=true;this.scene.gravity=new BABYLON.Vector3(0,-.32,0);
  this.cameraRig=new CameraRig(this.scene,this.canvas);
  this.camera=this.cameraRig.camera;const spawn=this.deployment.spawnLocation||"base";const spawnPositions={base:new BABYLON.Vector3(0,2,-12),forward:new BABYLON.Vector3(0,2,-34),east:new BABYLON.Vector3(-22,2,-10)};this.camera.position.copyFrom(spawnPositions[spawn]||spawnPositions.base);
  this.weaponSystem=new WeaponSystem(this);
  const hemi=new BABYLON.HemisphericLight("sky-light",new BABYLON.Vector3(0,1,0),this.scene);hemi.intensity=.78;hemi.groundColor=new BABYLON.Color3(.22,.25,.24);
  const sun=new BABYLON.DirectionalLight("sun",new BABYLON.Vector3(-.45,-1,.3),this.scene);sun.position=new BABYLON.Vector3(40,65,-30);sun.intensity=1.15;
  this.scene.environmentTexture=null;
  const selectedMap=this.deployment.mapId||document.getElementById("mapSelect")?.value||"urban";
  this.mapSystem=new MapSystem(this.scene,{mapId:selectedMap});
  this.mapSystem.build();
  this.destructibleSystem=new DestructibleSystem(this.scene,{onNotice:message=>this.callbacks.onNotice?.(message),onExplode:position=>this.weaponSystem?.explodeRocket(position,{weapon:{blastRadius:7,blastDamage:80}}),onObjective:data=>this.missionSystem?.recordObjectiveDestroyed(data.objectiveId)});
  this.characterFactory=new CharacterFactory(this.scene);
  this.ragdollSystem=new RagdollSystem();
  this.weaponAttachmentSystem=new WeaponAttachmentSystem(this.scene,this.characterFactory);
  this.profile=new PlayerProfile();this.settings=new SettingsSystem(this.engine,this.profile);this.achievements=new AchievementSystem(this.profile);this.inventory=new InventorySystem();this.classSystem=new ClassSystem(this.deployment.classId||this.profile.data.loadouts.default?.classId||"assault");this.progression=new ProgressionSystem(this.profile);this.progression.refreshUnlocks();
  const savedWeapon=this.deployment.weaponId||this.profile.data.loadouts.default?.weaponId;if(savedWeapon&&this.progression.isUnlocked(savedWeapon))this.weaponSystem.equip(this.weaponSystem.order.indexOf(savedWeapon));
  this.inventory.setArmor(this.deployment.armorId||this.profile.data.loadouts.default?.armorId||"standard");this.player={health:100,maxHealth:100,team:"allies",countryId:this.deployment.playerFaction||"united-states",opponentCountryId:this.deployment.opponentFaction||"russia",uniformId:this.deployment.uniformId||this.profile.data.loadouts.default?.uniformId||"woodland"};this.classSystem.apply(this.player);this.aiSystem=new TacticalAISystem(this.scene,{player:this.camera,getPlayerHealth:()=>this.player.health,onStatus:message=>this.callbacks.onTacticalStatus?.(message)});this.trainingSystem=new TrainingSystem(this.scene,{onStatus:message=>this.callbacks.onNotice?.(message),onHit:(hits,total)=>{this.profile.record("trainingHits");this.profile.addXP(10);const unlocked=this.achievements.update("trainingHits");unlocked.forEach(a=>this.callbacks.onNotice?.("ACHIEVEMENT UNLOCKED: "+a.name));this.callbacks.onTrainingProgress?.(hits,total);this.callbacks.onProfile?.(this.profileSnapshot());}});
  this.input=new InputController(this.canvas,this.camera,{
   onFire:()=>this.fire(),onReload:()=>this.reload(),
   onAim:value=>this.weaponSystem?.setAim(value),
   onNextWeapon:()=>this.weaponSystem?.switchWeapon(1),
   onPreviousWeapon:()=>this.weaponSystem?.switchWeapon(-1),
   onEquipWeapon:index=>this.weaponSystem?.equip(index),
   onGrenade:()=>this.weaponSystem?.throwGrenade(),
   onVehicleToggle:()=>this.vehicleSystem?.toggle(),
   onSprint:value=>{this.cameraRig.setSprint(value);},
   onJump:()=>{if(this.camera.position.y<2.15)this.camera.cameraDirection.y=.19;}
  });
  this.input.configure(this.settings.data);
  this.playerController=new PlayerController(this.cameraRig,this.input);
  this.spawnTeams();
  this.vehicleSystem=new VehicleSystem(this.scene,this.camera,this.input,{onNotice:message=>this.callbacks.onNotice?.(message),onStatus:message=>this.callbacks.onVehicleStatus?.(message),heightAt:(x,z)=>this.mapSystem.heightAt(x,z)});
  this.missionSystem=new MissionSystem(this.scene,this.camera,{missionType:this.deployment.missionType||document.getElementById("missionSelect")?.value||"secure",onObjective:message=>this.callbacks.onObjective?.(message),onComplete:()=>this.finishMission(true),heightAt:(x,z)=>this.mapSystem.heightAt(x,z)});
  this.vehicleAISystem=new VehicleAISystem(this.scene,this.camera,this.vehicleSystem,{damagePlayer:amount=>this.damagePlayer(amount),onNotice:message=>this.callbacks.onNotice?.(message)});
  this.battlefieldEffects=new BattlefieldEffectsSystem(this.scene,this.camera,this.mapSystem.mapId);
  this.scene.onBeforeRenderObservable.add(()=>this.update());
  window.addEventListener("resize",this.resizeHandler=()=>this.engine?.resize());
  this.callbacks.onProgress?.(85,"Placing allied and opposing units…");
  await new Promise(resolve=>requestAnimationFrame(()=>resolve()));
  this.engine.runRenderLoop(()=>{if(!this.disposed)this.scene.render();});
 }
 initializeAudio(){
  const AudioContextClass=window.AudioContext||window.webkitAudioContext;
  if(!AudioContextClass)return;
  try{this.audioContext=new AudioContextClass();this.audioContext.resume?.().catch(()=>{});this.battlefieldAudio=new BattlefieldAudioSystem(this.audioContext,this.mapSystem?.mapId||"urban");}catch(error){console.warn("Game audio unavailable",error);}
 }
 playGunshot(){
  const ctx=this.audioContext;if(!ctx)return;
  const now=ctx.currentTime;
  const length=Math.floor(ctx.sampleRate*.11),buffer=ctx.createBuffer(1,length,ctx.sampleRate),data=buffer.getChannelData(0);
  for(let i=0;i<length;i++)data[i]=(Math.random()*2-1)*(1-i/length);
  const noise=ctx.createBufferSource();noise.buffer=buffer;
  const filter=ctx.createBiquadFilter();filter.type="lowpass";filter.frequency.setValueAtTime(1800,now);filter.frequency.exponentialRampToValueAtTime(280,now+.1);
  const gain=ctx.createGain();gain.gain.setValueAtTime(.22,now);gain.gain.exponentialRampToValueAtTime(.001,now+.11);
  noise.connect(filter);filter.connect(gain);gain.connect(ctx.destination);noise.start(now);noise.stop(now+.12);
  const osc=ctx.createOscillator(),tone=ctx.createGain();osc.type="triangle";osc.frequency.setValueAtTime(125,now);osc.frequency.exponentialRampToValueAtTime(48,now+.085);
  tone.gain.setValueAtTime(.12,now);tone.gain.exponentialRampToValueAtTime(.001,now+.09);
  osc.connect(tone);tone.connect(ctx.destination);osc.start(now);osc.stop(now+.1);
 }
 playReloadSound(){
  const ctx=this.audioContext;if(!ctx)return;
  const now=ctx.currentTime;
  [0,.12,.28].forEach((offset,index)=>{
   const osc=ctx.createOscillator(),gain=ctx.createGain();osc.type="square";
   osc.frequency.setValueAtTime(index===1?720:460,now+offset);
   gain.gain.setValueAtTime(.055,now+offset);gain.gain.exponentialRampToValueAtTime(.001,now+offset+.045);
   osc.connect(gain);gain.connect(ctx.destination);osc.start(now+offset);osc.stop(now+offset+.05);
  });
 }
 createWeaponViewModel(){
  const metal=new BABYLON.StandardMaterial("player-rifle-metal",this.scene);metal.diffuseColor=new BABYLON.Color3(.075,.09,.105);metal.specularColor=new BABYLON.Color3(.32,.34,.36);
  const polymer=new BABYLON.StandardMaterial("player-rifle-polymer",this.scene);polymer.diffuseColor=new BABYLON.Color3(.12,.14,.13);polymer.specularColor=new BABYLON.Color3(.12,.12,.12);
  const accent=new BABYLON.StandardMaterial("player-rifle-detail",this.scene);accent.diffuseColor=new BABYLON.Color3(.27,.29,.27);
  const skin=new BABYLON.StandardMaterial("player-gloves",this.scene);skin.diffuseColor=new BABYLON.Color3(.19,.22,.20);
  const flashMat=new BABYLON.StandardMaterial("muzzle-flash-material",this.scene);flashMat.emissiveColor=new BABYLON.Color3(1,.55,.12);flashMat.disableLighting=true;
  this.weaponRoot=new BABYLON.TransformNode("first-person-rifle",this.scene);this.weaponRoot.parent=this.camera;this.weaponRoot.position.set(.42,-.34,.72);
  const box=(name,x,y,z,w,h,d,mat)=>{const m=BABYLON.MeshBuilder.CreateBox(name,{width:w,height:h,depth:d},this.scene);m.parent=this.weaponRoot;m.position.set(x,y,z);m.material=mat;m.isPickable=false;return m;};
  box("rifle-receiver",0,0,.18,.22,.19,.48,metal);
  box("rifle-handguard",0,.005,.58,.18,.15,.38,polymer);
  box("rifle-stock",0,-.015,-.24,.16,.16,.42,polymer);
  box("rifle-top-rail",0,.115,.35,.08,.035,.74,accent);
  box("rifle-sight-rear",0,.17,.05,.075,.09,.07,metal);
  box("rifle-sight-front",0,.15,.78,.055,.07,.055,metal);
  box("rifle-magazine",0,-.2,.28,.13,.29,.18,polymer).rotation.x=-.12;
  box("rifle-grip",0,-.17,.02,.12,.24,.14,polymer).rotation.x=-.2;
  box("rifle-left-hand",-.13,-.08,.55,.16,.12,.19,skin);
  box("rifle-right-hand",.12,-.12,.02,.15,.13,.18,skin);
  const barrel=BABYLON.MeshBuilder.CreateCylinder("rifle-barrel",{height:.62,diameter:.065,tessellation:10},this.scene);
  barrel.parent=this.weaponRoot;barrel.position.set(0,.02,1.04);barrel.rotation.x=Math.PI/2;barrel.material=metal;barrel.isPickable=false;
  const muzzle=BABYLON.MeshBuilder.CreateCylinder("rifle-muzzle",{height:.12,diameter:.105,tessellation:10},this.scene);
  muzzle.parent=this.weaponRoot;muzzle.position.set(0,.02,1.39);muzzle.rotation.x=Math.PI/2;muzzle.material=accent;muzzle.isPickable=false;
  this.muzzleFlash=BABYLON.MeshBuilder.CreateSphere("rifle-muzzle-flash",{diameter:.23,segments:6},this.scene);
  this.muzzleFlash.parent=this.weaponRoot;this.muzzleFlash.position.set(0,.02,1.52);this.muzzleFlash.material=flashMat;this.muzzleFlash.isPickable=false;this.muzzleFlash.setEnabled(false);
 }
 spawnTeams(){
  for(let i=0;i<99;i++){
   const side=i%2===0?1:-1,row=Math.floor(i/2),x=side*(13+(row%5)*2.2),z=-12+Math.floor(row/5)*5.5;
   const team=i%2===0?"hostiles":"allies";
   const soldier=new Soldier(this.scene,{
    team,position:new BABYLON.Vector3(x,0,z),factionId:team==="allies"?(this.deployment.playerFaction||"united-states"):(this.deployment.opponentFaction||"russia"),uniformStyle:team==="allies"?({woodland:"woodland",desert:"desert",urban:"urban",snow:"winter"}[this.deployment.uniformId||"woodland"]):null,
    player:this.camera,playerDamage:amount=>this.damagePlayer(amount),factory:this.characterFactory,
    ragdollSystem:this.ragdollSystem,weaponAttachments:this.weaponAttachmentSystem,aiSystem:this.aiSystem
   });
   this.soldiers.push(soldier);
  }
  this.aiSystem?.register(this.soldiers,this.deployment.squadComposition||"balanced");if(this.deployment.squadDoctrine)this.aiSystem?.setOrder(this.deployment.squadDoctrine);
  this.refreshCounts();
 }
 refreshCounts(){
  const allies=this.soldiers.filter(s=>s.team==="allies"&&s.alive).length;
  const hostiles=this.soldiers.filter(s=>s.team==="hostiles"&&s.alive).length;
  if(allies!==this.lastAllyCount||hostiles!==this.lastHostileCount){
   this.lastAllyCount=allies;this.lastHostileCount=hostiles;this.callbacks.onCounts?.(allies,hostiles);
   if(!this.missionSystem)this.callbacks.onObjective?.(hostiles===0?"Capture command point to secure sector":`Eliminate remaining hostiles: ${hostiles}`);
  }
  this.remainingHostiles=hostiles;
 }
 async start(){
  if(this.running)return;
  this.running=true;this.playerController.enable();this.initializeAudio();
  this.callbacks.onFactionInfo?.({player:getFactionVisual(this.deployment.playerFaction),opponent:getFactionVisual(this.deployment.opponentFaction)});
  this.callbacks.onNotice?.((this.deployment.playerFaction||"united-states").toUpperCase()+" FORCES DEPLOYED · OPPOSING FACTION: "+(this.deployment.opponentFaction||"russia").toUpperCase());
  this.saveLoadout();this.callbacks.onProfile?.(this.profileSnapshot());this.callbacks.onInventory?.(this.inventory.snapshot());
 }
 update(){
  if(!this.running)return;
  const dt=Math.min(this.engine.getDeltaTime()/1000,.05);
  this.input.update(dt);
  this.settings?.update(dt);
  this.weaponSystem?.update(dt);
  this.vehicleSystem?.update(dt);
  this.vehicleAISystem?.update(dt);
  this.battlefieldEffects?.update(dt);
  this.destructibleSystem?.update(dt);
  this.missionSystem?.update(dt,this.soldiers,this.remainingHostiles??50);
  this.aiSystem?.update(dt);
  for(const unit of this.soldiers)unit.update(dt,this.soldiers);
  this.ragdollSystem?.update(dt);
  this.camera.speed=(this.input.sprinting||this.input.gamepadSprinting)?.62:.35;
  this.refreshCounts();
  if(this.player.health<=0)this.finishMission(false);
 }
 damagePlayer(amount){
  if(!this.running||this.player.health<=0)return;
  const now=performance.now();if(now-this.lastPlayerHit<420)return;this.lastPlayerHit=now;
  const armor=this.inventory?.equipment?.armor||"standard";const reduction=armor==="reinforced"?.08:0;this.player.health=Math.max(0,this.player.health-Math.max(1,Math.round(amount*(1-reduction))));
  this.callbacks.onPlayerHealth?.(this.player.health);
  this.profile?.record("damageTaken",Math.max(1,Math.round(amount*(1-reduction))));
  this.callbacks.onNotice?.("UNDER FIRE");
 }
 fire(){this.weaponSystem?.fire();}
 selectClass(id){if(!this.classSystem.select(id))return false;this.classSystem.apply(this.player);for(const [weaponId,state] of this.weaponSystem.inventory){const base=this.weaponSystem.catalog[weaponId];state.reserve=Math.floor(base.reserve*this.classSystem.definition.ammoMultiplier);}this.callbacks.onNotice?.(this.classSystem.definition.name+" CLASS SELECTED");this.profile.data.loadouts.default.classId=id;this.profile.save();return true;}
 selectUniform(id){if(!["woodland","desert","urban","snow"].includes(id))return false;this.profile.data.loadouts.default.uniformId=id;this.player.uniformId=id;this.profile.save();this.callbacks.onNotice?.("UNIFORM SAVED: "+id.toUpperCase());return true;}
 profileSnapshot(){return {level:this.profile.data.level,xp:this.profile.data.xp,unlocks:this.profile.data.unlocks,stats:this.profile.data.stats,achievements:this.achievements.list(),challenges:this.achievements.challenges()};}
 useInventoryItem(id){if(id==="medkit"){if(this.player.health>=this.player.maxHealth||!this.inventory.remove("medkit",1))return false;this.player.health=Math.min(this.player.maxHealth,this.player.health+35);this.callbacks.onPlayerHealth?.(this.player.health);}else if(id==="frag"){if(!this.inventory.remove("frag",1))return false;this.weaponSystem.throwGrenade();}else return false;this.callbacks.onInventory?.(this.inventory.snapshot());return true;}
 selectArmor(id){if(!this.inventory.setArmor(id))return false;this.profile.data.loadouts.default.armorId=id;this.profile.save();return true;}
 saveLoadout(){const d=this.profile.data;d.loadouts.default={classId:this.classSystem.id,weaponId:this.weaponSystem.definition.id,armorId:this.inventory.equipment.armor,uniformId:this.player.uniformId||d.loadouts.default?.uniformId||"woodland"};this.profile.save();this.callbacks.onNotice?.("LOADOUT SAVED");return true;}
 startTraining(){this.trainingSystem.start(this.camera.position.add(new BABYLON.Vector3(0,-.2,0)),this.camera.getForwardRay().direction);}
 setTacticalOrder(order){return this.aiSystem?.setOrder(order)||false;}

 finishMission(victory){
  if(!this.running)return;this.running=false;this.playerController?.disable();
  this.callbacks.onMissionEnd?.(victory,this.kills);this.profile.record(victory?"wins":"deaths");
  if(victory){this.profile.record("objectives");const reward=250+this.kills*10;const result=this.profile.addXP(reward);this.callbacks.onNotice?.("MISSION COMPLETE · +"+reward+" XP · LEVEL "+result.level);}
  this.profile.save();
  if(!victory)this.callbacks.onNotice?.("MISSION FAILED");
  this.callbacks.onProfile?.(this.profileSnapshot());
 }
 reload(){this.weaponSystem?.reload();}
 dispose(){
  if(this.disposed)return;this.disposed=true;this.engine?.stopRenderLoop();this.playerController?.dispose();
  for(const soldier of this.soldiers)soldier.dispose();
  this.aiSystem?.dispose();this.weaponSystem?.dispose();this.trainingSystem?.dispose();
  this.missionSystem?.dispose();this.vehicleAISystem?.dispose();this.vehicleSystem?.dispose();this.battlefieldEffects?.dispose();this.battlefieldAudio?.dispose();this.destructibleSystem?.dispose();this.settings?.dispose?.();
  this.weaponAttachmentSystem?.dispose();this.ragdollSystem?.clear();
  this.characterFactory?.dispose();
  this.mapSystem?.dispose();
  window.removeEventListener("resize",this.resizeHandler);this.scene?.dispose();this.engine?.dispose();
 }
}