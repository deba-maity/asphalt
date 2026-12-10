import {powertrain} from "./powertrain.js";
import {playVoice} from "./street-meet.js";
import {meetWalkControls} from "./meet-walk.js";
import {finishSeconds,streetSequence} from "./street-sequence.js";

export const meetPoster=new URL("./cinematic/mercer-meet-cover.webp",import.meta.url).href;
const mixes={
  party:new URL("./cinematic/street-party-mix.mp3",import.meta.url).href,
  finish:new URL("./cinematic/street-finish-mix.mp3",import.meta.url).href,
};
const footsteps=new URL("./cinematic/paddock-step.mp3",import.meta.url).href;
const carBoarding=new URL("./cinematic/getaway-door.mp3",import.meta.url).href;
const bikeBoarding=new URL("./cinematic/getaway-saddle.mp3",import.meta.url).href;
const finishPoster=new URL("./cinematic/street-finish-poster.webp",import.meta.url).href;

export function playStreetFilm(layer,{kind,spec,color,person,district,won=false,compact=false,reducedMotion=false,audio,gridOnly=false,walkYard,done}) {
  const opening=kind==="party",sequence=streetSequence(person);
  const previous=[...layer.children];
  for(const el of previous)el.inert=true;
  const screen=document.createElement("section");
  screen.className="street-film screen";screen.dataset.chapter=kind;
  screen.setAttribute("aria-label",opening?"Mercer Yard street meet":"After the finish");
  screen.innerHTML='<img class="street-film-image" alt=""><canvas aria-hidden="true" hidden></canvas><div class="film-matte"></div><div class="film-caption" aria-live="polite"></div><button type="button" class="skip-film">Skip scene</button>';
  layer.append(screen);
  const canvas=screen.querySelector("canvas"),image=screen.querySelector("img"),caption=screen.querySelector(".film-caption");
  image.src=opening?meetPoster:finishPoster;
  screen.setAttribute("aria-busy","true");
  caption.textContent=opening?"Loading the street meet…":"Loading the finish scene…";
  const skip=screen.querySelector("button");
  skip.focus({preventScroll:true});
  const events=new AbortController(),options={signal:events.signal};
  let explore=null;
  if(walkYard){
    explore=document.createElement("button");explore.type="button";explore.className="film-explore";
    explore.textContent="Walk the yard";screen.append(explore);
    explore.addEventListener("click",()=>{close();walkYard();},options);
  }
  const finishLines=[
    {start:7.42,end:9.32,id:won?"crowd-winner":"crowd-arrival",speaker:"Starter",text:won?"That’s our winner!":"There they are!"},
    ...(person?[
      {start:10.19,end:12.93,id:person.id+"-hotel",speaker:person.name,text:"The Marlow is still open. Walk with me?"},
      {start:13.31,end:14.78,id:"hotel-driver",speaker:"Driver",text:"Yeah. Let’s go."}
    ]:[]),
    {start:22.02,end:24.30,id:"marlow-key",speaker:"Concierge",text:"Three-oh-seven. Welcome back."}
  ];
  const lines=opening?sequence.lines:finishLines,end=opening?sequence.end:finishSeconds;
  const mix=new Audio(mixes[kind]);mix.loop=opening;
  const beltSounds=opening && !gridOnly && spec.kind!=="bike"?Array.from({length:person?2:1},()=>new Audio(new URL("./cinematic/cabin-buckle.mp3",import.meta.url).href)):[];
  let nextBelt=0;
  const shoes=opening?[new Audio(footsteps),new Audio(footsteps)]:[];
  const boarding=opening?new Audio(spec.kind==="bike"?bikeBoarding:carBoarding):null;
  const voiceBank=powertrain(spec),rev=opening?new Audio(new URL(`./engines/${voiceBank.bank}.mp3`,import.meta.url).href):null;
  if(rev){rev.preload="none";rev.preservesPitch=false;}
  let boardingPlayed=false,revStarted=false,lastFoot=0,footIndex=0;
  let stage=null,voice=null,frame=0,closed=false,time=gridOnly?sequence.grid:0,last=null,lastDraw=-1,cue=null;
  const movement=opening && person && !gridOnly?meetWalkControls(canvas,events.signal,()=>stage && time<7.35):null;
  let reducedTime=0,previousShot="";
  const finishEdit=[[0,0],[1.2,3.05],[2.6,7.12],[5.1,10.19],[8.0,13.0],[10.6,18.9],[11.8,21.2],[14.9,finishSeconds]];
  function reducedFinish(t){
    for(let i=1;i<finishEdit.length;i++){
      const [end,sourceEnd]=finishEdit[i],[start,sourceStart]=finishEdit[i-1];
      if(t<=end)return sourceStart+(sourceEnd-sourceStart)*(t-start)/(end-start);
    }
    return finishSeconds;
  }
  const resize=()=>stage?.resize(screen.clientWidth||960,screen.clientHeight||540);
  const observer=new ResizeObserver(resize);observer.observe(screen);
  function play(item){if(item && audio() && !document.hidden)item.play().catch(()=>{});}
  function close(){
    if(closed)return;
    closed=true;cancelAnimationFrame(frame);observer.disconnect();events.abort();
    mix.pause();voice?.pause();boarding?.pause();rev?.pause();for(const clip of [...shoes,...beltSounds])clip.pause();stage?.dispose();screen.remove();
    for(const el of previous)el.inert=false;
  }
  function finish(skipped){if(closed)return;close();done(skipped,opening && time>=sequence.drop);}
  function update(now){
    if(closed)return;
    if(!screen.isConnected){close();return;}
    if(!document.hidden){
      const dt=last===null?0:Math.min(.20,Math.max(0,(now-last)/1000));
      const step=movement && time<7.35?stage.approach(movement(),Math.min(.12,dt),time):null;
      if(step==="arrived")time=7.35;
      else if(!opening && reducedMotion){reducedTime+=dt;time=reducedFinish(reducedTime);}
      else if(!step)time+=dt;
      if(time>=end){finish(false);return;}
      const shot=step==="walking"?"walk":opening?sequence.shot(time):time<3.05?"arrival":time<7.12?"exit":time<10.26?"crowd":time<13?"invitation":time<18.9?"hotel":time<21.2?"lobby":time<22.95?"desk":time<24.05?"key":"reception";
      screen.dataset.shot=shot;
      if(explore)explore.hidden=time>=sequence.depart;
      const next=lines.find(line=>time>=line.start && time<line.end)??null;
      if(cue!==next){
        cue=next;caption.textContent=cue?cue.speaker+" · "+cue.text:"";
        if(cue)voice=playVoice(cue.id,audio(),voice);
      }
      if(voice && cue && voice.readyState>=1 && !voice.seeking && Math.abs(voice.currentTime-(time-cue.start))>.36){
        voice.currentTime=Math.min(time-cue.start,Number.isFinite(voice.duration)?voice.duration:time-cue.start);
        if(voice.paused && !voice.ended)play(voice);
      }
      if(rev && time>=sequence.grid-.18){
        const throttle=Math.min(1,Math.max(0,(time-sequence.grid+.18)/3.20));
        rev.volume=.075+.34*throttle*throttle;
        rev.playbackRate=voiceBank.pitch*(.79+.28*throttle);
        if(!revStarted){revStarted=true;play(rev);}
      }
      if(nextBelt<beltSounds.length && time>=sequence.grid-.66+nextBelt*.18){
        const buckle=beltSounds[nextBelt++];buckle.volume=.67;play(buckle);
      }
      if(!opening && reducedMotion && mix.readyState>=1 && !mix.seeking && Math.abs(mix.currentTime-time)>.31)mix.currentTime=time;
      const volume=cue?.speaker==="Driver" || (cue && person && cue.speaker===person.name) ? .13 : cue ? .22 : revStarted ? .29 : .51;
      mix.volume+=(volume-mix.volume)*(1-Math.exp(-dt*6));
      if(opening && !gridOnly){
        const onFoot=time>3.95 && time<7.10 || time>sequence.depart && time<sequence.board;
        if((onFoot || step==="walking" && stage.walkPace>.2) && now-lastFoot>455){
          const shoe=shoes[footIndex++%2];shoe.currentTime=0;shoe.volume=.19;play(shoe);lastFoot=now;
        }
        if(!boardingPlayed && time>=sequence.board-.72){
          boardingPlayed=true;boarding.volume=.58;play(boarding);
        }
      }
      if(step==="walking")caption.textContent="Walk up to "+person.name;
      else if(!cue && previousShot==="walk")caption.textContent="";
      if(now-lastDraw>=1000/(compact?24:36) && (opening || !reducedMotion || shot!==previousShot) || lastDraw<0){
        stage.draw(kind,time,sequence,cue,reducedMotion);lastDraw=now;previousShot=shot;
      }
    }
    last=document.hidden?null:now;frame=requestAnimationFrame(update);
  }
  document.addEventListener("visibilitychange",()=>{
    last=null;
    if(document.hidden){mix.pause();voice?.pause();boarding?.pause();rev?.pause();for(const clip of [...shoes,...beltSounds])clip.pause();}
    else if(stage){play(mix);if(revStarted && !rev.ended)play(rev);if(boardingPlayed && time<sequence.grid && !boarding.ended)play(boarding);if(cue && !voice?.ended)play(voice);}
  },options);
  window.addEventListener("keydown",event=>{
    if(event.code==="Escape"){event.preventDefault();event.stopImmediatePropagation();finish(true);}
  },{...options,capture:true});
  skip.addEventListener("click",()=>finish(true),options);
  import("./street-film-stage.js").then(async({createStreetFilm})=>{
    if(closed)return;
    const created=await createStreetFilm(canvas,{spec,color,person,district,compact,opening,won});
    if(closed){created.dispose();return;}
    stage=created;resize();stage.draw(kind,time,sequence,null,reducedMotion);
    canvas.hidden=false;image.hidden=true;screen.dataset.render="live";
    caption.textContent="";screen.setAttribute("aria-busy","false");
    mix.volume=.48;play(mix);frame=requestAnimationFrame(update);
  }).catch(error=>{
    if(closed)return;
    console.warn("Street meet could not start",error);
    if(walkYard && person){close();walkYard(true);}
    else finish(true);
  });
  return {close};
}
