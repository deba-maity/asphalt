import phrasing from "./cinematic/crew-phrasing.json" with {type:"json"};
import { passengers } from "./street-meet.js";

const garage = new URL("./cinematic/paddock.webp", import.meta.url).href;
const footstep=new URL("./cinematic/paddock-step.mp3",import.meta.url).href;
const closeDriver=new URL("./cinematic/driver-close.webp",import.meta.url).href;
const driverAtlas=new URL("./cinematic/player-on-foot.webp",import.meta.url).href;
const crewNotes={
  mira:"On the straights, let it breathe. I’ll call the next turn.",
  vega:"I can get us another lap on this tank. Leave the fuel to me.",
  hana:"Set up wide. I want to see what you do at the apex.",
  sable:"Look for the amber boards. That’s where we cut across.",
  jules:"Keep it tidy in the first sector. We can make time on the way out.",
  noor:"Give me a clean line. I’ve got your back through the corners.",
};
const speechSheets=passengers.map(p=>new URL(`./cinematic/speech-${p.id}.webp`,import.meta.url).href);
const tallGarage = new URL("./cinematic/paddock-portrait.webp", import.meta.url).href;
const gaits=passengers.map(person=>new URL(`./cinematic/gait-${person.id}.webp`,import.meta.url).href);
const bays = [
  {x:-2.16,z:.20,height:1.71,width:.585, image:new URL("./cinematic/walk-mira.webp",import.meta.url).href},
  {x:.74,z:.22,height:1.73,width:.588, image:new URL("./cinematic/walk-vega.webp",import.meta.url).href},
  {x:2.20,z:-.74,height:1.69,width:.689, image:new URL("./cinematic/walk-hana.webp",import.meta.url).href},
  {x:-3.74,z:-.66,height:1.76,width:.60, image:new URL("./cinematic/walk-sable.webp",import.meta.url).href},
  {x:-.74,z:-.92,height:1.67,width:.59, image:new URL("./cinematic/walk-jules.webp",import.meta.url).href},
  {x:3.78,z:.12,height:1.71,width:.65, image:new URL("./cinematic/walk-noor.webp",import.meta.url).href},
];
export function warmPaddock() {
  for(const url of [matchMedia("(orientation: portrait)").matches?tallGarage:garage,...bays.map(bay=>bay.image)]){
    const image=new Image();image.fetchPriority="low";image.src=url;
  }
}

const bound = (n,min,max) => Math.max(min,Math.min(n,max));
const movement = new Set(["KeyW","KeyA","KeyS","KeyD","ArrowUp","ArrowDown","ArrowLeft","ArrowRight"]);

// The photograph is projected onto a back wall and a ground plane. Feet, the
// floor and the observer use the same metre scale, including on portrait screens.
export function openPaddock(layer, {back, reducedMotion, returning, audio, onSpeak, onRide, onExit, onSolo, replay}) {
  const screen = document.createElement("section");
  screen.className = "screen grid-walk";
  screen.dataset.motion=reducedMotion?"still":"on";
  screen.tabIndex = -1;
  screen.setAttribute("aria-label","Walk the starting grid");
  screen.innerHTML = `<div class="walk-room" aria-hidden="true"><img class="walk-wall" alt=""><img class="walk-floor" alt=""></div>
    <div class="walk-cast">${passengers.map((p,i)=>`<button type="button" class="walk-person" data-person="${p.id}" aria-label="Walk to ${p.name}" style="--crew-color:${p.color}"><img alt="" src="${bays[i].image}" draggable="false"><i class="walk-gait" aria-hidden="true"></i><i class="walk-expression" aria-hidden="true"></i><span>${p.name}</span></button>`).join("")}</div>
    <div class="walk-player" aria-hidden="true"><i></i></div>
    <header class="walk-top"><button class="back" type="button" data-walk="back">← Back</button><h1>Starting grid</h1><button class="solo-seat" type="button" data-action="skip-meet">Ride solo ↗</button></header>
    <div class="walk-footer"><div class="walk-prompt"><p class="walk-instructions">Walk up to a co-driver</p><small class="walk-help">WASD or arrows to walk · Click someone to approach</small>
    <div class="walk-dialogue" hidden><small class="walk-role"></small><p class="walk-line" aria-live="polite"></p></div>
    <div class="walk-choices"><button type="button" class="walk-talk primary" hidden></button><button type="button" class="walk-question" hidden>Ask about the run</button><button type="button" class="walk-away" hidden>Step back</button></div></div>
    <button class="walk-replay" type="button" data-walk="replay" aria-label="Replay opening film">Replay film</button>
    <div class="walk-stick" role="group" aria-label="Touch walking control"><i></i></div></div>`;
  layer.replaceChildren(screen);
  const room=screen.querySelector(".walk-room"), wall=room.querySelector(".walk-wall"), floor=room.querySelector(".walk-floor");
  const people=[...screen.querySelectorAll(".walk-person")], talk=screen.querySelector(".walk-talk");
  const away=screen.querySelector(".walk-away"), instructions=screen.querySelector(".walk-instructions");
  const help=screen.querySelector(".walk-help"), dialogue=screen.querySelector(".walk-dialogue");
  const role=screen.querySelector(".walk-role"), line=screen.querySelector(".walk-line"), stick=screen.querySelector(".walk-stick");
  const avatar=screen.querySelector(".walk-player"), figure=avatar.firstElementChild, question=screen.querySelector(".walk-question");
  figure.style.backgroundImage='url("'+driverAtlas+'")';
  let heading=Math.PI, strideDistance=0, strolling=false, focus=0, chat="", replyTime=0;
  let lensX=0,lensZ=0,principalX=0,lensFocal=0,lensHorizon=0;
  let closeReady=false,closePose=false,closeWarm=false;
  let spokenStem="",spokenAt=0,clip=null;
  const events=new AbortController(), options={signal:events.signal};
  let plate="",homeZ=7.8,span=1;
  const keys=new Set(), camera={x:0,z:7.8}, axis={x:0,z:0};
  let width=0,height=0,focal=0,horizon=0, bob=0,step=0,frame=0,last=0,disposed=false;
  let destination=null,speaking=-1,nearest=-1,stickId=null;
  let gamepadActive=false,padX=0,padZ=0,footSound=null,lastStep=0;
  let idleTimer=0;
  const cast=bays.map((_,i)=>({offset:0,phase:i*3.73,moving:false,frame:1,facing:1}));
  const expressionLayers=people.map(el=>el.querySelector(".walk-expression"));
  const speechLoaded=new Set();
  const gaitLayers=people.map(el=>el.querySelector(".walk-gait"));
  const subjectX=i=>(bays[i].x+cast[i].offset)*span;
  function say(person,cue="intro"){
    spokenStem=cue==="question"?"driver-question":person?person.id+"-"+cue:"";
    spokenAt=performance.now();clip=onSpeak(person,cue);
    if(!person || cue==="question")return;
    if(!closeWarm){
      closeWarm=true;const frame=new Image();frame.onload=()=>{closeReady=true;wake();};frame.src=closeDriver;
    }
    const i=passengers.indexOf(person);
    if(i<0 || speechLoaded.has(i))return;
    const image=new Image();
    image.onload=()=>{if(!disposed){speechLoaded.add(i);expressionLayers[i].style.backgroundImage='url("'+speechSheets[i]+'")';wake();}};
    image.src=speechSheets[i];
  }
  function mouthPose(person,phase){
    if(reducedMotion)return 0;
    const elapsed=clip && !clip.paused ? clip.currentTime:(performance.now()-spokenAt)/1000;
    const shape=spokenStem.startsWith(person.id+"-") ? Number(phrasing[spokenStem]?.[Math.floor(elapsed*14)]||0) : 0;
    return shape || (phase%4.31<.13?4:0);
  }
  function moveCast(dt){
    if(reducedMotion)return;
    for(const [i,actor] of cast.entries()){
      const busy=destination?.person===i || speaking===i || Math.hypot(camera.x-subjectX(i),camera.z-bays[i].z)<3.1;
      actor.moving=false;actor.phase+=dt;if(busy)continue;
      const t=actor.phase%21, out=t>=4 && t<5.7, home=t>=10 && t<11.7;
      actor.facing=home?-1:1;
      const eased=k=>k*k*(3-2*k);
      const k=out?(t-4)/1.7:home?1-(t-10)/1.7:t>=5.7 && t<10?1:0;
      actor.offset=.70*eased(k);actor.moving=out||home;actor.frame=[0,1,2,1][Math.floor(t*5)%4];
    }
  }
  const listen=(target,type,handler,opts={})=>target.addEventListener(type,handler,{...opts,...options});
  function tip() {
    help.textContent = gamepadActive ? "Left stick to walk · A to approach or ride · Y to ride solo" :
      matchMedia("(pointer: coarse)").matches ? "Tap someone to approach, or drag the walking pad" :
      "WASD to walk · Shift to jog · E to talk · Click someone to approach";
  }
  function updatePrompt() {
    const chatting=speaking>=0;
    screen.dataset.conversation=chatting?"talk":"walk";question.hidden=!chatting || !!chat;
    instructions.hidden=chatting;help.hidden=chatting;dialogue.hidden=!chatting;
    talk.hidden=!chatting && nearest<0;
    away.hidden=!chatting;
    if(chatting) {
      const p=passengers[speaking];
      role.textContent=chat==="ask"?"You":p.name+" · "+p.role;
      line.textContent="“"+(chat==="ask"?"What’s your call for this run?":chat==="reply"?crewNotes[p.id]:p.intro)+"”";
      talk.textContent="Ride with "+p.name+" →";talk.setAttribute("data-action","confirm-passenger");
    } else {
      instructions.textContent=nearest>=0 ? passengers[nearest].name+" is within earshot" : "Walk up to a co-driver";
      talk.textContent=nearest>=0 ? "Talk to "+passengers[nearest].name : "";
      talk.removeAttribute("data-action");
    }
    people.forEach((button,i)=>{button.dataset.near=String(i===nearest);button.dataset.speaking=String(i===speaking);});
  }
  function proximity(preferred=speaking) {
    let index=-1,distance=2.9;
    for(let i=0;i<bays.length;i++){
      const range=Math.hypot(camera.x-subjectX(i),camera.z-bays[i].z);
      if(range<=distance){distance=range;index=i;}
    }
    if(preferred>=0 && Math.hypot(camera.x-subjectX(preferred),camera.z-bays[preferred].z)<=2.65)index=preferred;
    if(index!==nearest){
      nearest=index;
      if(speaking!==nearest){if(speaking>=0)onSpeak(null);speaking=-1;chat="";}
      updatePrompt();
    }
  }
  function draw() {
    if(disposed || !width || !height)return;
    const portrait=width<height;
    lensFocal=focal*(1+focus*(portrait?.62:.16));
    const depth=focal/(height*.252), overShoulder=portrait?.84:.67;
    const boom=depth*(1-focus*(1-overShoulder));
    principalX=width*(.5+focus*(portrait?.335:.28));
    const shoulderX=width*(.35-focus*(portrait?.16:.035));
    const side=(principalX-shoulderX)*boom/lensFocal;
    lensX=camera.x+side;lensZ=camera.z+boom;
    const eye=1.63+bob+focus*.06, cy=horizon-height*focus*(portrait?.095:.065);
    lensHorizon=cy;
    const avatarScale=lensFocal/boom, facing=(Math.round(heading/(Math.PI/4))%8+8)%8;
    const col=strolling ? 1+Math.floor(strideDistance/.80*8)%8 : chat==="ask" ? 9+Math.floor(replyTime*4)%2 : 0;
    avatar.style.left=principalX+(camera.x-lensX)*avatarScale+"px";
    avatar.style.top=cy+eye*avatarScale+"px";
    avatar.style.width=1.41*avatarScale+"px";avatar.style.height=2.08*avatarScale+"px";
    const close=closeReady && focus>.62 && !strolling;
    if(close!==closePose){
      closePose=close;figure.style.backgroundImage='url("'+(close?closeDriver:driverAtlas)+'")';
      figure.style.backgroundSize=close?"300% 800%":"1200% 800%";
    }
    const cell=close?(col===9?1:col===10?2:0)/2:col/11;
    figure.style.backgroundPosition=cell*100+"% "+(facing/7*100)+"%";
    if(wall.naturalWidth) {
      const iw=wall.naturalWidth,ih=wall.naturalHeight;
      const refF=Math.min(iw*.75,ih*focal/height*.86);
      const wallZ=-13, wallDepth=lensZ-wallZ;
      // The portrait plate includes more ceiling. Match the actual feet of the
      // garage columns so the floor projection never bends cars or door frames.
      const floorEdge=ih*(width<height?.558:.525);
      const refH=floorEdge-1.56*refF/(homeZ-wallZ);
      const scale=lensFocal*(homeZ-wallZ)/(refF*wallDepth);
      const cx=principalX;
      const left=cx-lensX*lensFocal/wallDepth-iw*scale*.5;
      const top=cy-refH*scale+bob*lensFocal/wallDepth;
      wall.style.transform="matrix("+[scale,0,0,scale,left,top].join(",")+")";
      // The bottom of the image is a photograph of a horizontal plane. This
      // homography reprojects that plane in a single compositor operation.
      const k=(lensZ-homeZ)/(1.56*refF), a=lensFocal/refF;
      const shear=lensFocal*lensX/(1.56*refF), yScale=eye*lensFocal/(1.56*refF);
      floor.style.transform="matrix3d("+[a,0,0,0,cx*k-shear,cy*k+yScale,0,k,0,0,1,0,
        cx*(1-k*refH)-a*iw*.5+shear*refH,cy*(1-k*refH)-yScale*refH,0,1-k*refH].join(",")+")";
      floor.style.clipPath="inset("+Math.max(0,refH+1.56*refF/(homeZ-wallZ)-.5)+"px 0 0)";
    }
    for(let i=0;i<bays.length;i++){
      const bay=bays[i], actor=cast[i], size=lensFocal/(lensZ-bay.z), px=principalX+(subjectX(i)-lensX)*size;
      const py=cy+eye*size, button=people[i];
      button.style.left=px+"px";button.style.top=py+"px";
      const talking=speaking===i && speechLoaded.has(i);
      button.dataset.expression=String(talking);
      if(talking)expressionLayers[i].style.backgroundPositionX=mouthPose(passengers[i],actor.phase)*25+"%";
      button.style.width=(actor.moving?bay.height*300/432:bay.width)*size+"px";button.style.height=bay.height*size+"px";
      button.dataset.walking=String(actor.moving);
      if(actor.moving){
        const gait=gaitLayers[i];
        if(!gait.style.backgroundImage)gait.style.backgroundImage='url("'+gaits[i]+'")';
        gait.style.backgroundPositionX=actor.frame/3*100+"%";gait.style.transform="scaleX("+actor.facing+")";
      }
      button.style.zIndex=String(3+Math.round(bay.z*2));
    }
    screen.dataset.x=camera.x.toFixed(2);screen.dataset.z=camera.z.toFixed(2);
  }
  function resize(){
    const rect=screen.getBoundingClientRect();width=rect.width;height=rect.height;
    if(!width || !height)return;
    const portrait=width<height, nextPlate=portrait?tallGarage:garage;
    const newSpan=portrait?.65:1, newHome=portrait?6.25:7.8;
    camera.x*=newSpan/span;
    if(Math.abs(camera.z-homeZ)<.1)camera.z=newHome;
    if(destination)destination.x*=newSpan/span;
    span=newSpan;homeZ=newHome;
    focal=Math.min(width*(portrait?1.08:.94),height*1.46);horizon=height*(portrait?.445:.42);
    if(plate!==nextPlate){
      plate=nextPlate;wall.src=floor.src=nextPlate;room.style.backgroundImage='url("'+nextPlate+'")';
    }
    draw();
  }
  function speak(i) {
    if(i<0 || i!==nearest)return;
    destination=null;speaking=i;chat="";replyTime=0;heading=Math.atan2(subjectX(i)-camera.x,bays[i].z-camera.z);say(passengers[i]);updatePrompt();wake();
  }
  function approach(i){
    if(i<0 || !bays[i])return;
    if(i===nearest && Math.hypot(camera.x-subjectX(i),camera.z-bays[i].z)<2.55){speak(i);return;}
    if(reducedMotion){
      camera.x=subjectX(i);camera.z=bays[i].z+2.32;proximity(i);draw();speak(i);return;
    }
    if(speaking>=0)onSpeak(null);
    chat="";speaking=-1;destination={x:subjectX(i),z:bays[i].z+2.32,person:i};updatePrompt();wake();
  }
  function ask(){
    if(speaking<0 || chat)return;
    chat="ask";replyTime=0;say(passengers[speaking],"question");updatePrompt();wake();
  }
  function stepBack(){
    chat="";replyTime=0;
    if(speaking>=0)onSpeak(null);
    speaking=-1;
    if(reducedMotion){destination=null;camera.x=0;camera.z=homeZ;proximity();draw();}
    else {destination={x:0,z:homeZ,person:-1};wake();}
    updatePrompt();screen.focus({preventScroll:true});
  }
  function interact(){
    if(speaking>=0){onRide(passengers[speaking]);return;}
    if(nearest>=0)speak(nearest);
    else {const i=bays.reduce((best,bay,index)=>Math.abs(bay.x*span-camera.x)<Math.abs(bays[best].x*span-camera.x)?index:best,0);approach(i);}
  }
  function wake(){clearTimeout(idleTimer);if(!disposed && !frame && !document.hidden){last=performance.now();frame=requestAnimationFrame(tick);}}
  function tick(now){
    frame=0;if(disposed || document.hidden)return;
    const dt=Math.min(.09,Math.max(0,(now-last)/1000));last=now;
    const pad={x:gamepadActive?padX:0,z:gamepadActive?padZ:0};
    let x=Number(keys.has("KeyD")||keys.has("ArrowRight"))-Number(keys.has("KeyA")||keys.has("ArrowLeft"))+axis.x+pad.x;
    let z=Number(keys.has("KeyS")||keys.has("ArrowDown"))-Number(keys.has("KeyW")||keys.has("ArrowUp"))+axis.z+pad.z;
    if(x || z)destination=null;
    const speed=keys.has("ShiftLeft") || keys.has("ShiftRight") ? 5.5 : 3.35, dist=destination?Math.hypot(destination.x-camera.x,destination.z-camera.z):0;
    if(destination && dist<=speed*dt+.02){
      camera.x=destination.x;camera.z=destination.z;
      const i=destination.person;destination=null;proximity(i);if(i>=0)speak(i);
    }else if(destination){x=(destination.x-camera.x)/dist;z=(destination.z-camera.z)/dist;}
    const magnitude=Math.hypot(x,z);
    strolling=magnitude>.01;
    if(strolling){
      const aim=Math.atan2(x,z);heading+=Math.atan2(Math.sin(aim-heading),Math.cos(aim-heading))*(1-Math.exp(-13*dt));
      const scale=speed*dt/Math.max(1,magnitude);
      camera.x=bound(camera.x+x*scale,-4.3*span,4.3*span);camera.z=bound(camera.z+z*scale,1.55,homeZ+.15);
      strideDistance+=scale*magnitude;step+=dt*Math.min(1,magnitude)*9;bob=reducedMotion?0:.024*Math.sin(step);
      const stride=Math.floor(step/Math.PI);
      if(stride!==lastStep && audio()){
        footSound??=new Audio(footstep);footSound.volume=.19;footSound.playbackRate=stride%2?.95:1.08;
        footSound.currentTime=0;footSound.play().catch(()=>{});
      }
      lastStep=stride;
    }else bob=0;
    moveCast(dt);proximity();
    const desired=speaking>=0?1:0;
    focus=reducedMotion?desired:focus+(desired-focus)*(1-Math.exp(-4.8*dt));
    if(Math.abs(desired-focus)<.008)focus=desired;
    if(speaking>=0 && chat==="ask"){replyTime+=dt;if(replyTime>=phrasing["driver-question"].length/14){chat="reply";say(passengers[speaking],"brief");updatePrompt();}}
    draw();
    if(destination||keys.size||axis.x||axis.z||pad.x||pad.z||focus!==desired||chat==="ask" && speaking>=0)frame=requestAnimationFrame(tick);
    else if(!reducedMotion)idleTimer=setTimeout(()=>{if(!disposed && !document.hidden)frame=requestAnimationFrame(tick);},90);
  }
  function controller(pad,accept,backPressed,soloPressed){
    const x=Number(!!pad.buttons[15]?.pressed)-Number(!!pad.buttons[14]?.pressed)||pad.axes[0]||0;
    const z=Number(!!pad.buttons[13]?.pressed)-Number(!!pad.buttons[12]?.pressed)||pad.axes[1]||0;
    padX=Math.abs(x)>.22?x:0;padZ=Math.abs(z)>.22?z:0;
    if(!gamepadActive && (accept || backPressed || soloPressed || padX || padZ)){gamepadActive=true;tip();screen.closest("#ui-root")?.classList.add("controller-nav");}
    if(soloPressed){onSolo();return;}
    if(backPressed){onExit(back);return;}
    if(pad.buttons[2]?.pressed && speaking>=0)ask();
    if(accept)interact();
    if(disposed)return;
    if(padX||padZ)wake();
  }
  people.forEach((button,i)=>listen(button,"click",()=>approach(i)));
  listen(talk,"click",e=>{e.stopPropagation();interact();});
  listen(away,"click",stepBack);
  listen(question,"click",ask);
  listen(screen.querySelector('[data-walk="back"]'),"click",e=>{e.stopPropagation();onExit(back);});
  listen(screen.querySelector('[data-walk="replay"]'),"click",replay);
  listen(window,"keydown",e=>{
    if(e.code==="KeyQ" && speaking>=0){e.preventDefault();if(!e.repeat)ask();return;}
    if(e.code==="ShiftLeft" || e.code==="ShiftRight"){keys.add(e.code);return;}
    if(movement.has(e.code)){
      e.preventDefault();e.stopPropagation();gamepadActive=false;tip();keys.add(e.code);wake();
    }else if(e.code==="KeyE" || (e.code==="Enter" && document.activeElement===screen)){
      e.preventDefault();e.stopPropagation();if(!e.repeat)interact();
    }
  },{capture:true});
  listen(window,"keyup",e=>{if(keys.delete(e.code))wake();},{capture:true});
  function clearInput(){keys.clear();padX=padZ=0;clearStick();}
  function clearStick(){axis.x=axis.z=0;stickId=null;stick.style.setProperty("--dx","0px");stick.style.setProperty("--dy","0px");}
  listen(window,"blur",clearInput);
  listen(document,"visibilitychange",()=>{clearInput();if(document.hidden){clearTimeout(idleTimer);cancelAnimationFrame(frame);frame=0;}else wake();});
  function drag(e){
    if(e.pointerId!==stickId)return;
    const box=stick.getBoundingClientRect(), radius=box.width*.38;
    const dx=(e.clientX-box.left-box.width*.5)/radius,dz=(e.clientY-box.top-box.height*.5)/radius;
    const len=Math.max(1,Math.hypot(dx,dz));axis.x=dx/len;axis.z=dz/len;
    stick.style.setProperty("--dx",axis.x*radius*.66+"px");stick.style.setProperty("--dy",axis.z*radius*.66+"px");wake();
  }
  // Ground clicks unproject onto the same floor used by the camera and cast.
  listen(room,"click",event=>{
    const box=screen.getBoundingClientRect(),x=event.clientX-box.left,y=event.clientY-box.top;
    if(y<=lensHorizon+4)return;
    const distance=(1.63+bob+focus*.06)*lensFocal/(y-lensHorizon);
    const z=bound(lensZ-distance,1.55,homeZ+.15);
    if(speaking>=0){onSpeak(null);speaking=-1;chat="";updatePrompt();}
    destination={x:bound(lensX+(x-principalX)*distance/lensFocal,-4.3*span,4.3*span),z,person:-1};
    wake();
  });
  listen(stick,"pointerdown",e=>{stickId=e.pointerId;stick.setPointerCapture(stickId);drag(e);});
  listen(stick,"pointermove",drag);listen(stick,"lostpointercapture",clearStick);
  const observer=new ResizeObserver(resize);observer.observe(screen);
  listen(wall,"load",draw);
  const previous=passengers.findIndex(p=>p.id===returning?.id);
  if(previous>=0){camera.x=bays[previous].x;camera.z=bays[previous].z+2.32;nearest=speaking=previous;}
  tip();updatePrompt();resize();screen.focus({preventScroll:true});wake();
  return {controller,disconnect(){padX=padZ=0;if(gamepadActive){gamepadActive=false;tip();}},close(){
    disposed=true;clearTimeout(idleTimer);cancelAnimationFrame(frame);events.abort();observer.disconnect();footSound?.pause();clearInput();
  }};
}
