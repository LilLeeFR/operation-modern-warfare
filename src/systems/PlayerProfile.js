const STORAGE_KEY="omw.player-profile.v1";
const defaults=()=>({version:1,level:1,xp:0,unlocks:["serviceRifle","pistol"],loadouts:{default:{classId:"assault",weaponId:"serviceRifle",armorId:"standard",uniformId:"woodland"}},selectedLoadout:"default",stats:{kills:0,deaths:0,wins:0,assists:0,objectives:0,shots:0,hits:0,trainingHits:0,damageTaken:0},settings:{},achievements:{}});
export class PlayerProfile{
 constructor(storage=globalThis.localStorage){this.storage=storage;this.data=this.load();}
 load(){
  try{const raw=this.storage?.getItem(STORAGE_KEY);if(!raw)return defaults();const parsed=JSON.parse(raw);
   if(parsed?.version!==1||!Number.isInteger(parsed.level)||!Array.isArray(parsed.unlocks)||!parsed.stats||!parsed.loadouts)throw new Error("Invalid profile schema");
   return {...defaults(),...parsed,stats:{...defaults().stats,...parsed.stats},achievements:{...defaults().achievements,...parsed.achievements}};
  }catch(error){return defaults();}
 }
 save(){
  if(!this.storage)return false;
  try{const payload=JSON.stringify(this.data);const verify=JSON.parse(payload);if(verify.version!==1)throw new Error("Profile verification failed");this.storage.setItem(STORAGE_KEY,payload);return true;}
  catch(error){return false;}
 }
 addXP(amount){
  if(!Number.isFinite(amount)||amount<=0)return {xp:this.data.xp,level:this.data.level,levelsGained:0};
  const before=this.data.level;this.data.xp+=Math.floor(amount);
  while(this.data.xp>=this.data.level*250){this.data.xp-=this.data.level*250;this.data.level++;}
  this.save();return {xp:this.data.xp,level:this.data.level,levelsGained:this.data.level-before};
 }
 record(stat,amount=1){if(!(stat in this.data.stats)||!Number.isFinite(amount))return false;this.data.stats[stat]=Math.max(0,this.data.stats[stat]+amount);this.save();return true;}
}
