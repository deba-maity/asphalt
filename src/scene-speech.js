import tracks from "./cinematic/scene-visemes.json" with {type:"json"};

// Jaw opening in radians, then upper lip lift, lower lip lift, protrusion
// and mouth-corner spread in metres. X is the relaxed shape between lines.
const poses={
  X:[0,0,0,0,0], A:[-.014,-.0016,.0019,.0006,-.0006],
  B:[.038,.0015,.0012,-.0006,.0024], C:[.115,.0012,-.0024,0,.0030],
  D:[.205,.0020,-.0048,-.0006,.0008], E:[.103,.0005,-.0015,.0038,-.0035],
  F:[.049,-.0006,.0018,.0055,-.0053], G:[.037,.0025,.0037,-.0008,.0003],
  H:[.091,.0014,-.0017,0,.0014],
};
export function sampleSpeech(line,seconds,out,timing){
  const track=tracks[line];
  if(!track || seconds<0)return false;
  const t=seconds*100;
  let lo=0,hi=track.length;
  while(lo+1<hi){const mid=(lo+hi)>>1;if(track[mid][0]<=t)lo=mid;else hi=mid;}
  const next=track[Math.min(lo+1,track.length-1)],a=poses[track[lo][1]],b=poses[next[1]];
  // Start forming the following phoneme up to 60 ms before its onset.
  const anticipation=Math.min(6,(next[0]-track[lo][0])*.62);
  let blend=anticipation?Math.max(0,Math.min(1,(t-next[0]+anticipation)/anticipation)):0;
  blend=blend*blend*(3-2*blend);
  if(timing){timing.from=track[lo][1];timing.to=next[1];timing.blend=blend;}
  for(let i=0;i<out.length;i++)out[i]=a[i]+(b[i]-a[i])*blend;
  return true;
}
