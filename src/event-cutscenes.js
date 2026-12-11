import {playVoice,warmVoice} from "./street-meet.js";
import {kissFoley,pitReplyAt} from "./scene-foley.js";
import words from "./cinematic/pub-lines.json" with {type:"json"};

const pitFrame = name => new URL(`./cinematic/pit-${name}.webp`,import.meta.url).href;
const pitFrames=Object.fromEntries(["car","bike","heavy","monster"].map(kind=>
  [kind,["out","check","go"].map(beat=>pitFrame(kind+"-"+beat))]));
const pitKind=kind=>Object.hasOwn(pitFrames,kind)?kind:"car";
const kissPhoto=kind=>pitFrame(kind==="bike"?"bike-kiss":"mirror");

function preloadPhotos(urls){
  for(const url of urls){const image=new Image();image.fetchPriority="low";image.src=url;}
}
const pitScripts = {
  latch:[["driver-latch","The door won’t latch."],["crew-latch","Lift. Then slam."],["driver-latched","There it is!"]],
  brakes:[["driver-brake","Pedal’s gone soft."],["crew-brake","Try it now."],["driver-go","We’re good. Go!"]],
  forks:[["driver-bike","That front end chatters."],["crew-bike","Fork’s set. Feel it?"],["driver-silk","Smooth as silk."]],
  lever:[["driver-lever","Lever’s hitting the bar."],["crew-lever","Give it a squeeze."],["driver-go","We’re good. Go!"]],
};

export function warmPit(kind,kiss) {
  if(kind==="bike")return;
  preloadPhotos(kiss?[...pitFrames[pitKind(kind)],kissPhoto(kind)]:pitFrames[pitKind(kind)]);
}

// Cut on simulation time. Pausing, skipping the film or changing frame rate
// never advances the actual service or delays the release back onto the track.
export function openPitScene(host, {live,vehicle,health,number,passenger,kiss,reducedMotion,audio}) {
  const bike=vehicle.kind==="bike", shots=pitFrames[pitKind(vehicle.kind)];
  const repair=health<65 || number%2===0;
  const script=pitScripts[bike ? (repair?"lever":"forks") : (repair?"brakes":"latch")];
  const panel=document.createElement("div");panel.className="pit-scene";panel.dataset.fleet=pitKind(vehicle.kind);
  if(live)host.dataset.live="bike";
  panel.innerHTML=(live?"":'<img alt="">')+'<div class="pit-caption"><small></small><p></p></div><button type="button" data-action="skip-pit-scene">Skip scene</button>';
  host.prepend(panel);
  const image=panel.querySelector("img"),speaker=panel.querySelector("small"),caption=panel.querySelector("p");
  const contact=kiss && passenger?kissFoley(true):null;
  if(audio()){warmVoice(script[1][0]);warmVoice(contact?passenger.id+"-kiss":script[2][0]);}
  let previous=-1,clip=null,motion=null,reply=false;
  return {
    update(seconds) {
      const age=5-seconds;
      contact?.sync(age,audio());
      if(contact && age>=pitReplyAt && !reply){
        reply=true;speaker.textContent=passenger.name;caption.textContent=words[passenger.id+"-kiss"];
        clip=playVoice(passenger.id+"-kiss",audio(),clip);
      }
      const beat=seconds>3.33?0:seconds>1.62?1:2;
      if(previous===beat)return;previous=beat;
      const goodbye=beat===2 && kiss && passenger;
      const [stem,line]=script[beat];
      panel.dataset.beat=String(beat);
      if(image)image.src=goodbye ? kissPhoto(vehicle.kind) : shots[beat];
      if(image)image.alt=goodbye ? "The co-driver leans in for a quick kiss before the restart." :
        [bike?"The rider steps off the bike.":"The driver steps out of the car.","The mechanic checks the vehicle.",bike?"The rider returns to the saddle.":"The driver gets back in and the mechanic closes the door."][beat];
      if(!goodbye){
        speaker.textContent=beat===1?"Pit crew":bike?"Rider":"Driver";caption.textContent=line;
      }else if(!reply){
        speaker.textContent="";caption.textContent="";
      }
      motion?.cancel();
      if(image && !reducedMotion){
        const start=beat===1?"scale(1.075) translateX(-.7%)":"scale(1.025)";
        const end=beat===1?"scale(1.025) translateX(.3%)":"scale(1.07)";
        motion=image.animate([{transform:start},{transform:end}],{duration:1700,fill:"forwards",easing:"ease-out"});
      }
      if(!goodbye)clip=playVoice(stem,audio(),clip);
    },
    pause(paused) {
      if(paused){clip?.pause();motion?.pause();contact?.pause();}
      else {if(motion?.playState==="paused")motion.play();if(clip && !clip.ended && audio())clip.play().catch(()=>{});}
    },
    close() {clip?.pause();contact?.pause();motion?.cancel();live?.close();delete host.dataset.live;panel.remove();},
  };
}
