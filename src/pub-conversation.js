import {neighbor} from "./menu-gamepad.js";
import {passengers,passengerById,playVoice,warmVoice} from "./street-meet.js";
import words from "./cinematic/pub-lines.json" with {type:"json"};
import timings from "./cinematic/scene-visemes.json" with {type:"json"};

const options=[
  ["night","What brought you out tonight?"],["route","What’s your call for this run?"],
  ["invite","You riding with me?"],["later","Catch you at the line."]
];

export function pubConversation(screen,caption,signal,enabled,depart,acceptRide,vehicleKind){
  const touch=matchMedia("(pointer: coarse)").matches;
  const panel=document.createElement("div");panel.className="pub-controls";panel.hidden=true;
  const navigation=document.createElement("div"),choices=document.createElement("div"),names=document.createElement("div");
  navigation.className="pub-navigation";choices.className="pub-choices";names.className="pub-names";names.hidden=true;
  panel.append(navigation,names,choices);screen.append(panel);
  function button(parent,text,act){
    const b=document.createElement("button");b.type="button";b.textContent=text;b.onclick=act;parent.append(b);return b;
  }
  let pub,clip,line=null,queue=[],activePerson=null,after=null,lastNearest;
  let usingPad=false;
  const find=button(navigation,"Find crew",()=>{names.hidden=!names.hidden;find.setAttribute("aria-expanded",String(!names.hidden));});
  find.setAttribute("aria-expanded","false");
  const talk=button(navigation,"Talk",()=>greet(pub.talk()));
  button(navigation,vehicleKind==="bike"?"Walk to bike":"Walk to car",depart);
  for(const p of passengers)button(names,p.name,()=>{reset();names.hidden=true;find.setAttribute("aria-expanded","false");pub.visit(p.id);});
  for(const [key,label] of options){
    const b=button(choices,label,()=>reply(key));b.dataset.reply=key;
  }
  function reset(){
    clip?.pause();clip=null;line=null;queue=[];after=null;activePerson=null;caption.textContent="";choices.hidden=true;
    names.hidden=true;find.setAttribute("aria-expanded","false");lastNearest=undefined;
  }
  function next(){
    const entry=queue.shift();
    if(!entry){
      line=null;caption.textContent="";const action=after;after=null;action?.();return;
    }
    const [id,driver,text,onStart]=entry,start=pub.state.age,track=timings[id];
    onStart?.();
    const duration=Math.max(.70,track?.at(-1)?.[0]/100||2.30);
    line={id,driver,start,end:start+duration+.12};
    caption.textContent=(driver?"Driver":activePerson.name)+" · "+text;clip=playVoice(id,enabled(),clip);
    if(enabled() && queue.length)warmVoice(queue[0][0]);
  }
  function say(entries,action){clip?.pause();queue=entries;after=action;next();}
  function greet(id){
    if(!id)return;activePerson=passengerById(id);choices.hidden=false;names.hidden=true;find.setAttribute("aria-expanded","false");
    say([["driver-hello",true,words["driver-hello"]],[id+"-hello",false,words[id+"-hello"]]]);
  }
  function reply(key){
    if(!activePerson)return;
    const p=activePerson;
    if(key==="night")say([["driver-night",true,words["driver-night"]],[p.id+"-pub",false,words[p.id+"-pub"]]]);
    if(key==="route")say([["driver-question",true,options[1][1]],[p.id+"-yard-brief",false,p.brief]]);
    if(key==="invite")say([["driver-invite",true,options[2][1]],[p.id+"-stakes",false,words[p.id+"-stakes"],()=>acceptRide(p)],["driver-deal",true,words["driver-deal"]]],()=>depart());
    if(key==="later")say([["driver-later",true,words["driver-later"]]],()=>{pub.leave();reset();});
  }
  window.addEventListener("keydown",event=>{
    if(panel.hidden||event.repeat||event.code!=="KeyE")return;
    event.preventDefault();event.stopImmediatePropagation();if(!pub.state.partner)greet(pub.talk());
  },{signal,capture:true});
  for(const name of ["pointerdown","keydown"])screen.addEventListener(name,()=>{usingPad=false;},{signal});
  function controller(accept,back,solo,direction,findCrew){
    if(accept || back || solo || direction || findCrew)usingPad=true;
    if(solo){depart();return;}
    if(findCrew){find.click();if(!names.hidden)names.firstElementChild.focus({preventScroll:true});return;}
    if(back){
      if(!names.hidden){find.click();find.focus({preventScroll:true});}
      else if(activePerson){pub.leave();reset();}
      return;
    }
    const list=!names.hidden?names:activePerson?choices:null;
    if(list){
      const buttons=[...list.querySelectorAll("button")],current=buttons.includes(document.activeElement)?document.activeElement:buttons[0];
      if(direction)(neighbor(current,buttons,direction)||current).focus({preventScroll:true});
      else if(accept)current.click();
    }else if(accept && pub.nearest()){
      greet(pub.talk());choices.firstElementChild.focus({preventScroll:true});
    }
  }
  function tick(input,dt){
    const arrived=pub.move(input,dt);
    if(activePerson && !pub.state.partner)reset();
    if(arrived && !activePerson)greet(arrived);
    if(line && pub.state.age>=line.end)next();
    if(panel.hidden)return;
    const nearest=pub.nearest();
    if(nearest!==lastNearest || !!activePerson!==talk.hidden){
      talk.textContent=nearest?"Talk to "+passengerById(nearest).name:"Talk";talk.disabled=!nearest;talk.hidden=!!activePerson;lastNearest=nearest;
    }
    const person=activePerson?.id||"",destination=pub.destination||"";
    if(panel.dataset.person!==person)panel.dataset.person=person;
    if(panel.dataset.walkingTo!==destination)panel.dataset.walkingTo=destination;
    if(!line && !activePerson){
      const controls=usingPad?"Left stick to walk · Right stick to look · X to find crew":
        touch?"Drag to walk · Two fingers to look · Tap a guest":"WASD to walk · Right-drag to look · Click a guest";
      const talkHint=usingPad?"A · Talk to ":touch?"Tap to talk to ":"E · Talk to ";
      const hint=pub.destination?"Walking to "+passengerById(pub.destination).name:nearest?talkHint+passengerById(nearest).name:controls;
      if(caption.textContent!==hint)caption.textContent=hint;
    }
  }
  return {open(walker){pub=walker;reset();panel.hidden=false;},close(){reset();panel.hidden=true;},
    get shown(){return !panel.hidden;},get choosing(){return !names.hidden || !!activePerson;},get line(){return line;},tick,controller,
    padMoved(){usingPad=true;},
    paused(on){if(on){clip?.pause();pub?.settle();}else if(enabled() && clip && !clip.ended)clip.play().catch(()=>{});}};
}
