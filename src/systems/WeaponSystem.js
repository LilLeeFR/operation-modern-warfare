import { BallisticsSystem } from "./BallisticsSystem.js";

export const WEAPON_CATALOG = Object.freeze({
  serviceRifle: { id:"serviceRifle", name:"SERVICE RIFLE", class:"ASSAULT RIFLE", damage:34, fireInterval:115, magazine:30, reserve:150, reload:1.65, range:180, spread:0.012, recoil:0.014, automatic:true, pellets:1, projectileSpeed:820, gravityScale:1, drag:.001, penetration:1.35, maxPenetrations:2 },
  carbine: { id:"carbine", name:"CARBINE", class:"ASSAULT RIFLE", damage:29, fireInterval:92, magazine:36, reserve:180, reload:1.55, range:150, spread:0.016, recoil:0.011, automatic:true, pellets:1, projectileSpeed:790, gravityScale:1, drag:.0012, penetration:1.25, maxPenetrations:2 },
  smg: { id:"smg", name:"COMPACT SMG", class:"SUBMACHINE GUN", damage:23, fireInterval:68, magazine:32, reserve:192, reload:1.45, range:95, spread:0.025, recoil:0.009, automatic:true, pellets:1, projectileSpeed:410, gravityScale:1, drag:.0018, penetration:.85, maxPenetrations:1 },
  pistol: { id:"pistol", name:"SERVICE PISTOL", class:"SIDEARM", damage:27, fireInterval:210, magazine:15, reserve:90, reload:1.25, range:85, spread:0.018, recoil:0.02, automatic:false, pellets:1, projectileSpeed:360, gravityScale:1, drag:.002, penetration:.8, maxPenetrations:1 },
  shotgun: { id:"shotgun", name:"BREACH SHOTGUN", class:"SHOTGUN", damage:12, fireInterval:720, magazine:8, reserve:48, reload:2.1, range:48, spread:0.075, recoil:0.052, automatic:false, pellets:8, projectileSpeed:330, gravityScale:1, drag:.003, penetration:.35, maxPenetrations:0 },
  marksman: { id:"marksman", name:"MARKSMAN RIFLE", class:"DESIGNATED MARKSMAN", damage:58, fireInterval:390, magazine:20, reserve:100, reload:1.9, range:240, spread:0.004, recoil:0.032, automatic:false, pellets:1, projectileSpeed:900, gravityScale:1, drag:.0008, penetration:1.65, maxPenetrations:2 },
  sniper: { id:"sniper", name:"PRECISION RIFLE", class:"SNIPER RIFLE", damage:92, fireInterval:1050, magazine:5, reserve:40, reload:2.35, range:320, spread:0.0015, recoil:0.065, automatic:false, pellets:1, projectileSpeed:1050, gravityScale:1, drag:.0006, penetration:1.9, maxPenetrations:2 },
  lmg: { id:"lmg", name:"SQUAD LMG", class:"LIGHT MACHINE GUN", damage:31, fireInterval:125, magazine:60, reserve:240, reload:2.8, range:190, spread:0.022, recoil:0.019, automatic:true, pellets:1, projectileSpeed:800, gravityScale:1, drag:.001, penetration:1.3, maxPenetrations:2 },
  rocketLauncher: { id:"rocketLauncher", name:"SHOULDER-LAUNCHED ROCKET", class:"ANTI-VEHICLE", damage:145, fireInterval:1250, magazine:1, reserve:5, reload:3.15, range:220, spread:0.003, recoil:0.085, automatic:false, pellets:1, projectileType:"explosive", projectileSpeed:44, gravityScale:.08, drag:.012, penetration:0, blastRadius:11, blastDamage:145 }
});

export class WeaponSystem {
  constructor(game) {
    this.game = game;
    this.scene = game.scene;
    this.camera = game.camera;
    this.catalog = WEAPON_CATALOG;
    this.order = Object.keys(this.catalog);
    this.inventory = new Map(this.order.map(id => [id, { ammo:this.catalog[id].magazine, reserve:this.catalog[id].reserve }]));
    this.currentIndex = 0;
    this.lastShot = 0;
    this.reloading = false;
    this.reloadRemaining = 0;
    this.aiming = false;
    this.kick = 0;
    this.flashTime = 0;
    this.effects = [];
    this.ballistics = null;
    this.reloadDuration = 0;
    this.reloadUiTimer = 0;
    this.grenades = [];
    this.grenadeCount = 3;
    this.attachments = { optic:"red-dot", muzzle:"standard", magazine:"standard" };
    this.createMaterials();
    this.ballistics = new BallisticsSystem(this.scene, this);
    this.createViewModel();
    this.notify();
  }

  get definition() { return this.catalog[this.order[this.currentIndex]]; }
  get ammoState() { return this.inventory.get(this.definition.id); }

  createMaterials() {
    const make=(name,color,metal=false)=>{
      const m=new BABYLON.StandardMaterial(name,this.scene);
      m.diffuseColor=BABYLON.Color3.FromHexString(color);
      m.specularColor=metal?new BABYLON.Color3(.4,.42,.44):new BABYLON.Color3(.09,.1,.09);
      m.specularPower=metal?72:22;
      return m;
    };
    this.materials={
      metal:make("combat-weapon-metal","#20272a",true),
      polymer:make("combat-weapon-polymer","#303630"),
      detail:make("combat-weapon-detail","#59615d",true),
      glove:make("combat-weapon-glove","#424a40"),
      flash:make("combat-muzzle-flash","#ffb33d").clone("combat-flash-glow"),
      impact:make("combat-impact","#f0c77b"),
      grenade:make("combat-grenade","#4c5944"),
      blast:make("combat-blast","#ff9b35")
    };
    this.materials.flash.emissiveColor=new BABYLON.Color3(1,.42,.06);
    this.materials.flash.disableLighting=true;
    this.materials.blast.emissiveColor=new BABYLON.Color3(.9,.22,.025);
    this.materials.blast.disableLighting=true;
  }

  createViewModel() {
    this.root=new BABYLON.TransformNode("weapon-viewmodel-root",this.scene);
    this.root.parent=this.camera;
    this.root.position.set(.42,-.34,.72);
    this.parts=[];
    const box=(name,x,y,z,w,h,d,mat)=>{
      const m=BABYLON.MeshBuilder.CreateBox(name,{width:w,height:h,depth:d},this.scene);
      m.parent=this.root;m.position.set(x,y,z);m.material=mat;m.isPickable=false;this.parts.push(m);return m;
    };
    this.receiver=box("weapon-receiver",0,0,.18,.22,.19,.48,this.materials.metal);
    box("weapon-handguard",0,.005,.58,.18,.15,.38,this.materials.polymer);
    box("weapon-stock",0,-.015,-.24,.16,.16,.42,this.materials.polymer);
    box("weapon-top-rail",0,.115,.35,.08,.035,.74,this.materials.detail);
    box("weapon-rear-sight",0,.17,.05,.075,.09,.07,this.materials.metal);
    box("weapon-front-sight",0,.15,.78,.055,.07,.055,this.materials.metal);
    this.magazine=box("weapon-magazine",0,-.2,.28,.13,.29,.18,this.materials.polymer);
    box("weapon-grip",0,-.17,.02,.12,.24,.14,this.materials.polymer).rotation.x=-.2;
    box("weapon-left-glove",-.13,-.08,.55,.16,.12,.19,this.materials.glove);
    box("weapon-right-glove",.12,-.12,.02,.15,.13,.18,this.materials.glove);
    const barrel=BABYLON.MeshBuilder.CreateCylinder("weapon-barrel",{height:.62,diameter:.065,tessellation:10},this.scene);
    barrel.parent=this.root;barrel.position.set(0,.02,1.04);barrel.rotation.x=Math.PI/2;barrel.material=this.materials.metal;barrel.isPickable=false;this.parts.push(barrel);
    this.muzzle=BABYLON.MeshBuilder.CreateCylinder("weapon-muzzle",{height:.12,diameter:.105,tessellation:10},this.scene);
    this.muzzle.parent=this.root;this.muzzle.position.set(0,.02,1.39);this.muzzle.rotation.x=Math.PI/2;this.muzzle.material=this.materials.detail;this.muzzle.isPickable=false;this.parts.push(this.muzzle);
    this.flash=BABYLON.MeshBuilder.CreateSphere("weapon-muzzle-flash",{diameter:.23,segments:6},this.scene);
    this.flash.parent=this.root;this.flash.position.set(0,.02,1.53);this.flash.material=this.materials.flash;this.flash.isPickable=false;this.flash.setEnabled(false);
    this.parts.push(this.flash);
    this.rocketParts = [];
    const tube = BABYLON.MeshBuilder.CreateCylinder("rocket-launcher-tube",{height:1.38,diameter:.19,tessellation:14},this.scene);
    tube.parent=this.root;tube.position.set(0,.015,.48);tube.rotation.x=Math.PI/2;tube.material=this.materials.polymer;tube.isPickable=false;this.rocketParts.push(tube);
    const rocketMuzzle = BABYLON.MeshBuilder.CreateCylinder("rocket-launcher-muzzle",{height:.1,diameter:.23,tessellation:14},this.scene);
    rocketMuzzle.parent=this.root;rocketMuzzle.position.set(0,.015,1.19);rocketMuzzle.rotation.x=Math.PI/2;rocketMuzzle.material=this.materials.detail;rocketMuzzle.isPickable=false;this.rocketParts.push(rocketMuzzle);
    const rearGrip = BABYLON.MeshBuilder.CreateBox("rocket-launcher-grip",{width:.14,height:.25,depth:.16},this.scene);
    rearGrip.parent=this.root;rearGrip.position.set(0,-.18,.05);rearGrip.material=this.materials.metal;rearGrip.isPickable=false;this.rocketParts.push(rearGrip);
    this.rocketParts.forEach(part=>part.setEnabled(false));
    this.applyWeaponProfile();
    this.applyAttachments();
  }

  applyWeaponProfile() {
    const w=this.definition;
    const scale=w.id==="rocketLauncher"?1.08:w.id==="sniper"?1.28:w.id==="shotgun"?1.14:w.id==="pistol"?.72:w.id==="smg"?.86:w.id==="lmg"?1.18:1;
    this.root.scaling.set(scale,scale,scale);
    this.magazine.scaling.y=w.id==="lmg"?1.35:w.id==="sniper"?.82:1;
    this.muzzle.scaling.setAll(w.id==="shotgun"?1.35:1);
    const rocket = w.id === "rocketLauncher";
    this.parts.forEach(part=>part.setEnabled(!rocket));
    this.flash.setEnabled(false);
    this.rocketParts?.forEach(part=>part.setEnabled(rocket));
    this.notify();
  }

  applyAttachments() {
    for(const mesh of this.attachmentMeshes||[])mesh.dispose();
    this.attachmentMeshes=[];
    if(this.definition.id==="rocketLauncher")return;
    const part=(name,diameter,height,z,material)=>{
      const mesh=BABYLON.MeshBuilder.CreateCylinder(name,{diameter,height,tessellation:12},this.scene);
      mesh.parent=this.root;mesh.position.set(0,.15,z);mesh.rotation.x=Math.PI/2;mesh.material=material;mesh.isPickable=false;this.attachmentMeshes.push(mesh);
    };
    if(this.attachments.optic!=="iron"){
      const optic=BABYLON.MeshBuilder.CreateBox("weapon-optic-"+this.attachments.optic,{width:.12,height:.12,depth:.15},this.scene);
      optic.parent=this.root;optic.position.set(0,.22,.25);optic.material=this.materials.detail;optic.isPickable=false;this.attachmentMeshes.push(optic);
      if(this.attachments.optic==="scope"){
        const lens=BABYLON.MeshBuilder.CreateCylinder("scope-lens",{diameter:.11,height:.18,tessellation:12},this.scene);
        lens.parent=this.root;lens.position.set(0,.25,.26);lens.rotation.x=Math.PI/2;lens.material=this.materials.metal;lens.isPickable=false;this.attachmentMeshes.push(lens);
      }
    }
    if(this.attachments.muzzle==="suppressor")part("weapon-suppressor",.105,.32,1.55,this.materials.metal);
    else if(this.attachments.muzzle==="compensator")part("weapon-compensator",.12,.12,1.46,this.materials.detail);
    if(this.attachments.magazine==="extended")this.magazine.scaling.y=1.35;
  }

  notify() {
    const w=this.definition,state=this.inventory.get(w.id);
    this.game.callbacks.onWeapon?.({name:w.name,className:w.class,ammo:state?.ammo??0,reserve:state?.reserve??0,grenades:this.grenadeCount,aiming:this.aiming,attachment:this.attachments,reloading:this.reloading,reloadProgress:this.reloading&&this.reloadDuration>0?1-this.reloadRemaining/this.reloadDuration:0,activeProjectiles:this.ballistics?.projectiles.length||0});
  }

  switchWeapon(direction=1) {
    if(this.reloading)this.cancelReload();
    let next=this.currentIndex;
    for(let tries=0;tries<this.order.length;tries++){next=(next+direction+this.order.length)%this.order.length;if(!this.game.progression||this.game.progression.isUnlocked(this.order[next]))break;}
    if(this.game.progression&&!this.game.progression.isUnlocked(this.order[next]))return;
    this.currentIndex=next;
    this.applyWeaponProfile();this.applyAttachments();
    this.game.callbacks.onNotice?.(this.definition.name);
  }

  equip(index) {
    if(!Number.isInteger(index)||index<0||index>=this.order.length)return false;
    if(this.game.progression&&!this.game.progression.isUnlocked(this.order[index])){this.game.callbacks.onNotice?.("WEAPON LOCKED — EARN MORE XP");return false;}
    if(this.reloading)this.cancelReload();
    this.currentIndex=index;this.applyWeaponProfile();this.applyAttachments();return true;
  }

  setAttachment(slot,value) {
    const valid={optic:["iron","red-dot","scope"],muzzle:["standard","suppressor","compensator"],magazine:["standard","extended"]};
    if(!valid[slot]?.includes(value))return false;
    this.attachments[slot]=value;this.applyAttachments();this.notify();return true;
  }

  setAim(enabled) {
    this.aiming=!!enabled;
    this.game.callbacks.onAim?.(this.aiming);
    this.notify();
  }

  fire() {
    if(!this.game.running||this.reloading)return;
    const w=this.definition,state=this.ammoState,now=performance.now();
    if(now-this.lastShot<w.fireInterval)return;
    if(state.ammo<=0){this.game.callbacks.onNotice?.("MAGAZINE EMPTY — RELOAD");return;}
    this.lastShot=now;state.ammo--;this.game.progression?.awardShot();
    this.kick=Math.min(.12,this.kick+w.recoil*(this.aiming?.65:1));
    this.flashTime=.055;this.flash.setEnabled(true);
    this.root.position.y=-.34-this.kick*.38;
    this.root.rotation.x=-this.kick;
    this.game.playGunshot();
    const pellets=w.pellets||1;
    for(let i=0;i<pellets;i++)this.traceRound(w,pellets);
    this.notify();
  }

  traceRound(w,pelletCount) {
    const spread=w.spread*(this.aiming?.36:1);
    const ray=this.scene.createPickingRay(this.game.canvas.width/2,this.game.canvas.height/2,BABYLON.Matrix.Identity(),this.camera,false);
    const direction=ray.direction.clone();
    direction.x+=(Math.random()-.5)*spread*2;direction.y+=(Math.random()-.5)*spread*2;direction.z+=(Math.random()-.5)*spread*2;
    direction.normalize();this.ballistics.spawn({origin:ray.origin,direction,weapon:w});
  }

  resolveProjectileImpact(projectile,hit) {
    const mesh=hit.pickedMesh;
    if(mesh.metadata?.trainingTarget){this.game.trainingSystem?.hit(mesh);this.game.callbacks.onNotice?.("TRAINING TARGET HIT");return;}
    const unit=mesh.metadata?.unit;if(!unit)return;
    const w=projectile.weapon,falloff=Math.max(.48,1-projectile.distance/w.range*.42),multiplier=mesh.metadata.hitMultiplier||1;
    const wasAlive=unit.alive;unit.damage(Math.max(1,Math.round(w.damage*falloff*multiplier)));
    if(wasAlive&&!unit.alive){
      if(unit.team==="hostiles"){this.game.progression?.awardKill();const unlocked=this.game.achievements?.update("kills")||[];unlocked.forEach(a=>this.game.callbacks.onNotice?.("ACHIEVEMENT UNLOCKED: "+a.name));this.game.callbacks.onProfile?.(this.game.profileSnapshot());}
      this.game.kills++;this.game.callbacks.onKills?.(this.game.kills);
    }else if(unit.team==="hostiles"){
      this.game.progression?.awardHit();const unlocked=this.game.achievements?.update("hits")||[];unlocked.forEach(a=>this.game.callbacks.onNotice?.("ACHIEVEMENT UNLOCKED: "+a.name));this.game.callbacks.onProfile?.(this.game.profileSnapshot());
    }
    this.game.callbacks.onNotice?.(unit.team==="hostiles"?(unit.alive?"HOSTILE HIT":"HOSTILE ELIMINATED"):"FRIENDLY FIRE");
    this.game.refreshCounts();this.game.callbacks.onHit?.({friendly:unit.team==="allies",eliminated:!unit.alive});
  }

  explodeRocket(position,projectile) {
    const w=projectile?.weapon||this.catalog.rocketLauncher,center=position.clone(),radius=w.blastRadius||11,damage=w.blastDamage||145;
    const sphere=BABYLON.MeshBuilder.CreateSphere("rocket-blast",{diameter:.5,segments:10},this.scene);
    sphere.position.copyFrom(center);sphere.material=this.materials.blast;sphere.isPickable=false;this.effects.push({mesh:sphere,life:.48,max:.48,expand:radius*2});
    for(const vehicle of this.game.vehicleSystem?.vehicles||[]){if(vehicle.alive&&BABYLON.Vector3.Distance(center,vehicle.root.position)<radius)this.game.vehicleSystem.damage(vehicle,damage*.8);}
    for(const mesh of this.scene.meshes){const destructible=mesh.metadata?.destructible;if(!destructible||destructible.destroyed)continue;if(BABYLON.Vector3.Distance(center,mesh.getAbsolutePosition())<radius)this.game.destructibleSystem?.damage(mesh,damage*.7,center);}
    for(const unit of this.game.soldiers){
      if(!unit.alive)continue;
      const target=unit.root.position.add(new BABYLON.Vector3(0,1,0)),distance=BABYLON.Vector3.Distance(center,target);
      if(distance>radius)continue;
      const cover=this.scene.pickWithRay(new BABYLON.Ray(center,target.subtract(center).normalize(),distance),m=>m.checkCollisions===true);
      if(cover?.hit)continue;
      const wasAlive=unit.alive;unit.damage(Math.max(1,Math.round(damage*(1-distance/radius))));
      if(wasAlive&&!unit.alive){
        if(unit.team==="hostiles"){this.game.progression?.awardKill();const unlocked=this.game.achievements?.update("kills")||[];unlocked.forEach(a=>this.game.callbacks.onNotice?.("ACHIEVEMENT UNLOCKED: "+a.name));this.game.callbacks.onProfile?.(this.game.profileSnapshot());}
        this.game.kills++;this.game.callbacks.onKills?.(this.game.kills);
      }
    }
    const playerTarget=this.camera.position,playerDistance=BABYLON.Vector3.Distance(center,playerTarget);
    if(playerDistance<radius){const cover=this.scene.pickWithRay(new BABYLON.Ray(center,playerTarget.subtract(center).normalize(),playerDistance),m=>m.checkCollisions===true);if(!cover?.hit)this.game.damagePlayer(Math.max(1,Math.round(105*(1-playerDistance/radius))));}
    this.game.refreshCounts();this.game.callbacks.onNotice?.("ROCKET DETONATED");
  }

  spawnImpact(point,normal) {
    const mark=BABYLON.MeshBuilder.CreateSphere("bullet-impact",{diameter:.055,segments:4},this.scene);
    mark.position.copyFrom(point.add(normal.scale(.025)));mark.material=this.materials.impact;mark.isPickable=false;
    this.effects.push({mesh:mark,life:.7,max:.7});
  }

  reload() {
    const w=this.definition,state=this.ammoState;
    if(this.reloading||state.ammo>=w.magazine||state.reserve<=0)return;
    this.reloading=true;this.reloadRemaining=w.reload;this.reloadDuration=w.reload;this.reloadUiTimer=0;this.game.playReloadSound();
    this.game.callbacks.onNotice?.("RELOADING "+w.name);
    this.notify();
  }

  cancelReload() {this.reloading=false;this.reloadRemaining=0;this.reloadDuration=0;this.root.position.y=-.34;this.root.rotation.set(0,0,0);this.notify();}

  throwGrenade() {
    if(!this.game.running||this.grenadeCount<=0)return;
    this.grenadeCount--;
    const direction=this.camera.getForwardRay().direction;
    const position=this.camera.position.add(direction.scale(.9)).add(new BABYLON.Vector3(0,-.12,0));
    const mesh=BABYLON.MeshBuilder.CreateSphere("frag-grenade",{diameter:.22,segments:8},this.scene);
    mesh.position.copyFrom(position);mesh.material=this.materials.grenade;mesh.checkCollisions=false;mesh.isPickable=false;
    this.grenades.push({mesh,velocity:direction.scale(12).add(new BABYLON.Vector3(0,4.5,0)),fuse:2.6});
    this.game.callbacks.onNotice?.("GRENADE DEPLOYED");
    this.notify();
  }

  explode(grenade) {
    const center=grenade.mesh.position.clone(),radius=9;
    grenade.mesh.dispose();
    const sphere=BABYLON.MeshBuilder.CreateSphere("grenade-blast",{diameter:.5,segments:8},this.scene);
    sphere.position.copyFrom(center);sphere.material=this.materials.blast;sphere.isPickable=false;
    this.effects.push({mesh:sphere,life:.34,max:.34,expand:radius*2});
    for(const unit of this.game.soldiers){
      if(!unit.alive)continue;
      const distance=BABYLON.Vector3.Distance(center,unit.root.position.add(new BABYLON.Vector3(0,1,0)));
      if(distance>radius)continue;
      const cover=this.scene.pickWithRay(new BABYLON.Ray(center,unit.root.position.add(new BABYLON.Vector3(0,1,0)).subtract(center).normalize(),distance),m=>m.checkCollisions===true);
      if(cover?.hit)continue;
      unit.damage(Math.round(85*(1-distance/radius)));
      if(!unit.alive){this.game.kills+=unit.team==="hostiles"?1:0;this.game.callbacks.onKills?.(this.game.kills);}
    }
    const playerDistance=BABYLON.Vector3.Distance(center,this.camera.position);
    if(playerDistance<radius)this.game.damagePlayer(Math.round(65*(1-playerDistance/radius)));
    this.game.refreshCounts();
    this.game.callbacks.onNotice?.("GRENADE DETONATED");
  }

  update(dt) {
    this.ballistics?.update(dt);
    if(this.reloading){
      this.reloadRemaining-=dt;
      this.reloadUiTimer-=dt;
      if(this.reloadUiTimer<=0){this.reloadUiTimer=.1;this.notify();}
      if(this.reloadRemaining<=0){
        const w=this.definition,state=this.ammoState,take=Math.min(w.magazine-state.ammo,state.reserve);
        state.ammo+=take;state.reserve-=take;this.reloading=false;this.reloadRemaining=0;this.reloadDuration=0;
        this.game.callbacks.onNotice?.("RELOAD COMPLETE");
        this.notify();
      }
    }
    this.kick*=Math.max(0,1-dt*13);
    const reloadProgress=this.reloading&&this.reloadDuration>0?1-this.reloadRemaining/this.reloadDuration:0;
    const reloadDip=this.reloading?Math.sin(Math.max(0,Math.min(1,reloadProgress))*Math.PI):0;
    this.root.position.y=-.34-this.kick*.38-reloadDip*.12;
    this.root.rotation.x=-this.kick+reloadDip*.42;
    this.root.rotation.z=reloadDip*.075;
    if(this.flashTime>0){this.flashTime-=dt;if(this.flashTime<=0)this.flash.setEnabled(false);}
    for(let i=this.grenades.length-1;i>=0;i--){
      const g=this.grenades[i];g.fuse-=dt;g.velocity.y-=9.8*dt;
      const next=g.mesh.position.add(g.velocity.scale(dt));
      const ray=new BABYLON.Ray(g.mesh.position,next.subtract(g.mesh.position).normalize(),BABYLON.Vector3.Distance(g.mesh.position,next));
      const hit=this.scene.pickWithRay(ray,m=>m.checkCollisions===true);
      if(hit?.hit){g.mesh.position.copyFrom(hit.pickedPoint);g.velocity.y=Math.abs(g.velocity.y)*.38;g.velocity.x*=.58;g.velocity.z*=.58;}
      else g.mesh.position.copyFrom(next);
      if(g.fuse<=0){this.explode(g);this.grenades.splice(i,1);}
    }
    for(let i=this.effects.length-1;i>=0;i--){
      const e=this.effects[i];e.life-=dt;
      if(e.expand){const scale=(1-e.life/e.max)*e.expand;e.mesh.scaling.setAll(Math.max(.1,scale));}
      if(e.life<=0){e.mesh.dispose();this.effects.splice(i,1);}
    }
  }

  dispose() {
    this.ballistics?.dispose();
    for(const part of this.rocketParts||[])part.dispose();
    this.root?.dispose(false,false);
    for(const g of this.grenades)g.mesh.dispose();
    for(const e of this.effects)e.mesh.dispose();
    for(const m of Object.values(this.materials))m.dispose();
    this.grenades.length=0;this.effects.length=0;
  }
}
