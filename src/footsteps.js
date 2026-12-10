const sole=new URL("./cinematic/paddock-step.mp3",import.meta.url).href;

export function shoeSounds(){
  const heard=new WeakMap(),clips=[];
  let index=0;
  function sync(performer,enabled,volume){
    const step=performer?.footfall;if(!step)return;
    const previous=heard.get(performer);heard.set(performer,step.count);
    if(previous==null || step.count===previous || !enabled || document.hidden || !performer.root.visible)return;
    const which=index++%3;
    const clip=clips[which]??=new Audio(sole);
    clip.currentTime=0;clip.volume=volume*Math.min(1,.60+step.pace*.21);
    clip.playbackRate=(step.side==="L"?.95:1.04)+.033*Math.sin(step.count*2.74);
    clip.play().catch(()=>{});
  }
  return {sync,pause(){for(const clip of clips)clip?.pause();}};
}
