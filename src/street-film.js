import {playVoice} from "./street-meet.js";

const media={
  party:{video:new URL("./cinematic/street-party.mp4",import.meta.url).href,mix:new URL("./cinematic/street-party-mix.mp3",import.meta.url).href,
    poster:new URL("./cinematic/street-party-poster.webp",import.meta.url).href,length:13.4},
  finish:{video:new URL("./cinematic/street-finish.mp4",import.meta.url).href,mix:new URL("./cinematic/street-finish-mix.mp3",import.meta.url).href,
    poster:new URL("./cinematic/street-finish-poster.webp",import.meta.url).href,length:21.2}
};
export const meetPoster=media.party.poster;
export const meetMovie=new URL("./cinematic/street-attract.mp4",import.meta.url).href;
export const meetWebm=new URL("./cinematic/street-attract.webm",import.meta.url).href;
const stillUrl=(kind,index)=>index?new URL(`./cinematic/street-still-${kind}-${index}.webp`,import.meta.url).href:media[kind].poster;
const partyLocation=new URL("./cinematic/mercer-party.webp",import.meta.url).href;
const hotelLocation=new URL("./cinematic/marlow-hotel.webp",import.meta.url).href;
const lobbyLocation=new URL("./cinematic/marlow-lobby.webp",import.meta.url).href;

export function playStreetFilm(layer,{kind,spec,color,person,won=false,compact=false,reducedMotion=false,audio,done}){
  const data=media[kind],previous=[...layer.children];
  for(const el of previous)el.inert=true;
  const screen=document.createElement("section");
  screen.className="street-film screen";screen.dataset.chapter=kind;screen.setAttribute("aria-label",kind==="party"?"Roadside party":"After the finish");
  screen.innerHTML='<img class="street-film-image" alt=""><video playsinline preload="auto" muted hidden></video><canvas aria-hidden="true" hidden></canvas><div class="film-matte"></div><div class="film-caption" aria-live="polite"></div><button type="button" class="skip-film" aria-label="Skip scene">Skip scene</button>';
  layer.append(screen);
  const photo=screen.querySelector("img"),video=screen.querySelector("video"),canvas=screen.querySelector("canvas"),caption=screen.querySelector(".film-caption");
  photo.src=data.poster;const skip=screen.querySelector("button");skip.focus({preventScroll:true});
  const mix=new Audio(data.mix);mix.preload="auto";
  const canned=spec.id==="city-hatch" && color.toLowerCase()===spec.color.toLowerCase() && person?.id==="mira";
  let stage=null,voice=null,closed=false,frame=0,previousFrame=null,time=0,started=false,mode="poster";
  let previousCue="",stillIndex=-1,lastDraw=-1,videoStarted=false,stalled=0;
  const cues=kind==="party"?[
    [7.16,8.69,"party-call","Starter","Hey! Move ’em up!"],
  ]:[
    [7.42,9.32,won?"crowd-winner":"crowd-arrival","Starter",won?"That’s our winner!":"There they are!"],
    ...(person?[
    [10.19,12.93,person.id+"-hotel",person.name,"The Marlow is still open. Walk with me?"],
    [13.31,14.78,"hotel-driver","Driver","Yeah. Let’s go."],
  ]:[])];
  const clockLength=reducedMotion?kind==="party"?5.8:8.5:data.length;
  const stillTimes=kind==="party"?[0,3.85,5.56,9.76]:[0,3.2,7.18,10.26,13.01,18.9];
  function playAudio(item){if(audio() && !document.hidden)item?.play().catch(()=>{});}
  function begin(){
    if(started || closed)return;started=true;previousFrame=null;
    if(!reducedMotion){mix.volume=kind==="party"?.68:.60;playAudio(mix);}
  }
  function useMovie(){
    if(closed)return;
    mode="movie";video.src=data.video;video.muted=true;
    video.addEventListener("playing",()=>{if(mode!=="movie")return;videoStarted=true;video.hidden=false;photo.hidden=true;begin();},{once:true});
    video.addEventListener("ended",()=>{if(mode==="movie")finish(false);},{once:true});
    video.addEventListener("error",useStills,{once:true});
    video.play().catch(error=>{if(error.name!=="AbortError")useStills();});
  }
  function useStills(){
    if(closed)return;mode="stills";video.pause();video.hidden=true;photo.hidden=false;begin();
  }
  const observer=new ResizeObserver(()=>{if(stage)stage.resize(screen.clientWidth||960,screen.clientHeight||540);});observer.observe(screen);
  if(canned && reducedMotion)useStills();
  else if(canned && video.canPlayType("video/mp4"))useMovie();
  else import("./street-film-stage.js").then(({createStreetFilm})=>{
    if(closed)return;
    return createStreetFilm(canvas,{spec,color,person,compact}).then(created=>{
      if(closed || mode!=="poster"){created.dispose();return;}
      stage=created;stage.resize(screen.clientWidth||960,screen.clientHeight||540);mode="live";
      stage.draw(kind,0);canvas.hidden=false;photo.hidden=true;begin();
    });
  }).catch(useStills);
  const fallback=setTimeout(()=>{if(!started && !closed){if(mode==="movie")useStills();else if(mode==="poster")useStills();}},6500);
  function update(now){
    if(closed)return;
    if(!screen.isConnected){close();return;}
    if(!document.hidden && started){
      const dt=previousFrame===null?0:Math.max(0,(now-previousFrame)/1000);
      if(mode==="movie" && videoStarted){
        stalled=Math.abs(time-video.currentTime)<.001?stalled+dt:0;
        time=video.currentTime;
        if(stalled>2.4)useStills();
      }
      else time+=dt;
      const filmTime=reducedMotion?time*data.length/clockLength:time;
      screen.dataset.shot=kind==="party"?(filmTime<5.56?"dance":filmTime<7.02?"drinks":"boarding"):
        (filmTime<3.05?"arrival":filmTime<7.12?"exit":filmTime<10.26?"crowd":filmTime<13?"invitation":filmTime<18.9?"hotel":"lobby");
      if(mode==="live" && !reducedMotion && (now-lastDraw>=1000/(compact?24:30) || lastDraw<0)){
        stage.draw(kind,filmTime);lastDraw=now;
      }
      if(mode==="stills" || (mode==="live" && reducedMotion)){
        let index=stillTimes.findLastIndex(t=>t<=filmTime);index=Math.max(0,index);
        if(index!==stillIndex){
          stillIndex=index;
          if(mode==="live")stage.draw(kind,Math.min(data.length-.2,stillTimes[index]+.9));
          else photo.src=canned?stillUrl(kind,index):kind==="party" || filmTime<13?partyLocation:filmTime<18.9?hotelLocation:lobbyLocation;
        }
      }
      const cue=cues.find(([a,b])=>filmTime>=a && filmTime<b);
      if((cue?.[2]||"")!==previousCue){
        previousCue=cue?.[2]||"";caption.textContent=cue?cue[3]+" · "+cue[4]:"";
        if(cue && !reducedMotion)voice=playVoice(cue[2],audio(),voice);
      }
      if(mode==="movie" && !mix.paused && Math.abs(mix.currentTime-time)>.35)mix.currentTime=time;
      if(time>=clockLength-.025){finish(false);return;}
    }
    previousFrame=now;frame=requestAnimationFrame(update);
  }
  function visibility(){
    previousFrame=null;
    if(document.hidden){mix.pause();video.pause();voice?.pause();}
    else{
      if(mode==="movie")video.play().catch(error=>{if(error.name!=="AbortError")useStills();});
      if(started && !reducedMotion)playAudio(mix);
      if(previousCue && voice && !voice.ended)playAudio(voice);
    }
  }
  function key(event){if(event.code==="Escape"){event.preventDefault();event.stopImmediatePropagation();finish(true);}}
  function close(){
    if(closed)return;closed=true;cancelAnimationFrame(frame);clearTimeout(fallback);observer.disconnect();
    window.removeEventListener("keydown",key,true);document.removeEventListener("visibilitychange",visibility);
    mix.pause();voice?.pause();video.pause();video.removeAttribute("src");video.load();stage?.dispose();screen.remove();
    for(const el of previous)el.inert=false;
  }
  function finish(skipped){if(closed)return;close();done(skipped);}
  window.addEventListener("keydown",key,true);document.addEventListener("visibilitychange",visibility);
  skip.addEventListener("click",()=>finish(true));frame=requestAnimationFrame(update);
  return {close};
}
