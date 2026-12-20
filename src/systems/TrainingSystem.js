export class TrainingSystem{
 constructor(scene,callbacks={}){this.scene=scene;this.callbacks=callbacks;this.targets=[];this.active=false;this.hits=0;}
 start(origin,direction){
  this.clear();this.active=true;const forward=direction.normalize();
  const right=new BABYLON.Vector3(forward.z,0,-forward.x).normalize();
  for(let i=0;i<5;i++){
   const distance=12+i*4,position=origin.add(forward.scale(distance)).add(right.scale((i-2)*2));
   const root=new BABYLON.TransformNode("training-target-root-"+i,this.scene);root.position.copyFrom(position);root.position.y=1.25;
   const body=BABYLON.MeshBuilder.CreateBox("training-target-body-"+i,{width:.85,height:1.4,depth:.16},this.scene);body.parent=root;body.position.y=.05;
   const plate=new BABYLON.StandardMaterial("training-target-material-"+i,this.scene);plate.diffuseColor=new BABYLON.Color3(.65,.2,.12);body.material=plate;body.isPickable=true;body.metadata={trainingTarget:true,targetIndex:i};
   const head=BABYLON.MeshBuilder.CreateSphere("training-target-head-"+i,{diameter:.42,segments:8},this.scene);head.parent=root;head.position.y=.98;head.material=plate;head.isPickable=true;head.metadata={trainingTarget:true,targetIndex:i};
   this.targets.push({root,meshes:[body,head],down:false});
  }
  this.callbacks.onStatus?.("TRAINING RANGE ACTIVE — HIT THE FIVE TARGETS");
 }
 hit(mesh){
  if(!this.active||!mesh?.metadata?.trainingTarget)return false;
  const target=this.targets[mesh.metadata.targetIndex];if(!target||target.down)return false;
  target.down=true;target.root.rotation.x=-Math.PI/2;this.hits++;this.callbacks.onHit?.(this.hits,this.targets.length);
  if(this.targets.every(t=>t.down))this.callbacks.onStatus?.("TRAINING COMPLETE — ALL TARGETS HIT");
  return true;
 }
 clear(){for(const target of this.targets){target.root.dispose(false,true);}this.targets=[];this.active=false;this.hits=0;}
 dispose(){this.clear();}
}
