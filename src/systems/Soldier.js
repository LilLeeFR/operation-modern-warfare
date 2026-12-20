export class Soldier{
 constructor(scene,options){this.scene=scene;this.team=options.team;this.position=options.position;this.alive=true;this.health=100;this.target=options.player;this.cooldown=Math.random()*1.5;this.root=new BABYLON.TransformNode("soldier-root",scene);this.root.position.copyFrom(this.position);this.parts=[];this.create(options.material);}
 create(material){
  const part=(name,w,h,d,y,mat=material)=>{const m=BABYLON.MeshBuilder.CreateBox(name,{width:w,height:h,depth:d},this.scene);m.parent=this.root;m.position.y=y;m.material=mat;m.metadata={soldier:true,unit:this};this.parts.push(m);return m;};
  const skin=new BABYLON.StandardMaterial("soldier-skin-"+Math.random(),this.scene);skin.diffuseColor=new BABYLON.Color3(.55,.40,.29);
  part("torso",.72,.95,.38,1.35);part("head",.43,.48,.43,2.08,skin);part("helmet",.49,.2,.49,2.38);part("left-arm",.2,.75,.22,1.37);part("right-arm",.2,.75,.22,1.37);part("left-leg",.25,.72,.3,.52);part("right-leg",.25,.72,.3,.52);
 }
 update(dt,units){
  if(!this.alive)return;this.cooldown-=dt;
  if(this.team==="hostiles"&&this.target){const dx=this.target.position.x-this.root.position.x,dz=this.target.position.z-this.root.position.z,dist=Math.hypot(dx,dz);if(dist>10){this.root.position.x+=dx/dist*dt*.7;this.root.position.z+=dz/dist*dt*.7;this.root.rotation.y=Math.atan2(dx,dz);} }
 }
 damage(amount){if(!this.alive)return;this.health-=amount;if(this.health<=0){this.alive=false;this.root.setEnabled(false);}}
}