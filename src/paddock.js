import phrasing from "./cinematic/street-phrasing.json" with {type:"json"};
import { passengers, passengerById, playCrewVoice } from "./street-meet.js";

const keysToWalk = new Set(["KeyW","KeyA","KeyS","KeyD","ArrowUp","ArrowLeft","ArrowDown","ArrowRight","ShiftLeft","ShiftRight"]);
const clamp = (v, min, max) => Math.max(min, Math.min(max, v));

export function openPaddock(layer, {game, map, back, returning, reducedMotion, opening, onRide, onExit, onSolo}) {
  const screen = document.createElement("section");
  screen.className = "screen street-yard";
  screen.tabIndex = -1;
  screen.setAttribute("aria-label","Explore Mercer Yard");
  screen.innerHTML = `<div class="yard-view" aria-label="Third-person view of the street meet"></div>
    <header class="yard-bar"><button class="back" type="button">← Back</button><h1>Mercer Yard</h1><button class="yard-solo" type="button" data-action="skip-meet">Ride solo ↗</button></header>
    <div class="yard-location" aria-hidden="true"></div>
    <button class="yard-map-button" type="button" aria-expanded="false">Yard map</button>
    <nav class="yard-map" aria-label="Places to walk" hidden><h2>Walk to</h2>${passengers.map(p=>`<button type="button" data-person="${p.id}">${p.station}<small>${p.name}</small></button>`).join("")}</nav>
    <div class="yard-controls"><button class="yard-talk primary" type="button"></button><p class="yard-help"></p></div>
    <div class="yard-stick" aria-label="Touch walking control"><i></i></div>
    <div class="yard-conversation" hidden><small></small><p aria-live="polite"></p><div class="yard-answers">
      <button class="primary" data-action="confirm-passenger" type="button">Want to ride together?</button>
      <button class="yard-brief" type="button">How’s the route?</button><button class="yard-away" type="button">Catch you later</button>
    </div></div>
    <div class="yard-opening" hidden><span>Mercer Yard</span><button class="primary skip-film" type="button">Walk the yard ↗</button></div>`;
  layer.replaceChildren(screen);
  const $ = selector => screen.querySelector(selector);
  const yard = game.createYard($(".yard-view"), map), places = yard.stops;
  const label=$(".yard-location"), mapButton=$(".yard-map-button"), mapPanel=$(".yard-map"), talk=$(".yard-talk");
  const dialog=$(".yard-conversation");
  const answers=$(".yard-answers"), invite=answers.firstElementChild, openingPanel=$(".yard-opening");
  const stick=$(".yard-stick"), keys=new Set(), held={x:0,z:0}, pad={x:0,z:0,look:0};
  const events=new AbortController(), listen=(obj,type,fn,opts={})=>obj.addEventListener(type,fn,{...opts,signal:events.signal});
  let nearest=null, chatting=null, destination=null, route=[], readyToGo=false, rideTime=0, closed=false;
  let frame=0,last=0,intro=opening&&!reducedMotion?0:1,pointer=null,stickId=null,stepAt=0,distance=0,foot=null;
  let voice=null,speech=null,voicePaused=false;
  const stepUrl=new URL("./cinematic/paddock-step.mp3", import.meta.url).href;
  function setMap(open) {
    mapPanel.hidden=!open;mapButton.setAttribute("aria-expanded",String(open));
    if(open) mapPanel.querySelector("button")?.focus({preventScroll:true});
  }
  function stopMedia() {
    voice?.pause();voice=null;speech=null;voicePaused=false;
  }
  function line(person,next) {
    stopMedia();
    dialog.querySelector("small").textContent=person.name+" · "+person.role;
    dialog.querySelector("p").textContent=person[next];
    const id=person.id+"-yard-"+next;
    dialog.dataset.line=id;
    speech={person:person.id,id,time:0,duration:(phrasing[id]?.length??70)/20};
    voice=playCrewVoice(person,next,game.audio.enabled,null);
  }
  function talkTo(p) {
    if(!p)return;
    destination=null;route=[];chatting=p;readyToGo=false;rideTime=0;invite.hidden=false;
    setMap(false);yard.face(p);screen.dataset.state="talk";
    dialog.hidden=false;
    invite.textContent="Want to ride together?";$(".yard-brief").hidden=false;
    line(passengerById(p.id),"intro");invite.focus({preventScroll:true});
  }
  function leave() {
    chatting=null;readyToGo=false;stopMedia();dialog.hidden=true;
    screen.dataset.state="walk";screen.focus({preventScroll:true});updatePrompt();
  }
  function ride() {
    if(!chatting)return;
    const person=passengerById(chatting.id);
    if(readyToGo)return;
    readyToGo=true;rideTime=0;line(person,"ride");invite.hidden=true;$(".yard-brief").hidden=true;
  }
  function ask() {
    if(chatting && !readyToGo){line(passengerById(chatting.id),"brief");$(".yard-brief").hidden=true;}
  }
  function approach(p) {
    if(!p)return;
    if(chatting)leave();
    setMap(false);screen.focus({preventScroll:true});
    if(Math.hypot(yard.player.x-p.x,yard.player.z-p.z)<1.65){talkTo(p);return;}
    route=yard.pathToPerson(p);
    if(!route.length)return;
    destination=p;
    if(reducedMotion){const [x,z]=route.at(-1);yard.player.set(x,0,z);talkTo(p);return;}
    updatePrompt();
  }
  function updatePrompt() {
    if(chatting)return;
    const {x,z}=yard.player;
    nearest=null;let min=2.55;
    for(const p of places){const d=Math.hypot(p.x-x,p.z-z);if(d<min){nearest=p;min=d;}}
    talk.textContent=nearest?"Talk to "+passengerById(nearest.id).name:"Find the crew";
    $(".yard-help").textContent=destination?"Walking to the "+passengerById(destination.id).station.toLowerCase():
      matchMedia("(pointer:coarse)").matches?"Drag to look · Use the pad to walk":"WASD to walk · Shift to jog · Drag to look · E to talk";
    label.hidden=!nearest;
    if(nearest){
      const p=yard.project(nearest);
      label.hidden=p.z>=1 || Math.abs(p.x)>.96 || Math.abs(p.y)>.85;
      label.style.left=(p.x*.5+.5)*100+"%";label.style.top=(.5-.5*p.y)*100+"%";
      label.textContent=passengerById(nearest.id).name;
    }
  }
  function interact() {
    if(intro<1){skipIntro();return;}
    if(chatting){ride();return;}
    if(nearest)talkTo(nearest);else setMap(mapPanel.hidden);
  }
  function skipIntro(){intro=1;openingPanel.hidden=true;screen.dataset.state="walk";screen.focus({preventScroll:true});}
  function step(now){
    frame=requestAnimationFrame(step);
    if(last && now-last < 1000/(game.lowPower?24:30)-1)return;
    const dt=last?clamp((now-last)/1000,0,.14):0;last=now;
    if(speech)speech.time=voice && !voice.paused?voice.currentTime:speech.time+dt;
    if(chatting && readyToGo){
      rideTime+=dt;
      if(rideTime>=(speech?.duration??3)+.24){readyToGo=false;onRide(passengerById(chatting.id));return;}
    }
    let pace=0;
    if(intro<1){intro=Math.min(1,intro+dt/4.5);if(intro===1)skipIntro();}
    else if(!chatting && mapPanel.hidden){
      let side=Number(keys.has("KeyD")||keys.has("ArrowRight"))-Number(keys.has("KeyA")||keys.has("ArrowLeft"))+held.x+pad.x;
      let forward=Number(keys.has("KeyW")||keys.has("ArrowUp"))-Number(keys.has("KeyS")||keys.has("ArrowDown"))-held.z-pad.z;
      yard.turn(pad.look*dt*2.2);
      const mag=Math.hypot(side,forward),speed=keys.has("ShiftLeft")||keys.has("ShiftRight")?4.5:2.45;
      let dist=0;
      if(mag>.05){
        route=[];destination=null;side/=Math.max(1,mag);forward/=Math.max(1,mag);
        const yaw=yard.yaw;dist=yard.move((side*Math.cos(yaw)-forward*Math.sin(yaw))*speed*dt,(-side*Math.sin(yaw)-forward*Math.cos(yaw))*speed*dt);
      } else if(route.length){
        let budget=dt*3.1;
        while(budget>0 && route.length){
          const [x,z]=route[0],dx=x-yard.player.x,dz=z-yard.player.z,d=Math.hypot(dx,dz),amount=Math.min(d,budget);
          if(d>.001){dist+=yard.move(dx*amount/d,dz*amount/d);budget-=amount;}
          if(d<=amount+.001)route.shift();else break;
        }
        if(destination && Math.hypot(yard.player.x-destination.x,yard.player.z-destination.z)<1.75)talkTo(destination);
      }
      pace=dt>0?dist/dt:0;distance+=dist;
      if(distance-stepAt>.77 && game.audio.enabled){
        stepAt=distance;foot??=new Audio(stepUrl);foot.volume=.13;foot.currentTime=0;foot.play().catch(()=>{});
      }
    }
    yard.draw(dt,pace,intro,speech);
    if(!chatting)updatePrompt();
  }
  listen(document,"visibilitychange",()=>{
    last=0;clearAxes();
    if(document.hidden){voicePaused=voice && !voice.paused;voice?.pause();}
    else if(voicePaused && !voice?.ended){voicePaused=false;voice?.play().catch(()=>{});}
  });
  function clearAxes(){keys.clear();held.x=held.z=pad.x=pad.z=pad.look=0;pointer=null;stickId=null;stick.style.setProperty("--dx","0px");stick.style.setProperty("--dy","0px");}
  function backOut(){if(chatting)leave();else if(!mapPanel.hidden)setMap(false);else onExit(back);}
  listen($(".yard-bar .back"),"click",backOut);listen(mapButton,"click",()=>setMap(mapPanel.hidden));
  listen(mapPanel,"click",e=>{const b=e.target.closest("[data-person]");if(b)approach(places.find(p=>p.id===b.dataset.person));});
  listen(talk,"click",interact);listen(invite,"click",e=>{e.stopPropagation();ride();});
  listen($(".yard-brief"),"click",ask);listen($(".yard-away"),"click",leave);listen($(".skip-film"),"click",skipIntro);
  listen(window,"keydown",e=>{
    if(e.code==="Escape"){e.preventDefault();e.stopImmediatePropagation();if(!e.repeat)backOut();return;}
    if(keysToWalk.has(e.code) && !chatting && mapPanel.hidden){e.preventDefault();keys.add(e.code);}
    else if(!e.repeat && !e.ctrlKey && !e.metaKey){
      if(e.code==="KeyE" || (e.code==="Enter" && e.target===screen)){e.preventDefault();interact();}
      if(e.code==="KeyQ" && chatting){e.preventDefault();ask();}
      if(e.code==="KeyM" && !chatting && intro>=1){e.preventDefault();setMap(mapPanel.hidden);}
    }
  },{capture:true});
  listen(window,"keyup",e=>keys.delete(e.code));
  const view=$(".yard-view");
  listen(view,"pointerdown",e=>{if(chatting || intro<1)return;pointer={id:e.pointerId,x:e.clientX,y:e.clientY,startX:e.clientX,startY:e.clientY};view.setPointerCapture(e.pointerId);});
  listen(view,"pointermove",e=>{if(pointer?.id!==e.pointerId)return;yard.turn(-(e.clientX-pointer.x)*.008);pointer.x=e.clientX;pointer.y=e.clientY;});
  listen(view,"pointerup",e=>{
    if(pointer?.id!==e.pointerId)return;
    const tap=Math.hypot(e.clientX-pointer.startX,e.clientY-pointer.startY)<7;pointer=null;
    if(!tap)return;
    const hit=yard.hit(e.clientX,e.clientY);
    if(hit?.person)approach(hit.person);else if(hit){destination=null;route=yard.pathTo(hit.x,hit.z);}
  });
  listen(view,"pointercancel",()=>{pointer=null;});
  function drag(e){if(e.pointerId!==stickId)return;const r=stick.getBoundingClientRect(),x=(e.clientX-r.left-r.width/2)/(r.width*.39),z=(e.clientY-r.top-r.height/2)/(r.height*.39),m=Math.max(1,Math.hypot(x,z));held.x=x/m;held.z=z/m;stick.style.setProperty("--dx",held.x*20+"px");stick.style.setProperty("--dy",held.z*20+"px");}
  listen(stick,"pointerdown",e=>{stickId=e.pointerId;stick.setPointerCapture(e.pointerId);drag(e);});
  listen(stick,"pointermove",drag);listen(stick,"lostpointercapture",clearAxes);listen(window,"blur",clearAxes);
  listen(document,"visibilitychange",()=>{
    clearAxes();cancelAnimationFrame(frame);frame=0;last=0;
    if(document.hidden)foot?.pause();
    else frame=requestAnimationFrame(step);
  });
  const resize=new ResizeObserver(()=>yard.resize());resize.observe(view);
  openingPanel.hidden=intro===1;screen.dataset.state=intro===1?"walk":"opening";
  const previous=places.find(p=>p.id===returning?.id);
  if(previous){yard.player.set(previous.x,0,previous.z+1.18);talkTo(previous);}
  updatePrompt();if(!chatting)screen.focus({preventScroll:true});frame=requestAnimationFrame(step);
  let lastMapDirection=0,oldAsk=false;
  return {controller(input,accept,backPressed,solo){
    if(solo){onSolo();return;}if(backPressed){backOut();return;}
    const axis=v=>Math.abs(v||0)>.2?v:0;
    pad.x=axis(input.axes[0])||Number(input.buttons[15]?.pressed)-Number(input.buttons[14]?.pressed);
    pad.z=axis(input.axes[1])||Number(input.buttons[13]?.pressed)-Number(input.buttons[12]?.pressed);pad.look=axis(input.axes[2]);
    const askHeld=!!input.buttons[2]?.pressed;
    if(askHeld && !oldAsk){if(chatting)ask();else setMap(mapPanel.hidden);}oldAsk=askHeld;
    if(!mapPanel.hidden){
      const buttons=[...mapPanel.querySelectorAll("button")],i=buttons.indexOf(document.activeElement),dir=Math.sign(pad.z);
      if(dir && dir!==lastMapDirection)buttons[(Math.max(i,0)+dir+buttons.length)%buttons.length].focus();
      lastMapDirection=dir;
      if(accept)(buttons[i]||buttons[0]).click();return;
    }
    if(accept)interact();
  },disconnect:clearAxes,close(){
    if(closed)return;closed=true;cancelAnimationFrame(frame);resize.disconnect();events.abort();stopMedia();foot?.pause();yard.close();screen.remove();
  }};
}
