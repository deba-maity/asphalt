import assert from "node:assert/strict";
import test from "node:test";
import {Vector3} from "three";
import {eventLaps,needsService,tankRange,serviceSeconds} from "../src/race-format.js";
import {beginService,advanceService,serviceRemaining,pullingIntoPit} from "../src/pit-lane.js";
import {passengers,rematchOffer,rivalPassenger} from "../src/street-meet.js";
import {courseFlag} from "../src/finish-marshal.js";

test("only Race accepts a lap selection and pit stops come strictly between laps",()=>{
  const hyper={profile:"hyper"}, enduro={profile:"dirt"};
  assert.equal(eventLaps("sprint",5),1);
  for(const value of [null,-1,2.5,6,"4"])assert.equal(eventLaps("race",value),3);
  assert.equal(eventLaps("race",5),5);
  assert.equal(tankRange(hyper,"vega"),2);
  assert.deepEqual([0,1,2,3,4,5].filter(n=>needsService(hyper,"vega",n,5)),[2,4]);
  assert.equal(needsService(hyper,null,1,1),false);
  assert.equal(needsService(enduro,null,4,5),false);
  assert.equal(courseFlag("race",{lap:0,next:0},"play",20,2),"white");
  assert.equal(courseFlag("race",{lap:0,next:0},"play",20,1),"checkered");
});

test("a pit stop pulls the car off line, parks for five full seconds and releases it once",()=>{
  const actor={spec:{profile:"super"},lap:1,mesh:{position:new Vector3(),rotation:{y:0}},speed:40,boost:29};
  const game={lapGoal:()=>2,actors:[actor],routeAngle:()=>0,alignActorToRoad(){},world:{
    finishForward:new Vector3(0,0,-1),finishLine:new Vector3(),constrainToRoad:()=>true}};
  actor.boostEmpty=true;
  beginService(game,actor);
  assert.equal(pullingIntoPit(actor.pit),true);
  assert.equal(serviceRemaining(actor.pit),5);
  for(let i=0;i<39;i++)advanceService(game,actor,1/60);
  assert.equal(pullingIntoPit(actor.pit),false);
  const parked=actor.mesh.position.clone();
  assert(Math.abs(parked.x)>7);
  for(let i=0;i<serviceSeconds*60-1;i++){
    advanceService(game,actor,1/60);assert(actor.pit);assert(parked.distanceTo(actor.mesh.position)<1e-7);
  }
  advanceService(game,actor,1/60);
  assert.equal(actor.pit,null);assert.equal(actor.boost,100);assert.equal(actor.boostEmpty,false);assert.equal(actor.speed,0);
  assert.equal(advanceService(game,actor,1/60),false);
});

test("the winner can recruit the lowest-placed participating crew for the next race",()=>{
  for(const chosen of passengers){
    const rivals=Array.from({length:5},(_,i)=>({name:"Rival "+i,passengerId:rivalPassenger(i,chosen.id)}));
    const crew=rivals.filter(rival=>rival.passengerId);
    assert.equal(new Set([chosen.id,...crew.map(r=>r.passengerId)]).size,6);
    const places=[{me:true},crew[1],crew[0],crew[3],crew[4],crew[2]];
    assert.equal(rematchOffer(places,chosen.id).driver,crew[2]);
    assert.equal(rematchOffer([...rivals,{me:true}],chosen.id),null);
    assert.equal(rematchOffer(places,null),null);
  }
});
