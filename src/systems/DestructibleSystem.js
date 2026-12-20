export class DestructibleSystem {
  constructor(scene,{onNotice=()=>{},onExplode=()=>{},onObjective=()=>{}}={}){this.scene=scene;this.onNotice=onNotice;this.onExplode=onExplode;this.onObjective=onObjective;this.debris=[];this.destroyed=0;}
  register(mesh,kind="cover",health=120,resistance=.8){
    mesh.metadata={...(mesh.metadata||{}),destructible:{kind,health,maxHealth:health,resistance,destroyed:false}};
    return mesh;
  }
  damage(mesh,amount=20,impactPoint=null){
    const data=mesh?.metadata?.destructible;if(!data||data.destroyed)return false;
    data.health=Math.max(0,data.health-Math.max(0,amount));
    if(data.health>0){mesh.metadata.damageStage=data.health/data.maxHealth;return true;}
    data.destroyed=true;mesh.checkCollisions=false;mesh.isPickable=false;mesh.setEnabled(false);this.destroyed++;
    this.spawnDebris(mesh,impactPoint||mesh.getAbsolutePosition());
    this.onNotice(data.kind.toUpperCase()+" DESTROYED");
    if(data.explosive)this.onExplode(mesh.getAbsolutePosition(),data);
    if(data.objectiveId)this.onObjective(data);
    return true;
  }
  spawnDebris(mesh,point){
    const material=mesh.material;
    for(let i=0;i<4&&this.debris.length<48;i++){
      const shard=BABYLON.MeshBuilder.CreateBox("destruction-debris",{size:.18+Math.random()*.2},this.scene);
      shard.position.copyFrom(point);shard.material=material;shard.isPickable=false;shard.checkCollisions=false;
      shard.metadata={debris:true};
      this.debris.push({mesh:shard,life:1.2,velocity:new BABYLON.Vector3((Math.random()-.5)*3,1+Math.random()*2,(Math.random()-.5)*3)});
    }
  }
  update(dt){
    for(let i=this.debris.length-1;i>=0;i--){
      const d=this.debris[i];d.life-=dt;d.velocity.y-=9.81*dt;d.mesh.position.addInPlace(d.velocity.scale(dt));d.mesh.rotation.x+=dt*2;d.mesh.rotation.z+=dt*1.4;
      if(d.life<=0){d.mesh.dispose();this.debris.splice(i,1);}
    }
  }
  dispose(){for(const d of this.debris)d.mesh.dispose();this.debris.length=0;}
}