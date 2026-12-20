const DEFINITIONS=Object.freeze([
 {id:"first_blood",name:"FIRST BLOOD",description:"Eliminate your first hostile.",target:1,stat:"kills",xp:100},
 {id:"marksman",name:"MARKSMAN",description:"Land 25 confirmed hits.",target:25,stat:"hits",xp:150},
 {id:"veteran",name:"VETERAN",description:"Eliminate 10 hostiles.",target:10,stat:"kills",xp:300},
 {id:"range_qualified",name:"RANGE QUALIFIED",description:"Hit five training targets.",target:5,stat:"trainingHits",xp:100}
]);
export class AchievementSystem{
 constructor(profile){this.profile=profile;profile.data.achievements??={};}
 update(stat,value){const unlocked=[];for(const def of DEFINITIONS){if(def.stat!==stat||this.profile.data.achievements[def.id])continue;const progress=this.profile.data.stats[stat]||0;if(progress>=def.target){this.profile.data.achievements[def.id]={unlocked:true,unlockedAt:Date.now()};this.profile.addXP(def.xp);unlocked.push(def);}}if(unlocked.length)this.profile.save();return unlocked;}
 list(){return DEFINITIONS.map(def=>({ ...def,progress:Math.min(def.target,this.profile.data.stats[def.stat]||0),unlocked:!!this.profile.data.achievements[def.id]}));}
 challenges(){return [{id:"daily-eliminations",name:"FIELD OBJECTIVE",description:"Eliminate 3 hostiles",progress:Math.min(3,this.profile.data.stats.kills||0),target:3,complete:(this.profile.data.stats.kills||0)>=3},{id:"range-drill",name:"RANGE DRILL",description:"Hit 5 training targets",progress:Math.min(5,this.profile.data.stats.trainingHits||0),target:5,complete:(this.profile.data.stats.trainingHits||0)>=5}];}
}
