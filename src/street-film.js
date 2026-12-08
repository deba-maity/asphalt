import {playVoice} from "./street-meet.js";
import phoneTrack from "./cinematic/grid-phone.json" with {type:"json"};

const partyFiles=[
  [new URL("./cinematic/street-party.mp4",import.meta.url).href,new URL("./cinematic/street-party.webm",import.meta.url).href],
  [new URL("./cinematic/street-party-mobile.mp4",import.meta.url).href,new URL("./cinematic/street-party-mobile.webm",import.meta.url).href],
];
const media={
  party:{video:new URL("./cinematic/street-party.mp4",import.meta.url).href,mix:new URL("./cinematic/street-party-mix.mp3",import.meta.url).href,
    poster:new URL("./cinematic/street-party-poster.webp",import.meta.url).href,length:322/24},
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

export function playStreetFilm(layer,{kind,spec,color,person,won=false,compact=false,reducedMotion=false,audio,vehicleInsert,done}){
  const opening=kind==="party";
  const data=media[kind],previous=[...layer.children];
  for(const el of previous)el.inert=true;
  const screen=document.createElement("section");
  screen.className="street-film screen";screen.dataset.chapter=kind;screen.setAttribute("aria-label",kind==="party"?"Roadside party":"After the finish");
  screen.innerHTML='<img class="street-film-image" alt=""><video playsinline preload="auto" muted hidden></video><canvas aria-hidden="true" hidden></canvas><div class="film-matte"></div><div class="film-caption" aria-live="polite"></div><button type="button" class="skip-film" aria-label="Skip scene">Skip scene</button>';
  layer.append(screen);
  const photo=screen.querySelector("img"),video=screen.querySelector("video"),canvas=screen.querySelector("canvas"),caption=screen.querySelector(".film-caption");
  photo.src=data.poster;const skip=screen.querySelector("button");skip.focus({preventScroll:true});
  const mix=new Audio(data.mix);mix.preload="auto";
  const canned=opening || spec.id==="city-hatch" && color.toLowerCase()===spec.color.toLowerCase() && person?.id==="mira";
  let stage=null,voice=null,closed=false,frame=0,previousFrame=null,time=0,started=false,mode="poster";
  let previousCue="",stillIndex=-1,lastDraw=-1,videoStarted=false,stalled=0;
  const compactMovie=compact || matchMedia("(max-width:700px)").matches;
  const movies=opening?partyFiles[compactMovie?1:0].filter((url,i)=>video.canPlayType(i?"video/webm":"video/mp4"))
    :video.canPlayType("video/mp4")?[data.video]:[];
  let movieAttempt=0,insertHost=null,insertPrepared=false,insertDraw=-1,insertWidth=0,insertHeight=0;
  let presentedTime=null,videoFrame=0;
  function presented(now,metadata){
    presentedTime=metadata.mediaTime;
    videoFrame=video.requestVideoFrameCallback(presented);
  }
  const cues=kind==="party"?[
    [7.44,8.97,"party-call","Starter","Hey! Move ’em up!"],
  ]:[
    [7.42,9.32,won?"crowd-winner":"crowd-arrival","Starter",won?"That’s our winner!":"There they are!"],
    ...(person?[
    [10.19,12.93,person.id+"-hotel",person.name,"The Marlow is still open. Walk with me?"],
    [13.31,14.78,"hotel-driver","Driver","Yeah. Let’s go."],
  ]:[])];
  const clockLength=reducedMotion?kind==="party"?5.8:8.5:data.length;
  const stillTimes=kind==="party"?[0,77/24,5,215/24]:[0,3.2,7.18,10.26,13.01,18.9];
  function playAudio(item){if(audio() && !document.hidden)item?.play().catch(()=>{});}
  function begin(){
    if(started || closed)return;started=true;previousFrame=null;
    if(!reducedMotion && !(opening && mode==="movie")){mix.volume=kind==="party"?.68:.60;playAudio(mix);}
  }
  function useMovie(){
    if(closed)return;
    if(movieAttempt>=movies.length){useStills();return;}
    mode="movie";videoStarted=false;stalled=0;presentedTime=null;
    if(opening && vehicleInsert && !videoFrame && video.requestVideoFrameCallback)videoFrame=video.requestVideoFrameCallback(presented);
    video.muted=opening?!audio():true;video.volume=.82;
    video.src=movies[movieAttempt++];
    const selected=video.src;
    video.onplaying=()=>{
      if(mode!=="movie" || video.src!==selected)return;
      videoStarted=true;video.hidden=false;photo.hidden=true;begin();
    };
    video.onended=()=>{if(mode==="movie")finish(false);};
    video.onerror=()=>{if(!closed && mode==="movie" && video.error)useMovie();};
    const play=()=>video.play().catch(error=>{
      if(closed || video.src!==selected || error.name==="AbortError")return;
      if(error.name==="NotAllowedError" && !video.muted){video.muted=true;play();return;}
      useMovie();
    });
    play();
  }
  function useStills(){
    if(closed)return;
    mode="stills";video.onerror=null;video.pause();video.hidden=true;photo.hidden=false;begin();
    if(opening && !reducedMotion && started){mix.volume=.68;mix.currentTime=time;playAudio(mix);}
  }
  function renderInsert(filmTime){
    if(!vehicleInsert || !opening || reducedMotion)return;
    // The filmed display carries a complete picture while the player's model loads.
    if(!insertPrepared && mode==="movie" && filmTime>=7.8 && filmTime<12.85){
      insertPrepared=true;
      const frame=document.createElement("div");
      frame.className="street-phone-frame";
      frame.setAttribute("aria-hidden","true");
      insertHost=document.createElement("div");
      insertHost.className="street-vehicle-insert";
      frame.append(insertHost);
      screen.insertBefore(frame,screen.querySelector(".film-matte"));
      vehicleInsert.prepare(insertHost);
    }
    if(!insertHost)return;
    // Follow the frame the decoder actually presented. Its media clock can run ahead on a busy phone.
    const filmFrame=Math.floor(((presentedTime??filmTime)-10.75)*24+.0001);
    if(mode!=="movie" || filmFrame<0 || filmFrame>=phoneTrack.length){
      insertHost.classList.remove("on-camera");
      return;
    }
    const w=insertHost.clientWidth,h=insertHost.clientHeight;
    if(!w || !h || filmFrame===insertDraw && w===insertWidth && h===insertHeight)return;
    insertDraw=filmFrame;insertWidth=w;insertHeight=h;
    // Fit the canvas to the four measured display corners in the camera original.
    const [x0,y0,x1,y1,x2,y2,x3,y3]=phoneTrack[filmFrame].map((n,i)=>i%2?n*h/720:n*w/1280);
    const u=x1-x2,v=x3-x2,s=y1-y2,t=y3-y2;
    const dx=x0-x1+x2-x3,dy=y0-y1+y2-y3,det=u*t-v*s;
    const g=(dx*t-v*dy)/det,k=(u*dy-dx*s)/det;
    const matrix=[(x1-x0+g*x1)/w,(y1-y0+g*y1)/w,0,g/w,
      (x3-x0+k*x3)/h,(y3-y0+k*y3)/h,0,k/h,0,0,1,0,x0,y0,0,1];
    insertHost.style.transform="matrix3d("+matrix.join(",")+")";
    const ready=vehicleInsert.draw(insertHost,filmFrame/(phoneTrack.length-1));
    insertHost.classList.toggle("on-camera",ready);
  }
  const observer=new ResizeObserver(()=>{if(stage)stage.resize(screen.clientWidth||960,screen.clientHeight||540);});observer.observe(screen);
  if(canned && reducedMotion)useStills();
  else if(canned && movies.length)useMovie();
  else if(opening)useStills();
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
      else if(mode!=="movie")time+=dt;
      const filmTime=reducedMotion?time*data.length/clockLength:time;
      screen.dataset.shot=kind==="party"?(filmTime<5?"dance":filmTime<7.5?"drinks":"boarding"):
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
      renderInsert(filmTime);
      const cue=cues.find(([a,b])=>filmTime>=a && filmTime<b);
      if((cue?.[2]||"")!==previousCue){
        previousCue=cue?.[2]||"";caption.textContent=cue?cue[3]+" · "+cue[4]:"";
        if(cue && !reducedMotion && !(opening && mode==="movie"))voice=playVoice(cue[2],audio(),voice);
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
      if(started && !reducedMotion && !(opening && mode==="movie"))playAudio(mix);
      if(previousCue && voice && !voice.ended)playAudio(voice);
    }
  }
  function key(event){if(event.code==="Escape"){event.preventDefault();event.stopImmediatePropagation();finish(true);}}
  function close(){
    if(closed)return;closed=true;cancelAnimationFrame(frame);clearTimeout(fallback);observer.disconnect();
    window.removeEventListener("keydown",key,true);document.removeEventListener("visibilitychange",visibility);
    if(videoFrame)video.cancelVideoFrameCallback(videoFrame);
    if(insertPrepared)vehicleInsert.close(insertHost);
    video.onerror=video.onplaying=video.onended=null;
    mix.pause();voice?.pause();video.pause();video.removeAttribute("src");video.load();stage?.dispose();screen.remove();
    for(const el of previous)el.inert=false;
  }
  function finish(skipped){if(closed)return;close();done(skipped);}
  window.addEventListener("keydown",key,true);document.addEventListener("visibilitychange",visibility);
  skip.addEventListener("click",()=>finish(true));frame=requestAnimationFrame(update);
  return {close};
}
