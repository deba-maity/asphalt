// A fixed shot can play from a complete local blob while WebGL builds the
// interactive set. Keep this buffer separate from saved player progress.
export class PreloadedSceneClip {
  constructor(){
    this.video=document.createElement("video");
    this.video.playsInline=true;this.video.preload="auto";this.video.hidden=true;
    this.video.setAttribute("aria-hidden","true");
  }
  reserveSource(source){
    if(!source || navigator.connection?.saveData || /^(slow-2g|2g|3g)$/.test(navigator.connection?.effectiveType) ||
       !this.video.canPlayType('video/mp4; codecs="avc1.640020"')){
      this.release();return false;
    }
    if(source===this.failedSource)return false;
    if(source===this.source)return true;
    this.release();this.source=source;
    const request=this.request=new AbortController();
    fetch(source,{cache:"force-cache",signal:request.signal}).then(async response=>{
      if(!response.ok)throw Error("Scene unavailable");
      const blob=await response.blob();
      if(request.signal.aborted)return;
      this.objectURL=URL.createObjectURL(blob);
      this.video.src=this.objectURL;this.video.load();
    }).catch(()=>{
      if(this.request!==request)return;
      this.release();this.failedSource=source;
    });
    return true;
  }
  get ready(){return !!this.objectURL && !this.video.error && this.video.readyState>=2;}
  release(){
    this.request?.abort();this.request=null;this.source=null;this.failedSource=null;
    this.video.pause();this.video.hidden=true;this.video.remove();
    if(this.video.hasAttribute("src")){this.video.removeAttribute("src");this.video.load();}
    if(this.objectURL)URL.revokeObjectURL(this.objectURL);
    this.objectURL=null;
  }
}
