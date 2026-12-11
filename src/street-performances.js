import * as THREE from "three";
import {liftMark} from "./victory-kiss.js";
import {liftStart} from "./street-sequence.js";
import {embraceSurface,garmentFingers,surfacePalm} from "./embrace-surface.js";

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
  const mark=new THREE.Vector3(),pelvis=new THREE.Vector3(),pole=new THREE.Vector3(),ground=new THREE.Vector3();
  const across=new THREE.Vector3(),long=new THREE.Vector3(),normal=new THREE.Vector3();
  const holds=takes.promenadeWalk?{
    ribs:embraceSurface(guest,"ribs"),thigh:embraceSurface(guest,"thigh"),
    collar:embraceSurface(driver,"collar"),chest:embraceSurface(driver,"chest")
  }:{};
  const pads=takes.promenadeWalk?{
    ribs:garmentFingers(guest,guest.role,"ribs"),thigh:garmentFingers(guest,guest.role,"thigh"),
    collar:garmentFingers(driver,guest.role,"collar"),chest:garmentFingers(driver,guest.role,"chest")
  }:{};
  function fitGrip(actor,side,surface,amount,curl,clearance){
    if(surface){
      surface(mark,normal);
      mark.addScaledVector(normal,clearance);
      surfacePalm(side==="L",across,long,normal);
    }
    actor.turnPalm(side,across,long,amount);
    actor.grasp(side,curl);
  }
  const swinging=[false,false],first=new Float32Array(40);
  const shoeTurn=new THREE.Euler(0,0,0,"YXZ"),soleOrientation=new THREE.Quaternion();
  takes.promenadeWalk?.(0,6/24,first);
  let previous=-Infinity;
  function carryToHotel(age,hotel){
    if(!takes.promenadeWalk)return;
    const bend=smooth(age,.12,.72)*(1-smooth(age,.76,1.50)),lift=smooth(age,.74,1.51);
    const catchWeight=Math.sin(Math.PI*smooth(age,1.34,1.79));
    const cycle=27/24,cadence=.99,ramp=.72,t=Math.max(0,age-1.58),q=Math.min(1,t/ramp);
    const elapsed=ramp*q**3*(1-.5*q)+Math.max(0,t-ramp);
    const phase=wrap(elapsed*cadence,cycle),loops=Math.floor(elapsed*cadence/cycle),frame=frames[0];
    takes.promenadeWalk(0,6/24+phase,frame);
    const metres=loops*1.355+frame[0]-first[0],weight=smooth(age,1.49,2.17);
    const originX=hotel?.36:liftMark.x,originZ=hotel?-2.55:liftMark.z;
    driver.root.position.set(originX+(frame[1]-first[1])*weight+.025*bend,-.205*bend-.026*catchWeight,originZ-metres);
    driver.root.rotation.set(0,Math.PI+(frame[2]-first[2])*weight,0);
    driver.pose(age+liftStart,metres,0,{onFoot:false});
    if(weight)driver.bodyTake(frame,weight,0,.35);
    driver.cradlePosture(lift,bend,true);
    if(weight<1){
      for(const side of ["L","R"]){
        const left=side==="L";
        mark.set(originX+(left?-.133:.134),driver.ankleHeight[side],originZ+(left?.135:-.12));
        driver.root.localToWorld(pole.set(left?.14:-.14,.53,.49));
        driver.stepFoot(side,mark,0,1-weight,pole);
      }
    }
    for(let i=0;i<2;i++){
      const ankle=frame[i?35:20];
      if(age<previous || age-previous>.3)swinging[i]=false;
      if(ankle>.068)swinging[i]=true;
      if(t>0 && swinging[i] && ankle<.038){
        swinging[i]=false;driver.footfall.count++;driver.footfall.side=i?"R":"L";driver.footfall.pace=1.18;
      }
    }
    previous=age;
    guest.root.position.copy(driver.root.position);
    const stride=phase/cycle*2*Math.PI;
    const swing=.030*Math.sin(stride-.72)*weight,bob=.012*Math.sin(stride*2-.48)*weight;
    guest.root.rotation.set(-.84*lift+swing*.29,driver.root.rotation.y-1.37-.14*lift,.055*lift+swing*.18,"YXZ");
    guest.pose(age+liftStart,0,0,{onFoot:false});
    guest.cradlePosture(lift,bend,false);
    driver.root.localToWorld(mark.set(lerp(.43,-.086,lift),.91+.151*lift+bob,lerp(.22,.228,lift)));
    guest.bones.Bip01Pelvis.getWorldPosition(pelvis);
    guest.root.position.add(mark.sub(pelvis));
    driver.root.localToWorld(mark.set(.208,1.48,.076));
    guest.leanToContact(guest.bones.Bip01Neck,mark,lift*(.47+.15*smooth(age,2.85,4.13)));
    for(const [i,side] of ["L","R"].entries()){
      // One heel leaves first. Until weight has reached the supporting arm,
      // each sole keeps its original world-space mark under the bent knees.
      const air=smooth(age,.81+i*.11,1.55+i*.09),spread=i?-.125:.125;
      ground.set(originX-.43+(i?.025:-.032),guest.ankleHeight[side],originZ-.22+(i?.128:-.129));
      driver.root.localToWorld(mark.set(-.59-i*.105,.65+bob+spread*.48+swing*(i?.65:1),.31+spread+.45*swing));
      mark.lerp(ground,1-air);
      driver.root.localToWorld(pole.set(-.83,1.20,.36+spread));
      // Once the heel is free, gravity points the toe below the ankle.
      // A carried boot does not inherit the backward tilt of the torso.
      shoeTurn.set(air*(.32+i*.069+.066*Math.sin(stride-.76+i*.38)*weight),guest.root.rotation.y,(i?-.057:.043)*air,"YXZ");
      soleOrientation.setFromEuler(shoeTurn);
      guest.stepFoot(side,mark,0,1,pole,soleOrientation);
    }
    function support(side,joint,amount){
      const back=side==="L";
      guest.bones[joint].getWorldPosition(mark);
      if(!back)mark.lerp(guest.bones.Bip01LThigh.getWorldPosition(target),.34);
      mark.y-=back?.027:.073;
      driver.root.getWorldDirection(target);mark.addScaledVector(target,back?-.065:.067);
      across.set(back?0:1,back?1:0,0).applyQuaternion(driver.root.quaternion);
      long.set(back?.07:.12,back?.42:.40,1).applyQuaternion(driver.root.quaternion);
      fitGrip(driver,side,back?holds.ribs:holds.thigh,.95*amount,(back?.14:.19)*amount,.010);
      driver.bones["Bip01"+side+"Finger21"].getWorldPosition(target).lerp(mark,amount);
      driver.root.localToWorld(pole.set(back?.48:-.44,back?1.01:.71,back?.04:.12));
      driver.holdHand(side,target,pole,.41,true);
      driver.settleFingers(side,back?pads.ribs:pads.thigh,smooth(amount,.64,.97));
    }
    support("L","Bip01Spine2",smooth(age,.09,.77));
    support("R","Bip01LCalf",smooth(age,.24,1.13));
    const hold=smooth(age,0,.62);
    driver.bones.Bip01LClavicle.getWorldPosition(mark);
    mark.add(target.set(.049,.033,-.046).applyQuaternion(driver.root.quaternion));
    across.set(.03,0,-1).applyQuaternion(driver.root.quaternion);
    long.set(-.97,-.22,-.04).applyQuaternion(driver.root.quaternion);
    fitGrip(guest,"R",holds.collar,hold*.94,.18*hold,.009);
    guest.bones.Bip01RFinger21.getWorldPosition(target).lerp(mark,hold);
    driver.root.localToWorld(pole.set(.48,1.51,-.03));
    guest.holdHand("R",target,pole,.28,true);
    guest.settleFingers("R",pads.collar,smooth(hold,.64,.97));
    driver.bones.Bip01Spine2.getWorldPosition(mark);
    mark.add(target.set(.040,.030,.143).applyQuaternion(driver.root.quaternion));
    across.set(.99,.08,0).applyQuaternion(driver.root.quaternion);
    long.set(-.14,.93,-.17).applyQuaternion(driver.root.quaternion);
    fitGrip(guest,"L",holds.chest,.94*lift,.14*lift,.010);
    guest.bones.Bip01LFinger21.getWorldPosition(target).lerp(mark,lift);
    driver.root.localToWorld(pole.set(-.10,1.32,.70));
    guest.holdHand("L",target,pole,.21,true);
    guest.settleFingers("L",pads.chest,smooth(lift,.64,.97));
    const porter=smooth(age,3.00,3.72)*(1-smooth(age,4.28,4.93));
    const threshold=smooth(age,4.38,4.93)*(1-smooth(age,5.33,5.89));
    const glance=(1-smooth(age,1.89,2.76))+.95*smooth(age,5.25,6.15);
    guest.bones.Bip01REye.getWorldPosition(mark);mark.y-=.24*bend;
    driver.root.localToWorld(target.set(.04-.52*porter,1.53-.30*threshold,.71));
    target.lerp(mark,glance);driver.attend(target,.90,.93,.83);
    driver.expression({squint:.45*glance,brow:.19*bend+.15*porter,asymmetry:.15*lift});
    if(age>2.7)driver.speak(null,0,.20+.52*glance);
    driver.bones.Bip01LEye.getWorldPosition(mark);guest.attend(mark,.79,.88,.73);
    const smile=.25*lift+.52*smooth(age,5.63,6.73);
    guest.speak(null,0,smile);guest.expression({brow:.29*bend,squint:.36*lift+.18*smile,inhaling:.28*catchWeight});
  }
  return {highFive,carryToHotel};
}
