export class Battlefield{
 constructor(scene){this.scene=scene;}
 build(){
  const groundMat=new BABYLON.StandardMaterial("terrain-material",this.scene);groundMat.diffuseColor=new BABYLON.Color3(.30,.36,.29);groundMat.specularColor=new BABYLON.Color3(.04,.04,.04);
  const ground=BABYLON.MeshBuilder.CreateGround("terrain",{width:180,height:180,subdivisions:2},this.scene);ground.material=groundMat;ground.checkCollisions=true;ground.isPickable=false;
  const concrete=new BABYLON.StandardMaterial("concrete",this.scene);concrete.diffuseColor=new BABYLON.Color3(.34,.37,.38);
  const dark=new BABYLON.StandardMaterial("dark-metal",this.scene);dark.diffuseColor=new BABYLON.Color3(.12,.16,.18);
  const sand=new BABYLON.StandardMaterial("sandbag",this.scene);sand.diffuseColor=new BABYLON.Color3(.43,.39,.28);
  const addBox=(name,x,y,z,w,h,d,mat)=>{const m=BABYLON.MeshBuilder.CreateBox(name,{width:w,height:h,depth:d},this.scene);m.position.set(x,y,z);m.material=mat;m.checkCollisions=true;m.isPickable=false;return m;};
  for(let i=0;i<16;i++){const x=(i%4)*18-27,z=Math.floor(i/4)*20-30;addBox("field-cover",x,1.4,z,7,2.8,1.1,concrete);addBox("cover-cap",x,2.85,z,7.2,.18,1.25,dark);}
  for(let i=0;i<10;i++){const x=(i%5)*13-26,z=20+Math.floor(i/5)*13;addBox("sandbag-wall",x,.55,z,5,1.1,.9,sand);}
  for(let i=0;i<12;i++){const x=(i%4)*24-36,z=-55+Math.floor(i/4)*17;const m=BABYLON.MeshBuilder.CreateCylinder("tree-trunk",{height:4,diameter:.7},this.scene);m.position.set(x,2,z);m.material=dark;m.isPickable=false;const crown=BABYLON.MeshBuilder.CreateSphere("tree-canopy",{diameter:5,segments:6},this.scene);crown.position.set(x,5,z);crown.scaling.y=1.3;crown.material=groundMat;crown.isPickable=false;}
  const sky=BABYLON.MeshBuilder.CreateBox("sky-dome",{size:1000},this.scene);sky.isVisible=false;sky.isPickable=false;
  this.addBuilding(0,-42,14,10,8,concrete,dark);this.addBuilding(-35,-5,12,7,9,concrete,dark);this.addBuilding(38,28,16,10,10,concrete,dark);
 }
 addBuilding(x,z,w,h,d,wall,roof){const b=BABYLON.MeshBuilder.CreateBox("outpost-building",{width:w,height:h,depth:d},this.scene);b.position.set(x,h/2,z);b.material=wall;b.checkCollisions=true;b.isPickable=false;const r=BABYLON.MeshBuilder.CreateBox("building-roof",{width:w+.3,height:.35,depth:d+.3},this.scene);r.position.set(x,h+.15,z);r.material=roof;r.isPickable=false;}
}