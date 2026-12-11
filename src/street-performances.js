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
  const fingers=[new THREE.Vector3(),new THREE.Vector3()];
  const direction=new THREE.Vector3(),handMark=new THREE.Vector3();
  const pair=[driver,guest],inside=["L","R"];
  const swinging=[[false,false],[false,false]];
  let paired=false,lastWalk=-Infinity;
  function linkedWalk(time){
    if(!takes.promenadeWalk)return;
    // The matched left heel strikes are 27 samples apart. The repeat moves
    // 1.355 m; advancing the walkway by that distance keeps shoes planted.
    const elapsed=Math.max(0,time-13),cycle=27/24;
    const pace=1.07,phase=wrap(elapsed*pace,cycle);
    const loops=Math.floor(elapsed*pace/cycle);
    const travel=loops*1.355;
    for(const [role,a] of pair.entries()){
      const f=frames[role];takes.promenadeWalk(role,6/24+phase,f);
      const trackedX=.45+f[1],trackedZ=.45-(travel+f[0]+.70);
      a.root.position.set(trackedX,0,trackedZ);
      a.root.rotation.set(0,f[2]+Math.PI/2,0);
      const speed=1.355*pace/cycle;
      a.pose(elapsed,travel+phase*1.355/cycle,speed,{onFoot:false});a.bodyTake(f);
      for(let j=0;j<2;j++){
        // These channels measure the ankle lift in the paired capture.
        const lift=f[j?35:20];
        if(elapsed<lastWalk || elapsed-lastWalk>.30)swinging[role][j]=false;
        if(lift>.068)swinging[role][j]=true;
        if(swinging[role][j] && lift<.038){
          swinging[role][j]=false;a.footfall.count++;a.footfall.side=j?"R":"L";a.footfall.pace=speed;
        }
      }
    }
    lastWalk=elapsed;
    if(!paired){
      for(const [i,a] of pair.entries()){
        direction.copy(pair[1-i].root.position);a.root.worldToLocal(direction);
        inside[i]=direction.x>0?"L":"R";
      }
      paired=true;
    }
    // Match the inside hands after retargeting the paired walk to the two
    // different arm lengths. Their free arms keep the recorded swing.
    for(const [i,a] of pair.entries()){
      a.grasp(inside[i],i?.42:.37);
      a.bones["Bip01"+inside[i]+"Finger21"].getWorldPosition(fingers[i]);
    }
    handMark.lerpVectors(fingers[0],fingers[1],.51);handMark.y+=.065;
    for(const [i,a] of pair.entries()){
      target.copy(handMark);target.y+=i?.008:-.008;
      a.holdHand(inside[i],target);
    }
  }
  return {highFive,linkedWalk};
}
