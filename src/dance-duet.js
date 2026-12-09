const url=new URL("./cinematic/mercer-duet.bin",import.meta.url).href;
const channels=37,framesPerSecond=24;
let request;

export function loadDuet(){
  if(!request)request=fetch(url).then(async response=>{
    if(!response.ok)throw new Error("Could not load the Mercer Yard dancers");
    const values=new Int16Array(await response.arrayBuffer());
    const frames=values.length/(channels*2);
    if(!Number.isInteger(frames) || frames<2)throw new Error("Incomplete dance take");
    return function sample(role,time,out){
      const blendFrames=24;
      const phase=Math.max(0,time*framesPerSecond)%(frames-blendFrames);
      const frame=Math.floor(phase),fraction=phase-frame;
      const a=(frame*2+role)*channels,b=(Math.min(frames-1,frame+1)*2+role)*channels;
      for(let i=0;i<channels;i++)out[i]=(values[a+i]+(values[b+i]-values[a+i])*fraction)*.001;
      if(time*framesPerSecond>=frames-blendFrames && frame<blendFrames){
        const tail=((frames-blendFrames+frame)*2+role)*channels,blend=phase/blendFrames;
        for(let i=0;i<channels;i++)out[i]=values[tail+i]*.001*(1-blend)+out[i]*blend;
      }
    };
  }).catch(error=>{request=null;throw error;});
  return request;
}
