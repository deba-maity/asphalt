import assert from "node:assert/strict";
import test from "node:test";
import {Group,PerspectiveCamera} from "three";
import {meetFloor} from "../src/meet-path.js";
import {pubWalk} from "../src/pub-walk.js";

function pub(){
  const person=(x,z)=>{const root=new Group();root.position.set(x,0,z);return {root,focusFace(){}};};
  const people=new Map([["hana",person(0,0)],["mira",person(2.65,0)]]);
  const walker=pubWalk(meetFloor([]),person(-2.35,0),people,new PerspectiveCamera());
  walker.begin(0);
  return walker;
}

test("walking at a pub guest stops outside their body and still allows a conversation",()=>{
  const walker=pub();
  for(let i=0;i<340;i++)walker.move({x:1,z:0},1/60);
  assert(walker.state.x<=-.46 && walker.state.x>=-.73);
  assert.equal(walker.talk(),"hana");
});

test("turning to a guest behind the driver plants the pivot before stepping off",()=>{
  for(const tap of [false,true]){
    const person=(x,z)=>{const root=new Group();root.position.set(x,0,z);return {root,focusFace(){}};};
    const driver=person(0,0),people=new Map([["mira",person(0,-3.2)]]);
    const walker=pubWalk(meetFloor([]),driver,people,new PerspectiveCamera());
    const state=walker.begin(0);
    if(tap)assert(walker.visit("mira"));
    let backtrack=0;
    for(let i=0;i<240;i++){
      const {x,z,yaw}=state;
      walker.move(tap?{x:0,z:0}:{x:0,z:-1,run:true},1/60);
      const forward=Math.sin(yaw)*(state.x-x)+Math.cos(yaw)*(state.z-z);
      backtrack+=Math.max(0,-forward);
    }
    assert(backtrack<.02,`Boots moved ${backtrack} metres backward during the pivot`);
    assert(state.z<-1.6);
    if(tap)assert.equal(state.partner,"mira");
  }
});

test("orbiting a stationary driver changes the view and the direction of the next forward step",()=>{
  const walker=pub(),state=walker.state,fromX=state.x,fromZ=state.z;
  walker.move({x:0,z:0,lookX:Math.PI/2,lookY:4},1/60);
  for(let i=0;i<75;i++)walker.move({x:0,z:0},1/60);
  assert.equal(state.x,fromX);assert.equal(state.z,fromZ);
  assert(Math.abs(state.orbit+Math.PI/2)<.001);assert(state.pitch<=.71);
  for(let i=0;i<74;i++)walker.move({x:0,z:-1},1/60);
  assert(state.x>fromX+.6);assert(Math.abs(state.z-fromZ)<.03);
});

test("walking to a second guest goes around a person standing in the aisle",()=>{
  const walker=pub();
  assert(walker.visit("mira"));
  let closest=Infinity;
  for(let i=0;i<1200 && !walker.state.partner;i++){
    walker.move({x:0,z:0},1/60);
    closest=Math.min(closest,Math.hypot(walker.state.x,walker.state.z));
  }
  assert.equal(walker.state.partner,"mira");
  assert(closest>=.46,"A passing shoulder must clear the other guest");
});
