export class MapSystem {
  constructor(scene, options = {}) {
    this.scene = scene;
    this.mapId = options.mapId || "urban";
    this.seed = options.seed ?? 20261220;
    this.materials = new Map();
    this.meshes = [];
    this.heightScale = this.mapId === "mountain" ? 22 : this.mapId === "desert" ? 7 : 4;
    this.size = 320;
    this.grid = 128;
    this.randomState = this.seed >>> 0;
    this.palette = this.getPalette();
  }

  getPalette() {
    const palettes = {
      urban: { ground: "#777b70", road: "#282d30", wall: "#777c7b", trim: "#343b40", accent: "#b1a47e", vegetation: "#3e513d", rock: "#656a68", water: "#345c68" },
      desert: { ground: "#a38b61", road: "#655b4c", wall: "#b6a078", trim: "#4a443a", accent: "#d1b77e", vegetation: "#596044", rock: "#76634b", water: "#345c68" },
      forest: { ground: "#46583f", road: "#514e43", wall: "#686b5e", trim: "#303a34", accent: "#9b8965", vegetation: "#263f2b", rock: "#62695d", water: "#345c68" },
      mountain: { ground: "#777b78", road: "#494e4e", wall: "#8a8d89", trim: "#454b4d", accent: "#b0a58f", vegetation: "#455545", rock: "#555d60", water: "#345c68" },
      coastal: { ground: "#b9aa82", road: "#5c5d59", wall: "#d1c7ad", trim: "#4a5354", accent: "#8d9a9b", vegetation: "#52684b", rock: "#777a70", water: "#2d6275" },
      industrial: { ground: "#696e68", road: "#303438", wall: "#777e7e", trim: "#343a3d", accent: "#a18a61", vegetation: "#40513d", rock: "#555c5b", water: "#345c68" }
    };
    return palettes[this.mapId] || palettes.urban;
  }

  random() {
    this.randomState = (this.randomState * 1664525 + 1013904223) >>> 0;
    return this.randomState / 4294967296;
  }

  material(key, color, options = {}) {
    if (this.materials.has(key)) return this.materials.get(key);
    const mat = new BABYLON.StandardMaterial("map-" + this.mapId + "-" + key, this.scene);
    mat.diffuseColor = BABYLON.Color3.FromHexString(color);
    mat.specularColor = options.metal ? new BABYLON.Color3(0.35, 0.36, 0.37) : new BABYLON.Color3(0.08, 0.09, 0.08);
    mat.specularPower = options.metal ? 64 : 18;
    if (options.alpha !== undefined) {
      mat.alpha = options.alpha;
      mat.backFaceCulling = false;
    }
    if (options.emissive) mat.emissiveColor = BABYLON.Color3.FromHexString(options.emissive);
    this.materials.set(key, mat);
    return mat;
  }

  noise(x, z, frequency, seedOffset = 0) {
    const a = Math.sin((x + this.seed * 0.013 + seedOffset) * frequency);
    const b = Math.cos((z - this.seed * 0.009 - seedOffset) * frequency * 1.17);
    const c = Math.sin((x + z + seedOffset) * frequency * 0.43);
    return (a * 0.48 + b * 0.34 + c * 0.18);
  }

  heightAt(x, z) {
    const distance = Math.hypot(x, z);
    const blend = Math.max(0, Math.min(1, (distance - 38) / 115));
    const smooth = blend * blend * (3 - 2 * blend);
    let h = 0;
    if (this.mapId === "mountain") {
      h = Math.max(0, this.noise(x, z, 0.026, 3) * 8 + this.noise(x, z, 0.075, 9) * 2.2 + (Math.abs(x) / 160) * 9 - 2);
    } else if (this.mapId === "desert") {
      h = Math.max(0, this.noise(x, z, 0.022, 4) * 3.4 + this.noise(x, z, 0.055, 8) * 1.2 + Math.sin(z * 0.018) * 1.4);
    } else if (this.mapId === "forest") {
      h = this.noise(x, z, 0.035, 2) * 2.2 + this.noise(x, z, 0.09, 7) * 0.8;
    } else if (this.mapId === "coastal") {
      h = Math.max(-1.4, this.noise(x, z, 0.025, 6) * 1.5 + Math.max(0, x / 160) * 1.4);
    } else {
      h = this.noise(x, z, 0.03, 1) * 1.2 + this.noise(x, z, 0.08, 5) * 0.4;
    }
    return h * smooth;
  }

  createTerrainTexture() {
    const texture = new BABYLON.DynamicTexture("terrain-texture-" + this.mapId, { width: 512, height: 512 }, this.scene, false);
    const ctx = texture.getContext();
    ctx.fillStyle = this.palette.ground;
    ctx.fillRect(0, 0, 512, 512);
    const colors = this.mapId === "desert"
      ? ["#8f7955", "#c0a779", "#6f624d", "#b69b6c"]
      : this.mapId === "forest"
        ? ["#344a34", "#536347", "#6b7050", "#293e2f"]
        : this.mapId === "coastal"
          ? ["#a99770", "#c4b58c", "#7e896d", "#d1c49d"]
          : ["#555d58", "#777c70", "#424b48", "#8a8877"];
    for (let i = 0; i < 5200; i++) {
      ctx.globalAlpha = 0.12 + this.random() * 0.18;
      ctx.fillStyle = colors[Math.floor(this.random() * colors.length)];
      const w = 3 + this.random() * 24;
      const h = 3 + this.random() * 18;
      ctx.fillRect(this.random() * 512, this.random() * 512, w, h);
    }
    ctx.globalAlpha = 1;
    texture.update(false);
    texture.uScale = 8;
    texture.vScale = 8;
    return texture;
  }

  createTerrain() {
    const n = this.grid;
    const half = this.size / 2;
    const positions = [];
    const indices = [];
    const uvs = [];
    for (let z = 0; z <= n; z++) {
      for (let x = 0; x <= n; x++) {
        const wx = (x / n) * this.size - half;
        const wz = (z / n) * this.size - half;
        positions.push(wx, this.heightAt(wx, wz), wz);
        uvs.push(x / n * 8, z / n * 8);
      }
    }
    for (let z = 0; z < n; z++) {
      for (let x = 0; x < n; x++) {
        const a = z * (n + 1) + x;
        const b = a + 1;
        const c = a + n + 1;
        const d = c + 1;
        indices.push(a, c, b, b, c, d);
      }
    }
    const normals = [];
    BABYLON.VertexData.ComputeNormals(positions, indices, normals);
    const data = new BABYLON.VertexData();
    data.positions = positions;
    data.indices = indices;
    data.normals = normals;
    data.uvs = uvs;
    const terrain = new BABYLON.Mesh("procedural-" + this.mapId + "-terrain", this.scene);
    data.applyToMesh(terrain, true);
    const groundMat = this.material("terrain", this.palette.ground);
    groundMat.diffuseTexture = this.createTerrainTexture();
    groundMat.specularColor = new BABYLON.Color3(0.035, 0.04, 0.035);
    terrain.material = groundMat;
    terrain.checkCollisions = true;
    terrain.isPickable = true;
    terrain.metadata = { terrain: true };
    this.meshes.push(terrain);
    this.terrain = terrain;
    return terrain;
  }

  box(name, x, y, z, w, h, d, material, collision = true, rotation = 0) {
    const mesh = BABYLON.MeshBuilder.CreateBox(name, { width: w, height: h, depth: d }, this.scene);
    mesh.position.set(x, y, z);
    mesh.rotation.y = rotation;
    mesh.material = material;
    mesh.checkCollisions = collision;
    mesh.isPickable = collision;
    this.meshes.push(mesh);
    const lower=name.toLowerCase();
    if(/crate|sandbag|barrier|building-(back|left|right|front)|outer-perimeter|field-cover|bunker-wall|rock-cover/.test(lower)){
      const kind=/crate/.test(lower)?"wood cover":/sandbag/.test(lower)?"sandbag cover":/building|bunker/.test(lower)?"building wall":"field cover";
      const health=kind==="wood cover"?95:kind==="sandbag cover"?145:kind==="building wall"?360:230;
      mesh.metadata={...(mesh.metadata||{}),destructible:{kind,health,maxHealth:health,resistance:kind==="wood cover"?.55:kind==="sandbag cover"?.95:2.2,destroyed:false}};
    }
    return mesh;
  }

  cylinder(name, x, y, z, diameter, height, material, collision = true, tessellation = 10) {
    const mesh = BABYLON.MeshBuilder.CreateCylinder(name, { diameter, height, tessellation }, this.scene);
    mesh.position.set(x, y, z);
    mesh.material = material;
    mesh.checkCollisions = collision;
    mesh.isPickable = collision;
    this.meshes.push(mesh);
    return mesh;
  }

  road(x, z, width, length, rotation = 0) {
    const asphalt = this.material("asphalt", this.palette.road);
    const y = this.heightAt(x, z) + 0.08;
    const road = BABYLON.MeshBuilder.CreateGround("map-road", { width, height: length, subdivisions: 1 }, this.scene);
    road.position.set(x, y, z);
    road.rotation.y = rotation;
    road.material = asphalt;
    road.isPickable = false;
    this.meshes.push(road);
    const marking = this.material("road-marking", "#c6b98d");
    for (let t = -length / 2 + 5; t < length / 2 - 2; t += 12) {
      const px = x + Math.sin(rotation) * t;
      const pz = z + Math.cos(rotation) * t;
      const stripe = this.box("road-dashed-line", px, y + 0.025, pz, 0.18, 0.025, 4, marking, false, rotation);
      stripe.isPickable = false;
    }
  }

  addBuilding(x, z, width, depth, height, options = {}) {
    const ground = this.heightAt(x, z);
    const wall = options.wall || this.material("building-wall", this.palette.wall);
    const trim = options.trim || this.material("building-trim", this.palette.trim, { metal: true });
    const glass = options.glass || this.material("building-glass", "#38535c", { alpha: 0.72 });
    const floor = this.material("building-floor", "#666963");
    const t = 0.42;
    this.box("building-interior-floor", x, ground + 0.13, z, width, 0.26, depth, floor);
    this.box("building-back-wall", x, ground + height / 2, z + depth / 2 - t / 2, width, height, t, wall);
    this.box("building-left-wall", x - width / 2 + t / 2, ground + height / 2, z, t, height, depth, wall);
    this.box("building-right-wall", x + width / 2 - t / 2, ground + height / 2, z, t, height, depth, wall);
    const doorWidth = Math.min(2.3, width * 0.24);
    const segment = (width - doorWidth) / 2;
    this.box("building-front-left", x - (doorWidth + segment) / 2, ground + height / 2, z - depth / 2 + t / 2, segment, height, t, wall);
    this.box("building-front-right", x + (doorWidth + segment) / 2, ground + height / 2, z - depth / 2 + t / 2, segment, height, t, wall);
    this.box("building-door-lintel", x, ground + height - 0.3, z - depth / 2 + t / 2, doorWidth, 0.6, t, trim);
    this.box("building-roof", x, ground + height + 0.12, z, width + 0.7, 0.32, depth + 0.7, trim);
    this.box("door-frame-left", x - doorWidth / 2, ground + 1.35, z - depth / 2 - 0.04, 0.13, 2.7, 0.16, trim, false);
    this.box("door-frame-right", x + doorWidth / 2, ground + 1.35, z - depth / 2 - 0.04, 0.13, 2.7, 0.16, trim, false);
    const inside = this.material("interior-dark", "#30383a");
    this.box("interior-console", x - width * 0.22, ground + 0.7, z + depth * 0.18, width * 0.22, 1.1, 0.75, trim);
    this.box("interior-display", x + width * 0.2, ground + 2.3, z + depth / 2 - 0.28, width * 0.25, 1.0, 0.08, inside, false);
    for (const side of [-1, 1]) {
      const wx = x + side * width * 0.27;
      this.box("building-window-glass", wx, ground + height * 0.62, z - depth / 2 - 0.04, Math.max(1.1, width * 0.18), 1.05, 0.07, glass, false);
      this.box("window-lintel", wx, ground + height * 0.62 + 0.6, z - depth / 2 - 0.09, Math.max(1.2, width * 0.19), 0.1, 0.12, trim, false);
    }
    if (options.label) this.addSign(x, ground + height + 0.55, z - depth / 2 - 0.2, options.label);
    return { x, z, ground, width, depth, height };
  }

  addSign(x, y, z, label) {
    const texture = new BABYLON.DynamicTexture("map-sign-" + label, { width: 256, height: 64 }, this.scene, false);
    const ctx = texture.getContext();
    ctx.fillStyle = "#18252b";
    ctx.fillRect(0, 0, 256, 64);
    ctx.fillStyle = "#e2d3a7";
    ctx.font = "bold 25px Arial";
    ctx.textAlign = "center";
    ctx.fillText(label.toUpperCase(), 128, 41);
    texture.update(false);
    const material = this.material("sign-" + label, "#ffffff");
    material.diffuseTexture = texture;
    material.emissiveColor = new BABYLON.Color3(0.18, 0.18, 0.16);
    const sign = this.box("building-sign-" + label, x, y, z, 4.8, 1.15, 0.16, material, false);
    sign.isPickable = false;
  }

  addTree(x, z, scale = 1) {
    const y = this.heightAt(x, z);
    const bark = this.material("tree-bark", this.mapId === "desert" ? "#5a4835" : "#493d2e");
    const leaves = this.material("tree-leaves", this.palette.vegetation);
    const trunk = this.cylinder("tree-trunk", x, y + 1.55 * scale, z, 0.62 * scale, 3.1 * scale, bark, true, 8);
    trunk.isPickable = false;
    const crown = BABYLON.MeshBuilder.CreateSphere("tree-canopy", { diameter: 4.5 * scale, segments: 7 }, this.scene);
    crown.position.set(x, y + 4 * scale, z);
    crown.scaling.y = 1.12;
    crown.material = leaves;
    crown.isPickable = false;
    this.meshes.push(crown);
  }

  addRock(x, z, scale = 1) {
    const rock = this.material("rock", this.palette.rock);
    const mesh = BABYLON.MeshBuilder.CreatePolyhedron("terrain-rock", { type: 1, size: scale * 1.7 }, this.scene);
    mesh.position.set(x, this.heightAt(x, z) + scale * 0.65, z);
    mesh.scaling.set(1.25, 0.8 + this.random() * 0.4, 0.9);
    mesh.rotation.y = this.random() * Math.PI;
    mesh.material = rock;
    mesh.checkCollisions = true;
    mesh.isPickable = false;
    this.meshes.push(mesh);
  }

  addBase(x, z, name = "FORWARD OPERATING BASE") {
    const concrete = this.material("base-concrete", "#747b78");
    const metal = this.material("base-metal", "#3c474b", { metal: true });
    const sandbag = this.material("base-sandbag", "#92866a");
    const ground = this.heightAt(x, z);
    this.box("base-perimeter-north", x, ground + 1.1, z + 17, 42, 2.2, 1.2, concrete);
    this.box("base-perimeter-south-left", x - 14, ground + 1.1, z - 17, 14, 2.2, 1.2, concrete);
    this.box("base-perimeter-south-right", x + 14, ground + 1.1, z - 17, 14, 2.2, 1.2, concrete);
    this.box("base-perimeter-west", x - 21, ground + 1.1, z, 1.2, 2.2, 34, concrete);
    this.box("base-perimeter-east", x + 21, ground + 1.1, z, 1.2, 2.2, 34, concrete);
    this.addBuilding(x - 10, z + 5, 12, 10, 5.8, { label: "Command" });
    this.addBuilding(x + 9, z + 6, 11, 9, 5.2, { label: "Barracks" });
    this.addBuilding(x - 1, z - 9, 10, 8, 4.5, { label: "Depot" });
    this.cylinder("base-radio-mast", x + 16, ground + 7, z - 8, 0.24, 14, metal, true, 8);
    for (let i = 0; i < 5; i++) {
      this.box("base-sandbag-position", x - 16 + i * 8, ground + 0.65, z - 13, 4.6, 1.3, 1.2, sandbag);
    }
    const helipad = this.box("base-helipad", x + 4, ground + 0.06, z + 22, 17, 0.12, 17, this.material("helipad", "#454d4d"), false);
    helipad.isPickable = false;
    this.box("helipad-center-mark", x + 4, ground + 0.13, z + 22, 5.5, 0.03, 0.55, this.material("helipad-mark", "#d8d1b4"), false);
    this.addSign(x, ground + 3.6, z - 18.5, name);
  }

  addUrbanLayout() {
    this.road(0, -72, 14, 170);
    this.road(-58, 5, 11, 150, Math.PI / 2);
    this.road(58, 5, 11, 150, Math.PI / 2);
    const placements = [[-65,-55,18,14],[-65,0,15,13],[-65,57,19,15],[65,-55,17,14],[65,0,15,13],[65,58,20,15],[0,-112,20,15],[0,110,18,14]];
    placements.forEach((p,i)=>this.addBuilding(p[0],p[1],p[2],p[3],i%2?7:9,{label:i===0?"MARKET":undefined}));
    this.addBase(0, -5, "FORWARD OPERATING BASE");
    for (const x of [-48,48]) for (const z of [-80,-25,35,90]) this.addStreetLight(x,z);
    this.addCrateStack(-42, -35); this.addCrateStack(43, 38);
  }

  addDesertLayout() {
    this.road(0, -72, 12, 170);
    this.addBase(0, -4, "DESERT FORWARD BASE");
    const bunker = this.material("bunker-concrete", "#8c795b");
    for (const [x,z] of [[-76,-75],[76,-60],[-82,70],[82,76]]) {
      this.box("desert-bunker",x,this.heightAt(x,z)+1.7,z,11,3.4,8,bunker);
      this.box("bunker-roof",x,this.heightAt(x,z)+3.55,z,11.8,.35,8.8,this.material("bunker-roof","#4d4b43"));
    }
    for (let i=0;i<42;i++) {
      const x=(this.random()-.5)*280, z=(this.random()-.5)*280;
      if(Math.hypot(x,z)<45)continue;
      this.addRock(x,z,.6+this.random()*1.8);
    }
    for (const [x,z] of [[-100,-30],[100,20],[-110,95],[112,-95]]) this.addTree(x,z,.55);
    this.addCrateStack(42, 45);
  }

  addForestLayout() {
    this.road(0, -72, 10, 170);
    this.addBase(0, -4, "FOREST RANGER BASE");
    for(let i=0;i<150;i++){
      const x=(this.random()-.5)*285,z=(this.random()-.5)*285;
      if(Math.hypot(x,z)<48)continue;
      this.addTree(x,z,.75+this.random()*.6);
    }
    const timber=this.material("timber", "#67533a");
    for(const [x,z] of [[-82,-55],[84,52],[-92,86]]) {
      this.box("field-shelter-floor",x,this.heightAt(x,z)+.12,z,14,.24,10,timber);
      for(const side of [-1,1])this.cylinder("shelter-support",x+side*5,this.heightAt(x,z)+1.8,z, .25,3.5,timber,true,6);
      this.box("field-shelter-roof",x,this.heightAt(x,z)+3.7,z,16,.35,12,this.material("shelter-roof","#4a5541"),false);
    }
  }

  addMountainLayout() {
    this.road(0,-72,11,170);
    this.addBase(0,-4,"MOUNTAIN OUTPOST");
    for(let i=0;i<70;i++){
      const x=(this.random()-.5)*290,z=(this.random()-.5)*290;
      if(Math.hypot(x,z)<52)continue;
      this.addRock(x,z,1+this.random()*2.8);
    }
    for(const [x,z] of [[-108,-90],[108,-82],[-115,92],[112,100]]) {
      const ground=this.heightAt(x,z);
      this.cylinder("mountain-observation-tower",x,ground+6,z,.28,12,this.material("tower-metal","#444d50",{metal:true}),true,8);
      this.box("observation-platform",x,ground+10,z,5,.35,5,this.material("tower-platform","#626b6c"));
    }
    this.addBuilding(-82,22,13,11,5.5,{label:"RIDGELINE POST"});
  }

  addCoastalLayout() {
    const water=this.material("ocean-water",this.palette.water,{alpha:.82});
    const sea=BABYLON.MeshBuilder.CreateGround("coastal-water", {width:110,height:320,subdivisions:1},this.scene);
    sea.position.set(112,-1.25,0);sea.material=water;sea.isPickable=false;this.meshes.push(sea);
    this.road(0,-72,12,170);
    this.addBase(-12,-4,"COASTAL DEFENSE BASE");
    const dock=this.material("dock-wood","#67553c");
    this.box("coastal-pier",72,this.heightAt(72,0)-.1,0,34,.55,8,dock);
    for(let z=-10;z<=10;z+=10)this.cylinder("pier-piling",86,this.heightAt(72,0)-1.4,z,.42,3,dock,true,8);
    for(const [x,z] of [[-86,-76],[-88,82],[48,90]])this.addRock(x,z,2.1);
    this.addBuilding(75,-42,14,12,6,{label:"RADAR STATION"});
    const mast=this.material("radar-metal","#454d50",{metal:true});
    this.cylinder("coastal-radar-mast",85,this.heightAt(85,-42)+8,-42,.2,16,mast,true,8);
    this.box("radar-dish",85,this.heightAt(85,-42)+14,-42,5,.3,.7,mast,false);
  }

  addIndustrialLayout() {
    this.road(0,-72,14,170);
    this.addBase(0,-5,"INDUSTRIAL SECURITY BASE");
    const steel=this.material("industrial-steel","#5a6466",{metal:true});
    const rust=this.material("industrial-rust","#76513a");
    this.addBuilding(-76,-55,24,18,9,{wall:this.material("factory-wall","#737a78"),label:"ASSEMBLY"});
    this.addBuilding(78,52,25,18,8,{wall:this.material("factory-wall","#737a78"),label:"WAREHOUSE"});
    for(const [x,z] of [[-85,28],[85,-38],[108,12],[-112,-100]]){
      this.cylinder("industrial-storage-tank",x,this.heightAt(x,z)+5,z,8,10,steel,true,16);
      this.cylinder("tank-top",x,this.heightAt(x,z)+10.15,z,8.2,.35,rust,false,16);
      this.cylinder("tank-vent",x,this.heightAt(x,z)+11,z,1.1,1.4,steel,false,10);
    }
    for(let i=0;i<5;i++){
      const x=-45+i*22;
      this.cylinder("industrial-pipeline",x,this.heightAt(x,-88)+4,-88,.48,24,steel,true,10).rotation.z=Math.PI/2;
      this.box("pipeline-support",x,this.heightAt(x,-88)+1.7,-88,.65,3.4,.65,rust);
    }
    this.addCrateStack(-44,48);
  }

  addStreetLight(x,z) {
    const metal=this.material("street-light-metal","#454e50",{metal:true});
    this.cylinder("street-light-pole",x,this.heightAt(x,z)+4,z,.16,8,metal,false,8);
    const arm=this.box("street-light-arm",x+1.2,this.heightAt(x,z)+7.6,z,2.4,.13,.13,metal,false);
    arm.isPickable=false;
    const lamp=this.material("street-light-glow","#d9d0a5",{emissive:"#776d43"});
    this.box("street-light-head",x+2.25,this.heightAt(x,z)+7.45,z,.6,.18,.45,lamp,false);
  }

  addCrateStack(x,z) {
    const wood=this.material("supply-crate-wood","#6c5639");
    const metal=this.material("supply-crate-metal","#42494a",{metal:true});
    for(let i=0;i<4;i++){
      const px=x+(i%2)*1.4,pz=z+Math.floor(i/2)*1.4;
      this.box("supply-crate",px,this.heightAt(px,pz)+.65,pz,1.2,1.3,1.2,wood);
      this.box("crate-metal-band",px,this.heightAt(px,pz)+.66,pz-.62,1.22,.12,.06,metal,false);
    }
  }

  build() {
    this.createTerrain();
    const fogColors = {
      urban: "#83949a", desert: "#b4a17c", forest: "#64775f",
      mountain: "#9aa4a5", coastal: "#8caeb7", industrial: "#788487"
    };
    this.scene.fogMode = BABYLON.Scene.FOGMODE_EXP2;
    this.scene.fogDensity = this.mapId === "desert" ? 0.00022 : 0.00038;
    this.scene.fogColor = BABYLON.Color3.FromHexString(fogColors[this.mapId] || fogColors.urban);
    const layouts = {
      urban: () => this.addUrbanLayout(),
      desert: () => this.addDesertLayout(),
      forest: () => this.addForestLayout(),
      mountain: () => this.addMountainLayout(),
      coastal: () => this.addCoastalLayout(),
      industrial: () => this.addIndustrialLayout()
    };
    (layouts[this.mapId] || layouts.urban)();
    this.addExplosiveBarrels();
    this.addMissionObjectives();
    this.addPerimeterProps();
    return { mapId: this.mapId, meshCount: this.meshes.length, size: this.size };
  }

  addExplosiveBarrels(){
    const metal=this.material("explosive-barrel-metal","#4b5148",{metal:true});
    const band=this.material("explosive-barrel-band","#a34832",{metal:true});
    for(const [x,z] of [[-13,-16],[13,-16],[-15,16],[15,16],[-34,8],[34,-8]]){
      const y=this.heightAt(x,z);
      const barrel=this.cylinder("explosive-barrel",x,y+.72,z,.82,1.42,metal,true,12);
      barrel.metadata={...(barrel.metadata||{}),destructible:{kind:"explosive barrel",health:65,maxHealth:65,resistance:1.1,destroyed:false,explosive:true}};
      const stripe=this.box("explosive-barrel-warning-band",x,y+.86,z,.84,.22,.84,band,false);
      stripe.isPickable=false;
    }
  }

  addMissionObjectives(){
    const housing=this.material("mission-relay-housing","#343e43",{metal:true}),panel=this.material("mission-relay-panel","#233d42",{metal:true});
    for(const [index,point] of [[-48,-30],[48,-30],[0,70]].entries()){
      const [x,z]=point,y=this.heightAt(x,z);this.box("communications-relay-base",x,y+.55,z,1.7,1.1,1.3,housing);
      const console=this.box("communications-relay-console",x,y+1.55,z,1.2,1.1,.45,panel);
      console.metadata={...(console.metadata||{}),destructible:{kind:"communications relay",health:140,maxHealth:140,resistance:1.25,destroyed:false,objectiveId:"relay-"+(index+1)}};
      const aerial=this.cylinder("communications-relay-antenna",x,y+2.7,z,.055,1.5,housing,false,8);aerial.isPickable=false;
      const light=this.material("communications-relay-light-"+index,"#4fba9b",{emissive:"#207c65"});this.box("communications-relay-status-light",x,y+2.1,z-.28,.18,.12,.08,light,false).isPickable=false;
    }
  }

  addPerimeterProps() {
    const barrier=this.material("perimeter-barrier",this.palette.trim);
    for(let i=0;i<18;i++){
      const x=-130+i*15;
      const z=i%2===0?-126:126;
      this.box("outer-perimeter-barrier",x,this.heightAt(x,z)+.65,z,7,.9,.65,barrier,false);
    }
  }

  dispose() {
    for(const mesh of this.meshes)mesh.dispose();
    for(const material of this.materials.values())material.dispose();
    this.meshes.length=0;
    this.materials.clear();
  }
}
