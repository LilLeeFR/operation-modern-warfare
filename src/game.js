import { Game } from "./systems/Game.js";
const boot=document.getElementById("boot");
const startButton=document.getElementById("startButton");
const bootMessage=document.getElementById("bootMessage");
const loadingBar=document.getElementById("loadingBar");
const hud=document.getElementById("hud");
const canvas=document.getElementById("renderCanvas");
let game;
function setProgress(value,message){loadingBar.style.width=value+"%";if(message)bootMessage.textContent=message;}
async function initialize(){
 try{
  if(!window.BABYLON)throw new Error("Babylon.js did not load. Check your internet connection and refresh.");
  setProgress(15,"Building the rendering engine…");
  game=new Game(canvas,{onProgress:setProgress,onCounts:(a,h)=>{document.getElementById("allies").textContent=a;document.getElementById("hostiles").textContent=h;},onNotice:showNotice,onControllerStatus:connected=>showNotice(connected?"Xbox controller connected":"Controller disconnected"),onPlayerHealth:value=>{const el=document.getElementById("health");if(el)el.textContent=value;},onKills:value=>{const el=document.getElementById("kills");if(el)el.textContent=value;},onObjective:value=>{const el=document.getElementById("objectiveText");if(el)el.textContent=value;}});
  await game.initialize();
  setProgress(100,"Battlefield ready. Deploy when you are ready.");
  startButton.disabled=false;startButton.textContent="DEPLOY";
 }catch(error){bootMessage.textContent="Initialization failed: "+error.message;startButton.textContent="RETRY";startButton.disabled=false;startButton.onclick=()=>location.reload();console.error(error);}
}
function showNotice(message){const el=document.getElementById("notice");el.textContent=message;el.style.opacity="1";clearTimeout(showNotice.timer);showNotice.timer=setTimeout(()=>el.style.opacity="0",1600);}
startButton.addEventListener("click",async()=>{
 if(!game)return;
 try{await game.start();boot.style.display="none";hud.style.display="block";canvas.focus();}
 catch(error){showNotice("Unable to deploy: "+error.message);console.error(error);}
});
window.addEventListener("beforeunload",()=>game?.dispose());
initialize();
