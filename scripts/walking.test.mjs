import test from "node:test";
import assert from "node:assert/strict";
import {Group} from "three";
import {walkingPerformance} from "../src/walking-performance.js";

function pivot(hz){
  const root=new Group(),performance=walkingPerformance("driver");
  let previous=null,leftSupport=0,rightSupport=0,maxSwing=0;
  for(let i=0;i<=hz*2;i++){
    const t=i/hz;
    root.rotation.y=Math.PI*Math.min(1,t/1.44);
    const step=performance.move(root,t,0,0);
    if(!step)continue;
    if(step.pivot>.65){
      maxSwing=Math.max(maxSwing,Math.abs(step.pose[21]),Math.abs(step.pose[36]));
      if(step.pose[42]>.68)leftSupport++;
      if(step.pose[43]>.68)rightSupport++;
    }
    if(i===hz)previous=Array.from(step.pose);
  }
  return {pose:previous,leftSupport,rightSupport,maxSwing};
}

test("a turn in place takes short steps on both feet at each rendering rate",()=>{
  const reference=pivot(60);
  for(const hz of [15,30,120]){
    const sample=pivot(hz);
    assert.ok(sample.leftSupport>0 && sample.rightSupport>0,"Both feet carry weight at "+hz+" Hz");
    assert.ok(sample.maxSwing<.17,"A small pivot cannot extend to a full marching stride");
    for(const channel of [19,20,21,34,35,36])assert.ok(Math.abs(sample.pose[channel]-reference.pose[channel])<.035);
  }
});
test("seeking to a new scene and stepping back out of a conversation preserve the actor's mark",()=>{
  const root=new Group(),performance=walkingPerformance("jules");
  performance.move(root,0,0,0);
  root.position.set(12,0,-8);
  const cut=performance.move(root,7.5,2.1,1.4);
  assert.equal(cut.reset,true);
  for(let i=1;i<25;i++){
    root.position.z-=.025;performance.move(root,7.5+i/30,2.1+i*.025,.75);
  }
  assert.equal(root.rotation.y,0);
  assert.ok(Math.abs(root.position.z+8.60)<1e-6);
  for(let i=0;i<80;i++)performance.move(root,8.35+i/30,2.7,0);
  assert.equal(performance.move(root,11.02,2.7,0),null);
});
