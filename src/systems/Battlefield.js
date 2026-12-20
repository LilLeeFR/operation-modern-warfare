export class Battlefield{
 constructor(scene){this.scene=scene;this.materials={};}
 material(name,color,roughness=.9){
  const mat=new BABYLON.StandardMaterial(name,this.scene);mat.diffuseColor=color;mat.specularColor=new BABYLON.Color3(.08,.08,.08);mat.roughness=roughness;
  this.materials[name]=mat;return mat;
 }
 box(name,x,y,z,w,h,d,mat,collide=true){
  const mesh=BABYLON.MeshBuilder.CreateBox(name,{width:w,height:h,depth:d},this.scene);
  mesh.position.set(x,y,z);mesh.material=mat;mesh.checkCollisions=collide;mesh.isPickable=collide;return mesh;
 }
 build(){
  const groundMat=this.material("terrain-material",new BABYLON.Color3(.30,.36,.29));
  const concrete=this.material("concrete",new BABYLON.Color3(.34,.37,.38));
  const dark=this.material("dark-metal",new BABYLON.Color3(.12,.16,.18));
  const sand=this.material("sandbag",new BABYLON.Color3(.43,.39,.28));
  const asphalt=this.material("road-asphalt",new BABYLON.Color3(.105,.12,.13));
  const paint=this.material("road-paint",new BABYLON.Color3(.78,.72,.53));
  const glass=this.material("building-glass",new BABYLON.Color3(.075,.14,.17),.35);
  const wood=this.material("crate-wood",new BABYLON.Color3(.31,.23,.15));
  const foliage=this.material("foliage",new BABYLON.Color3(.17,.27,.16));
  const foliageLight=this.material("foliage-light",new BABYLON.Color3(.23,.34,.19));
  const ground=BABYLON.MeshBuilder.CreateGround("terrain",{width:180,height:180,subdivisions:4},this.scene);
  ground.material=groundMat;ground.checkCollisions=true;ground.isPickable=false;
  this.scene.fogMode=BABYLON.Scene.FOGMODE_EXP2;this.scene.fogDensity=.0018;this.scene.fogColor=new BABYLON.Color3(.48,.59,.64);
  const road=BABYLON.MeshBuilder.CreateGround("main-asphalt-road",{width:13,height:180},this.scene);
  road.position.y=.025;road.material=asphalt;road.isPickable=false;
  for(let z=-82;z<85;z+=9){
   const stripe=this.box("road-center-line",0,.045,z, .18,.025,4.2,paint,false);
   stripe.isPickable=false;
  }
  for(let side of [-1,1]){
   const edge=this.box("road-edge-line",side*5.9,.04,0,.12,.02,180,paint,false);edge.isPickable=false;
  }
  for(let i=0;i<16;i++){
   const x=(i%4)*18-27,z=Math.floor(i/4)*20-30;
   this.box("field-cover",x,1.4,z,7,2.8,1.1,concrete);
   this.box("cover-cap",x,2.85,z,7.2,.18,1.25,dark);
   this.box("cover-side",x+3.58,1.15,z,.18,2.3,1.1,dark);
  }
  for(let i=0;i<10;i++){
   const x=(i%5)*13-26,z=20+Math.floor(i/5)*13;
   this.box("sandbag-wall",x,.55,z,5,1.1,.9,sand);
   for(let j=0;j<5;j++)this.box("sandbag-detail",x-1.9+j*.95,.58,z-.48,.82,.42,.12,sand,false);
  }
  for(let i=0;i<12;i++){
   const x=(i%4)*24-36,z=-55+Math.floor(i/4)*17;
   const trunk=BABYLON.MeshBuilder.CreateCylinder("tree-trunk",{height:4.5,diameter:.62},this.scene);
   trunk.position.set(x,2.25,z);trunk.material=wood;trunk.checkCollisions=true;trunk.isPickable=false;
   const low=BABYLON.MeshBuilder.CreateCylinder("tree-canopy-low",{height:3.5,diameter:4.6,tessellation:7},this.scene);
   low.position.set(x,4.3,z);low.material=foliage;low.isPickable=false;
   const high=BABYLON.MeshBuilder.CreateCylinder("tree-canopy-high",{height:3.3,diameter:3.3,tessellation:7},this.scene);
   high.position.set(x,6.2,z);high.material=foliageLight;high.isPickable=false;
  }
  this.addBuilding(0,-42,14,8,10,concrete,dark,glass);
  this.addBuilding(-35,-5,12,7,9,concrete,dark,glass);
  this.addBuilding(38,28,16,10,10,concrete,dark,glass);
  this.addBuilding(-42,43,11,6,8,concrete,dark,glass);
  this.addWatchtower(27,-42,dark,concrete);
  this.addCrates(-9,12,wood,dark);this.addCrates(15,-22,wood,dark);this.addCrates(-32,31,wood,dark);
  for(let i=0;i<8;i++){
   const x=(i%4)*16-24,z=58+Math.floor(i/4)*8;
   const barrier=this.box("perimeter-barrier",x,.8,z,7,1.6,.65,concrete);
   barrier.rotation.y=(i%2)*.08;
  }
  for(let i=0;i<7;i++){
   const pole=BABYLON.MeshBuilder.CreateCylinder("utility-pole",{height:7,diameter:.16},this.scene);
   pole.position.set(i%2===0?-8:8,3.5,-65+i*20);pole.material=dark;pole.isPickable=false;
   const arm=this.box("utility-crossarm",pole.position.x,6.7,pole.position.z,1.8,.12,.12,dark,false);arm.isPickable=false;
  }
 }
 addBuilding(x,z,w,h,d,wall,roof,glass){
  const b=this.box("outpost-building",x,h/2,z,w,h,d,wall,true);
  this.box("building-roof",x,h+.15,z,w+.45,.35,d+.45,roof,false);
  this.box("building-door",x,h*.42,z-d/2-.035,1.35,h*.82,.08,roof,false);
  for(const side of [-1,1]){
   for(let level=0;level<2;level++){
    const wx=x+side*w*.27,wy=h*(level===0?.38:.72);
    const window=this.box("building-window",wx,wy,z-d/2-.05,1.5,.82,.07,glass,false);
    window.isPickable=false;
    this.box("window-frame-top",wx,wy+.46,z-d/2-.09,1.65,.08,.08,roof,false);
    this.box("window-frame-bottom",wx,wy-.46,z-d/2-.09,1.65,.08,.08,roof,false);
   }
  }
  for(let i=0;i<3;i++)this.box("roof-vent",x-w*.28+i*w*.28,h+.42,z,.8,.35,.8,roof,false);
  return b;
 }
 addWatchtower(x,z,metal,concrete){
  for(const dx of [-1.6,1.6])for(const dz of [-1.6,1.6]){
   const leg=BABYLON.MeshBuilder.CreateCylinder("watchtower-leg",{height:8.5,diameter:.2},this.scene);
   leg.position.set(x+dx,4.25,z+dz);leg.material=metal;leg.checkCollisions=true;leg.isPickable=false;
  }
  this.box("watchtower-platform",x,7.7,z,4.1,.35,4.1,concrete,true);
  this.box("watchtower-shelter",x,9.1,z,3.5,2.4,3.5,metal,false);
  for(const side of [-1,1]){
   this.box("watchtower-railing",x+side*1.95,8.35,z, .12,.9,4,metal,false);
   this.box("watchtower-railing",x,8.35,z+side*1.95,4,.9,.12,metal,false);
  }
 }
 addCrates(x,z,wood,metal){
  for(let i=0;i<3;i++){
   const crate=this.box("supply-crate",x+i*1.35,.55,z,1.1,1.1,1.1,wood,true);
   this.box("crate-band",x+i*1.35,.55,z-.57,1.12,.12,.06,metal,false);
  }
 }
}