import {bankFilmSeconds} from "./getaway-timeline.js";
import {PreloadedSceneClip} from "./preloaded-scene-clip.js";

const wide=new URL("./cinematic/meridian-bank.mp4",import.meta.url).href;
const portrait=new URL("./cinematic/meridian-bank-portrait.mp4",import.meta.url).href;

// This fixed shot sequence comes from bank-interior.js. Use the compositor
// on integrated graphics while WebGL prepares the playable getaway vehicle.
export class BankFilm extends PreloadedSceneClip {
  reserve(game){
    const source=innerHeight>innerWidth?portrait:wide;
    return this.reserveSource(game.reducedMotion || game.qualityMode==="quality"?null:source);
  }
  start(){
    if(!this.ready)return false;
    this.lastMove=performance.now();this.stamp=-1;this.cutWait=null;
    return true;
  }
  show(container,audible){
    if(!this.ready)return false;
    const video=this.video;
    if(!video.isConnected){container.prepend(video);this.lastMove=performance.now();this.stamp=-1;}
    video.hidden=false;video.muted=!audible || !!this.autoplayMuted;video.volume=.86;
    if(video.paused && !video.ended && !this.playing && !document.hidden){
      const attempt=video.play();
      this.playing=attempt;
      attempt.catch(error=>{
        if(this.playing===attempt && error.name==="NotAllowedError")this.autoplayMuted=true;
      }).finally(()=>{if(this.playing===attempt)this.playing=null;});
    }
    return true;
  }
  advance(age,garageReady=true){
    const video=this.video,now=performance.now();
    if(document.hidden)return 0;
    if(video.error || !video.isConnected && now-this.lastMove>1200)return null;
    if(!video.isConnected)return 0;
    if(video.ended || video.currentTime>=bankFilmSeconds-.0001){
      // Keep the last decoded frame above the garage during a late GPU
      // upload. A missing garage asset must still let the getaway proceed.
      this.cutWait??=now;
      if(!garageReady && now-this.cutWait<1200)return Math.max(0,bankFilmSeconds-.001-age);
      return Math.max(0,bankFilmSeconds-age)+.0001;
    }
    if(this.stamp!==video.currentTime){this.stamp=video.currentTime;this.lastMove=now;}
    if(now-this.lastMove>1200)return null;
    return Math.max(0,video.currentTime-age);
  }
  release(){
    super.release();this.autoplayMuted=false;this.playing=null;
  }
}
