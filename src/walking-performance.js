import {MathUtils,Vector3} from "three";
import gaits from "./cinematic/street-gaits.json" with {type:"json"};

const {lerp,smoothstep:smooth,euclideanModulo:wrap,clamp}=MathUtils;
const companions=new Set(["mira","hana","jules","noor","vega","sable","partner","lookout"]);
const count=gaits.walk.frames[0].length;
function read(take,phase,out){
  const f=wrap(phase,1)*(take.frames.length-1),idx=Math.floor(f),a=take.frames[idx],b=take.frames[idx+1]??a;
  for(let i=0;i<count;i++)out[i]=lerp(a[i],b[i],f-idx)*.001;
}

export function walkingPerformance(role){
  const regular=companions.has(role)?gaits.companion:gaits.walk;
  const signature=[...role].reduce((n,c)=>(n*31+c.charCodeAt(0))%251,1)/251;
  const pose=new Float32Array(count),other=new Float32Array(count);
  const from=new Vector3(),here=new Vector3();
  let time=-Infinity,yaw=0,phase=signature,rate=0,weight=0,turnVelocity=0;
  const sample={pose,weight:0,reset:false,turn:0,pivot:0};
  function reset(){time=-Infinity;rate=0;weight=turnVelocity=0;}
  function move(root,seconds,metres,pace,run=0,runLength=0){
    root.getWorldPosition(here);
    const dt=seconds-time,distance=Math.hypot(here.x-from.x,here.z-from.z);
    const angle=Math.atan2(Math.sin(root.rotation.y-yaw),Math.cos(root.rotation.y-yaw));
    const jump=dt<0 || dt>.30 || distance>.70;
    const turnRate=jump || dt<.001?0:angle/dt;
    turnVelocity=jump?0:lerp(turnVelocity,turnRate,1-Math.exp(-Math.max(0,dt)*9));
    const pivot=(1-smooth(pace,.12,.60))*smooth(Math.abs(turnVelocity),.12,1.75);
    const apparent=Math.max(pace,pivot?Math.min(.95,Math.abs(turnVelocity)*.37):0);
    rate=jump?apparent:lerp(rate,apparent,1-Math.exp(-Math.max(0,dt)*11));
    weight=jump?smooth(apparent,.014,.55):lerp(weight,smooth(apparent,.014,.55),1-Math.exp(-Math.max(0,dt)*(apparent>.04?14:10)));
    const secondary=rate<regular.speed?gaits.slow:gaits.brisk;
    const amount=rate<regular.speed?1-smooth(rate,gaits.slow.speed,regular.speed):smooth(rate,regular.speed,gaits.brisk.speed);
    const stride=lerp(regular.stride,secondary.stride,amount)*(.962+.063*signature);
    // Small settling steps are shorter than a full walking stride. Integrate
    // travelled metres so changing speed never jumps to a different foot.
    const short=lerp(.59,1,smooth(rate,0,1.14)),length=lerp(stride*short,runLength,run);
    if(jump)phase=metres/length+signature;
    else if(dt>0 && (pace>.005 || pivot)){
      const forward=(here.x-from.x)*Math.sin(root.rotation.y)+(here.z-from.z)*Math.cos(root.rotation.y);
      const along=forward<-.54*distance?-distance:distance;
      phase+=(along+Math.min(.10,Math.abs(angle)*lerp(.08,.25,pivot)))/length;
    }
    from.copy(here);yaw=root.rotation.y;time=seconds;
    sample.weight=weight;sample.phase=wrap(phase,1);sample.reset=jump;sample.turn=clamp(turnVelocity*.072,-.23,.23)*pivot;sample.pivot=pivot;
    if(weight<.008)return null;
    read(regular,phase,pose);read(secondary,phase,other);
    for(let j=0;j<count;j++)pose[j]=lerp(pose[j],other[j],amount);
    const swing=short*lerp(1,.30,pivot);
    pose[21]*=swing;pose[36]*=swing;
    const lift=lerp(1,.64,pivot);pose[20]*=lift;pose[35]*=lift;
    return sample;
  }
  return {move,reset};
}
