import { playCrewVoice } from "./street-meet.js";

// Use one media clock for the recorded voice and the facial performance.
// Reduced-motion players hear the same take over a stationary portrait.
export function playCrewTake(video, person, cue, {audio, reducedMotion, done = () => {}}) {
  let closed=false, completed=false, fallback=false, voice=null, timer=0, due=0, remaining=0, callback=null;
  const events=new AbortController(), opts={signal:events.signal};
  function schedule(ms, fn) {
    clearTimeout(timer);timer=0;callback=fn;remaining=ms;
    if(!document.hidden){due=performance.now()+ms;timer=setTimeout(fn,ms);}
  }
  function finish(){
    if(closed || completed)return;
    completed=true;clearTimeout(timer);callback=null;done();
  }
  function still(){
    if(closed || completed || fallback)return;
    fallback=true;video.pause();video.hidden=true;
    voice=playCrewVoice(person,cue,audio(),null);
    voice?.addEventListener("ended",finish,opts);
    schedule(Math.max(3200,person[cue].split(/\s+/).length*420),finish);
    voice?.addEventListener("loadedmetadata",()=>{if(Number.isFinite(voice.duration))schedule((voice.duration+.35)*1000,finish);},opts);
  }
  video.hidden=true;video.muted=!audio();video.volume=.78;
  if(reducedMotion)still();
  else {
    video.addEventListener("playing",()=>{
      if(fallback)return;
      clearTimeout(timer);timer=0;callback=null;video.hidden=false;
    },opts);
    video.addEventListener("ended",finish,opts);video.addEventListener("error",still,opts);
    video.src=new URL(`./cinematic/yard-talk/${person.id}-${cue}.mp4`,import.meta.url).href;
    schedule(3000,still);video.play().catch(still);
  }
  document.addEventListener("visibilitychange",()=>{
    if(closed || completed)return;
    if(document.hidden){
      if(timer){remaining=Math.max(0,due-performance.now());clearTimeout(timer);timer=0;}
      video.pause();voice?.pause();
    }else{
      if(callback)schedule(remaining,callback);
      if(fallback){if(voice && !voice.ended && audio())voice.play().catch(()=>{});}
      else if(!video.ended)video.play().catch(still);
    }
  },opts);
  return {close(){
    closed=true;events.abort();clearTimeout(timer);voice?.pause();video.pause();
    video.hidden=true;video.removeAttribute("src");video.load();
  }};
}
