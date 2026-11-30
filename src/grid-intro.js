const filmURL=new URL("./cinematic/grid-start.mp4",import.meta.url).href;
const posterURL=new URL("./cinematic/grid-meet.webp",import.meta.url).href;

export function playGridIntro(layer,audioEnabled,onFinish,onPlaying) {
  const screen=document.createElement("section");
  screen.className="grid-intro screen";
  screen.setAttribute("aria-label","Starting grid cinematic");
  screen.innerHTML='<video playsinline preload="auto" aria-label="At the night meet, the starter raises the checkered flag"></video><button type="button" class="skip-film primary" data-action="skip-intro">Skip intro <span aria-hidden="true">↗</span></button>';
  layer.replaceChildren(screen);
  const video=screen.querySelector("video"),skip=screen.querySelector("button");
  video.poster=posterURL;
  video.muted=!audioEnabled;video.volume=.65;
  const events=new AbortController(), options={signal:events.signal};
  let timer=0,ended=false;
  function finish(launch=true){
    if(ended) return;
    ended=true;clearTimeout(timer);events.abort();
    video.pause();video.removeAttribute("src");video.load();
    const current=screen.isConnected;
    screen.remove();
    if(current && launch) onFinish();
  }
  function watchdog(){
    clearTimeout(timer);
    if(!document.hidden) timer=setTimeout(()=>finish(),2400);
  }
  function play(){
    if(ended || document.hidden) return;
    watchdog();
    video.play().catch(()=>{
      if(ended || document.hidden) return;
      if(video.muted){finish();return;}
      video.muted=true;video.play().catch(()=>{if(!ended && !document.hidden) finish();});
    });
  }
  for(const type of ["playing","timeupdate"]) video.addEventListener(type,watchdog,options);
  if(onPlaying) video.addEventListener("playing",onPlaying,{once:true,signal:events.signal});
  video.addEventListener("ended",()=>finish(),options);
  video.addEventListener("error",()=>finish(),options);
  skip.addEventListener("click",()=>finish(),options);
  window.addEventListener("keydown",e=>{
    if(!e.repeat && ["Escape","Enter"," "].includes(e.key)){
      e.preventDefault();e.stopImmediatePropagation();finish();
    }
  },{capture:true,signal:events.signal});
  document.addEventListener("visibilitychange",()=>{
    if(document.hidden){clearTimeout(timer);video.pause();}else play();
  },options);
  video.src=filmURL;
  skip.focus({preventScroll:true});
  play();
  return ()=>finish(false);
}
