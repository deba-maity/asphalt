import * as THREE from "three";
import { loadGridPerson } from "./grid-people.js";
import { makeSignalFlag } from "./signal-flag.js";

export function courseFlag(mode, player, phase, elapsed, laps = mode === "race" ? 3 : 1) {
  if (phase === "countdown" || (mode !== "race" && mode !== "sprint" && mode !== "time")) return "furled";
  if (player.finishedAt != null) return "checkered";
  if (phase !== "play") return "furled";
  if (player.next === 0 && player.lap >= laps - 1) return "checkered";
  if (elapsed < 4 && player.lap === 0) return "green";
  if (mode === "race" && player.next === 0 && player.lap === laps - 2) return "white";
  return "furled";
}

function bankSecurity(world) {
  const rig=new THREE.Group(), line=world.gateLines[world.map.getaway.departureGate];
  rig.name="Bank security";
  rig.position.copy(line.point).addScaledVector(line.forward,1.4);
  rig.position.x-=line.forward.z*12.1;
  rig.position.z+=line.forward.x*12.1;
  rig.rotation.y=Math.atan2(line.forward.x,line.forward.z)-1.65;
  world.group.add(rig);
  let officer,posedAt=-Infinity;
  loadGridPerson("officer").then(person=>{
    if(world.disposed){person.dispose();return;}
    officer=person;rig.add(officer.group);
  }).catch(()=>{});
  return {
    dispose(){officer?.dispose();},
    update(_signal,time,_dt,focus,distance,animate){
      rig.visible=!focus || rig.position.distanceToSquared(focus)<Math.min(distance,85)**2;
      if (officer && rig.visible && time-posedAt>=1/15) {
        const phase=animate?time:0;
        officer.pose(0,0,phase,.45*Math.sin(phase*.62));posedAt=time;
      }
    },
  };
}

export function makeFinishMarshal(world, model) {
  if (world.mode==="escape") return bankSecurity(world);
  const rig = new THREE.Group();
  rig.name = "Finish marshal";
  const forward = world.finishForward;
  rig.position.copy(world.finishLine);
  rig.rotation.y = Math.atan2(forward.x, forward.z);
  rig.translateX(13.3);
  rig.translateZ(-1.8);
  world.group.add(rig);

  const steel = world.material({ color: 0x89969b, metalness: .48, roughness: .59 });
  const stand = model.assembly(rig, "Timing post");
  stand.box(steel, [0, 1.14, 0], [1.8, .14, 1.6]);
  for (const x of [-.77, .77]) {
    for (const z of [-.65, .65]) stand.bar(steel, [x, 0, z], [x, 1.95, z], .044);
    stand.bar(steel, [x, .1, -.65], [x, 1.10, .65], .038);
  }
  stand.bar(steel, [-.77, 1.95, .65], [.77, 1.95, .65], .042);
  stand.bar(steel, [.77, 1.95, -.65], [.77, 1.95, .65], .042);
  stand.finish();
  const mark = new THREE.Group();
  mark.position.y = 1.21;
  mark.rotation.y = -2.12;
  rig.add(mark);
  const flag = makeSignalFlag();
  flag.group.position.set(-.32,1.02,.22);
  mark.add(flag.group);
  flag.set("furled",0);
  let starter, posedAt=-Infinity, previous="", lifted=0;
  loadGridPerson("starter").then(person => {
    if(world.disposed) {person.dispose();return;}
    starter=person;mark.add(person.group);posedAt=-Infinity;
  }).catch(() => { /* The course signals still operate as the model loads or if it is unavailable. */ });
  return {
    rig, arm:flag.group, fabric:flag.fabric,
    dispose(){starter?.dispose();flag.dispose();},
    update(signal,time,dt,focus,distance,animate) {
      const range=focus ? rig.position.distanceToSquared(focus) : 0;
      rig.visible=range < Math.min(distance,125)**2;
      if(!rig.visible) return;
      const raised=signal!=="furled";
      lifted=animate ? THREE.MathUtils.damp(lifted, Number(raised), 9,dt) : Number(raised);
      const seconds=animate ? time : 0;
      flag.set(signal,seconds);
      const interval=range<40**2 ? 1/30 : 1/12;
      if(signal===previous && time-posedAt<interval) return;
      previous=signal;posedAt=time;
      const wave=raised ? Math.sin(seconds*4.3)*lifted : 0;
      starter?.pose(wave,lifted,seconds);
      flag.group.rotation.set(-.15+.11*wave,.12,-.98+lifted*(1.13+.70*wave));
      starter?.holdFlag(flag.group);
    },
  };
}
