export const PLAYER_CLASSES=Object.freeze({
 assault:{name:"ASSAULT",health:100,ammoMultiplier:1,description:"Balanced frontline infantry."},
 medic:{name:"MEDIC",health:105,ammoMultiplier:.9,description:"Improved survivability and field treatment."},
 engineer:{name:"ENGINEER",health:100,ammoMultiplier:.9,description:"Combat engineering and repair specialist."},
 support:{name:"SUPPORT",health:105,ammoMultiplier:1.35,description:"Expanded ammunition capacity."},
 recon:{name:"RECON",health:90,ammoMultiplier:.85,description:"Lightweight reconnaissance specialist."},
 antiVehicle:{name:"ANTI-VEHICLE",health:100,ammoMultiplier:.8,description:"Specialist anti-armor loadout."}
});
export class ClassSystem{
 constructor(id="assault"){this.select(id);}
 select(id){if(!PLAYER_CLASSES[id])return false;this.id=id;this.definition=PLAYER_CLASSES[id];return true;}
 apply(player){if(!player)return;player.maxHealth=this.definition.health;player.health=Math.min(player.health??player.maxHealth,player.maxHealth);player.classId=this.id;}
}
