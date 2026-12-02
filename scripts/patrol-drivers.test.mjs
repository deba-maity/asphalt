import test from "node:test";
import assert from "node:assert/strict";
import {Object3D,Vector3} from "three";
import {PatrolDrivers,choosePatrolLane,patrolGap} from "../src/patrol-drivers.js";
import {advanceRoute,routeStateAt} from "../src/route-motion.js";

const base={lane:0,preferred:0,speed:26,halfWidth:1,halfLength:2,others:[]};
test("a patrol selects a free lane and brakes while still behind the occupied one",()=>{
  const lead={gap:18,lane:0,width:1.2,length:2.4,speed:5};
  const plan=choosePatrolLane({...base,others:[lead]});
  assert.ok(Math.abs(plan.lane)>3);
  assert.ok(plan.cap<base.speed);
  assert.ok(choosePatrolLane({...base,lane:plan.lane,preferred:plan.lane,others:[lead]}).cap>base.speed);
  const blocked=choosePatrolLane({...base,others:[lead,{...lead,gap:0,lane:-3.5}]});
  assert.ok(blocked.lane>3,"an occupied left shoulder leaves the right passing lane");
});
test("a closed roadblock lane stays speed limited until the mirrors clear its marked opening",()=>{
  for(const side of [-1,1]){
    const opening={gap:9,side};
    const near=choosePatrolLane({...base,opening});
    assert.ok(near.lane*side>4);assert.ok(near.cap<12);
    assert.equal(choosePatrolLane({...base,lane:side*6,preferred:side*6,opening}).cap,Infinity);
  }
  assert.equal(patrolGap(598,3,600),5);
  assert.equal(patrolGap(3,598,600),-5);
});

function fixture(slot=0){
  const samples=Array.from({length:25},(_,i)=>new Vector3(0,0,-10*i));
  samples.push(new Vector3(100,0,-240),new Vector3(100,0,0));
  const distances=[0];
  samples.forEach((a,i)=>distances.push(distances.at(-1)+a.distanceTo(samples[(i+1)%samples.length])));
  const road={from:4,to:14,points:[samples[4],new Vector3(5,0,-48),new Vector3(23,0,-70),
    new Vector3(24,0,-102),new Vector3(6,0,-132),samples[14]],heightProfile:[.052,.9,5,5,.9,.052]};
  const world={samples,route:samples,sampleDistances:distances,courseLength:distances.at(-1),
    authorSegmentToRouteIndex:i=>i,shortcutRoads:[road],roadSurfaceY:.052,traffic:[],
    alignRoadSurface(unit,branch,p){unit.roadBranch=branch;unit.roadHeight=branch?
      branch.heightProfile[p.index]*(1-p.fraction)+branch.heightProfile[p.index+1]*p.fraction:.052;}};
  const actor=(station,lane)=>{
    const mesh=new Object3D();mesh.userData.footprint={points:[{x:-1,z:-2},{x:1,z:2}]};
    const patrol=routeStateAt(distances,station,lane);advanceRoute(samples,patrol,0);
    mesh.position.set(patrol.x,.052,patrol.z);mesh.rotation.y=patrol.heading;
    return {mesh,patrol,patrolLane:lane,speed:16,skill:.87,regroupTime:0,disabledFor:0,courseDistance:station};
  };
  const unit=Object.assign(actor(21,1.5),{police:true,patrolSlot:slot,spec:{kind:"car",accel:90,braking:80,maxSpeed:285}});
  const player=actor(55,0);player.roadBranch=road;
  const drivers=new PatrolDrivers(world,"medium"), game={player,actors:[player,unit],heat:2,time:0,getaway:{blocks:[]}};
  return {drivers,game,unit,road,world};
}

test("one patrol enters the selected branch at its physical mouth, follows the deck, and merges",()=>{
  const {drivers,game,unit,road}=fixture(),dt=1/60;
  let entered=false,merged=false,highest=0;
  const previous=unit.mesh.position.clone();
  for(let i=0;i<600;i++){
    game.time+=dt;game.player.courseDistance+=dt*18;
    if(game.player.courseDistance>=139)game.player.roadBranch=null;
    drivers.move(game,unit,dt);
    assert.ok(unit.mesh.position.distanceTo(previous)<1.8,"shortcut transition moved the car across space");
    previous.copy(unit.mesh.position);
    if(unit.roadBranch){entered=true;highest=Math.max(highest,unit.roadHeight);}
    if(entered && !unit.roadBranch){merged=true;break;}
  }
  assert.ok(entered && merged);assert.ok(Math.abs(highest-5)<1e-8);assert.ok(unit.patrolStation>=140);
  assert.equal(unit.roadHeight,road.heightProfile.at(-1));
});
test("a unit already ahead finishes its pass after contact while a trailing unit drops back",()=>{
  for(const ahead of [true,false]){
    const {drivers,game,unit}=fixture();
    game.player.roadBranch=null;game.player.speed=1;game.player.courseDistance=ahead?17:26;
    game.player.mesh.position.set(0,.052,-game.player.courseDistance);
    unit.speed=4;unit.regroupTime=2.6;unit.regroupAhead=ahead;
    for(let i=0;i<72;i++){game.time+=1/60;drivers.move(game,unit,1/60);}
    assert.equal(unit.patrolPlan.mode,"regroup");
    if(ahead){assert.ok(unit.speed>=7.8);assert.ok(unit.patrolStation>29);}
    else assert.ok(unit.speed<.1);
  }
});

test("backup continues around the main road when the lead unit follows the shortcut",()=>{
  const {drivers,game,unit}=fixture(1);
  for(let i=0;i<240;i++){drivers.move(game,unit,1/60);game.player.courseDistance+=.3;assert.ok(!unit.patrolCut);}
  assert.equal(unit.patrolPlan.mode,"merge");
});

test("a full lane stays behind the next car and an overlapping bridge deck remains independent",()=>{
  const {drivers,game,world,unit}=fixture();
  const mesh=unit.mesh.clone();
  mesh.position.copy(unit.mesh.position);mesh.position.z-=4.8;
  world.traffic.push({mesh,speed:0});
  const stop=drivers.clearStep(game,unit,0,1,.05);
  assert.ok(stop.metres>0 && stop.metres<.5);
  mesh.position.y+=5;
  assert.equal(drivers.clearStep(game,unit,0,1,.05).metres,1);
  mesh.position.copy(unit.mesh.position);mesh.position.x+=2.55;
  const alongside=drivers.clearStep(game,unit,.50,.18,.05);
  assert.ok(alongside.shift>=0 && alongside.shift<.25);
  assert.equal(drivers.clearStep(game,unit,-.50,.18,.05).shift,-.50);
});

test("reinforcements choose a clear position behind the player on a crowded straight",()=>{
  const {drivers,game,world,unit}=fixture();
  const station=210, start=station-46;
  for(let i=0;i<10;i++){
    const mesh=unit.mesh.clone();
    const state=routeStateAt(world.sampleDistances,start-i*11,0);
    advanceRoute(world.samples,state,0);mesh.position.set(state.x,0,state.z);
    world.traffic.push({mesh,speed:0});
  }
  const point=drivers.spawnPosition(game,0,station,3.3);
  assert.ok(Number.isFinite(point.x));
  for(const car of world.traffic)assert.ok(Math.hypot(point.x-car.mesh.position.x,point.z-car.mesh.position.z)>8.5);
});

test("a radio report keeps its last known route and expires when the player vanishes behind a deck",()=>{
  const {drivers,game,world,unit,road}=fixture();
  const first=drivers.snapshot(game,unit,21,34);
  assert.ok(unit.hasVisual && first.tracked);assert.equal(first.report.branch,road);
  const backup={...unit,patrolSlot:1,disabledFor:5};
  game.time=.5;game.player.mesh.position.y=6;game.player.roadBranch=null;
  unit.patrolCut={route:drivers.branches.get(road)};
  const radio=drivers.observation(game,unit,34);
  assert.equal(unit.hasVisual,false);assert.equal(radio,first.report);
  game.time=5.5;
  const search=drivers.snapshot(game,backup,21,34);
  assert.equal(search.tracked,false);assert.equal(search.mode,"search");
  game.player.mesh.position.y=world.roadSurfaceY;unit.patrolCut=null;
  const found=drivers.snapshot(game,unit,21,34);
  assert.ok(unit.hasVisual && found.tracked && drivers.reacquiredUntil>game.time);
  assert.equal(found.report.branch,null);
});
