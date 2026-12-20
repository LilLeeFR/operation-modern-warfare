export const EQUIPMENT_CATALOG=Object.freeze({
 armor:{standard:{name:"STANDARD PLATE",health:100,damageReduction:0},reinforced:{name:"REINFORCED PLATE",health:115,damageReduction:.08},light:{name:"LIGHT CARRIER",health:90,damageReduction:0}},
 gear:{medkit:{name:"FIELD MEDKIT",count:1},frag:{name:"FRAG GRENADE",count:3},smoke:{name:"SMOKE GRENADE",count:1},ammo:{name:"AMMO POUCH",count:1}}
});
export class InventorySystem{
 constructor(){this.slots=Array.from({length:8},(_,index)=>({index,item:null,quantity:0}));this.equipment={armor:"standard",gear:["medkit","frag","smoke","ammo"]};this.capacity=8;this.add("medkit",1);this.add("frag",3);this.add("smoke",1);}
 add(item,quantity=1){if(typeof item!=="string"||!Number.isInteger(quantity)||quantity<=0)return false;let slot=this.slots.find(s=>s.item===item);if(!slot)slot=this.slots.find(s=>!s.item);if(!slot)return false;slot.item=item;slot.quantity+=quantity;return true;}
 remove(item,quantity=1){const slot=this.slots.find(s=>s.item===item);if(!slot||!Number.isInteger(quantity)||quantity<=0||slot.quantity<quantity)return false;slot.quantity-=quantity;if(!slot.quantity)slot.item=null;return true;}
 count(item){return this.slots.find(s=>s.item===item)?.quantity||0;}
 setArmor(id){if(!EQUIPMENT_CATALOG.armor[id])return false;this.equipment.armor=id;return true;}
 snapshot(){return {slots:this.slots.map(s=>({...s})),equipment:{...this.equipment,gear:[...this.equipment.gear]}};}
}
