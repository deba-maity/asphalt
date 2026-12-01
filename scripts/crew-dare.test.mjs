import test from "node:test";
import assert from "node:assert/strict";
import {createCrewDare} from "../src/crew-dare.js";
import {scoreDrift} from "../src/driving.js";
import {passengers, rivalPassenger} from "../src/street-meet.js";

const world = {route: Array(100), courseLength: 3000, corners: [{distance: 1500, label: "TURN LEFT"}]};
function setup(id, mode = "sprint") {
  const dare = createCrewDare(id, mode);
  const player = {next: 45, lap: 0, courseDistance: 1340, onRoad: true, speed: 30};
  const step = (changes = {}, dt = 1/60) => dare.update(Object.assign(player, changes), world, 1, dt);
  step();
  assert.equal(dare.state, "active");
  return {dare, player, step};
}

test("every starting and recruitable co-driver has one personal dare in Sprint and Race", () => {
  const crew = new Set([...passengers.map(p=>p.id), ...Array.from({length:5}, (_,i)=>rivalPassenger(i,"hana"))]);
  assert.equal(crew.size,6);
  const goals = new Set();
  for (const id of crew) {
    const d = createCrewDare(id,"race");
    goals.add(d.script.goal);
    assert.notEqual(d.script.made,d.script.missed);
    assert.equal(d.result(), null);
    for (const mode of ["time","escape","cruise"]) assert.equal(createCrewDare(id,mode), null);
  }
  assert.equal(goals.size,6);
  assert.equal(createCrewDare(null,"sprint"),null);
  assert.equal(createCrewDare("unknown","race"),null);
});

test("the race distance arms the dare once, including on a multi-lap rematch", () => {
  const d = createCrewDare("mira","race"), p = {next:90,lap:0};
  d.update(p, world, 3, 1); assert.equal(d.state,"waiting");
  d.update({...p,lap:1,pit:{}}, world, 3, 1); assert.equal(d.state,"waiting");
  d.update({...p,lap:1}, world, 3, 1); assert.equal(d.state,"active");
  const fresh = createCrewDare("mira","race");
  assert.equal(fresh.state,"waiting"); assert.equal(fresh.value,0);
});

test("Hana counts one physical drift spanning the apex, excluding straight approaches and broken slides", () => {
  const {step,dare} = setup("hana");
  step({courseDistance:1410, dareDriftStep:40}); assert.equal(dare.value,0);
  step({courseDistance:1480, dareDriftStep:16});
  step({courseDistance:1482, dareDriftStep:0});
  step({courseDistance:1495, dareDriftStep:12});
  step({courseDistance:1505, dareDriftStep:13}); assert.equal(dare.state,"active");
  step({courseDistance:1511, dareDriftStep:6}); assert.equal(dare.result().state,"made");
  const other=setup("hana");
  other.step({courseDistance:1495,dareDriftStep:50,roadBranch:{}});
  other.step({courseDistance:1510,dareDriftStep:31,roadBranch:null});
  other.step({courseDistance:1550}); assert.equal(other.dare.result().state,"missed");
  const stopped={mesh:{position:{x:200,z:0}},onRoad:true,drifting:true,slip:.2,speed:15,boost:10};
  scoreDrift(stopped,0,0,1/60);
  assert.equal(stopped.dareDriftStep,0); assert.equal(stopped.dareTravelStep,0);
});

test("Mira and Noor require unbroken holds, and deadlines freeze during service", () => {
  for (const [id,good,bad] of [["mira",{boosting:true},{boosting:false}],["noor",{speed:22},{speed:19}]]) {
    const {step,dare} = setup(id);
    step(good,1);step(bad);assert.equal(dare.value,0);
    const time=dare.remaining;step({pit:{}},10);assert.equal(dare.remaining,time);
    step({...good,pit:null},dare.script.target);assert.equal(dare.result().state,"made");
    const missed=setup(id);missed.step(bad,30);assert.equal(missed.dare.result().state,"missed");
  }
});

test("Vega counts crossings, Jules counts travelled road and both allow time to hear the call", () => {
  const v=setup("vega");v.dare.gate();assert.equal(v.dare.value,0);
  v.step({boosting:true},3);assert.equal(v.dare.state,"active");
  for(let i=0;i<3;i++)v.dare.gate();v.step({boosting:false});assert.equal(v.dare.result().state,"made");
  const vb=setup("vega");vb.step({},3);vb.step({boosting:true});assert.equal(vb.dare.result().state,"missed");
  const j=setup("jules");j.dare.bump();j.step({},3);j.step({onRoad:false,dareTravelStep:100});assert.equal(j.dare.value,0);
  j.step({onRoad:true,dareTravelStep:60});j.step();assert.equal(j.dare.result().state,"made");
  const jb=setup("jules");jb.step({},3);jb.dare.bump();assert.equal(jb.dare.result().state,"missed");
});

test("Sable needs two separate slides and an unfinished dare resolves at the flag", () => {
  const {step,dare}=setup("sable");
  step({dareDriftStep:12});step({dareDriftStep:25});assert.equal(dare.value,1);
  step({dareDriftStep:0});step({dareDriftStep:6});step({dareDriftStep:5});
  assert.equal(dare.result().state,"made");
  const missed=setup("sable").dare;
  assert.equal(missed.result().line,missed.script.missed);
  assert.equal(missed.result().state,"missed");
});
