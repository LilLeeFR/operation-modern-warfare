export class MissionSystem {
  constructor(scene,camera,{onObjective=()=>{},onNotice=()=>{},onComplete=()=>{},heightAt=()=>0}={}){
    this.scene=scene;this.camera=camera;this.onObjective=onObjective;this.onNotice=onNotice;this.onComplete=onComplete;this.heightAt=heightAt;this.progress=0;this.required=25;this.radius=7;this.complete=false;this.contested=false;this.elapsed=0;this.lastMessage="";
    this.marker=BABYLON.MeshBuilder.CreateCylinder("command-capture-zone",{height:.12,diameter:this.radius*2,tessellation:48},scene);
    const ground=this.heightAt(0,1);this.marker.position.set(0,ground+.08,1);this.marker.isPickable=false;
    this.material=new BABYLON.StandardMaterial("capture-zone-material",scene);this.material.diffuseColor=new BABYLON.Color3(.08,.3,.42);this.material.emissiveColor=new BABYLON.Color3(.02,.16,.24);this.material.alpha=.34;this.marker.material=this.material;
    this.ring=BABYLON.MeshBuilder.CreateTorus("capture-zone-ring",{diameter:this.radius*2,thickness:.12,tessellation:48},scene);this.ring.position.set(0,ground+.18,1);this.ring.isPickable=false;
    this.ringMaterial=new BABYLON.StandardMaterial("capture-zone-ring-material",scene);this.ringMaterial.emissiveColor=new BABYLON.Color3(.15,.65,.9);this.ring.material=this.ringMaterial;
  }
  update(dt,units,hostilesRemaining){
    if(this.complete)return;
    this.elapsed+=dt;const p=this.camera.position,distance=Math.hypot(p.x,p.z-1);
    const allies=units.filter(u=>u.alive&&u.team==="allies"&&Math.hypot(u.root.position.x,u.root.position.z-1)<this.radius).length;
    const hostiles=units.filter(u=>u.alive&&u.team==="hostiles"&&Math.hypot(u.root.position.x,u.root.position.z-1)<this.radius).length;
    this.contested=hostiles>0;
    if(distance<this.radius&&hostiles===0)this.progress=Math.min(this.required,this.progress+dt*(allies>0?1.25:1));
    const pct=Math.round(this.progress/this.required*100);
    const message=hostilesRemaining===0&&this.progress>=this.required?"SECTOR SECURED":hostiles>0?"COMMAND POINT CONTESTED":distance<this.radius?"CAPTURING COMMAND POINT · "+pct+"%":"CAPTURE COMMAND POINT · "+pct+"%";
    if(message!==this.lastMessage){this.lastMessage=message;this.onObjective(message);}
    if(this.progress>=this.required&&hostilesRemaining===0&&!this.complete){this.complete=true;this.onComplete();}
  }
  dispose(){this.marker.dispose();this.ring.dispose();this.material.dispose();this.ringMaterial.dispose();}
}