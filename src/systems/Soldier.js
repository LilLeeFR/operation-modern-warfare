export class Soldier{
 constructor(scene,options){
  this.scene=scene;this.team=options.team;this.position=options.position;this.alive=true;this.health=100;
  this.target=options.player;this.playerDamage=options.playerDamage||(()=>{});this.cooldown=Math.random()*1.2;
  this.shotFlash=0;this.walkTime=Math.random()*Math.PI*2;this.root=new BABYLON.TransformNode("soldier-root",scene);
  this.root.position.copyFrom(this.position);this.parts=[];this.limbs=[];this.create(options.material);
 }
 create(material){
  const makeMat=(name,color)=>{const m=new BABYLON.StandardMaterial(name,this.scene);m.diffuseColor=color;m.specularColor=new BABYLON.Color3(.08,.08,.08);return m;};
  const skin=makeMat("soldier-skin-"+Math.random(),new BABYLON.Color3(.55,.40,.29));
  const dark=makeMat("soldier-gear-"+Math.random(),new BABYLON.Color3(.075,.09,.10));
  const boot=makeMat("soldier-boots-"+Math.random(),new BABYLON.Color3(.055,.06,.055));
  const part=(name,w,h,d,x,y,z,mat=material,hit=1)=>{const m=BABYLON.MeshBuilder.CreateBox(name,{width:w,height:h,depth:d},this.scene);m.parent=this.root;m.position.set(x,y,z);m.material=mat;m.metadata={soldier:true,unit:this,hitMultiplier:hit};this.parts.push(m);return m;};
  part("soldier-torso",.66,.86,.36,0,1.35,0);
  part("soldier-vest",.69,.53,.39,0,1.42,-.015,dark);
  part("soldier-head",.39,.43,.39,0,2.02,0,skin,2);
  part("soldier-helmet",.46,.19,.47,0,2.27,0,dark);
  part("soldier-face-shield",.31,.10,.035,0,2.02,.202,dark);
  part("soldier-left-leg",.24,.66,.28,-.19,.53,0,material);
  part("soldier-right-leg",.24,.66,.28,.19,.53,0,material);
  part("soldier-left-boot",.27,.16,.38,-.19,.16,.045,boot);
  part("soldier-right-boot",.27,.16,.38,.19,.16,.045,boot);
  const left=part("soldier-left-arm",.19,.64,.21,-.43,1.36,.015,material);
  const right=part("soldier-right-arm",.19,.64,.21,.43,1.36,.015,material);
  this.limbs.push({mesh:left,side:-1},{mesh:right,side:1});
  const rifle=part("soldier-rifle",.12,.13,.78,.43,1.18,.39,dark);
  rifle.rotation.x=-.08;
  part("soldier-rifle-stock",.13,.16,.22,.43,1.2,-.08,dark);
 }
 findTarget(units){
  let best=null,bestDistance=Infinity;
  for(const other of units){
   if(!other.alive||other.team===this.team)continue;
   const dx=other.root.position.x-this.root.position.x,dz=other.root.position.z-this.root.position.z,d=dx*dx+dz*dz;
   if(d<bestDistance){best=other;bestDistance=d;}
  }
  if(this.team==="hostiles"&&this.target){
   const dx=this.target.position.x-this.root.position.x,dz=this.target.position.z-this.root.position.z,d=dx*dx+dz*dz;
   if(d<bestDistance)best={isPlayer:true,position:this.target.position,alive:true};
  }
  return best;
 }
 hasLineOfSight(target,distance){
  const from=this.root.position.add(new BABYLON.Vector3(0,1.45,0));
  const to=target.isPlayer?target.position.add(new BABYLON.Vector3(0,-.15,0)):target.root.position.add(new BABYLON.Vector3(0,1.35,0));
  const direction=to.subtract(from).normalize();
  const ray=new BABYLON.Ray(from,direction,Math.max(0,distance-.8));
  const hit=this.scene.pickWithRay(ray,m=>m.metadata?.unit!==this&&(m.checkCollisions===true||m.metadata?.soldier===true));
  return !hit?.hit||hit.pickedMesh?.metadata?.unit===target;
 }
 update(dt,units){
  if(!this.alive)return;
  this.cooldown-=dt;this.walkTime+=dt*7;
  const target=this.findTarget(units);
  if(!target)return;
  const targetPosition=target.isPlayer?target.position:target.root.position;
  const dx=targetPosition.x-this.root.position.x,dz=targetPosition.z-this.root.position.z;
  const distance=Math.hypot(dx,dz);
  if(distance>.01)this.root.rotation.y=Math.atan2(dx,dz);
  const desiredRange=target.isPlayer?13:11;
  let moving=false;
  if(distance>desiredRange){
   const speed=this.team==="hostiles"?2.0:1.75;
   const step=Math.min(distance-desiredRange,speed*dt);
   const nx=dx/distance,nz=dz/distance;
   const nextX=this.root.position.x+nx*step,nextZ=this.root.position.z+nz*step;
   if(!this.blockedAt(nextX,nextZ)){this.root.position.x=nextX;this.root.position.z=nextZ;moving=true;}
   else{
    const side=this.root.rotation.y+Math.PI/2;
    const sx=Math.cos(side)*step,sz=-Math.sin(side)*step;
    if(!this.blockedAt(this.root.position.x+sx,this.root.position.z+sz)){this.root.position.x+=sx;this.root.position.z+=sz;moving=true;}
   }
  }else if(distance<desiredRange-3){
   const step=Math.min(desiredRange-distance,1.1*dt);
   this.root.position.x-=dx/distance*step;this.root.position.z-=dz/distance*step;moving=true;
  }
  this.animate(moving);
  if(distance<34&&this.cooldown<=0&&this.hasLineOfSight(target,distance)){
   this.cooldown=1.05+Math.random()*.55;
   const accuracy=target.isPlayer?.28:.58;
   if(Math.random()<accuracy){
    if(target.isPlayer)this.playerDamage(7+Math.floor(Math.random()*5));
    else target.damage(9+Math.floor(Math.random()*7));
   }
  }
 }
 blockedAt(x,z){
  const origin=new BABYLON.Vector3(x,.85,z);
  const direction=new BABYLON.Vector3(0,0,1);
  const ray=new BABYLON.Ray(origin,direction,.01);
  return this.scene.meshes.some(m=>m.checkCollisions&&m.getBoundingInfo&&m.intersectsPoint(origin));
 }
 animate(moving){
  const swing=moving?Math.sin(this.walkTime)*.42:0;
  for(const limb of this.limbs)limb.mesh.rotation.x=swing*(limb.side===-1?1:-1);
  const bob=moving?Math.abs(Math.sin(this.walkTime))*.035:0;
  this.root.position.y=bob;
 }
 damage(amount){
  if(!this.alive)return;
  this.health-=amount;
  if(this.health<=0){this.alive=false;this.root.setEnabled(false);}
 }
}
