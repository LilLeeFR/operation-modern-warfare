const ORDERS=Object.freeze(["advance","hold","flank","defend","regroup"]);
const COMPOSITIONS=Object.freeze({balanced:["leader","rifleman","support","scout","medic"],assault:["leader","rifleman","rifleman","rifleman","support"],recon:["leader","scout","scout","rifleman","medic"],support:["leader","support","support","medic","rifleman"],defensive:["leader","support","medic","medic","rifleman"]});
const ROLES=Object.freeze([
 {id:"leader",range:15,accuracy:.62,speed:1.85},
 {id:"rifleman",range:12,accuracy:.56,speed:1.8},
 {id:"support",range:19,accuracy:.66,speed:1.45},
 {id:"scout",range:23,accuracy:.72,speed:2.15},
 {id:"medic",range:13,accuracy:.5,speed:1.7}
]);
const clamp=(n,min,max)=>Math.max(min,Math.min(max,n));
const dist2=(a,b)=>{const x=a.x-b.x,z=a.z-b.z;return x*x+z*z;};

export class TacticalAISystem{
 constructor(scene,options={}){
  this.scene=scene;this.player=options.player;this.getPlayerHealth=options.getPlayerHealth||(()=>100);this.onStatus=options.onStatus||(()=>{});
  this.units=[];this.squads=[];this.commanders={};this.time=0;this.accumulator=0;
  this.spatialCell=24;this.spatial=new Map();this.navCell=3.2;this.navHalf=160;this.navSize=Math.ceil(this.navHalf*2/this.navCell);this.blocked=new Set();this.coverPoints=[];
  this.order="advance";this.difficulty=1;this.disposed=false;this.lastStatus="";
 }
 register(units,alliedComposition="balanced"){
  this.units=units.slice();this.squads=[];this.commanders={};
  for(const team of ["allies","hostiles"]){
   const roster=this.units.filter(unit=>unit.team===team);
   for(let i=0;i<roster.length;i+=5){
    const members=roster.slice(i,i+5),squad={id:team+"-"+String(Math.floor(i/5)+1).padStart(2,"0"),team,members,leader:members[0],order:team==="allies"?this.order:"advance",anchor:members[0].root.position.clone(),lastTarget:null,lastPosition:null,lastSeenAt:-Infinity,morale:1,casualties:0};
    const rolePlan=team==="allies"?(COMPOSITIONS[alliedComposition]||COMPOSITIONS.balanced):COMPOSITIONS.balanced;
    members.forEach((unit,index)=>{
     unit.squad=squad;unit.role=rolePlan[index%rolePlan.length];unit.homePosition=unit.root.position.clone();
     const role=ROLES.find(entry=>entry.id===unit.role)||ROLES[1];
     unit.ai={state:"patrol",target:null,targetVisible:false,targetPosition:null,moveTarget:null,desiredRange:role.range,accuracy:role.accuracy,speed:role.speed,order:squad.order,role:unit.role,pathCache:null,nextCoverCheck:0,cover:null,formationOffset:{x:(index%3-1)*2.1,z:(Math.floor(index/3)-.5)*2.4}};
    });
    this.squads.push(squad);
   }
   this.commanders[team]={team,leader:roster[0]||null,order:team==="allies"?this.order:"advance",morale:1};
  }
  this.buildNavigationGrid();this.buildCoverPoints();this.onStatus("TACTICAL AI ONLINE · 20 SQUADS");
 }
 setOrder(order){
  if(!ORDERS.includes(order))return false;
  this.order=order;
  for(const squad of this.squads.filter(s=>s.team==="allies"))squad.order=order;
  this.commanders.allies.order=order;
  this.units.filter(u=>u.team==="allies"&&u.ai).forEach(u=>{u.ai.order=order;u.ai.pathCache=null;});
  const message="SQUAD COMMAND: "+order.toUpperCase();
  this.lastStatus=message;this.onStatus(message);return true;
 }
 update(dt){
  if(this.disposed)return;
  this.time+=dt;this.accumulator+=dt;
  if(this.accumulator<.32)return;
  const step=this.accumulator;this.accumulator=0;
  this.updateDifficulty();this.buildSpatialIndex();this.updateSquads(step);this.updatePerception();this.shareSquadIntel();this.assignOrders();
 }
 updateDifficulty(){
  const allies=this.units.filter(u=>u.team==="allies"&&u.alive).length;
  const hostiles=this.units.filter(u=>u.team==="hostiles"&&u.alive).length;
  const health=this.getPlayerHealth?.()??100;
  const balance=(allies-hostiles)/50;
  this.difficulty=clamp(1+balance*.24-(health<35?.16:health<55?.08:0),.72,1.25);
 }
 buildSpatialIndex(){
  this.spatial.clear();
  for(const unit of this.units){
   if(!unit.alive)continue;
   const p=unit.root.position,key=this.cellKey(p.x,p.z);
   if(!this.spatial.has(key))this.spatial.set(key,{allies:[],hostiles:[]});
   this.spatial.get(key)[unit.team].push(unit);
  }
 }
 cellKey(x,z){return Math.floor((x+this.navHalf)/this.spatialCell)+":"+Math.floor((z+this.navHalf)/this.spatialCell);}
 nearbyEnemies(unit){
  const p=unit.root.position,cx=Math.floor((p.x+this.navHalf)/this.spatialCell),cz=Math.floor((p.z+this.navHalf)/this.spatialCell),opposite=unit.team==="allies"?"hostiles":"allies",found=[];
  for(let z=-3;z<=3;z++)for(let x=-3;x<=3;x++){
   const cell=this.spatial.get((cx+x)+":"+(cz+z));if(cell)found.push(...cell[opposite]);
  }
  return found;
 }
 shareSquadIntel(){
  for(const squad of this.squads){if(!squad.lastTarget?.alive||this.time-squad.lastSeenAt>4.2)continue;for(const unit of squad.members){if(!unit.alive||unit.ai.targetVisible)continue;unit.ai.target=squad.lastTarget;unit.ai.targetPosition=squad.lastPosition?.clone()||null;unit.ai.state="investigate";}}
 }
 updateSquads(dt){
  for(const squad of this.squads){
   const alive=squad.members.filter(u=>u.alive);
   squad.casualties=squad.members.length-alive.length;
   const suppression=alive.length?alive.reduce((sum,u)=>sum+(u.suppression>0?1:0),0)/alive.length:0;
   squad.morale=clamp(.45+alive.length/squad.members.length*.55-suppression*.16,.35,1);
   if(!squad.leader?.alive){squad.leader=alive[0]||null;if(squad.leader){squad.leader.role="leader";this.onStatus("SQUAD LEADER REASSIGNED · "+squad.id);}}
   const commander=this.commanders[squad.team];
   if(squad.id.endsWith("-01")){commander.leader=squad.leader;commander.morale=squad.morale;}
  }
 }
 canSee(unit,target){
  if(!target?.alive)return false;
  const p=target.isPlayer?target.position:target.root.position,distance=Math.sqrt(dist2(unit.root.position,p));
  return distance<76&&unit.hasLineOfSight(target,distance);
 }
 updatePerception(){
  for(const unit of this.units){
   if(!unit.alive||!unit.ai)continue;
   const ai=unit.ai,squad=unit.squad;
   let visible=null,best=76*76;
   const candidates=this.nearbyEnemies(unit);
   candidates.sort((a,b)=>dist2(unit.root.position,a.root.position)-dist2(unit.root.position,b.root.position));
   for(const enemy of candidates.slice(0,3)){
    const d=dist2(unit.root.position,enemy.root.position);
    if(d<best&&this.canSee(unit,enemy)){visible=enemy;best=d;break;}
   }
   if(unit.team==="hostiles"&&this.player){
    const playerTarget={isPlayer:true,position:this.player.position,alive:(this.player.health??100)>0};
    const d=dist2(unit.root.position,playerTarget.position);
    if(d<best&&this.canSee(unit,playerTarget)){visible=playerTarget;best=d;}
   }
   if(visible){
    ai.target=visible;ai.targetVisible=true;ai.targetPosition=(visible.isPlayer?visible.position:visible.root.position).clone();
    squad.lastTarget=visible;squad.lastPosition=ai.targetPosition.clone();squad.lastSeenAt=this.time;
   }else{
    ai.targetVisible=false;
    if(squad.lastTarget?.alive&&this.time-squad.lastSeenAt<4.2){
     ai.target=squad.lastTarget;ai.targetPosition=squad.lastPosition?.clone()||null;
    }else{ai.target=null;ai.targetPosition=null;squad.lastTarget=null;squad.lastPosition=null;}
   }
  }
 }
 assignOrders(){
  for(const squad of this.squads){
   const leader=squad.leader;if(!leader)continue;
   for(const unit of squad.members){
    if(!unit.alive)continue;
    const ai=unit.ai,role=ROLES.find(r=>r.id===unit.role)||ROLES[1],target=ai.target;
    ai.order=squad.order;ai.desiredRange=role.range;ai.speed=role.speed;
    ai.accuracy=clamp(role.accuracy*(unit.team==="hostiles"?this.difficulty:1.02)*(.82+squad.morale*.18),.25,.88);ai.speed=role.speed*(.88+squad.morale*.12);
    const targetPos=ai.targetVisible&&target?(target.isPlayer?target.position:target.root.position):ai.targetPosition;
    if(targetPos&&(squad.order==="hold"||squad.order==="defend")&&unit.suppression<=0&&unit.health>=48){
     ai.moveTarget=new BABYLON.Vector3(unit.homePosition.x+ai.formationOffset.x,unit.homePosition.y,unit.homePosition.z+ai.formationOffset.z);
     ai.state=squad.order;
    }else if(targetPos){
     const distance=Math.sqrt(dist2(unit.root.position,targetPos));
     ai.moveTarget=targetPos.clone();ai.state=ai.targetVisible?"engage":"investigate";
     if(unit.suppression>0||unit.health<48){
      if(this.time>=ai.nextCoverCheck){ai.nextCoverCheck=this.time+1.1;ai.cover=this.findCover(unit,targetPos);}
      if(ai.cover&&dist2(unit.root.position,ai.cover)>2.8){ai.moveTarget=ai.cover.clone();ai.state="taking-cover";}
     }else if(squad.order==="flank"&&distance>role.range){
      const side=(Number(squad.id.split("-")[1])%2===0?1:-1)*(unit.team==="allies"?1:-1);
      ai.moveTarget=new BABYLON.Vector3(targetPos.x+side*10,targetPos.y,targetPos.z+(unit.role==="scout"?side*13:side*8));
      ai.state="flanking";
     }
    }else{
     ai.cover=null;
     if(squad.order==="hold"||squad.order==="defend"){
      ai.moveTarget=new BABYLON.Vector3(unit.homePosition.x+ai.formationOffset.x,unit.homePosition.y,unit.homePosition.z+ai.formationOffset.z);
      ai.state=squad.order;
     }else if(squad.order==="regroup"){
      const rally=leader.root.position;
      ai.moveTarget=new BABYLON.Vector3(rally.x+ai.formationOffset.x,rally.y,rally.z+ai.formationOffset.z);
      ai.state="regroup";
     }else{
      const direction=unit.team==="allies"?-1:1;
      const flank=squad.order==="flank"?(Number(squad.id.split("-")[1])%2===0?1:-1)*12:0;
      ai.moveTarget=new BABYLON.Vector3(unit.homePosition.x+direction*42,unit.homePosition.y,unit.homePosition.z+flank+ai.formationOffset.z);
      ai.state=squad.order==="flank"?"flanking":"advance";
     }
    }
    if(ai.state==="engage"&&ai.targetVisible&&target&&!target.isPlayer&&unit.role==="medic"){
     const wounded=squad.members.filter(m=>m.alive&&m.health<72).sort((a,b)=>a.health-b.health)[0];
     if(wounded&&wounded!==unit&&dist2(unit.root.position,wounded.root.position)<64&&this.time-(unit.lastHealAt||0)>8){
      wounded.health=Math.min(100,wounded.health+10);unit.lastHealAt=this.time;
     }
    }
    if(!ai.targetVisible&&ai.state!=="taking-cover"&&ai.moveTarget&&dist2(unit.root.position,ai.moveTarget)<3.2){ai.state="hold";}
   }
  }
 }
 buildNavigationGrid(){
  this.blocked.clear();
  const half=this.navHalf,size=this.navSize,cell=this.navCell;
  for(const mesh of this.scene.meshes){
   if(!mesh.checkCollisions||mesh.metadata?.terrain||mesh.metadata?.unit||mesh.metadata?.soldier||!mesh.getBoundingInfo)continue;
   try{
    mesh.computeWorldMatrix(true);const b=mesh.getBoundingInfo().boundingBox,min=b.minimumWorld,max=b.maximumWorld;
    if(max.y-min.y<.65||max.x-min.x>90||max.z-min.z>90)continue;
    const x0=clamp(Math.floor((min.x-half)/cell),0,size-1),x1=clamp(Math.floor((max.x+half)/cell),0,size-1);
    const z0=clamp(Math.floor((min.z-half)/cell),0,size-1),z1=clamp(Math.floor((max.z+half)/cell),0,size-1);
    for(let z=z0;z<=z1;z++)for(let x=x0;x<=x1;x++)this.blocked.add(x+":"+z);
   }catch(error){/* Ignore meshes without stable world bounds. */}
  }
 }
 navCellAt(x,z){return {x:clamp(Math.floor((x+this.navHalf)/this.navCell),0,this.navSize-1),z:clamp(Math.floor((z+this.navHalf)/this.navCell),0,this.navSize-1)};}
 isBlockedAt(x,z){const c=this.navCellAt(x,z);return this.blocked.has(c.x+":"+c.z);}
 nearestOpen(cell){
  if(!this.blocked.has(cell.x+":"+cell.z))return cell;
  for(let r=1;r<=4;r++)for(let z=-r;z<=r;z++)for(let x=-r;x<=r;x++){
   if(Math.abs(x)!==r&&Math.abs(z)!==r)continue;
   const c={x:cell.x+x,z:cell.z+z};if(c.x>=0&&c.z>=0&&c.x<this.navSize&&c.z<this.navSize&&!this.blocked.has(c.x+":"+c.z))return c;
  }
  return cell;
 }
 cellCenter(c){return new BABYLON.Vector3((c.x+.5)*this.navCell-this.navHalf,0,(c.z+.5)*this.navCell-this.navHalf);}
 findPath(start,goal){
  let from=this.nearestOpen(this.navCellAt(start.x,start.z)),to=this.nearestOpen(this.navCellAt(goal.x,goal.z));
  const key=c=>c.x+":"+c.z,startKey=key(from),goalKey=key(to);
  if(startKey===goalKey)return [];
  const open=[{cell:from,g:0,f:Math.hypot(to.x-from.x,to.z-from.z)}],came=new Map(),cost=new Map([[startKey,0]]),closed=new Set();
  const dirs=[[-1,0,1],[1,0,1],[0,-1,1],[0,1,1],[-1,-1,1.414],[-1,1,1.414],[1,-1,1.414],[1,1,1.414]];
  let found=false,iterations=0;
  while(open.length&&iterations++<260){
   open.sort((a,b)=>a.f-b.f);const current=open.shift(),ck=key(current.cell);
   if(closed.has(ck))continue;if(ck===goalKey){found=true;break;}closed.add(ck);
   for(const [dx,dz,costStep] of dirs){
    const next={x:current.cell.x+dx,z:current.cell.z+dz};
    if(next.x<0||next.z<0||next.x>=this.navSize||next.z>=this.navSize||this.blocked.has(key(next)))continue;
    if(dx&&dz&&(this.blocked.has(key({x:current.cell.x+dx,z:current.cell.z}))||this.blocked.has(key({x:current.cell.x,z:current.cell.z+dz}))))continue;
    const nk=key(next),g=current.g+costStep;if(g>=(cost.get(nk)??Infinity))continue;
    came.set(nk,ck);cost.set(nk,g);open.push({cell:next,g,f:g+Math.hypot(to.x-next.x,to.z-next.z)});
   }
  }
  if(!found)return [];
  const path=[];let cursor=goalKey;
  while(cursor!==startKey){const [x,z]=cursor.split(":").map(Number);path.push({x,z});cursor=came.get(cursor);if(!cursor||path.length>300)return [];}
  path.reverse();return path.map(c=>this.cellCenter(c));
 }
 getWaypoint(unit,goal){
  const ai=unit.ai;if(!ai)return goal;
  const cell=this.navCellAt(goal.x,goal.z),goalKey=cell.x+":"+cell.z;
  let cache=ai.pathCache;
  if(!cache||cache.goalKey!==goalKey||this.time>=cache.expires){
   cache={goalKey,path:this.findPath(unit.root.position,goal),index:0,expires:this.time+1.25};ai.pathCache=cache;
  }
  while(cache.index<cache.path.length&&dist2(unit.root.position,cache.path[cache.index])<2.2)cache.index++;
  return cache.path[cache.index]||goal;
 }
 buildCoverPoints(){
  this.coverPoints=[];
  const seen=new Set();
  for(const mesh of this.scene.meshes){
   if(!mesh.checkCollisions||mesh.metadata?.terrain||mesh.metadata?.unit||!mesh.getBoundingInfo||!/wall|sandbag|barrier|crate|bunker|rock|cover|building/i.test(mesh.name))continue;
   try{
    mesh.computeWorldMatrix(true);const b=mesh.getBoundingInfo().boundingBox,min=b.minimumWorld,max=b.maximumWorld;
    if(max.x-min.x>45||max.z-min.z>45)continue;
    const cx=(min.x+max.x)/2,cz=(min.z+max.z)/2,offsets=[[0,-1],[0,1],[-1,0],[1,0]];
    for(const [dx,dz] of offsets){
     const x=cx+dx*((max.x-min.x)/2+2.7),z=cz+dz*((max.z-min.z)/2+2.7),cell=this.navCellAt(x,z),key=cell.x+":"+cell.z;
     if(seen.has(key)||this.blocked.has(key))continue;seen.add(key);this.coverPoints.push(new BABYLON.Vector3(x,0,z));
    }
   }catch(error){/* Skip unstable geometry. */}
  }
 }
 findCover(unit,targetPosition){
  if(!this.coverPoints.length)return null;
  const nearby=this.coverPoints.map(point=>({point,d:dist2(unit.root.position,point)})).filter(v=>v.d>5&&v.d<30*30).sort((a,b)=>a.d-b.d).slice(0,12);
  for(const candidate of nearby){
   const point=candidate.point,from=new BABYLON.Vector3(point.x,1.35,point.z),to=new BABYLON.Vector3(targetPosition.x,1.35,targetPosition.z),delta=to.subtract(from),distance=delta.length();
   if(distance<.1)continue;const ray=new BABYLON.Ray(from,delta.normalize(),distance);
   const hit=this.scene.pickWithRay(ray,mesh=>mesh.checkCollisions&&!mesh.metadata?.unit&&!mesh.metadata?.soldier);
   if(hit?.hit)return point;
  }
  return null;
 }
 dispose(){this.disposed=true;this.units.length=0;this.squads.length=0;this.spatial.clear();this.blocked.clear();this.coverPoints.length=0;}
}
