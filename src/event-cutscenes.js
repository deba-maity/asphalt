import { playVoice } from "./street-meet.js";

const frame = name => new URL(`./cinematic/${name}.webp`,import.meta.url).href;
const pitFrames=Object.fromEntries(["car","bike","heavy","monster"].map(kind=>
  [kind,["out","check","go"].map(beat=>frame("pit-"+kind+"-"+beat))]));
const pitKind=kind=>Object.hasOwn(pitFrames,kind)?kind:"car";
const kissPhoto=kind=>frame(kind==="bike"?"pit-bike-kiss":"pit-mirror");
const tightScreen="(max-aspect-ratio: 4/5)";
function finishShots(bike){
  const base=bike?"after-bike-":"after-";
  const portrait=matchMedia(tightScreen).matches?"-portrait":"";
  return [frame(base+"curb"+portrait),frame(base+"key"),frame(base+"door"+portrait)];
}
const dialogue={
  mira:{invite:"Leave the keys. You’re coming upstairs with me.",key:"Come on, champ.",kiss:"For luck. Go!"},
  vega:{invite:"Hot engine. Cute driver. I’ve got a room key.",key:"Let it cool.",kiss:"Keep it hot."},
  hana:{invite:"One more shortcut. My door’s at the end.",key:"Follow me.",kiss:"Go, handsome."},
  sable:{invite:"My room has a better view. Coming?",key:"Wait till you see.",kiss:"Catch that flag."},
  jules:{invite:"I’ve paid for breakfast. Stay and earn it?",key:"Sleep in.",kiss:"Save me a seat."},
  noor:{invite:"Lose the helmet. I want to see that grin.",key:"There’s that grin.",kiss:"Ride like that."},
};
function preloadPhotos(urls){
  for(const url of urls){const image=new Image();image.fetchPriority="low";image.src=url;}
}
export function warmFinish(partner,vehicle) {
  preloadPhotos([frame("regroup-"+partner.id),frame("finish-"+partner.id),finishShots(vehicle.kind==="bike")[0]]);
}
const pitScripts = {
  latch:[["driver-latch","The door won’t latch."],["crew-latch","Lift. Then slam."],["driver-latched","There it is!"]],
  brakes:[["driver-brake","Pedal’s gone soft."],["crew-brake","Try it now."],["driver-go","We’re good. Go!"]],
  forks:[["driver-bike","That front end chatters."],["crew-bike","Fork’s set. Feel it?"],["driver-silk","Smooth as silk."]],
  lever:[["driver-lever","Lever’s hitting the bar."],["crew-lever","Give it a squeeze."],["driver-go","We’re good. Go!"]],
};

export function warmPit(kind,kiss) {
  preloadPhotos(kiss?[...pitFrames[pitKind(kind)],kissPhoto(kind)]:pitFrames[pitKind(kind)]);
}

// Cut on simulation time. Pausing, skipping the film or changing frame rate
// never advances the actual service or delays the release back onto the track.
export function openPitScene(host, {vehicle,health,number,passenger,kiss,reducedMotion,audio}) {
  const bike=vehicle.kind==="bike", shots=pitFrames[pitKind(vehicle.kind)];
  const repair=health<65 || number%2===0;
  const script=pitScripts[bike ? (repair?"lever":"forks") : (repair?"brakes":"latch")];
  const panel=document.createElement("div");panel.className="pit-scene";panel.dataset.fleet=pitKind(vehicle.kind);
  panel.innerHTML='<img alt=""><div class="pit-caption"><small></small><p></p></div><button type="button" data-action="skip-pit-scene">Skip scene</button>';
  host.prepend(panel);
  const image=panel.querySelector("img"),speaker=panel.querySelector("small"),caption=panel.querySelector("p");
  let previous=-1,clip=null,motion=null;
  return {
    update(seconds) {
      const beat=seconds>3.33?0:seconds>1.62?1:2;
      if(previous===beat)return;previous=beat;
      const goodbye=beat===2 && kiss && passenger;
      const [stem,line]=script[beat];
      panel.dataset.beat=String(beat);
      image.src=goodbye ? kissPhoto(vehicle.kind) : shots[beat];
      image.alt=goodbye ? "The co-driver leans in for a quick kiss before the restart." :
        [bike?"The rider steps off the bike.":"The driver steps out of the car.","The mechanic checks the vehicle.",bike?"The rider returns to the saddle.":"The driver gets back in and the mechanic closes the door."][beat];
      speaker.textContent=goodbye?passenger.name:beat===1?"Pit crew":bike?"Rider":"Driver";
      caption.textContent=goodbye?dialogue[passenger.id].kiss:line;
      motion?.cancel();
      if(!reducedMotion){
        const start=beat===1?"scale(1.075) translateX(-.7%)":"scale(1.025)";
        const end=beat===1?"scale(1.025) translateX(.3%)":"scale(1.07)";
        motion=image.animate([{transform:start},{transform:end}],{duration:1700,fill:"forwards",easing:"ease-out"});
      }
      clip=playVoice(goodbye?passenger.id+"-kiss":stem,audio(),clip);
    },
    pause(paused) {
      if(paused){clip?.pause();motion?.pause();}
      else {if(motion?.playState==="paused")motion.play();if(clip && !clip.ended && audio())clip.play().catch(()=>{});}
    },
    close() {clip?.pause();motion?.cancel();panel.remove();},
  };
}

// The partner makes an invitation. A separate affirmative choice plays the
// departure, while standings remain one action away throughout the sequence.
export function afterTheFlag(layer,{partner,won,dare,vehicle,reducedMotion,audio,done}) {
  const bike=vehicle.kind==="bike";
  let [curb,key,door]=finishShots(bike);
  const portrait=frame("finish-"+partner.id), lines=dialogue[partner.id];
  if(won)preloadPhotos([portrait]);
  const sheet=layer.querySelector(".finish-page");
  const panel=document.createElement("section");panel.className="screen after-drive";
  panel.setAttribute("aria-label","After the flag");
  panel.innerHTML='<img class="after-photo" alt=""><div class="after-shade"></div><div class="after-top"><span></span><button class="back after-skip" type="button">View results</button></div><div class="after-dialog"><small></small><p aria-live="polite"></p><div><button class="primary after-yes" hidden type="button"></button></div></div>';
  sheet.inert=true;sheet.hidden=true;layer.append(panel);
  const image=panel.querySelector("img"),speaker=panel.querySelector(".after-dialog small");
  const line=panel.querySelector(".after-dialog p"),yes=panel.querySelector(".after-yes"),skip=panel.querySelector(".after-skip");
  const location=panel.querySelector(".after-top span");
  const events=new AbortController(),options={signal:events.signal};
  let timer=0,started=0,remaining=0,pending=null,clip=null,motion=null,closed=false;
  function stopClock(){clearTimeout(timer);if(timer){remaining=Math.max(0,remaining-(performance.now()-started));timer=0;}}
  function runClock(){
    if(!pending || document.hidden || closed || timer)return;
    started=performance.now();timer=setTimeout(()=>{timer=0;const next=pending;pending=null;next();},remaining);
  }
  function nextIn(ms,callback){stopClock();remaining=ms;pending=callback;runClock();}
  function shot(stage,place,photo,alt,by,words,stem) {
    panel.dataset.shot=stage;
    image.src=photo;image.alt=alt;location.textContent=place;speaker.textContent=by;
    line.textContent=words;clip=playVoice(stem,audio(),clip);
    motion?.cancel();
    if(!reducedMotion)motion=image.animate([{transform:"scale(1.015)"},{transform:"scale(1.06)"}],{duration:5000,fill:"forwards",easing:"ease-out"});
  }
  function close(restore=true){
    if(closed)return;closed=true;clearTimeout(timer);events.abort();clip?.pause();motion?.cancel();panel.remove();
    sheet.inert=false;sheet.hidden=false;
    if(restore){sheet.querySelector('[data-action="rematch"]')?.focus({preventScroll:true});done();}
  }
  function invitation(){
    shot("invite","After hours",portrait,"Your co-driver waits for you after the race.",partner.name,lines.invite,partner.id+"-invite");
    preloadPhotos([key,door]);
    yes.textContent="Go with "+partner.name+" →";yes.hidden=false;yes.focus({preventScroll:true});
  }
  function leaveTogether(){
    if(panel.dataset.shot!=="invite")return;
    yes.hidden=true;skip.focus({preventScroll:true});
    shot("key","After hours",key,"She drops the room key into your gloved hand.",partner.name,lines.key,partner.id+"-key");
    nextIn(1850,()=>{
      const arrival = bike ? "The two of you carry your helmets into the hotel." : "The two of you walk into the hotel together.";
      const narration = bike ? "Helmets in hand, you follow "+partner.name+" inside." : partner.name+" holds the door. The engine ticks as it cools.";
      shot("door","Hotel entrance",door,arrival,dare ? partner.name : "",dare?.line ?? narration,
        dare ? partner.id+"-dare-"+dare.state : null);
      nextIn(dare ? 4700 : 3000,()=>close());
    });
  }
  yes.addEventListener("click",leaveTogether,options);
  skip.addEventListener("click",()=>close(),options);
  window.addEventListener("keydown",e=>{if(e.code==="Escape"){e.preventDefault();e.stopImmediatePropagation();close();}},{...options,capture:true});
  document.addEventListener("visibilitychange",()=>{
    if(document.hidden){stopClock();clip?.pause();motion?.pause();}
    else {runClock();if(motion?.playState==="paused")motion.play();if(clip && !clip.ended && audio())clip.play().catch(()=>{});}
  },options);
  const framing=matchMedia(tightScreen);
  framing.addEventListener("change",()=>{
    [curb,key,door]=finishShots(bike);
    if(won && panel.dataset.shot==="flag")image.src=curb;
    if(panel.dataset.shot==="door")image.src=door;
  },options);
  const fallback=won?curb:frame("regroup-"+partner.id);
  shot("flag",won?"Winner’s circle":"Back in the paddock",fallback,
    won?"Your co-driver meets you after the finish.":partner.name+" talking to you in the garage after the race.",partner.name,partner[won?"win":"loss"],partner.id+(won?"-win":"-loss"));
  // End the first line before the next voice starts, including the longer
  // reading on Vega's win. Audio-off players get the same time for the caption.
  nextIn(won?3900:3450,won?invitation:()=>close());
  skip.focus({preventScroll:true});
  return {close:()=>close(false)};
}
