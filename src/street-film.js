import {shoeSounds} from "./footsteps.js";
import {kissFoley} from "./scene-foley.js";
import {filmCanvas,cancelFilmCanvas} from "./film-surface.js";
import {presentationDeadline} from "./timing.js";
import {pubConversation} from "./pub-conversation.js";
import {powertrain} from "./powertrain.js";
import {playVoice,warmVoice} from "./street-meet.js";
import {meetWalkControls} from "./meet-walk.js";
import pubWords from "./cinematic/pub-lines.json" with {type:"json"};
import {finishLength,finishShot,heldFinishPicture,streetSequence} from "./street-sequence.js";
import {PreloadedSceneClip} from "./preloaded-scene-clip.js";

export const meetPoster=new URL("./cinematic/mercer-meet-cover.webp",import.meta.url).href;
const meetPortrait=new URL("./cinematic/mercer-meet-cover-portrait.webp",import.meta.url).href;
const finishPortrait=new URL("./cinematic/street-finish-portrait.webp",import.meta.url).href;
const mixes={
  party:new URL("./cinematic/street-party-mix.mp3",import.meta.url).href,
  finish:new URL("./cinematic/street-finish-mix.mp3",import.meta.url).href,
};
const carBoarding=new URL("./cinematic/getaway-door.mp3",import.meta.url).href;
const bikeBoarding=new URL("./cinematic/getaway-saddle.mp3",import.meta.url).href;
const finishPoster=new URL("./cinematic/street-finish-poster.webp",import.meta.url).href;
const danceWide=new URL("./cinematic/mercer-dance.mp4",import.meta.url).href;
const dancePortrait=new URL("./cinematic/mercer-dance-portrait.mp4",import.meta.url).href;
// The last cut of the 5.8-second establishing shot looks onto the playable floor.
const danceExit=5.58;

let reserved=null,danceReservation=null;
// The pub and hotel use the same sets on every circuit.
const stageKey=o=>[o.spec.id,o.color,o.person?.id||"solo",!!o.compact,!!o.balanced,!!o.reducedMotion].join("/");
export function releaseStreetOpening(keepDance=false){
  if(!keepDance){danceReservation?.release();danceReservation=null;}
  if(!reserved)return;
  const old=reserved;reserved=null;clearTimeout(old.timer);old.cancelled=true;
  cancelFilmCanvas(old.canvas);old.stage?.dispose();
}
export function prepareStreetOpening(config){
  if((config.compact || config.balanced) && !config.reducedMotion){
    danceReservation??=new PreloadedSceneClip();
    danceReservation.reserveSource(innerHeight>innerWidth?dancePortrait:danceWide);
  }else{danceReservation?.release();danceReservation=null;}
  const key=stageKey(config);if(reserved?.key===key)return reserved;
  releaseStreetOpening(true);
  const slot={key,canvas:filmCanvas(),cancelled:false,stage:null};reserved=slot;
  slot.ready=import("./street-film-stage.js").then(async(module)=>{
    if(slot.cancelled)return null;
    const stage=await module.createStreetFilm(slot.canvas,{...config,opening:true,cancelled:()=>slot.cancelled});
    if(!stage)return null;
    if(slot.cancelled){stage.dispose();return null;}
    slot.stage=stage;
    stage.resize(window.innerWidth,window.innerHeight);
    const sequence=streetSequence(config.person,undefined,config.spec.kind==="bike");
    // Show the photographed set until the first fully lit, moving shot is
    // ready. Menu interaction and the skip control stay available throughout.
    while(!slot.cancelled){
      await new Promise(requestAnimationFrame);
      if(!slot.cancelled && stage.prepareOpening(!slot.claimed || slot.dancePlaying)){
        // Pre-draw the kitchen and the playable floor as well as the dance.
        // Each angle reveals different skinned meshes and field-of-view bounds.
        if(!config.reducedMotion){
          for(const t of [1.28,2.13,sequence.board+(config.spec.kind==="bike"?2.24:1.15)]){
            stage.rehearse("party",t,sequence);
            await stage.waitForPicture();
            if(slot.cancelled)return null;
          }
        }
        stage.draw("party",0,sequence,null,config.reducedMotion);
        await stage.waitForPicture();
        return slot.cancelled?null:stage;
      }
    }
    return null;
  }).catch(error=>{cancelFilmCanvas(slot.canvas);slot.stage?.dispose();slot.stage=null;if(reserved===slot)reserved=null;console.warn("Street meet preparation",error);return null;});

  slot.timer=setTimeout(()=>{if(reserved===slot)releaseStreetOpening();},120000);
  return slot;
}
let finishReservation=null;
export function releaseStreetFinish(){
  if(!finishReservation)return;
  const slot=finishReservation;finishReservation=null;slot.cancelled=true;
  slot.startExposure();
  cancelFilmCanvas(slot.canvas);slot.stage?.dispose();
}

export function prepareStreetFinish(config){
  const key=stageKey(config);
  if(finishReservation?.key===key)return finishReservation;
  releaseStreetFinish();
  const slot={key,canvas:filmCanvas(),cancelled:false,stage:null};
  const atFinish=new Promise(resolve=>{slot.startExposure=resolve;});
  finishReservation=slot;
  slot.ready=(async()=>{
    // Let the road present first. Link the exact winning shots while driving.
    await new Promise(requestAnimationFrame);
    if(slot.cancelled)return null;
    const {createStreetFilm}=await import("./street-film-stage.js");
    if(slot.cancelled)return null;
    const stage=await createStreetFilm(slot.canvas,{...config,won:true,waitForSet:config.compact?atFinish:null,cancelled:()=>slot.cancelled});
    if(!stage || slot.cancelled){stage?.dispose();return null;}
    slot.stage=stage;stage.resize(innerWidth,innerHeight);
    while(!slot.cancelled){
      await new Promise(requestAnimationFrame);
      if(!slot.cancelled && stage.linkFinish(!slot.claimed)){
        await atFinish;
        if(slot.cancelled)return null;
        stage.outcome(slot.won);
        await stage.exposeFinish();
        if(slot.cancelled)return null;
        stage.rehearse("finish",0);
        await stage.waitForPicture();
        return slot.cancelled?null:stage;
      }
    }
    return null;
  })().catch(error=>{
    cancelFilmCanvas(slot.canvas);slot.stage?.dispose();slot.stage=null;
    if(finishReservation===slot)finishReservation=null;
    console.warn("Finish scene preparation",error);return null;
  });
  return slot;
}

export function playStreetFilm(layer,{kind,spec,color,person,district,won=false,compact=false,balanced=false,frameRate=compact?30:60,reducedMotion=false,audio,walkYard,onPassenger,onSetReady,onDeparture,done}) {
  const opening=kind==="party";let sequence=streetSequence(person,undefined,spec.kind==="bike");
  const previous=[...layer.children];
  for(const el of previous)el.inert=true;
  const screen=document.createElement("section");
  screen.className="street-film screen";screen.dataset.chapter=kind;
  screen.setAttribute("aria-label",opening?"Mercer Yard street meet":"After the finish");
  screen.innerHTML='<img class="street-film-image" alt=""><canvas aria-hidden="true" hidden></canvas><div class="film-matte"></div><div class="film-caption" aria-live="polite"></div><button type="button" class="skip-film">Skip scene</button>';
  const curtain=opening?null:document.createElement("div");
  if(curtain){curtain.className="film-fade";curtain.setAttribute("aria-hidden","true");screen.append(curtain);}
  layer.append(screen);
  const config={spec,color,person,district,compact,balanced,reducedMotion};
  const slot=opening?prepareStreetOpening(config):prepareStreetFinish(config);
  const dance=opening && walkYard?danceReservation:null;
  slot.claimed=true;
  if(opening){clearTimeout(slot.timer);reserved=null;if(!dance)danceReservation?.release();danceReservation=null;}
  else{finishReservation=null;slot.won=won;slot.startExposure();}
  slot.canvas.hidden=true;slot.canvas.setAttribute("aria-hidden","true");screen.querySelector("canvas").replaceWith(slot.canvas);
  const canvas=screen.querySelector("canvas"),image=screen.querySelector("img"),caption=screen.querySelector(".film-caption");
  function fitCover(){
    if(image.hidden)return;
    const portrait=screen.clientWidth<screen.clientHeight;
    const src=opening?(portrait?meetPortrait:meetPoster):(portrait?finishPortrait:finishPoster);
    if(image.src!==src)image.src=src;
  }
  fitCover();
  screen.setAttribute("aria-busy","true");
  caption.textContent=opening?"Loading the street meet…":"Loading the finish scene…";
  const skip=screen.querySelector("button");
  skip.focus({preventScroll:true});
  const events=new AbortController(),options={signal:events.signal};
  let explore=null,wantsPub=false,leftPub=false;
  if(walkYard){
    explore=document.createElement("button");explore.type="button";explore.className="film-explore";
    explore.textContent="Explore the pub";screen.append(explore);
    explore.addEventListener("click",()=>{wantsPub=true;if(stage){startLive();enterPub();}else explore.setAttribute("aria-pressed","true");},options);
  }
  const finishLines=[
    {start:7.42,end:9.32,id:won?"crowd-winner":"crowd-arrival",speaker:"Starter",text:won?"That’s our winner!":"There they are!"},
    ...(person?[{start:10.24,end:won?12.70:13.45,id:person.id+(won?"-victory":"-yard-loss"),
      speaker:person.name,text:won?pubWords[person.id+"-victory"]:person.loss}]:[]),
    ...(person && won?[{start:16.34,end:18.05,id:"driver-walk",speaker:"Driver",text:pubWords["driver-walk"]}]:[])
  ];
  let lines=opening?sequence.lines:finishLines,end=opening?sequence.grid:finishLength(won,person);
  const mix=new Audio(mixes[kind]);mix.loop=opening;
  let barRoom=null;
  const beltSounds=opening && spec.kind!=="bike"?Array.from({length:2},()=>new Audio(new URL("./cinematic/cabin-buckle.mp3",import.meta.url).href)):[];
  let nextBelt=0;
  const shoes=shoeSounds(),closeSound=!opening && won && person?kissFoley():null;
  const boarding=opening?new Audio(spec.kind==="bike"?bikeBoarding:carBoarding):null;
  const voiceBank=powertrain(spec),rev=opening?new Audio(new URL(`./engines/${voiceBank.bank}.mp3`,import.meta.url).href):null;
  if(rev){rev.preload="none";rev.preservesPitch=false;}
  let boardingPlayed=false,revStarted=false;
  let stage=null,voice=null,frame=0,closed=false,time=0,last=null,lastDraw=-1,cue=null;
  let danceVisible=false,liveStarted=false,danceTimer=0;
  const pub=opening?pubConversation(screen,caption,events.signal,audio,leavePub,chosen=>{
    person=chosen;onPassenger?.(chosen);
  },spec.kind):null;
  function enterPub(){
    if(!stage || !pub || !walkYard || leftPub || pub.shown || time>=sequence.depart)return;
    voice?.pause();voice=null;cue=null;
    stage.pub.begin(time);pub.open(stage.pub);explore.hidden=true;
    drawFrame(time);
  }
  function leavePub(){
    leftPub=true;
    const duration=stage.selectPartner(person);
    pub.close();sequence=streetSequence(person,duration,spec.kind==="bike");lines=sequence.lines;end=sequence.grid;
    time=sequence.depart;cue=null;caption.textContent="";
  }
  const movement=pub?meetWalkControls(canvas,events.signal,()=>stage && time<sequence.depart,(x,y)=>{
    enterPub();if(pub.shown)stage.pub.hit(x,y);
  }):null;
  let reducedTime=0,lastPicture=-1,lastFade=-1;
  // Shorten the silent journey in reduced motion. Give the crowd line,
  // invitation, kiss and driver's reply their recorded duration.
  const finishEdit=[[0,0],[1.85,3.05],[4.45,7.12],[15.38,18.05],[18.64,24.9]];
  function reducedFinish(t){
    for(let i=1;i<finishEdit.length;i++){
      const [end,sourceEnd]=finishEdit[i],[start,sourceStart]=finishEdit[i-1];
      if(t<=end)return sourceStart+(sourceEnd-sourceStart)*(t-start)/(end-start);
    }
    return end;
  }
  const resize=()=>stage?.resize(screen.clientWidth||960,screen.clientHeight||540);
  const observer=new ResizeObserver(()=>{
    if(closed)return;
    fitCover();
    if(stage && resize())drawFrame(lastPicture<0?time:lastPicture,pub?.line);
  });
  observer.observe(screen);
  function play(item){if(item && audio() && !document.hidden)item.play().catch(()=>{});}
  let handingOff=false;
  function close(){
    if(closed)return;
    closed=true;clearTimeout(danceTimer);dance?.release();if(!stage){slot.cancelled=true;cancelFilmCanvas(slot.canvas);slot.stage?.dispose();}cancelAnimationFrame(frame);observer.disconnect();events.abort();
    pub?.close();mix.pause();barRoom?.pause();voice?.pause();boarding?.pause();rev?.pause();shoes.pause();closeSound?.pause();for(const clip of beltSounds)clip.pause();stage?.dispose();screen.remove();
    for(const el of previous)el.inert=false;
  }
  function finish(skipped){
    if(closed || handingOff)return;
    if(!opening || !walkYard){close();done(skipped);return;}
    // Keep the last composited saddle shot (or loading cover on an early
    // skip) above the menu until the road has produced its first flag frame.
    handingOff=true;cancelAnimationFrame(frame);events.abort();observer.disconnect();
    clearTimeout(danceTimer);dance?.video.pause();
    screen.inert=true;screen.dataset.handoff="true";
    layer.after(screen);
    mix.pause();barRoom?.pause();voice?.pause();boarding?.pause();rev?.pause();shoes.pause();
    Promise.resolve().then(()=>done(skipped)).finally(close);
  }
  const padMove={x:0,z:0,lookX:0,lookY:0,run:false};
  function clearPad(){padMove.x=padMove.z=padMove.lookX=padMove.lookY=0;padMove.run=false;}
  function drawFrame(picture,line=null){
    try{
      stage.draw(kind,picture,sequence,cue,reducedMotion,line);
      return true;
    }catch(error){
      console.warn("Street scene renderer stopped",error);
      finish(true);return false;
    }
  }
  canvas.addEventListener("webglcontextlost",()=>{if(!closed)finish(true);},options);
  function update(now){
    if(closed || handingOff)return;
    if(!screen.isConnected){close();return;}
    if(!document.hidden){
      const elapsed=last===null?0:Math.max(0,(now-last)/1000);
      const dt=Math.min(.20,elapsed);
      const input=movement?.();
      if(input){
        input.x+=padMove.x;input.z+=padMove.z;input.run||=padMove.run;
        input.lookX+=padMove.lookX*dt*2.35;input.lookY+=padMove.lookY*dt*1.56;
      }
      if(input && (Math.abs(input.x)>.15 || Math.abs(input.z)>.15 || Math.abs(input.lookX)+Math.abs(input.lookY)>.001))enterPub();
      if(closed)return;
      if(pub?.shown)pub.tick(input,Math.min(.12,dt));
      else if(!opening && reducedMotion){reducedTime+=elapsed;time=reducedFinish(reducedTime);}
      else time+=elapsed;
      if(walkYard && !leftPub && !pub.shown && time>=2.15)enterPub();
      if(onSetReady && (pub?.shown || time>=2.16)){onSetReady();onSetReady=null;}
      if(onDeparture && !pub?.shown && time>=sequence.depart){onDeparture();onDeparture=null;}
      if(time>=end){finish(false);return;}
      const shot=pub?.shown?"pub":opening?sequence.shot(time):finishShot(time,won,person);
      if(screen.dataset.shot!==shot)screen.dataset.shot=shot;
      if(!opening){
        const fade=Math.max(0,Math.min(1,(time-end+1.15)/1.15));
        if(fade!==lastFade){curtain.style.opacity=String(fade);lastFade=fade;}
      }
      if(explore)explore.hidden=pub.shown || time>=sequence.depart;
      const next=pub?.shown?null:lines.find(line=>time>=line.start && time<line.end)??null;
      if(cue!==next){
        cue=next;caption.textContent=cue?cue.speaker+" · "+cue.text:"";
        if(cue){
          voice=playVoice(cue.id,audio(),voice);
          if(audio())warmVoice(lines[lines.indexOf(cue)+1]?.id);
        }
      }
      if(voice && cue && !voice.ended && voice.readyState>=1 && !voice.seeking){
        const age=time-cue.start;
        if(age-voice.currentTime>.36 && age<voice.duration){
          voice.currentTime=age;
          if(voice.paused)play(voice);
        }
      }
      if(rev && time>=sequence.grid-.18){
        const throttle=Math.min(1,Math.max(0,(time-sequence.grid+.18)/3.20));
        rev.volume=.075+.34*throttle*throttle;
        rev.playbackRate=voiceBank.pitch*(.79+.28*throttle);
        if(!revStarted){revStarted=true;play(rev);}
      }
      if(nextBelt<Math.min(beltSounds.length,person?2:1) && time>=sequence.grid-.66+nextBelt*.18){
        const buckle=beltSounds[nextBelt++];buckle.volume=.67;play(buckle);
      }
      if(!opening && reducedMotion && mix.readyState>=1 && !mix.seeking && Math.abs(mix.currentTime-time)>.31)mix.currentTime=time;
      closeSound?.sync(time,audio());
      const closeup=closeSound && time>=12.18 && time<15.64;
      const volume=closeup ? .095 : pub?.line ? .14 : cue?.speaker==="Driver" || (cue && person && cue.speaker===person.name) ? .13 : cue ? .22 : revStarted ? .29 : .51;
      const walk=pub?.shown?stage.pub.state:null;
      const nearBar=walk?1/(1+.13*Math.hypot(walk.x-4.14,walk.z+5.48)**2):0;
      if(walk && audio() && !barRoom){
        barRoom=new Audio(new URL("./cinematic/street-room-mix.mp3",import.meta.url).href);
        barRoom.loop=true;barRoom.volume=0;play(barRoom);
      }
      const blend=1-Math.exp(-dt*6);
      if(barRoom){
        const gain=audio() && walk?(.14+.53*nearBar)*(pub.line ? .25 : 1):0;
        barRoom.volume+=(gain-barRoom.volume)*blend;
        if(!walk && barRoom.volume<.005 && !barRoom.paused)barRoom.pause();
      }
      mix.volume+=(volume*(1-.34*nearBar)-mix.volume)*blend;
      if(opening){
        if(!boardingPlayed && time>=sequence.board-.72){
          boardingPlayed=true;boarding.volume=.58;play(boarding);
        }
      }
      // Reduced motion uses held shots. Show the action at its point of contact
      // and let a second hotel shot carry the couple to the entrance.
      const picture=!opening && reducedMotion?heldFinishPicture(shot,time,person):time;
      const deadline=presentationDeadline(lastDraw<0?0:lastDraw,now,1000/(balanced?Math.min(30,frameRate):frameRate));
      if(deadline!==null && (opening || !reducedMotion || picture!==lastPicture)){
        if(!drawFrame(picture,pub?.line))return;
        shoes.sync(stage.driver,audio(),.20);shoes.sync(stage.companion,audio(),.14);
        lastDraw=deadline;lastPicture=picture;
      }
    }
    last=document.hidden?null:now;frame=requestAnimationFrame(update);
  }
  document.addEventListener("visibilitychange",()=>{
    last=null;
    clearPad();pub?.paused(document.hidden);
    if(document.hidden){dance?.video.pause();mix.pause();barRoom?.pause();voice?.pause();boarding?.pause();rev?.pause();shoes.pause();closeSound?.pause();for(const clip of beltSounds)clip.pause();}
    else if(danceVisible && !liveStarted){if(!dance.video.ended)dance.video.play().catch(danceFailed);play(mix);}
    else if(dance?.ready && !liveStarted)openDance();
    else if(stage){play(mix);if(pub?.shown)play(barRoom);if(revStarted && !rev.ended)play(rev);if(boardingPlayed && time<sequence.grid && !boarding.ended)play(boarding);if(cue && !voice?.ended)play(voice);}
  },options);
  window.addEventListener("keydown",event=>{
    if(event.code==="Escape"){event.preventDefault();event.stopImmediatePropagation();finish(true);}
    else if(walkYard && !liveStarted && ["KeyW","KeyA","KeyS","KeyD","ArrowUp","ArrowDown","ArrowLeft","ArrowRight"].includes(event.code)){
      event.preventDefault();wantsPub=true;startLive();
    }
  },{...options,capture:true});
  skip.addEventListener("click",()=>finish(true),options);
  async function startLive(){
    if(!stage || liveStarted || handingOff || closed)return;
    liveStarted=true;clearTimeout(danceTimer);
    if(danceVisible){time=1.13+dance.video.currentTime;wantsPub=true;}
    const resized=resize();
    if(!opening)stage.outcome(won);
    if((resized && !wantsPub || !opening) && !drawFrame(!opening && reducedMotion?heldFinishPicture("arrival",time,person):time))return;
    if(wantsPub)enterPub();
    // Keep the last dance frame visible until the actual walkable camera is
    // ready, including a player who pressed a movement key during the film.
    if(danceVisible && !closed && !handingOff)await stage.waitForPicture();
    if(closed || handingOff)return;
    canvas.hidden=false;image.hidden=true;screen.dataset.render="live";
    dance?.release();caption.textContent="";screen.setAttribute("aria-busy","false");
    if(audio())warmVoice(lines[0]?.id);
    mix.volume=.48;play(mix);frame=requestAnimationFrame(update);
  }
  function openDance(){
    if(closed || handingOff || liveStarted || danceVisible || !dance?.ready || document.hidden)return;
    const video=dance.video;video.muted=true;
    canvas.after(video);video.hidden=false;danceVisible=true;slot.dancePlaying=true;image.hidden=true;
    screen.dataset.render="dance";caption.textContent="";mix.volume=.48;play(mix);
    video.play().catch(danceFailed);
    video.requestVideoFrameCallback?.(()=>{
      if(closed || handingOff || !onSetReady)return;
      onSetReady();onSetReady=null;
    });
  }
  function danceFailed(){
    if(closed || handingOff || liveStarted)return;
    danceVisible=false;slot.dancePlaying=false;wantsPub=true;
    dance.video.hidden=true;image.hidden=false;fitCover();
    delete screen.dataset.render;startLive();
  }
  if(dance){
    dance.video.addEventListener("loadeddata",openDance,options);
    dance.video.addEventListener("error",danceFailed,options);
    dance.video.addEventListener("timeupdate",()=>{if(danceVisible && dance.video.currentTime>=danceExit)startLive();},options);
    dance.video.addEventListener("ended",()=>{
      if(closed || handingOff || liveStarted)return;
      wantsPub=true;
      if(stage){startLive();return;}
      // On a cold or throttled machine keep the party moving until the
      // interactive floor has a fully drawn frame.
      dance.video.currentTime=0;
      if(!document.hidden)dance.video.play().catch(danceFailed);
    },options);
    openDance();
  }
  slot.ready.then(created=>{
    if(!created){if(closed || handingOff)return;throw new Error("Street meet unavailable");}
    if(closed || handingOff){created.dispose();return;}
    stage=created;
    if(danceVisible && !wantsPub && !dance.video.ended && dance.video.currentTime<danceExit){
      danceTimer=setTimeout(startLive,Math.max(1250,(danceExit-dance.video.currentTime)*1000+500));
    }else startLive();
  }).catch(error=>{
    if(closed)return;
    console.warn("Street meet could not start",error);
    if(walkYard){close();walkYard(!!person);}
    else finish(true);
  });
  function controller(pad,accept,back,solo,pause,direction,findCrew){
    if(closed)return;
    if(pause || !pub?.shown && (accept || back)){finish(true);return;}
    if(!pub || time>=sequence.depart){clearPad();return;}
    const digital=i=>Number(!!pad.buttons[i]?.pressed);
    const x=pad.axes[0]||digital(15)-digital(14),z=pad.axes[1]||digital(13)-digital(12),walking=Math.hypot(x,z)>.19;
    const axis=n=>Math.abs(pad.axes[n]||0)>.16?pad.axes[n]:0,lookX=axis(2),lookY=axis(3);
    if(!liveStarted){if(findCrew || walking || lookX || lookY){wantsPub=true;startLive();}return;}
    if(!pub.shown && (findCrew || walking || lookX || lookY)){enterPub();findCrew=false;}
    if(!pub.shown){if(explore)explore.textContent="Explore the pub · X";return;}
    const choosing=pub.choosing;
    pub.controller(accept,back,solo,direction,findCrew);
    if(walking)pub.padMoved();
    const moving=walking && !choosing && !pub.choosing;
    padMove.x=moving?x:0;padMove.z=moving?z:0;padMove.run=moving && !!pad.buttons[10]?.pressed;
    padMove.lookX=choosing||pub.choosing?0:lookX;padMove.lookY=choosing||pub.choosing?0:lookY;
  }
  return {close,controller,disconnect:clearPad};
}
