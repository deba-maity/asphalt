import * as THREE from "three";

const {lerp,smoothstep:smooth}=THREE.MathUtils;
const wrap=THREE.MathUtils.euclideanModulo;

// Start close conversations at different beats of the paired motion capture.
// These quiet gestures fit the intimate delivery. The larger hand movements
// still belong to the route explanation and stories about the cars.
const conversationMarks = {
  mira:  {rest: .6, phrase: 10.05, pace: .75},
  jules: {rest: 2.9, phrase: 12.76, pace: .87},
  vega:  {rest: 3.8, phrase: 13.37, pace: .88},
  hana:  {rest: 1.8, phrase:  9.58, pace: .62},
  sable: {rest: 4.7, phrase:  1.65, pace: .73},
  noor:  {rest: 2.3, phrase: 10.42, pace: .69},
  driver:{rest:  .2, phrase: 12.41, pace: .82},
};
export function conversationPerformance(take){
  const rest=new Float32Array(40),speaking=new Float32Array(40);
  return (actor,clock,line,side)=>{
    if(!take)return;
    const age=line?clock-line.start:0;
    const active=line?smooth(age,-.26,.22)*(1-smooth(clock,line.end-.33,line.end+.16)):0;
    const mark=conversationMarks[actor.role]??conversationMarks.driver;
    const listening=3.6-2.7*Math.cos(clock*.31+mark.rest+side*.5);
    take(0,listening,rest);
    const intimate=!!line && /-(hello|stakes|deal|ride|invite)$/.test(line.id);
    if(active){
      const start=intimate?mark.phrase:line.id.endsWith("-brief")?4.36:.52;
      take(1,start+Math.max(0,age)*(intimate?mark.pace:.92),speaking);
      const mix=active*(intimate?.80:.94);
      for(let i=3;i<40;i++)rest[i]=lerp(rest[i],speaking[i],mix);
    }
    actor.bodyTake(rest,.86,0,intimate?.78:.94);
  };
}

// Each root uses the same stage transform so the two hand trajectories and
// footfalls keep the timing and spacing of the paired capture.
export function finishPerformances(takes,driver,friend,guest){
  const frames=[new Float32Array(40),new Float32Array(40)];
  const wrists=[new THREE.Vector3(),new THREE.Vector3()],contact=new THREE.Vector3(),target=new THREE.Vector3();
  const start=6.58,duration=46/24,originX=-1.39,originZ=3.16;
  function greet(actor,role,time,blend=1){
    const age=THREE.MathUtils.clamp(time-start,0,duration),f=frames[role];
    takes.greeting(role,age,f);
    const x=originX+f[0],z=originZ+f[1],yaw=f[2];
    actor.root.position.x=lerp(actor.root.position.x,x,blend);
    actor.root.position.z=lerp(actor.root.position.z,z,blend);
    const turn=yaw-actor.root.rotation.y;
    actor.root.rotation.y+=Math.atan2(Math.sin(turn),Math.cos(turn))*blend;
    actor.bodyTake(f,blend);
  }
  function highFive(time,walk){
    if(!takes.greeting || time<3.70)return;
    // The spectator crosses from the curb in real time and carries on past
    // the winner after contact. Neither performer changes floor marks at a cut.
    if(time<start){
      walk(friend,time,[-2.87,-1.42],[originX-1.481,originZ-.529],(time-3.70)/(start-3.70),start-3.70);
    }else if(time>start+duration){
      const passed=time-start-duration;
      walk(friend,time,[originX+.448,originZ-.383],[1.06,3.32],passed/1.8,1.8);
    }
    if(time<start-.68 || time>start+duration+1.12)return;
    const entering=smooth(time,start-.68,start),leaving=1-smooth(time,start+duration,start+duration+1.12);
    const blend=entering*leaving;
    greet(driver,0,time,blend);greet(friend,1,time,blend);
    const meet=smooth(time-start,.92,1.055)*(1-smooth(time-start,1.10,1.23));
    if(meet){
      const pair=[driver,friend];
      for(const [i,a] of pair.entries())a.bones.Bip01RFinger11.getWorldPosition(wrists[i]);
      contact.addVectors(...wrists).multiplyScalar(.5);
      for(const [i,a] of pair.entries()){
        a.bones.Bip01RHand.getWorldPosition(target);
        target.addScaledVector(wrists[i].subVectors(contact,wrists[i]),meet);
        a.reachFor("R",target);
      }
    }
  }
  const mark=new THREE.Vector3(),pelvis=new THREE.Vector3(),pole=new THREE.Vector3();
  const swinging=[false,false];
  let previous=-Infinity;
  function carryToHotel(age){
    if(!takes.promenadeWalk)return;
    const lift=smooth(age,.06,.95),elapsed=Math.max(0,age-.48);
    const cycle=27/24,pace=1.07,phase=wrap(elapsed*pace,cycle);
    const loops=Math.floor(elapsed*pace/cycle),frame=frames[0];
    takes.promenadeWalk(0,6/24+phase,frame);
    driver.root.position.set(.45+frame[1],-.11*Math.sin(Math.PI*lift),.45-(loops*1.355+frame[0]+.70));
    driver.root.rotation.set(0,frame[2]+Math.PI/2,0);
    driver.pose(age,elapsed*pace*1.355/cycle,elapsed?1.355*pace/cycle:0,{onFoot:false});
    driver.bodyTake(frame);
    for(let i=0;i<2;i++){
      const ankle=frame[i?35:20];
      if(age<previous || age-previous>.3)swinging[i]=false;
      if(ankle>.068)swinging[i]=true;
      if(elapsed && swinging[i] && ankle<.038){
        swinging[i]=false;driver.footfall.count++;driver.footfall.side=i?"R":"L";driver.footfall.pace=1.2;
      }
    }
    previous=age;
    guest.root.position.copy(driver.root.position);
    guest.root.rotation.order="YXZ";
    guest.root.rotation.set(-1.02*lift,driver.root.rotation.y+1.37+.12*lift,-.09*lift,"YXZ");
    guest.pose(age,0,0,{onFoot:false});guest.enterSeat(.20*lift,-1);
    const bob=.019*Math.sin(phase/cycle*2*Math.PI)*lift;
    driver.root.localToWorld(mark.set(lerp(-.43,.04,lift),.90+.17*lift+bob,lerp(.22,.245,lift)));
    guest.bones.Bip01Pelvis.getWorldPosition(pelvis);
    guest.root.position.add(mark.sub(pelvis));
    for(const [i,side] of ["L","R"].entries()){
      const spread=i?.12:-.12;
      driver.root.localToWorld(mark.set(.69-i*.11,.63+bob+spread*.50,.30+spread));
      driver.root.localToWorld(pole.set(.83,1.22,.30+spread));
      guest.stepFoot(side,mark,-.32,lift,pole);
    }
    function cradle(side,bone,dy,dz,elbowX){
      guest.bones[bone].getWorldPosition(mark);
      if(side==="L")mark.lerp(guest.bones.Bip01RThigh.getWorldPosition(target),.44);
      mark.y+=dy;
      driver.root.getWorldDirection(target);mark.addScaledVector(target,dz);
      driver.bones["Bip01"+side+"Hand"].getWorldPosition(target).lerp(mark,.67+.33*lift);
      driver.root.localToWorld(pole.set(elbowX,1.10,.11));
      driver.reachFor(side,target,pole,.38);driver.grasp(side,.39);
    }
    cradle("R","Bip01Spine2",-.005,-.083,-.40);
    cradle("L","Bip01RCalf",-.076,.018,.44);
    driver.root.localToWorld(mark.set(-.12,1.46,-.105));
    driver.root.localToWorld(pole.set(-.48,1.48,-.09));
    guest.reachFor("L",mark,pole,.20);guest.grasp("L",.25);
    guest.bones.Bip01RThigh.getWorldPosition(mark);
    mark.lerp(guest.bones.Bip01RCalf.getWorldPosition(target),.51);mark.y+=.081;
    driver.root.localToWorld(pole.set(-.33,1.16,.51));
    guest.reachFor("R",mark,pole,.15);guest.grasp("R",.23);
    guest.bones.Bip01LEye.getWorldPosition(mark);driver.attend(mark,.71*(1-smooth(age,1.7,2.5)));
    driver.bones.Bip01LEye.getWorldPosition(mark);guest.attend(mark,.54);
  }
  return {highFive,carryToHotel};
}
