import assert from "node:assert/strict";
import test from "node:test";
import {readFileSync} from "node:fs";
import {racePassenger} from "../src/race-passenger.js";
import lines from "../src/cinematic/road-lines.json" with {type:"json"};
import shapes from "../src/cinematic/scene-visemes.json" with {type:"json"};

const world={courseLength:100,lapFraction:actor=>actor.fraction};
function racer(metres,side=0){
  return {lap:0,fraction:metres/100,speed:20,mesh:{position:{x:side,y:0,z:-metres},rotation:{y:0}}};
}
function move(actor,metres){
  actor.mesh.position.z=-metres;
  actor.lap=Math.floor(metres/100);actor.fraction=(metres%100)/100;
}

test("the passenger reacts to clearing a nearby rival across the timing stripe",()=>{
  const voice=racePassenger("jules"),p=racer(97),other=racer(99,3),grid=[p,other];
  voice.sample(p,grid,world,2);assert.equal(voice.call,null);
  move(p,99.9);move(other,100.2);voice.sample(p,grid,world,2.2);assert.equal(voice.call,null);
  move(p,102);voice.sample(p,grid,world,2.4);
  assert.equal(voice.call.stem,"jules-pass-1");assert.equal(voice.call.side,1);
  assert.equal(voice.call.rivalPosition,other.mesh.position);
  other.mesh.position.x+=.2;assert.equal(voice.call.rivalPosition.x,3.2);
  move(p,98);voice.sample(p,grid,world,3);move(p,102);voice.sample(p,grid,world,3.2);
  assert.equal(voice.call.time,2.4);
  voice.sample(p,grid,world,6);assert.equal(voice.call,null);
  move(p,98);voice.sample(p,grid,world,10);move(p,102);voice.sample(p,grid,world,10.2);
  assert.equal(voice.call.stem,"jules-pass-2");
  voice.reset();assert.equal(voice.call,null);
});

test("stationary starts, parallel decks, opposing traffic, police and recovery never produce a shout",()=>{
  for(const scenario of ["still","upper","opposing","police","distant","recovery","pit","finished"]){
    const p=racer(80),other=racer(84,3),voice=racePassenger("mira"),grid=[p,other];
    if(scenario==="still")p.speed=0;
    if(scenario==="upper")other.mesh.position.y=6;
    if(scenario==="opposing")other.mesh.rotation.y=Math.PI;
    if(scenario==="police")other.police=true;
    if(scenario==="distant")other.mesh.position.x=40;
    if(scenario==="pit")p.pit={};
    if(scenario==="finished")other.finishedAt=12;
    voice.sample(p,grid,world,0);
    if(scenario==="recovery")voice.reset();
    move(p,89);voice.sample(p,grid,world,1);
    assert.equal(voice.call,null,scenario);
  }
  assert.equal(racePassenger(null),null);
});

test("a physical boost reaction speaks once and yields to a real overtake",()=>{
  const p=racer(20),other=racer(23,2),voice=racePassenger("vega"),grid=[p,other];
  p.mesh.userData={rider:{startle:0}};p.boosting=true;
  voice.sample(p,grid,world,1);assert.equal(voice.call,null);
  p.mesh.userData.rider.startle=.84;voice.sample(p,grid,world,1.2);
  assert.equal(voice.call.stem,"vega-boost");assert.equal(voice.call.side,0);
  move(p,26);voice.sample(p,grid,world,1.4);assert.equal(voice.call.stem,"vega-pass-1");
  voice.sample(p,grid,world,9);assert.equal(voice.call,null);
});

test("a score change while the other vehicle is still ahead is silent",()=>{
  const p=racer(20),other=racer(23,2),voice=racePassenger("jules"),grid=[p,other];
  voice.sample(p,grid,world,1);p.fraction=.28;voice.sample(p,grid,world,1.2);assert.equal(voice.call,null);
  other.pit={};voice.sample(p,grid,world,1.4);other.pit=null;
  move(p,26);voice.sample(p,grid,world,1.6);assert.equal(voice.call,null);
});

test("each road line has recorded speech and timed mouth shapes",()=>{
  for(const stem of Object.keys(lines)){
    const clip=readFileSync(new URL("../src/cinematic/voices/"+stem+".mp3",import.meta.url));
    assert.ok(clip.length>2400,stem);
    assert.ok(shapes[stem].some(([,shape])=>shape!=="X"),stem);
  }
});
