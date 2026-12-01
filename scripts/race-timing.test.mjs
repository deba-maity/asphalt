import { courseFlag } from "../src/finish-marshal.js";
import test from "node:test";
import assert from "node:assert/strict";
import { RaceTiming, raceRecord, sectorGates } from "../src/race-timing.js";
import { districtCourse, timingGateFraction } from "../src/course-shape.js";
import { gatesPerSegment, maps } from "../src/data.js";
import { storage } from "../src/storage.js";

function circuit(map) {
  const {route, samples} = districtCourse(map);
  const sampleDistances = [0];
  samples.forEach((p,i) => sampleDistances.push(sampleDistances.at(-1) + p.distanceTo(samples[(i+1)%samples.length])));
  return { map, route, samples, sampleDistances, courseLength: sampleDistances.at(-1),
    timingOffset: sampleDistances[samples.length / route.length] * (map.startFraction ?? timingGateFraction),
    shortcutRoads: map.shortcuts, authorSegmentToRouteIndex: index => index * gatesPerSegment };
}

test("all legal routes pass both sector marks in the same order", () => {
  for (const map of maps) {
    const world = circuit(map);
    const [first, second, finish] = sectorGates(world);
    assert(first > 0 && second > first && second < world.route.length);
    assert.equal(finish, 0);
    for (const gate of [first, second]) {
      for (const cut of map.shortcuts) {
        assert(gate < cut.from * gatesPerSegment || gate > cut.to * gatesPerSegment, map.id + " " + cut.label);
      }
    }
  }
});

test("a complete circuit stores all nine cumulative stamps and compares matching sectors on a rematch", () => {
  const world = circuit({...maps[0], id:"test-nine"});
  const first = new RaceTiming(world, "race", "medium");
  first.gate(0, 5);
  first.gate(first.gates[1], 8);
  assert.equal(first.latest, null);
  const stamps = [10,24,38,48,59,71,81,92,102];
  stamps.forEach((stamp,i) => first.gate(first.gates[i%3],stamp));
  const result = first.finish();
  assert.deepEqual(result.rows, [[10,14,14],[10,11,12],[10,11,10]]);
  assert(result.improved); assert.equal(result.best,102);
  assert.equal(raceRecord(world.map.id, "sprint", "medium"), null);
  assert.equal(raceRecord(world.map.id, "race", "easy"), null);
  const rematch = new RaceTiming(world,"race","medium");
  rematch.gate(rematch.gates[0], 11);
  rematch.gate(rematch.gates[1], 24);
  assert.equal(rematch.latest.delta,-1);
  assert.equal(rematch.finish(),null);
  assert.deepEqual(raceRecord(world.map.id,"race","medium"),stamps.map(t => t*1000));
});

test("moving a sector off the Container Cut junction preserves the old lap and compares equivalent splits", () => {
  // A fixed legacy layout keeps this saved-record case independent of new tours.
  const route = Array.from({length:18},(_,i)=>[Math.cos(i*Math.PI/9)*300,Math.sin(i*Math.PI/9)*300]);
  const world = circuit({id:"dock-legacy",route,cornerRadius:40,shortcuts:[{from:11,to:16}]});
  const old = [10000,21000,36000];
  storage.setItem("nightshift-race-v1-dock-legacy-sprint-medium", JSON.stringify(old));
  const timing = new RaceTiming(world, "sprint", "medium");
  assert(sectorGates(world, true).includes(22));
  assert(!timing.gates.includes(22));
  assert.equal(timing.best, 36000);
  assert.equal(timing.reference, null);
  for (const [i, t] of [13,26,40].entries()) timing.gate(timing.gates[i], t);
  assert.equal(timing.latest.delta, null);
  assert.equal(timing.finish().best, 36);
  const again = new RaceTiming(world, "sprint", "medium");
  again.gate(again.gates[0], 12);
  assert.equal(again.latest.delta, -1);
  assert.deepEqual(raceRecord("dock-legacy", "sprint", "medium"), old);
});

test("a four-lap record requires all twelve sectors and is isolated from a three-lap record",()=>{
  const world=circuit({...maps[0],id:"custom-circuit"});
  const timing=new RaceTiming(world,"race","hard",4);
  for(let i=0;i<9;i++) timing.gate(timing.gates[i%3],10*(i+1));
  assert.equal(timing.finish(),null);
  for(let i=9;i<12;i++) timing.gate(timing.gates[i%3],10*(i+1));
  assert.equal(timing.finish().rows.length,4);
  assert.equal(raceRecord(world.map.id,"race","hard",3),null);
  assert.equal(raceRecord(world.map.id,"race","hard",4).at(-1),120000);
});

test("invalid and slower sprint records leave a usable class best", () => {
  const world = circuit({...maps[1],id:"test-short"});
  const key = "nightshift-race-v1-test-short-sprint-hard";
  for (const invalid of ["broken","null","[1,0,4]","[1,2]","[1,2,2]"]) {
    storage.setItem(key,invalid);
    assert.equal(raceRecord(world.map.id,"sprint","hard"),null);
  }
  for (const increasing of [[10,20,30],[9,20,32],[8,18,28]]) {
    const timing = new RaceTiming(world,"sprint","hard");
    increasing.forEach((time,i) => timing.gate(timing.gates[i],time));
    assert.equal(timing.finish().best, Math.min(30,increasing[2]));
  }
  assert.deepEqual(raceRecord(world.map.id,"sprint","hard"),[8000,18000,28000]);
});

test('the finish marshal signals the actual race state at the timing line', () => {
  const racer = { lap: 0, next: 1, finishedAt: null };
  assert.equal(courseFlag('race', racer, 'countdown', 0), 'furled');
  assert.equal(courseFlag('sprint', racer, 'play', 1), 'green');
  assert.equal(courseFlag('race', racer, 'play', 10), 'furled');
  racer.next = 0;
  assert.equal(courseFlag('race', racer, 'play', 90), 'furled');
  racer.lap = 1;
  assert.equal(courseFlag('race', racer, 'play', 180), 'white');
  racer.lap = 2;
  assert.equal(courseFlag('race', racer, 'play', 270), 'checkered');
  assert.equal(courseFlag('race', racer, 'finished', 270), 'furled');
  racer.finishedAt = 271.85;
  racer.next = 1;
  assert.equal(courseFlag('race', racer, 'finished', 272), 'checkered');
  assert.equal(courseFlag('escape', racer, 'finished', 272), 'furled');
  assert.equal(courseFlag('cruise', racer, 'play', 272), 'furled');
});
