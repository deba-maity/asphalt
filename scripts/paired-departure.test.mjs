import assert from "node:assert/strict";
import test from "node:test";
import {LineCurve3,Vector3} from "three";
import {departureStep,pairedDeparture} from "../src/paired-departure.js";

const line=(x,z,a,b)=>new LineCurve3(new Vector3(x,0,z),new Vector3(a,0,b));

test("People approaching crossing aisles take turns at an ordinary walking pace",()=>{
  const paths=[line(-2,0,2,0),line(0,-2,0,2)];
  const plan=pairedDeparture(paths,true);let minimum=Infinity;
  for(let t=0;t<plan.seconds;t+=1/120){
    const feet=plan.parts.map(part=>{
      const s=departureStep(part,t);assert(s.pace>=0 && s.pace<1.8);
      return part.path.getPointAt(s.fraction);
    });
    minimum=Math.min(minimum,feet[0].distanceTo(feet[1]));
  }
  assert(minimum>.55);assert(plan.seconds<6.2);
});
test("A solo departure keeps its duration when the empty passenger spot is farther away",()=>{
  const driver=line(0,0,2,1);
  const alone=pairedDeparture([driver,null],false),withEmptySeat=pairedDeparture([driver,line(-4,-4,6,7)],false);
  assert.equal(alone.seconds,withEmptySeat.seconds);
  assert.equal(departureStep(alone.parts[0],alone.seconds).fraction,1);
});
