import test from "node:test";
import assert from "node:assert/strict";
import {newSuspension,suspensionStep} from "../src/ride-suspension.js";

const span={frontZ:-1.35,rearZ:1.25}, car={kind:"car",profile:"coupe"},bike={kind:"bike",profile:"dirt"};
function run(state,spec,seconds,inputs={}){
  const {speed=0,accel=0,steer=0,rate=0,grade=0,loose=false}=inputs, values=[];
  for(let i=0;i<60*seconds;i++){
    suspensionStep(state,spec,span,{x:12,z:18-i*speed/60},0,speed,accel,steer,rate,grade,loose,false,1/60);
    values.push(state.heave);
  }
  return values;
}
test("two axle inputs distinguish gravel from tarmac and settle while parked",()=>{
  const paved=newSuspension(),rough=newSuspension();
  const range=v=>Math.max(...v)-Math.min(...v);
  assert.ok(range(run(rough,car,4,{speed:22,loose:true}))>5*range(run(paved,car,4,{speed:22})));
  run(rough,car,3,{loose:true});assert.ok(Math.abs(rough.heave)<.0001);
});
test("braking compresses the fork and a crest produces a finite rebound",()=>{
  const r=newSuspension();run(r,bike,1,{speed:15,accel:-12});
  assert.ok(r.fork>.02 && r.pitch<0);run(r,bike,2);assert.ok(r.fork<.0001);
  run(r,car,1,{speed:20,grade:.12});run(r,car,1/60,{speed:20,grade:0});
  assert.ok(r.grade>0 && r.grade<.12);run(r,car,2);assert.ok(Math.abs(r.pitch)<.0001);
});
