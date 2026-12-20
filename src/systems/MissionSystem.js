export class MissionSystem {
  constructor(scene,camera,{missionType="secure",onObjective=()=>{},onNotice=()=>{},onComplete=()=>{},heightAt=()=>0}={}){
    this.scene=scene;this.camera=camera;this.missionType=["secure","sabotage","recon"].includes(missionType)?missionType:"secure";this.onObjective=onObjective;this.onNotice=onNotice;this.onComplete=onComplete;this.heightAt=heightAt;this.progress=0;this.required=25;if(this.missionType==="recon")this.required=18;this.radius=7;this.complete=false;this.contested=false;this.elapsed=0;this.lastMessage="";this.objectivesDestroyed=new Set();this.objectivesRequired=this.missionType==="sabotage"?3:0;
    this.marker=BABYLON.MeshBuilder.CreateCylinder("command-capture-zone",{height:.12,diameter:this.radius*2,tessellation:48},scene);
    const ground=this.heightAt(0,1);this.marker.position.set(0,ground+.08,1);this.marker.isPickable=false;
    this.material=new BABYLON.StandardMaterial("capture-zone-material",scene);this.material.diffuseColor=new BABYLON.Color3(.08,.3,.42);this.material.emissiveColor=new BABYLON.Color3(.02,.16,.24);this.material.alpha=.34;this.marker.material=this.material;
    this.ring=BABYLON.MeshBuilder.CreateTorus("capture-zone-ring",{diameter:this.radius*2,thickness:.12,tessellation:48},scene);this.ring.position.set(0,ground+.18,1);this.ring.isPickable=false;
    this.ringMaterial=new BABYLON.StandardMaterial("capture-zone-ring-material",scene);this.ringMaterial.emissiveColor=new BABYLON.Color3(.15,.65,.9);this.ring.material=this.ringMaterial;
  }
  recordObjectiveDestroyed(id){if(this.missionType!=="sabotage"||!id||this.objectivesDestroyed.has(id))return false;this.objectivesDestroyed.add(id);this.onNotice("COMMUNICATIONS RELAY DESTROYED · "+this.objectivesDestroyed.size+"/"+this.objectivesRequired);return true;}
  update(dt,units,hostilesRemaining){
    if(this.complete)return;
    this.elapsed+=dt;const p=this.camera.position,distance=Math.hypot(p.x,p.z-1);
    const allies=units.filter(u=>u.alive&&u.team==="allies"&&Math.hypot(u.root.position.x,u.root.position.z-1)<this.radius).length;
    const hostiles=units.filter(u=>u.alive&&u.team==="hostiles"&&Math.hypot(u.root.position.x,u.root.position.z-1)<this.radius).length;
    this.contested=hostiles>0;
    if(this.missionType!=="sabotage"&&distance<this.radius&&hostiles===0)this.progress=Math.min(this.required,this.progress+dt*(allies>0?1.25:1));
    const pct=Math.round(this.progress/this.required*100),completeObjective=this.missionType==="sabotage"?this.objectivesDestroyed.size>=this.objectivesRequired:this.progress>=this.required;
    const message=this.missionType==="sabotage"?(completeObjective?"ALL RELAYS DESTROYED · CLEAR HOSTILES":"DESTROY COMMUNICATIONS RELAYS · "+this.objectivesDestroyed.size+"/"+this.objectivesRequired):hostilesRemaining===0&&completeObjective?"SECTOR SECURED":hostiles>0?"COMMAND POINT CONTESTED":distance<this.radius?(this.missionType==="recon"?"UPLOADING RECON DATA · ":"CAPTURING COMMAND POINT · ")+pct+"%":(this.missionType==="recon"?"REACH RECON ZONE · ":"CAPTURE COMMAND POINT · ")+pct+"%";
    if(message!==this.lastMessage){this.lastMessage=message;this.onObjective(message);}
    if(completeObjective&&hostilesRemaining===0&&!this.complete){this.complete=true;this.onComplete();}
  }
  dispose(){this.marker.dispose();this.ring.dispose();this.material.dispose();this.ringMaterial.dispose();}
}