import {conversationDistance} from "./conversation-distance.js";
import {presentationDeadline} from "./timing.js";
import phrasing from "./cinematic/street-phrasing.json" with {type:"json"};
import lines from "./cinematic/pub-lines.json" with {type:"json"};
import { passengers, passengerById, playVoice } from "./street-meet.js";

const keysToWalk = new Set(["KeyW","KeyA","KeyS","KeyD","ArrowUp","ArrowLeft","ArrowDown","ArrowRight","ShiftLeft","ShiftRight"]);
const clamp = (v, min, max) => Math.max(min, Math.min(max, v));

export function openPaddock(layer, {game, map, back, returning, reducedMotion, opening, onRide, onExit, onSolo}) {
  const screen = document.createElement("section");
  screen.className = "screen street-yard";
  screen.tabIndex = -1;
  screen.setAttribute("aria-label","Explore Mercer Yard");screen.setAttribute("aria-busy","true");
  screen.innerHTML = `<div class="yard-view" aria-label="Third-person view of the street meet"></div>
    <header class="yard-bar"><button class="back" type="button">← Back</button><h1>Mercer Yard</h1><button class="yard-solo" type="button" data-action="skip-meet">Ride solo ↗</button></header>
    <div class="yard-location" aria-hidden="true"></div>
    <button class="yard-map-button" type="button" aria-expanded="false">Yard map</button>
    <nav class="yard-map" aria-label="Places to walk" hidden><h2>Walk to</h2>${passengers.map(p=>`<button type="button" data-person="${p.id}">${p.station}<small>${p.name}</small></button>`).join("")}</nav>
    <div class="yard-controls"><button class="yard-talk primary" type="button"></button><p class="yard-help"></p></div>
    <div class="yard-stick" aria-label="Touch walking control"><i></i></div>
    <div class="yard-conversation" hidden><small></small><p aria-live="polite"></p><div class="yard-answers">
      <button class="primary" data-action="confirm-passenger" type="button">So what happens if we win?</button>
      <button class="yard-brief" type="button">How’s the route?</button><button class="yard-away" type="button">Catch you later</button>
    </div></div>
    <div class="yard-opening" hidden><span>Mercer Yard</span><button class="primary skip-film" type="button">Walk the yard ↗</button></div>`;
  layer.replaceChildren(screen);
  const $ = selector => screen.querySelector(selector);
  const yard = game.createYard($(".yard-view"), map), places = yard.stops;
  const label=$(".yard-location"), mapButton=$(".yard-map-button"), mapPanel=$(".yard-map"), talk=$(".yard-talk");
  const help=$(".yard-help"),touch=matchMedia("(pointer:coarse)");
  const dialog=$(".yard-conversation");
  const answers=$(".yard-answers"), invite=answers.firstElementChild, openingPanel=$(".yard-opening");
  const stick=$(".yard-stick"), keys=new Set(), held={x:0,z:0}, pad={x:0,z:0,look:0};
  const events=new AbortController(), listen=(obj,type,fn,opts={})=>obj.addEventListener(type,fn,{...opts,signal:events.signal});
  let nearest=null, chatting=null, destination=null, route=[], readyToGo=false, rideTime=0, closed=false;
  let frame=0,last=0,deadline=0,intro=opening&&!reducedMotion?0:1,pointer=null,stickId=null;
  let velocityX=0,velocityZ=0,routePace=0,firstPicture=true;
  let voice=null,speech=null,voicePaused=false,replyQueue=[];
  function setMap(open) {
    mapPanel.hidden=!open;mapButton.setAttribute("aria-expanded",String(open));
    if(open) mapPanel.querySelector("button")?.focus({preventScroll:true});
  }
  function stopMedia() {
    voice?.pause();voice=null;speech=null;voicePaused=false;
  }
  function line(person,next,id=next==="intro"?person.id+"-hello":person.id+"-yard-"+next) {
    stopMedia();
    const driver=id.startsWith("driver-");
    dialog.querySelector("small").textContent=driver?"Driver":person.name+" · "+person.role;
    dialog.querySelector("p").textContent=lines[id]??person[next];
    dialog.dataset.line=person.id+"-yard-"+next;dialog.dataset.voice=id;
    speech={person:driver?"driver":person.id,partner:person.id,id,time:0,duration:(phrasing[id]?.length??70)/20};
    voice=playVoice(id,game.audio.enabled,null);
  }
  function talkTo(p) {
    if(!p)return;
    destination=null;route=[];chatting=p;readyToGo=false;rideTime=0;invite.hidden=false;
    setMap(false);yard.face(p);screen.dataset.state="talk";
    dialog.hidden=false;
    invite.textContent="So what happens if we win?";$(".yard-brief").hidden=false;
    line(passengerById(p.id),"intro");invite.focus({preventScroll:true});
  }
  function leave() {
    chatting=null;readyToGo=false;replyQueue=[];stopMedia();dialog.hidden=true;
    screen.dataset.state="walk";screen.focus({preventScroll:true});updatePrompt();
  }
  function ride() {
    if(!chatting)return;
    const person=passengerById(chatting.id);
    if(readyToGo)return;
    readyToGo=true;rideTime=0;replyQueue=[person.id+"-stakes","driver-deal"];line(person,"ride","driver-stakes");invite.hidden=true;$(".yard-brief").hidden=true;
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
    const previous=nearest;nearest=null;let min=Infinity;
    for(const p of places){const d=conversationDistance(p.x-x,p.z-z,yard.facing,2.55,previous===p);if(d<min){nearest=p;min=d;}}
    const action=nearest?"Talk to "+passengerById(nearest.id).name:"Find the crew";
    const hint=destination?"Walking to the "+passengerById(destination.id).station.toLowerCase():
      touch.matches?"Drag to look · Use the pad to walk":"WASD to walk · Shift to jog · Drag to look · E to talk";
    if(talk.textContent!==action)talk.textContent=action;
    if(help.textContent!==hint)help.textContent=hint;
    label.hidden=!nearest;
    if(nearest){
      const p=yard.project(nearest);
      label.hidden=p.z>=1 || Math.abs(p.x)>.96 || Math.abs(p.y)>.85;
      label.style.left=(p.x*.5+.5)*100+"%";label.style.top=(.5-.5*p.y)*100+"%";
      const name=passengerById(nearest.id).name;
      if(label.textContent!==name)label.textContent=name;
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
    if(firstPicture && !yard.prime())return;
    const due=presentationDeadline(deadline,now,1000/(game.lowPower?30:60));
    if(due===null)return;
    deadline=due;
    const dt=last?clamp((now-last)/1000,0,.14):0;last=now;
    if(speech)speech.time=voice && !voice.paused?voice.currentTime:speech.time+dt;
    if(chatting && readyToGo){
      rideTime+=dt;
      if(rideTime>=(speech?.duration??3)+.24){
        const person=passengerById(chatting.id);
        if(replyQueue.length){rideTime=0;line(person,"ride",replyQueue.shift());}
        else{readyToGo=false;onRide(person);return;}
      }
    }
    let pace=0;
    if(intro<1){intro=Math.min(1,intro+dt/4.5);if(intro===1)skipIntro();}
    else if(!chatting && mapPanel.hidden){
      let side=Number(keys.has("KeyD")||keys.has("ArrowRight"))-Number(keys.has("KeyA")||keys.has("ArrowLeft"))+held.x+pad.x;
      let forward=Number(keys.has("KeyW")||keys.has("ArrowUp"))-Number(keys.has("KeyS")||keys.has("ArrowDown"))-held.z-pad.z;
      yard.turn(pad.look*dt*2.2);
      const mag=Math.hypot(side,forward),speed=keys.has("ShiftLeft")||keys.has("ShiftRight")?3.55:1.64;
      let dist=0;
      if(mag>.05){
        route=[];destination=null;side/=Math.max(1,mag);forward/=Math.max(1,mag);
        routePace=0;
        const yaw=yard.yaw,ease=1-Math.exp(-7.5*dt);
        const dx=side*Math.cos(yaw)-forward*Math.sin(yaw),dz=-side*Math.sin(yaw)-forward*Math.cos(yaw);
        const stride=speed*yard.strideAlignment(dx,dz);
        velocityX+=(dx*stride-velocityX)*ease;
        velocityZ+=(dz*stride-velocityZ)*ease;
        dist=yard.move(velocityX*dt,velocityZ*dt,false);
      } else if(route.length){
        velocityX=velocityZ=0;
        const end=route.at(-1),remaining=Math.hypot(end[0]-yard.player.x,end[1]-yard.player.z);
        const first=route[0],alignment=yard.strideAlignment(first[0]-yard.player.x,first[1]-yard.player.z);
        routePace=Math.min(1.80*alignment,Math.max(.23,Math.sqrt(remaining*4.2)),routePace+dt*3.8);
        let budget=dt*routePace;
        while(budget>0 && route.length){
          const [x,z]=route[0],dx=x-yard.player.x,dz=z-yard.player.z,d=Math.hypot(dx,dz),amount=Math.min(d,budget);
          if(d>.001){dist+=yard.move(dx*amount/d,dz*amount/d,false);budget-=amount;}
          if(d<=amount+.001)route.shift();else break;
        }
        if(destination && Math.hypot(yard.player.x-destination.x,yard.player.z-destination.z)<1.75)talkTo(destination);
      }else{
        routePace=0;const drag=Math.exp(-dt*12);velocityX*=drag;velocityZ*=drag;
        if(Math.hypot(velocityX,velocityZ)>.023)dist=yard.move(velocityX*dt,velocityZ*dt,false);
      }
      pace=dt>0?dist/dt:0;
    }
    yard.draw(dt,pace,intro,speech);
    if(firstPicture){firstPicture=false;screen.removeAttribute("aria-busy");}
    if(!chatting)updatePrompt();
  }
  listen(document,"visibilitychange",()=>{
    clearAxes();cancelAnimationFrame(frame);frame=last=deadline=0;
    if(document.hidden){voicePaused=voice && !voice.paused;voice?.pause();yard.quiet();}
    else{
      if(voicePaused && !voice?.ended){voicePaused=false;voice?.play().catch(()=>{});}
      frame=requestAnimationFrame(step);
    }
  });
  function clearAxes(){velocityX=velocityZ=routePace=0;keys.clear();held.x=held.z=pad.x=pad.z=pad.look=0;pointer=null;stickId=null;stick.style.setProperty("--dx","0px");stick.style.setProperty("--dy","0px");}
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
    if(closed)return;closed=true;cancelAnimationFrame(frame);resize.disconnect();events.abort();stopMedia();yard.close();screen.remove();
  }};
}
