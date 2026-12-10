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
