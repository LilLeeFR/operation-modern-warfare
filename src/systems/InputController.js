export class InputController{
 constructor(canvas,camera,actions={}){
  this.canvas=canvas;this.camera=camera;this.actions=actions;this.keys=new Set();
  this.sprinting=false;this.enabled=false;this.handlers={};this.previousButtons=[];
  this.gamepadIndex=-1;this.gamepadSprinting=false;this.lastControllerStatus=false;this.moveAxes={x:0,y:0};this.settings={controllerSensitivity:2.25,controllerDeadzone:.16,invertControllerY:false};
 }
 configure(settings={}){this.settings={controllerSensitivity:Math.max(.5,Math.min(4,Number(settings.controllerSensitivity)||2.25)),controllerDeadzone:Math.max(.05,Math.min(.35,Number(settings.controllerDeadzone)||.16)),invertControllerY:!!settings.invertControllerY};}
 }
 enable(){
  if(this.enabled)return;this.enabled=true;
  this.handlers.down=e=>{
   this.keys.add(e.code);
   if(e.code==="ShiftLeft"||e.code==="ShiftRight"){this.sprinting=true;this.actions.onSprint?.(true);}
   if(e.code==="Space"){e.preventDefault();this.actions.onJump?.();}
   if(e.code==="KeyR")this.actions.onReload?.();
   if(e.code==="KeyQ")this.actions.onPreviousWeapon?.();
   if(e.code==="KeyE")this.actions.onNextWeapon?.();
   if(e.code==="KeyG")this.actions.onGrenade?.();
   if(e.code==="KeyV")this.actions.onVehicleToggle?.();
   if(/^Digit[1-8]$/.test(e.code))this.actions.onEquipWeapon?.(Number(e.code.slice(5))-1);
  };
  this.handlers.up=e=>{
   this.keys.delete(e.code);
   if(e.code==="ShiftLeft"||e.code==="ShiftRight"){this.sprinting=false;this.actions.onSprint?.(false);}
  };
  this.handlers.click=()=>{if(document.pointerLockElement!==this.canvas)this.canvas.requestPointerLock?.();else this.actions.onFire?.();};
  this.handlers.lock=()=>{if(document.pointerLockElement===this.canvas)this.canvas.addEventListener("mousedown",this.handlers.mouse);else this.canvas.removeEventListener("mousedown",this.handlers.mouse);};
  this.handlers.mouse=e=>{if(e.button===0)this.actions.onFire?.();if(e.button===2)this.actions.onAim?.(true);};
  this.handlers.mouseup=e=>{if(e.button===2)this.actions.onAim?.(false);};
  this.handlers.blur=()=>{this.actions.onAim?.(false);this.sprinting=false;this.actions.onSprint?.(false);};
  this.handlers.context=e=>e.preventDefault();
  this.handlers.visibility=()=>{if(document.hidden){this.keys.clear();this.sprinting=false;this.actions.onSprint?.(false);}};
  window.addEventListener("keydown",this.handlers.down);window.addEventListener("keyup",this.handlers.up);
  document.addEventListener("pointerlockchange",this.handlers.lock);this.canvas.addEventListener("click",this.handlers.click);
  this.canvas.addEventListener("contextmenu",this.handlers.context);this.canvas.addEventListener("mouseup",this.handlers.mouseup);window.addEventListener("blur",this.handlers.blur);document.addEventListener("visibilitychange",this.handlers.visibility);
 }
 update(dt){
  if(!this.enabled)return;
  const pads=typeof navigator!=="undefined"&&navigator.getGamepads?navigator.getGamepads():[];
  let pad=null;
  for(let i=0;i<pads.length;i++){if(pads[i]?.connected){pad=pads[i];break;}}
  if(!pad){
   this.moveAxes={x:0,y:0};
   if(this.gamepadIndex!==-1){this.gamepadIndex=-1;this.previousButtons=[];this.gamepadSprinting=false;this.actions.onSprint?.(this.sprinting);this.actions.onControllerStatus?.(false);}
   return;
  }
  if(this.gamepadIndex!==pad.index){this.gamepadIndex=pad.index;this.previousButtons=[];this.actions.onControllerStatus?.(true);}
  const deadzone=this.settings.controllerDeadzone;
  const axis=(value)=>Math.abs(value)<deadzone?0:Math.sign(value)*((Math.abs(value)-deadzone)/(1-deadzone));
  const lx=axis(pad.axes?.[0]||0),ly=axis(pad.axes?.[1]||0);
  const rx=axis(pad.axes?.[2]||0),ry=axis(pad.axes?.[3]||0);
  this.moveAxes={x:lx,y:ly};
  if(lx||ly){
   const yaw=this.camera.rotation.y;
   const forward=new BABYLON.Vector3(Math.sin(yaw),0,Math.cos(yaw));
   const right=new BABYLON.Vector3(Math.cos(yaw),0,-Math.sin(yaw));
   const movement=forward.scale(-ly).add(right.scale(lx));
   if(movement.lengthSquared()>.001){movement.normalize();this.camera.cameraDirection.addInPlace(movement.scale(this.camera.speed));}
  }
  if(rx||ry){
   const sensitivity=this.settings.controllerSensitivity*(this.settings.invertControllerY?-1:1);
   this.camera.rotation.y+=rx*sensitivity*dt;
   this.camera.rotation.x=Math.max(-1.48,Math.min(1.48,this.camera.rotation.x+ry*sensitivity*dt));
  }
  const buttons=pad.buttons||[];
  const pressed=i=>!!buttons[i]&&(buttons[i].pressed||buttons[i].value>.55);
  const edge=i=>pressed(i)&&!this.previousButtons[i];
  if(edge(0))this.actions.onJump?.();
  if(edge(1))this.actions.onVehicleToggle?.();
  if(edge(2))this.actions.onReload?.();
  if(edge(3))this.actions.onGrenade?.();
  if(edge(4))this.actions.onNextWeapon?.();
  if(edge(5))this.actions.onPreviousWeapon?.();
  this.actions.onAim?.(pressed(6));
  if(pressed(7))this.actions.onFire?.();
  const sprint=pressed(10);
  if(sprint!==this.gamepadSprinting){this.gamepadSprinting=sprint;this.actions.onSprint?.(sprint||this.sprinting);}
  this.previousButtons=buttons.map(b=>!!b&&(b.pressed||b.value>.55));
 }
 dispose(){
  if(!this.enabled)return;
  window.removeEventListener("keydown",this.handlers.down);window.removeEventListener("keyup",this.handlers.up);
  document.removeEventListener("pointerlockchange",this.handlers.lock);this.canvas.removeEventListener("click",this.handlers.click);
  this.canvas.removeEventListener("mousedown",this.handlers.mouse);this.canvas.removeEventListener("mouseup",this.handlers.mouseup);this.canvas.removeEventListener("contextmenu",this.handlers.context);window.removeEventListener("blur",this.handlers.blur);
  document.removeEventListener("visibilitychange",this.handlers.visibility);this.enabled=false;
  this.keys.clear();this.gamepadIndex=-1;this.previousButtons=[];this.moveAxes={x:0,y:0};
 }
}