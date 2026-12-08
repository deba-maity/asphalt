import { gridPhoto } from "./street-meet.js";

const gridSources=[
  ['video/mp4; codecs="avc1.64001f, mp4a.40.2"',new URL("./cinematic/grid-start.mp4",import.meta.url).href],
  ['video/webm; codecs="vp9, opus"',new URL("./cinematic/grid-start.webm",import.meta.url).href],
];

const compactFilms = [
  [gridSources[0][0],new URL("./cinematic/grid-start-mobile.mp4",import.meta.url).href],
  [gridSources[1][0],new URL("./cinematic/grid-start-mobile.webm",import.meta.url).href],
];

export function playGridIntro(layer,audioEnabled,onFinish,onPlaying,passenger = null) {
  const screen=document.createElement("section");
  screen.className="grid-intro screen";
  screen.dataset.chapter="flag";
  screen.setAttribute("aria-label","Starting grid cinematic");
  screen.innerHTML='<video playsinline preload="auto" aria-label="At the night meet, the starter raises the checkered flag"></video><footer class="film-controls"><button type="button" class="skip-film primary" data-action="skip-intro">Skip intro <span aria-hidden="true">↗</span></button></footer>';
  layer.replaceChildren(screen);
  const video=screen.querySelector("video"),skip=screen.querySelector("button");
  video.poster=gridPhoto;
  const footer = screen.querySelector("footer");
  if (passenger) {
    const card = document.createElement("aside");
    card.className = "grid-passenger";
    const image = new Image(56, 66);
    image.src = passenger.portrait; image.alt = "";
    const text = document.createElement("div");
    const name = document.createElement("small");
    name.textContent = passenger.name + " · In your corner";
    const quote = document.createElement("strong");
    quote.textContent = "“" + passenger.ride + "”";
    text.append(name, quote); card.append(image, text); footer.prepend(card);
  }
  video.muted=!audioEnabled;video.volume=.65;
  const events=new AbortController(), options={signal:events.signal};
  const compact = document.documentElement.dataset.quality === "battery";
  const sources = (compact ? compactFilms : gridSources).filter(([type])=>video.canPlayType(type));
  let timer=0,ended=false,attempt=0,storyboard=false,bufferedEnd=0,playhead=0;
  function finish(launch=true){
    if(ended) return;
    ended=true;clearTimeout(timer);events.abort();
    video.pause();video.removeAttribute("src");video.load();
    const current=screen.isConnected;
    screen.remove();
    if(current && launch) onFinish();
  }
  function holdPoster(){
    if (ended) return;
    clearTimeout(timer);
    if (!storyboard) {
      storyboard=true;
      video.pause();video.removeAttribute("src");video.load();
    }
    if (document.hidden) return;
    timer=setTimeout(()=>finish(),2800);
  }
  function watchdog(){
    clearTimeout(timer);
    if(!document.hidden && !storyboard) {
      const loading=video.readyState<HTMLMediaElement.HAVE_FUTURE_DATA;
      timer=setTimeout(()=>attempt<sources.length ? chooseSource() : holdPoster(),loading?12000:6500);
    }
  }
  function chooseSource(){
    if(ended || storyboard)return;
    const source=sources[attempt++];
    if(!source){if(!storyboard)holdPoster();return;}
    bufferedEnd=0;playhead=0;video.src=source[1];play();
  }
  function play(){
    if(ended || document.hidden) return;
    const current=attempt;
    watchdog();
    video.play().catch(error=>{
      if(ended || document.hidden || current!==attempt)return;
      if(error.name==="NotAllowedError" && !video.muted){
        video.muted=true;play();return;
      }
      chooseSource();
    });
  }
  for(const type of ["loadedmetadata","loadeddata"]) video.addEventListener(type,()=>{if(!storyboard)watchdog();},options);
  video.addEventListener("timeupdate",()=>{
    // Some decoders continue to issue time updates at the same stalled frame.
    if (!storyboard && video.currentTime > playhead + .03) {
      playhead=video.currentTime;watchdog();
    }
  },options);
  video.addEventListener("progress",()=>{
    if (storyboard || !video.buffered.length) return;
    const end=video.buffered.end(video.buffered.length-1);
    if (end>bufferedEnd+.02) {bufferedEnd=end;watchdog();}
  },options);
  if(onPlaying) video.addEventListener("playing",onPlaying,{once:true,signal:events.signal});
  video.addEventListener("ended",()=>finish(),options);
  video.addEventListener("error",()=>{if(video.error)chooseSource();},options);
  skip.addEventListener("click",()=>finish(),options);
  window.addEventListener("keydown",e=>{
    if(!e.repeat && ["Escape","Enter"," "].includes(e.key)){
      e.preventDefault();e.stopImmediatePropagation();finish();
    }
  },{capture:true,signal:events.signal});
  document.addEventListener("visibilitychange",()=>{
    if(document.hidden){clearTimeout(timer);video.pause();}else if(storyboard)holdPoster();else play();
  },options);
  skip.focus({preventScroll:true});
  chooseSource();
  return ()=>finish(false);
}
