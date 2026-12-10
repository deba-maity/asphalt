const duet=new URL("./cinematic/mercer-duet.bin",import.meta.url).href;
const conversation=new URL("./cinematic/mercer-conversation.bin",import.meta.url).href;
const highFive=new URL("./cinematic/mercer-high-five.bin",import.meta.url).href;
const promenade=new URL("./cinematic/mercer-promenade.bin",import.meta.url).href;
const cached=new Map();

function loadPair(url,channels,loop=false){
  if(!cached.has(url))cached.set(url,fetch(url).then(async response=>{
    if(!response.ok)throw new Error("Missing street performance: "+response.status);
    const values=new Int16Array(await response.arrayBuffer()),frames=values.length/(channels*2);
    if(!Number.isInteger(frames) || frames<2)throw new Error("Incomplete street performance");
    return (role,time,out)=>{
      const clock=Math.max(0,time*24),cycle=frames-24;
      const phase=loop?clock%cycle:Math.min(clock,frames-1);
      const frame=Math.floor(phase),fraction=phase-frame;
      const a=(frame*2+role)*channels,b=(Math.min(frames-1,frame+1)*2+role)*channels;
      const fade=loop && clock>=cycle && phase<24?1-phase/24:0;
      const tail=((cycle+frame)*2+role)*channels;
      for(let i=0;i<channels;i++){
        const sample=values[a+i]+(values[b+i]-values[a+i])*fraction;
        out[i]=(fade?sample+(values[tail+i]-sample)*fade:sample)*.001;
      }
    };
  }).catch(error=>{cached.delete(url);throw error;}));
  return cached.get(url);
}

export const loadDuet=()=>loadPair(duet,37,true);
export async function loadStreetPerformances(opening){
  const [talk,greeting,promenadeWalk]=await Promise.all([
    opening?loadPair(conversation,40):null,
    opening?null:loadPair(highFive,40),
    opening?null:loadPair(promenade,40),
  ]);
  return {talk,greeting,promenadeWalk};
}
