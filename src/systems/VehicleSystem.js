export class VehicleSystem {
  constructor(scene,camera,input,{onNotice=()=>{},onStatus=()=>{},heightAt=()=>0}={}){
    this.scene=scene;this.camera=camera;this.input=input;this.onNotice=onNotice;this.onStatus=onStatus;this.heightAt=heightAt;this.vehicles=[];this.active=null;this.disposed=false;
    this.createVehicle("RECON BUGGY",-24,-5,"#424b3c",420,15);
    this.createVehicle("ARMORED TRANSPORT",24,-4,"#454c4c",780,10);
    this.createVehicle("LIGHT PATROL",-25,23,"#5a513d",380,17);
  }
  material(name,color,metallic=false){
    const m=new BABYLON.StandardMaterial(name,this.scene);m.diffuseColor=BABYLON.Color3.FromHexString(color);m.specularColor=metallic?new BABYLON.Color3(.45,.45,.45):new BABYLON.Color3(.12,.12,.12);return m;
  }
  createVehicle(name,x,z,color,health,speed){
    const root=new BABYLON.TransformNode("vehicle-"+name.toLowerCase().replaceAll(" ","-"),this.scene);root.position.set(x,this.heightAt(x,z),z);
    const body=this.material(name+"-body",color,true),rubber=this.material(name+"-tires","#171a1a"),glass=this.material(name+"-glass","#263e45");
    const parts=[];
    const add=(mesh,px,py,pz)=>{mesh.parent=root;mesh.position.set(px,py,pz);mesh.material=mesh===null?body:mesh.material||body;mesh.isPickable=true;mesh.checkCollisions=false;parts.push(mesh);return mesh;};
    const chassis=add(BABYLON.MeshBuilder.CreateBox(name+"-chassis",{width:2.15,height:.72,depth:3.8},this.scene),0,.85,0);chassis.material=body;
    const cabin=add(BABYLON.MeshBuilder.CreateBox(name+"-cabin",{width:1.8,height:.9,depth:1.8},this.scene),0,1.55,-.12);cabin.material=glass;
    const hood=add(BABYLON.MeshBuilder.CreateBox(name+"-hood",{width:2,height:.24,depth:1.05},this.scene),0,1.2,1.25);hood.material=body;
    for(const side of [-1,1])for(const front of [-1,1]){
      const wheel=add(BABYLON.MeshBuilder.CreateCylinder(name+"-wheel",{height:.28,diameter:.78,tessellation:12},this.scene),side*1.12,.48,front*1.25);
      wheel.rotation.z=Math.PI/2;wheel.material=rubber;
    }
    const bumper=add(BABYLON.MeshBuilder.CreateBox(name+"-bumper",{width:2.35,height:.18,depth:.22},this.scene),0,.55,1.95);bumper.material=rubber;
    const vehicle={name,root,parts,health,maxHealth:health,speed,alive:true,material:body,aiControlled:name==="LIGHT PATROL",aiMode:name==="LIGHT PATROL"?"patrol":"player"};root.metadata={vehicle};for(const mesh of parts)mesh.metadata={vehicle};
    this.vehicles.push(vehicle);return vehicle;
  }
  toggle(){
    if(this.active){const v=this.active;this.active=null;this.camera.position.set(v.root.position.x,v.root.position.y+2.2,v.root.position.z-4.5);this.camera.rotation.y=v.root.rotation.y;this.onStatus("");this.onNotice("EXITED "+v.name);return true;}
    let nearest=null,best=7*7;
    for(const v of this.vehicles){if(!v.alive||v.aiControlled)continue;const d=BABYLON.Vector3.Distance(this.camera.position,v.root.position);if(d<best){best=d;nearest=v;}}
    if(!nearest){this.onNotice("MOVE CLOSER TO A VEHICLE");return false;}
    this.active=nearest;this.onStatus("DRIVING: "+nearest.name+" · V TO EXIT");this.onNotice("ENTERED "+nearest.name);return true;
  }
  damage(vehicle,amount){
    if(!vehicle?.alive)return false;vehicle.health=Math.max(0,vehicle.health-Math.max(0,amount));
    if(vehicle.health===0){vehicle.alive=false;vehicle.root.getChildMeshes().forEach(m=>{m.checkCollisions=false;m.isPickable=false;m.material=vehicle.material;});if(this.active===vehicle)this.active=null;this.onStatus("");this.onNotice(vehicle.name+" DISABLED");}
    return true;
  }
  update(dt){
    if(!this.active)return;
    const v=this.active;if(!v.alive){this.active=null;return;}
    const keys=this.input.keys,forward=(keys.has("KeyW")?1:0)-(keys.has("KeyS")?1:0),turn=(keys.has("KeyD")?1:0)-(keys.has("KeyA")?1:0);
    const axes=this.input.moveAxes||{x:0,y:0},drive=forward||-axes.y,steer=turn||axes.x;
    v.root.rotation.y+=steer*1.35*dt*(Math.abs(drive)>.05?Math.sign(drive):1);
    const heading=new BABYLON.Vector3(Math.sin(v.root.rotation.y),0,Math.cos(v.root.rotation.y));
    const next=v.root.position.add(heading.scale(drive*v.speed*dt));
    next.y=this.heightAt(next.x,next.z);
    const ray=new BABYLON.Ray(new BABYLON.Vector3(next.x,.9,next.z),heading.scale(Math.sign(drive)||1),2.2);
    const blocked=this.scene.pickWithRay(ray,m=>m.checkCollisions===true&&!m.metadata?.terrain&&!m.metadata?.unit);
    if(!blocked?.hit)v.root.position.copyFrom(next);
    this.camera.position.set(v.root.position.x,v.root.position.y+2.05,v.root.position.z-4.2);
    this.camera.rotation.y=v.root.rotation.y;this.camera.rotation.x=0;
  }
  dispose(){this.disposed=true;for(const v of this.vehicles){v.root.dispose(false,true);v.material.dispose();}this.vehicles.length=0;this.active=null;}
}