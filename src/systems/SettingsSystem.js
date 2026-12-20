const DEFAULTS=Object.freeze({quality:"balanced",adaptiveResolution:true,controllerSensitivity:2.25,controllerDeadzone:.16,invertControllerY:false});
const clamp=(v,min,max)=>Math.min(max,Math.max(min,Number(v)||0));
export class SettingsSystem{
 constructor(engine,profile){this.engine=engine;this.profile=profile;this.data=this.normalize(profile?.data?.settings||{});this.frameAverage=16.7;this.sampleTime=0;this.currentScale=null;this.apply();}
 normalize(source={}){return {quality:["performance","balanced","quality"].includes(source.quality)?source.quality:DEFAULTS.quality,adaptiveResolution:typeof source.adaptiveResolution==="boolean"?source.adaptiveResolution:DEFAULTS.adaptiveResolution,controllerSensitivity:clamp(source.controllerSensitivity??DEFAULTS.controllerSensitivity,.5,4),controllerDeadzone:clamp(source.controllerDeadzone??DEFAULTS.controllerDeadzone,.05,.35),invertControllerY:!!source.invertControllerY};}
 baseScale(){return this.data.quality==="performance"?1.5:this.data.quality==="quality"?1:1.15;}
 apply(){this.applyScale(this.baseScale());}
 applyScale(scale){const next=clamp(scale,1,1.8);if(this.currentScale!==next){this.currentScale=next;this.engine?.setHardwareScalingLevel(next);}}
 set(key,value){if(!(key in DEFAULTS))return false;this.data=this.normalize({...this.data,[key]:value});if(this.profile?.data){this.profile.data.settings={...this.data};this.profile.save();}this.apply();return true;}
 update(dt){if(!this.data.adaptiveResolution||!Number.isFinite(dt)||dt<=0)return;const ms=Math.min(100,dt*1000);this.frameAverage=this.frameAverage*.92+ms*.08;this.sampleTime+=dt;if(this.sampleTime<2)return;this.sampleTime=0;let scale=this.currentScale??this.baseScale();if(this.frameAverage>24)scale=Math.min(1.8,scale+.1);else if(this.frameAverage<17)scale=Math.max(this.baseScale(),scale-.05);this.applyScale(Math.round(scale*100)/100);}
 snapshot(){return {...this.data,hardwareScaling:this.currentScale??this.baseScale(),frameTimeMs:Math.round(this.frameAverage)};}
}
