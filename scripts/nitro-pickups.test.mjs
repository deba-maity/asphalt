import test from 'node:test';
import assert from 'node:assert/strict';
import {maps} from '../src/data.js';
import {districtCourse} from '../src/course-shape.js';
import {nearestPointOnPath} from '../src/road-projection.js';
import {bottleStations,crossedBottle} from '../src/nitro-pickups.js';
import {scoreDrift} from '../src/driving.js';

for(const map of maps){
  test('Canisters alternate inside the driving lanes of '+map.name,()=>{
    const {samples}=districtCourse(map),sampleDistances=[0];
    let length=0;
    for(let i=0;i<samples.length;i++){
      length+=samples[i].distanceTo(samples[(i+1)%samples.length]);
      if(i+1<samples.length)sampleDistances.push(length);
    }
    const items=bottleStations({samples,sampleDistances,courseLength:length,timingOffset:length*.83,roadSurfaceY:.07});
    assert.ok(items.length>=7 && items.length<=12);
    for(const [i,bottle] of items.entries()){
      const line=nearestPointOnPath(bottle,samples,true);
      assert.ok(line.distance>3 && line.distance<3.4);
      assert.ok(Math.hypot(bottle.x-items[(i+1)%items.length].x,bottle.z-items[(i+1)%items.length].z)>24);
    }
  });
}

test('A collected canister resets on the next lap and cannot be taken from another deck or a recovery jump',()=>{
  const cell={x:10,z:4,y:0,lap:-1},actor={onRoad:true,surfaceY:0,lap:0,mesh:{position:{x:16,z:4}}};
  const crosses=()=>crossedBottle(cell,4,4,actor);
  assert.ok(crosses());cell.lap=0;assert.equal(crosses(),false);
  actor.lap=1;assert.ok(crosses());actor.surfaceY=4;assert.equal(crosses(),false);
  actor.surfaceY=0;actor.roadBranch={};assert.equal(crosses(),false);
  actor.roadBranch=null;actor.onRoad=false;assert.equal(crosses(),false);
  actor.onRoad=true;assert.equal(crossedBottle(cell,-65,4,actor),false);
  actor.mesh.position.z=15;assert.equal(crossedBottle(cell,4,15,actor),false);
});

test('Only travelled slide distance earns nitro, capped at a full tank',()=>{
  const actor={speed:30,slip:.3,drifting:true,onRoad:true,boost:96,mesh:{position:{x:0,z:0}}};
  for(let i=0;i<40;i++){
    actor.mesh.position.x=i+.5;
    scoreDrift(actor,i,0,1/60);
  }
  assert.equal(actor.boost,100);assert.equal(actor.driftMetres,20);
  actor.drifting=false;scoreDrift(actor,39.5,0,1/60);
  assert.equal(actor.lastDrift,20);assert.equal(actor.driftMetres,0);
  actor.boost=30;actor.drifting=true;
  for(const [x,flags] of [[39.5,{}],[0,{}],[39,{onRoad:false}],[39,{onRoad:true,slip:0}],[39,{slip:.3,boosting:true}]]){
    Object.assign(actor,flags);scoreDrift(actor,x,0,1/60);assert.equal(actor.boost,30);
  }
});
