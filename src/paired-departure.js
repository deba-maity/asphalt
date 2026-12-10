import {MathUtils,Vector3} from "three";

const pivot=.34,ramp=.13;
const p=new Vector3(),q=new Vector3();
const departures=[[0,.26],...[.52,.82,1.12,1.45,1.82,2.25,2.78,3.35].flatMap(wait=>[[0,wait],[wait-.18,.04]])];
function performer(path,side,wait,end){
  const length=path?.getLength()??0;
  const duration=Math.max(.01,Math.min(end-.45-wait-pivot,length/(side?1.31:1.37)+.42));
  return {path,length,wait,duration};
}
export function departureStep(part,clock){
  const age=clock-part.wait,elapsed=age-pivot,q=MathUtils.clamp(elapsed/part.duration,0,1);
  const fraction=q<ramp?q*q/(2*ramp*(1-ramp)):q>1-ramp?1-(1-q)**2/(2*ramp*(1-ramp)):(q-ramp/2)/(1-ramp);
  const pace=part.length/part.duration*Math.min(1,q/ramp,(1-q)/ramp)/(1-ramp);
  return {age,elapsed,q,fraction,pace};
}
function pointAt(samples,fraction,out){
  const f=fraction*(samples.length-1),index=Math.min(Math.floor(f),samples.length-2);
  return out.lerpVectors(samples[index],samples[index+1],f-index);
}
// Both people keep their chosen aisle. When the aisles cross, one gives the
// other the first step. Evaluate the actual distances and arrival marks once.
export function pairedDeparture(paths,hasGuest,fixedSeconds){
  const [driver,guest]=paths;
  const base=Math.max(4.15,(driver?.getLength()??4)/1.37+1.22,hasGuest?(guest?.getLength()??4)/1.31+1.48:0);
  const samples=hasGuest && driver && guest?paths.map(path=>path.getSpacedPoints(Math.max(12,Math.ceil(path.getLength()/.09)))):null;
  const clearance=samples?Math.min(.60,samples[0][0].distanceTo(samples[1][0])-.01,samples[0].at(-1).distanceTo(samples[1].at(-1))-.01):0;
  let best,bestGap=-1;
  for(const [first,second] of departures){
    const seconds=fixedSeconds??Math.max(base,(driver?.getLength()??0)/1.37+1.21+first,hasGuest?(guest?.getLength()??0)/1.31+1.21+second:0);
    const parts=[performer(driver,0,first,seconds),performer(guest,1,second,seconds)];
    if(!samples)return {seconds,parts};
    if(fixedSeconds && best && parts.some(part=>part.length/part.duration>2.0))continue;
    let gap=Infinity;
    for(let clock=0;clock<seconds;clock+=.055){
      pointAt(samples[0],departureStep(parts[0],clock).fraction,p);pointAt(samples[1],departureStep(parts[1],clock).fraction,q);
      gap=Math.min(gap,p.distanceTo(q));
      if(gap<=bestGap)break;
    }
    if(gap>=clearance)return {seconds,parts};
    if(gap>bestGap){best={seconds,parts};bestGap=gap;}
  }
  return best;
}
