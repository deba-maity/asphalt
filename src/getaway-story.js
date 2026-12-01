import {playVoice} from "./street-meet.js";

const bankPhoto=new URL("./cinematic/bank-alarm.webp",import.meta.url).href;
const cabinPhoto=new URL("./cinematic/rescue-cabin.webp",import.meta.url).href;

function storyBeat(game) {
  if(game.phase==="countdown" && game.countdown>3.2)return game.countdown>5.4 ? "bank" : "departure";
  if(game.phase!=="extraction")return "";
  const time=game.getaway.pickupTime;
  return time<1.7 ? "landing" : time<3.7 ? "boarding" : "away";
}

// This presentation follows the simulation clock. Pausing, changing tabs,
// skipping a cut or restarting the event cannot run a film ahead of the car.
export class GetawayStory {
  constructor(hud) {
    this.hud=hud;
    this.root=document.createElement("section");
    this.root.className="getaway-film";this.root.hidden=true;
    this.root.setAttribute("aria-label","Getaway story");
    this.root.innerHTML='<img alt=""><div class="getaway-film-copy"><small></small><h2></h2><p></p></div><button type="button" data-action="skip-getaway">Skip scene</button>';
    hud.append(this.root);
    this.dispatch=document.createElement("aside");
    this.dispatch.className="air-dispatch";this.dispatch.hidden=true;
    this.dispatch.innerHTML='<span aria-hidden="true">◆</span><b></b>';
    hud.querySelector("#event-feed").append(this.dispatch);
    this.image=this.root.querySelector("img");
    this.clear();
  }
  clear() {
    this.voice?.pause();this.voice=null;
    this.beat="";this.root.hidden=true;this.dispatch.hidden=true;
    delete this.hud.dataset.getawayBeat;
    this.resumeVoice=false;this.preloaded=null;this.airCalled=false;this.incomingCalled=false;
  }
  pause(paused) {
    if(!this.voice)return;
    if(paused){
      this.resumeVoice=!this.voice.paused && !this.voice.ended;
      this.voice.pause();
    }else if(this.resumeVoice && !document.hidden){
      this.resumeVoice=false;this.voice.play().catch(()=>{});
    }
  }
  warmOpening() {
    if (!this.root.hidden) return;
    if (this.image.getAttribute("src") === bankPhoto && (!this.image.complete || this.image.naturalWidth)) return;
    this.image.decoding = "async";
    this.image.src = bankPhoto;
    // Decode while the garage or course loader is visible. Keep this exact image
    // for the bank shot so its first frame can cover the 3D shader warmup.
    this.image.decode?.().catch(() => {});
  }
  coversRoad(game) {
    return !!game.getaway && !this.root.hidden && !this.image.hidden && this.image.complete &&
      this.image.naturalWidth>0 && this.beat===storyBeat(game);
  }
  update(game,message) {
    const chase=game.getaway;
    if(!chase)return;
    const beat=storyBeat(game);
    if(beat!==this.beat){
      this.beat=beat;
      if(beat!=="away" && beat!=="departure"){this.voice?.pause();this.voice=null;}
      this.root.hidden=!beat;
      if(beat){
        this.hud.dataset.getawayBeat=beat;
        const shot={
          bank:[bankPhoto,"Meridian Reserve alarm lights outside the bank","Meridian Reserve","The getaway","The money’s in the bag. Meridian Reserve is empty. Kite Two, we need a ride.","runner-bank"],
          departure:["","","Meridian Reserve · bank exit","Get to the chopper",`Kite Two is waiting at ${game.config.map.getaway.pickup}. Follow the green gates.`,""],
          landing:["","","Kite Two · pickup","Extraction","Green lights. I’m coming down.",""],
          boarding:[cabinPhoto,"The driver takes the bag into the pickup helicopter","Crew aboard","Get in","Bags on board. Hang on.","pilot-clear"],
          away:["","","Kite Two · airborne","Wheels up","We’re clear.",""],
        }[beat];
        if (shot[0]) {
          const failed = this.image.complete && !this.image.naturalWidth;
          if (this.image.getAttribute("src") !== shot[0] || failed) this.image.src = shot[0];
        } else this.image.removeAttribute("src");
        this.image.alt=shot[1];this.image.hidden=!shot[0];
        this.root.querySelector("small").textContent=shot[2];
        this.root.querySelector("h2").textContent=shot[3];
        this.root.querySelector("p").textContent=shot[4];
        if(shot[5])this.voice=playVoice(shot[5],game.audio.enabled,null);
      }else delete this.hud.dataset.getawayBeat;
    }
    this.dispatch.hidden=!!beat || !message;
    if(!this.dispatch.hidden && this.dispatch.lastChild.textContent!==message)this.dispatch.lastChild.textContent=message;
    if(!beat && !this.airCalled && chase.target){
      this.airCalled=true;this.voice=playVoice("pilot-air",game.audio.enabled,this.voice);
    }
    if(!beat && !this.incomingCalled && chase.pad.visible && game.phase==="play"){
      this.incomingCalled=true;this.preloaded=new Image();this.preloaded.src=cabinPhoto;
      this.voice=playVoice("pilot-landing",game.audio.enabled,this.voice);
    }
  }
}
