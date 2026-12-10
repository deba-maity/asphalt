import {playVoice} from "./street-meet.js";
import {getawayBeat,openingCountdown,dismountSeconds,gridSeconds,releaseSeconds} from "./getaway-timeline.js";

const pickupStills=[
  new URL("./cinematic/getaway-pickup-still-0.webp",import.meta.url).href,
  new URL("./cinematic/getaway-pickup-still-2.webp",import.meta.url).href,
  new URL("./cinematic/getaway-pickup-still-4.webp",import.meta.url).href,
];
const cabinPhoto=pickupStills[0];
const bankSound=new URL("./cinematic/bank-run-mix.mp3",import.meta.url).href;
// Both encodings contain the same animation and stereo mix. Choose only one
// stream; the second is available when a browser cannot decode the first.
function movieSources(name,compact,video) {
  const stem="./cinematic/getaway-"+name+(compact?"-mobile":"");
  const sources=import.meta.glob("./cinematic/getaway-pickup*.{mp4,webm}",{eager:true,query:"?url",import:"default"});
  return [["video/mp4; codecs=\"avc1.64001f, mp4a.40.2\"","mp4"],["video/webm; codecs=\"vp9, opus\"","webm"]]
    .filter(([type])=>video.canPlayType(type)).map(([,ext])=>sources[stem+"."+ext]).filter(Boolean);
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
    this.video=null;
    this.clear();
  }
  pickupScreen(){
    if(this.video)return this.video;
    this.video=document.createElement("video");this.video.playsInline=true;this.video.preload="auto";this.video.hidden=true;
    this.root.insertBefore(this.video,this.image);
    this.video.addEventListener("error",()=>{if((this.chapter || this.prepared) && this.video.error)this.nextSource();});
    return this.video;
  }
  clear() {
    this.bankDeadline=null;this.stopMovie();this.bankAudio?.pause();this.bankAudio=null;this.bankPlay=null;
    delete this.hud.dataset.bankShot;
    this.voice?.pause();this.voice=null;
    this.beat="";this.root.hidden=true;this.dispatch.hidden=true;
    delete this.hud.dataset.getawayBeat;
    this.resumeVoice=false;this.preloaded=null;this.airCalled=false;this.incomingCalled=false;
    this.visualCalled=false;this.lostCalled=false;this.scannerUntil=0;this.scannerText="";
  }
  pause(paused) {
    this.suspended=paused;
    if(paused)this.bankAudio?.pause();
    if(this.chapter){if(paused)this.video.pause();else this.playMovie();}
    if(!this.voice)return;
    if(paused){
      this.resumeVoice=!this.voice.paused && !this.voice.ended;
      this.voice.pause();
    }else if(this.resumeVoice && !document.hidden){
      this.resumeVoice=false;this.voice.play().catch(()=>{});
    }
  }
  stopMovie(){
    this.chapter=null;this.prepared=null;this.sources=[];this.suspended=false;
    if(this.video){this.video.hidden=true;this.video.pause();}
    if(this.video?.hasAttribute("src")){this.video.removeAttribute("src");this.video.load();}
    delete this.hud.dataset.getawayMovie;delete this.hud.dataset.getawayStills;
  }
  nextSource(){
    const source=this.sources.shift();
    if(!source){this.video.hidden=true;this.video.pause();this.prepared=null;delete this.hud.dataset.getawayMovie;return;}
    this.video.src=source;
    if(this.chapter)this.playMovie();else this.video.load();
  }
  playMovie(){
    if(this.suspended || document.hidden || !this.video.getAttribute("src"))return;
    this.video.play().catch(error=>{
      if(error.name==="NotAllowedError" && !this.video.muted){this.video.muted=true;this.playMovie();}
    });
  }
  prepare(name,compact){
    if(this.prepared===name && this.compact===compact)return;
    this.stopMovie();this.prepared=name;this.compact=compact;this.firstFrameDeadline=0;
    this.sources=movieSources(name,compact,this.pickupScreen());this.nextSource();
  }
  compactFilm(game) {
    return game?.lowPower===true || matchMedia("(max-width: 700px)").matches;
  }
  showMovie(game,name,seconds){
    const video=this.pickupScreen();
    if(name!==this.chapter){
      this.prepare(name,this.compactFilm(game));this.chapter=name;
      video.muted=!game.audio.enabled;video.volume=.84;
      if(this.prepared)this.playMovie();
    }
    const stills=!!game.reducedMotion;
    if(stills)this.hud.dataset.getawayStills=name;
    else delete this.hud.dataset.getawayStills;
    if(stills || video.hidden && (!this.prepared || seconds>1)){
      const frame=pickupStills[seconds<2.8?0:seconds<5.9?1:2];
      if(this.image.getAttribute("src")!==frame)this.image.src=frame;
    }
    if(video.readyState>=2 && !video.error && video.videoWidth){
      video.hidden=false;this.hud.dataset.getawayMovie=name;
      // Keep the chase clock, captions and cut together on low-refresh phones.
      if(!video.seeking && Math.abs(video.currentTime-seconds)>.65 && Number.isFinite(video.duration))
        video.currentTime=Math.min(seconds,Math.max(0,video.duration-.075));
      if(video.paused && !video.ended)this.playMovie();
    }
  }
  awaitingFirstFrame(game) {
    if(game.getaway && getawayBeat(game)==="bank" && game.getaway.crew.bankLoading){
      this.bankDeadline??=performance.now()+7000;
      return performance.now()<this.bankDeadline;
    }
    if(game.reducedMotion || !this.chapter || this.chapter!==this.prepared || this.video.readyState>=2 || this.video.error)return false;
    const boarding=this.chapter==="pickup" && game.phase==="extraction" && game.getaway.pickupTime<dismountSeconds+.35;
    if(!boarding)return false;
    // Give a cold connection a moment to decode. An unavailable stream still lets the mission advance.
    const now=performance.now();
    if(!this.firstFrameDeadline)this.firstFrameDeadline=now+2400;
    return now<this.firstFrameDeadline;
  }
  warmOpening(game) {
    this.wantsBank=true;
    import("./film-light.js").then(({filmLight})=>filmLight("curb")).catch(()=>{});
    import("./bank-opening.js").then(module=>{
      this.bankModule=module;if(this.wantsBank && !game.running)module.reserveBankOpening(game);
    }).catch(()=>{});
  }
  leaveSetup(){this.wantsBank=false;this.bankModule?.clearBankOpening();}
  coversRoad(game) {
    return !!game.getaway && !this.root.hidden && this.beat===getawayBeat(game) &&
      ((this.video?.readyState>=2 && !this.video.hidden) || (!this.image.hidden && this.image.complete && this.image.naturalWidth>0));
  }
  update(game,message) {
    const chase=game.getaway;
    if(!chase)return;
    const beat=getawayBeat(game);
    const movie=beat==="boarding" || beat==="away"?"pickup":null;
    if(!movie && this.chapter)this.stopMovie();
    if(beat!==this.beat){
      this.beat=beat;
      if(beat!=="away" && beat!=="departure"){this.voice?.pause();this.voice=null;}
      this.root.hidden=!beat;
      if(beat){
        this.hud.dataset.getawayBeat=beat;
        const shot={
          arrest:["","","Patrol unit","Pull over","The officers are approaching.",""],
          downed:["","","Air One","Wasted","The getaway is over.",""],
          bank:["","","Meridian Reserve","The alarm","",""],
          departure:["","","Meridian Reserve · bank exit","Get to the chopper",`Kite Two is waiting at ${game.config.map.getaway.pickup}. Follow the green gates.`,""],
          landing:["","","Kite Two · pickup","Leave the vehicle","The pilot is waiting.",""],
          boarding:[cabinPhoto,"The crew enters the pickup helicopter","Kite Two","Cabin open","",""],
          away:[cabinPhoto,"The crew flies away from the pickup","Kite Two","Wheels up","",""],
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
    if(beat==="bank"){
      const seconds=openingCountdown-game.countdown;
      if(chase.crew.bankShot)this.hud.dataset.bankShot=chase.crew.bankShot;
      if(game.audio.enabled && !game.paused && !document.hidden && !chase.crew.bankLoading){
        this.bankAudio??=new Audio(bankSound);
        if(this.bankAudio.readyState>=1 && Math.abs(this.bankAudio.currentTime-seconds)>.32)this.bankAudio.currentTime=seconds;
        if(this.bankAudio.paused && !this.bankAudio.ended && !this.bankPlay)
          this.bankPlay=this.bankAudio.play().catch(()=>{}).finally(()=>{this.bankPlay=null;});
      }else this.bankAudio?.pause();
      const caption=this.root.querySelector("p");
      const line=seconds>=1.48 && seconds<2.87?"Cashier · Hey! Bring that back!":seconds>=3.24 && seconds<5.06?"Courier · I’ve got the bag. Let’s move.":seconds>=8.06 && seconds<9.66?"Lookout · Door’s open. Come on!":"";
      if(caption.textContent!==line)caption.textContent=line;
    }else{
      delete this.hud.dataset.bankShot;this.bankDeadline=null;
      this.bankAudio?.pause();this.bankAudio=null;
    }
    if(movie){
      const seconds=Math.max(0,chase.pickupTime-dismountSeconds);
      this.showMovie(game,movie,seconds);
      const caption=seconds>=3.1 && seconds<5.6?"Your turn. Give me your hand.":seconds>=6.15?"Bags on board. Hang on.":"";
      const paragraph=this.root.querySelector("p");if(paragraph.textContent!==caption)paragraph.textContent=caption;
    }
    if(beat==="departure"){
      const late=game.countdown<gridSeconds+.95;
      const target=late?`Reach Kite Two at ${game.config.map.getaway.pickup}. Follow the green gates.`:"";
      const caption=this.root.querySelector("p");if(caption.textContent!==target)caption.textContent=target;
    }
    if(beat==="arrest" && chase.arrest.time>=3.52){
      this.root.querySelector("h2").textContent="Busted";
      this.root.querySelector("p").textContent="Officer · “Busted.”";
    }
    if(!beat && game.phase==="play" && !chase.pad.visible){
      if(!this.airCalled && chase.target){
        this.airCalled=true;
        this.sendRadio(game,"partner-lane","Partner · That light’s on our lane. Move!",2.3);
      }else if(!this.visualCalled && chase.airContact && game.elapsed>=this.scannerUntil){
        this.visualCalled=true;
        this.sendRadio(game,"air-visual","Air One · Visual on the getaway.",3);
      }else if(this.visualCalled && !this.lostCalled && game.heat<3 && game.elapsed>=this.scannerUntil){
        this.lostCalled=true;
        this.sendRadio(game,"air-lost","Air One · Lost visual.",2.3);
      }
    }
    const warning=chase.nextBlock || chase.target || chase.noticeUntil>game.elapsed;
    const dispatch=(!warning && game.elapsed<this.scannerUntil && this.scannerText) || message;
    this.dispatch.hidden=!!beat || !dispatch;
    if(!this.dispatch.hidden && this.dispatch.lastChild.textContent!==dispatch)this.dispatch.lastChild.textContent=dispatch;
    if(!beat && !this.incomingCalled && chase.pad.visible && game.phase==="play"){
      this.incomingCalled=true;this.prepare("pickup",this.compactFilm(game));
      this.preloaded=new Image();this.preloaded.src=cabinPhoto;
      this.voice=playVoice("pilot-landing",game.audio.enabled,this.voice);
    }
  }
  sendRadio(game,stem,caption,seconds) {
    this.scannerText=caption;this.scannerUntil=game.elapsed+seconds;
    this.voice=playVoice(stem,game.audio.enabled,this.voice);
  }
}
