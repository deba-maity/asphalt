import { playCrewTake } from "./crew-take.js";
import { playVoice } from "./street-meet.js";

const pitFrame = name => new URL(`./cinematic/pit-${name}.webp`,import.meta.url).href;
const pitFrames=Object.fromEntries(["car","bike","heavy","monster"].map(kind=>
  [kind,["out","check","go"].map(beat=>pitFrame(kind+"-"+beat))]));
const pitKind=kind=>Object.hasOwn(pitFrames,kind)?kind:"car";
const kissPhoto=kind=>pitFrame(kind==="bike"?"bike-kiss":"mirror");
const kissLines={mira:"For luck. Go!",vega:"Keep it hot.",hana:"Go, handsome.",sable:"Catch that flag.",jules:"Save me a seat.",noor:"Ride like that."};
function preloadPhotos(urls){
  for(const url of urls){const image=new Image();image.fetchPriority="low";image.src=url;}
}
export function warmFinish(partner) { preloadPhotos([partner.portrait]); }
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
      caption.textContent=goodbye?kissLines[passenger.id]:line;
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

export function afterTheFlag(layer,{partner,won,reducedMotion,audio,done}) {
  const sheet=layer.querySelector(".finish-page"), panel=document.createElement("section");
  panel.className="screen after-drive";panel.setAttribute("aria-label","After the race");
  panel.innerHTML='<img class="after-photo" alt=""><video class="after-photo" playsinline hidden></video><div class="after-shade"></div><header class="after-top"><span>Back at Mercer Yard</span><button type="button" class="back after-skip">Back to results</button></header><div class="after-dialog"><small></small><p aria-live="polite"></p><button type="button" class="primary after-yes">Keep talking</button></div>';
  sheet.hidden=true;sheet.inert=true;layer.append(panel);
  const image=panel.querySelector("img"),video=panel.querySelector("video"),place=panel.querySelector(".after-top span"),
    name=panel.querySelector(".after-dialog small"),line=panel.querySelector(".after-dialog p"),
    yes=panel.querySelector(".after-yes"),skip=panel.querySelector(".after-skip");
  const events=new AbortController(), opts={signal:events.signal};
  let stage="result",closed=false,take=null,voice=null;
  function speak(cue,finished) {
    take?.close();
    image.src=partner.portrait;image.alt=partner.name+" back at the yard after the race";
    name.textContent=partner.name;line.textContent=partner[cue];
    take=playCrewTake(video,partner,cue,{audio,reducedMotion,done:finished});
  }
  function invite(){
    if(closed || stage!=="result")return;
    stage="invite";yes.textContent="Join her at Lou’s →";speak("invite");
  }
  function atTable() {
    if(closed || stage==="coffee")return;
    stage="coffee";image.src=new URL("./cinematic/diner-booth.webp",import.meta.url).href;image.alt="Two coffees and a set of pace notes on a diner table.";
    place.textContent="Lou’s Diner";name.textContent=partner.name;line.textContent=partner.coffee;
    voice=playVoice(partner.id+"-yard-coffee",audio(),voice);
    yes.hidden=false;yes.textContent="Finish conversation";
  }
  function go(){
    if(stage==="result"){invite();return;}
    if(stage==="coffee"){close();return;}
    if(stage!=="invite")return;
    take?.close();take=null;stage="walk";yes.hidden=true;
    image.src=new URL("./cinematic/diner-outside.webp",import.meta.url).href;image.alt="A neighborhood diner with an open door and lights in the windows.";
    place.textContent="A block from the yard";name.textContent="";line.textContent="";skip.focus({preventScroll:true});
    if(reducedMotion){atTable();return;}
    video.src=new URL(`./cinematic/after-yard/${partner.id}.mp4`,import.meta.url).href;
    video.muted=!audio();video.volume=.62;video.hidden=false;
    video.addEventListener("timeupdate",()=>{if(stage==="walk" && video.currentTime>=4.25)atTable();},opts);
    video.addEventListener("ended",atTable,opts);
    const fallback=()=>{video.hidden=true;atTable();};
    video.addEventListener("error",fallback,opts);video.play().catch(fallback);
  }
  function close(restore=true){
    if(closed)return;closed=true;events.abort();take?.close();voice?.pause();video.pause();video.removeAttribute("src");video.load();panel.remove();
    sheet.inert=false;sheet.hidden=false;
    if(restore){sheet.querySelector('[data-action="debrief"]')?.focus({preventScroll:true});done();}
  }
  yes.addEventListener("click",go,opts);skip.addEventListener("click",()=>close(),opts);
  window.addEventListener("keydown",e=>{if(e.key==="Escape"){e.preventDefault();e.stopImmediatePropagation();close();}},{...opts,capture:true});
  document.addEventListener("visibilitychange",()=>{
    if(stage!=="walk" && stage!=="coffee")return;
    if(document.hidden){video.pause();voice?.pause();}
    else {if(!video.hidden && !video.ended)video.play().catch(()=>{});if(voice&&!voice.ended&&audio())voice.play().catch(()=>{});}
  },opts);
  speak(won?"win":"loss",invite);skip.focus({preventScroll:true});
  return {close:()=>close(false)};
}
