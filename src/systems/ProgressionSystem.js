const WEAPON_UNLOCKS=Object.freeze({serviceRifle:1,pistol:1,carbine:2,smg:3,shotgun:4,marksman:5,sniper:7,lmg:8,rocketLauncher:10});
export class ProgressionSystem{
 constructor(profile){this.profile=profile;}
 isUnlocked(id){return this.profile.data.unlocks.includes(id);}
 refreshUnlocks(){const d=this.profile.data;for(const [id,level] of Object.entries(WEAPON_UNLOCKS))if(d.level>=level&&!d.unlocks.includes(id))d.unlocks.push(id);this.profile.save();return [...d.unlocks];}
 awardKill(){this.profile.record("kills");this.profile.addXP(100);return this.refreshUnlocks();}
 awardHit(){this.profile.record("hits");this.profile.addXP(5);}
 awardShot(){this.profile.record("shots");}
 awardTrainingHit(){this.profile.record("trainingHits");this.profile.addXP(10);}
}
