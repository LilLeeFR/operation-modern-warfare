export class InputController{
 constructor(canvas,camera,actions={}){this.canvas=canvas;this.camera=camera;this.actions=actions;this.keys=new Set();this.sprinting=false;this.enabled=false;this.handlers={};}
 enable(){if(this.enabled)return;this.enabled=true;
  this.handlers.down=e=>{this.keys.add(e.code);if(e.code==="ShiftLeft"||e.code==="ShiftRight"){this.sprinting=true;this.actions.onSprint?.(true);}if(e.code==="Space"){e.preventDefault();this.actions.onJump?.();}if(e.code==="KeyR")this.actions.onReload?.();};
  this.handlers.up=e=>{this.keys.delete(e.code);if(e.code==="ShiftLeft"||e.code==="ShiftRight"){this.sprinting=false;this.actions.onSprint?.(false);}};
  this.handlers.click=()=>{if(document.pointerLockElement!==this.canvas)this.canvas.requestPointerLock?.();else this.actions.onFire?.();};
  this.handlers.lock=()=>{if(document.pointerLockElement===this.canvas)this.canvas.addEventListener("mousedown",this.handlers.mouse);else this.canvas.removeEventListener("mousedown",this.handlers.mouse);};
  this.handlers.mouse=e=>{if(e.button===0)this.actions.onFire?.();};
  this.handlers.context=e=>e.preventDefault();
  this.handlers.visibility=()=>{if(document.hidden){this.keys.clear();this.sprinting=false;this.actions.onSprint?.(false);}};
  window.addEventListener("keydown",this.handlers.down);window.addEventListener("keyup",this.handlers.up);document.addEventListener("pointerlockchange",this.handlers.lock);this.canvas.addEventListener("click",this.handlers.click);this.canvas.addEventListener("contextmenu",this.handlers.context);document.addEventListener("visibilitychange",this.handlers.visibility);
 }
 dispose(){if(!this.enabled)return;window.removeEventListener("keydown",this.handlers.down);window.removeEventListener("keyup",this.handlers.up);document.removeEventListener("pointerlockchange",this.handlers.lock);this.canvas.removeEventListener("click",this.handlers.click);this.canvas.removeEventListener("mousedown",this.handlers.mouse);this.canvas.removeEventListener("contextmenu",this.handlers.context);document.removeEventListener("visibilitychange",this.handlers.visibility);this.enabled=false;}
}