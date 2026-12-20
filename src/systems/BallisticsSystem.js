export class BallisticsSystem {
  constructor(scene, weaponSystem, maxActive = 72) {
    this.scene=scene;this.weaponSystem=weaponSystem;this.maxActive=maxActive;this.projectiles=[];
    this.materials={tracer:new BABYLON.StandardMaterial("ballistic-tracer-material",scene),rocket:new BABYLON.StandardMaterial("ballistic-rocket-material",scene)};
    this.materials.tracer.emissiveColor=new BABYLON.Color3(1,.48,.12);this.materials.tracer.disableLighting=true;
    this.materials.rocket.diffuseColor=new BABYLON.Color3(.22,.25,.2);this.materials.rocket.emissiveColor=new BABYLON.Color3(.28,.12,.035);
  }
  spawn({origin,direction,weapon}) {
    if(!origin||!direction||!weapon)return false;
    if(this.projectiles.length>=this.maxActive)this.remove(0);
    const explosive=weapon.projectileType==="explosive";
    const mesh=BABYLON.MeshBuilder.CreateSphere(explosive?"rocket-projectile":"ballistic-tracer",{diameter:explosive?.16:.035,segments:explosive?8:4},this.scene);
    mesh.position.copyFrom(origin);mesh.material=explosive?this.materials.rocket:this.materials.tracer;mesh.isPickable=false;mesh.checkCollisions=false;
    const speed=Math.max(1,weapon.projectileSpeed||780);
    this.projectiles.push({mesh,position:origin.clone(),velocity:direction.clone().normalize().scale(speed),weapon,explosive,distance:0,life:Math.min(8,weapon.range/speed+1),energy:weapon.penetration??1.2,penetrations:0,ignoredMeshes:new Set()});
    return true;
  }
  surfaceResistance(mesh) {
    const explicit=mesh?.metadata?.ballisticResistance;
    if(Number.isFinite(explicit))return Math.max(0,explicit);
    const name=((mesh?.name||"")+" "+(mesh?.material?.name||"")).toLowerCase();
    if(/glass|window/.test(name))return .18;
    if(/wood|door|fence|tree|foliage/.test(name))return .55;
    if(/sandbag|fabric|canvas/.test(name))return .95;
    if(/metal|steel|iron/.test(name))return 1.8;
    return 2.2;
  }
  update(dt) {
    if(!Number.isFinite(dt)||dt<=0)return;
    const step=Math.min(dt,.05);
    for(let i=this.projectiles.length-1;i>=0;i--){
      const p=this.projectiles[i];p.life-=step;
      if(p.life<=0||p.distance>=p.weapon.range){if(p.explosive)this.weaponSystem.explodeRocket(p.position,p);this.remove(i);continue;}
      p.velocity.y-=9.81*(p.weapon.gravityScale??1)*step;
      p.velocity.scaleInPlace(Math.max(.94,1-(p.weapon.drag??.001)*step));
      const next=p.position.add(p.velocity.scale(step)),delta=next.subtract(p.position),segmentLength=delta.length();
      if(segmentLength<=.0001)continue;
      const direction=delta.scale(1/segmentLength),ray=new BABYLON.Ray(p.position,direction,segmentLength);
      const hit=this.scene.pickWithRay(ray,mesh=>!p.ignoredMeshes.has(mesh)&&(mesh.metadata?.soldier===true||mesh.metadata?.trainingTarget===true||mesh.metadata?.vehicle||mesh.metadata?.destructible||mesh.checkCollisions===true));
      if(hit?.hit&&hit.pickedMesh){
        const point=hit.pickedPoint||p.position.add(direction.scale(hit.distance));p.distance+=Math.max(0,hit.distance||0);p.position.copyFrom(point);p.mesh.position.copyFrom(point);
        if(p.explosive){this.weaponSystem.explodeRocket(point,p);this.remove(i);continue;}
        const mesh=hit.pickedMesh;
        if(mesh.metadata?.unit||mesh.metadata?.trainingTarget){this.weaponSystem.resolveProjectileImpact(p,hit);this.remove(i);continue;}
        if(mesh.metadata?.vehicle){this.weaponSystem.game.vehicleSystem?.damage(mesh.metadata.vehicle,p.weapon.damage);this.weaponSystem.spawnImpact(point,hit.getNormal?.(true)||new BABYLON.Vector3(0,1,0));this.remove(i);continue;}
        if(mesh.metadata?.destructible){this.weaponSystem.game.destructibleSystem?.damage(mesh,p.weapon.damage,point);if(mesh.metadata.destructible.destroyed){p.ignoredMeshes.add(mesh);p.position.addInPlace(direction.scale(.2));p.distance+=.2;p.mesh.position.copyFrom(p.position);continue;}}
        const resistance=this.surfaceResistance(mesh),maxPenetrations=p.weapon.maxPenetrations??2;
        if(p.penetrations<maxPenetrations&&p.energy>resistance){p.energy-=resistance;p.penetrations++;p.ignoredMeshes.add(mesh);p.position.addInPlace(direction.scale(.18));p.distance+=.18;p.mesh.position.copyFrom(p.position);continue;}
        this.weaponSystem.spawnImpact(point,hit.getNormal?.(true)||new BABYLON.Vector3(0,1,0));this.remove(i);continue;
      }
      p.position.copyFrom(next);p.distance+=segmentLength;p.mesh.position.copyFrom(next);
    }
  }
  remove(index){const p=this.projectiles[index];if(!p)return;p.mesh.dispose();this.projectiles.splice(index,1);}
  dispose(){for(const p of this.projectiles)p.mesh.dispose();this.projectiles.length=0;for(const m of Object.values(this.materials))m.dispose();}
}