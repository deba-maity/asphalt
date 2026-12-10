import * as THREE from "three";
import {wearRoadHelmet} from "./riding-helmet.js";

const {lerp,smoothstep:smooth,clamp}=THREE.MathUtils;
const turn=new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(0,1,0),Math.PI);

// All targets come from this particular bike. Progress can run backwards for a
// dismount. The planted foot, the hip and the boot crossing the saddle each
// have their own timing, so the rider never slides sideways through the tank.
export function motorcyclePerformance(bike){
  const data=bike.userData,rig=data.rider,road=data.roadRig;
  const seat=new THREE.Vector3(),target=new THREE.Vector3(),standing=new THREE.Vector3(),boot=new THREE.Vector3();
  const hip=new THREE.Vector3(),pole=new THREE.Vector3(),hand=new THREE.Vector3(),size=new THREE.Vector3();
  const frame=new THREE.Quaternion(),parentRotation=new THREE.Quaternion(),worldScale=new THREE.Vector3();
  const helmetGrip=new THREE.Vector3(),waist=[new THREE.Vector3(),new THREE.Vector3()];
  let waistReady=false;
  const handAxes=new THREE.Vector3(),orientation=new THREE.Quaternion();
  const gripAcross=new THREE.Vector3(),gripForward=new THREE.Vector3(),forkBasis=new THREE.Quaternion();
  function saddle(rear){
    seat.copy(rig.hips.position);
    if(rear){seat.x*=.33;seat.y+=.089-.13*(rig.standing||0);seat.z+=.465;}
    rig.frame.localToWorld(seat);bike.worldToLocal(seat);
    return seat;
  }
  function stand(rear,side,out){
    saddle(rear);
    return bike.localToWorld(out.set(side*(rear?.52:.47),0,seat.z+(rear?.10:.045)));
  }
  function bagHandle(out){
    saddle(true);bike.localToWorld(out.copy(seat));
    (data.leanRig??road).getWorldQuaternion(frame);
    return out.add(size.set(.31,.072,.105).applyQuaternion(frame));
  }
  function placeRoot(actor,world){
    const p=actor.root.parent;
    actor.root.position.copy(world);
    if(p)p.worldToLocal(actor.root.position);
    actor.root.updateWorldMatrix(false,false);
  }
  function perform(actor,rear,progress,time,side=-1){
    if(!actor||!rig)return;
    const u=clamp(progress,0,1),settle=smooth(u,.20,.90),brace=smooth(u,.03,.32);
    const swing=smooth(u,.27,.79),arc=Math.sin(Math.PI*swing),weight=smooth(u,0,.13);
    const lean=rig.lean||0,tuck=rig.tuck||0,braking=rig.brace||0,standUp=rig.standing||0;
    const root=actor.root;root.visible=true;
    stand(rear,side,standing);saddle(rear);
    road.getWorldQuaternion(frame);if(data.leanRig)data.leanRig.getWorldQuaternion(frame);
    bike.getWorldQuaternion(orientation).slerp(frame,settle).multiply(turn);
    if(root.parent){
      root.parent.getWorldQuaternion(parentRotation);
      root.quaternion.copy(parentRotation.invert()).multiply(orientation);
      root.parent.getWorldScale(worldScale);root.scale.set(1/worldScale.x,1/worldScale.y,1/worldScale.z);
    }else{root.quaternion.copy(orientation);root.scale.setScalar(1);}
    root.rotateY(side*(1-settle)*.36);
    placeRoot(actor,standing);
    actor.pose(time+(rear?.43:0),0,0,{onFoot:false,look:(rear?-.09:.05)+lean*.18,nod:.014*Math.sin(time*2.14)});
    const profile=data.spec?.profile;
    const reach=profile==="cruiser"?.55:profile==="dirt"||profile==="naked"?.79:1;
    const forward=rear?.64+tuck*.45:reach+tuck*1.55-braking*.19+standUp*.17;
    const glance=rear?.16*Math.sin(time*.61+.73)+.20+rig.gaze*.64:rig.gaze;
    actor.leanOnBike(brace*forward,!rear,brace*lean,brace*braking,brace*glance);
    actor.bones.Bip01Pelvis.getWorldPosition(hip);
    target.copy(seat);
    if(!rear){
      // Slide off the edge of a tall saddle at a standstill. A short rider
      // balances it on the ball of one boot with the other still on its peg.
      const high=clamp(seat.y-.88,0,.27);
      target.x-=(.075+high*.64)*rig.footDown;
      target.y-=(.048+high*.86)*rig.footDown;
    }
    target.z-=rear?.005:reach<.8?.072:.037;
    bike.localToWorld(target);
    target.y+=Math.sin(Math.PI*settle)*(rear?.16:.12);
    hip.lerp(target,settle);
    actor.bones.Bip01Pelvis.getWorldPosition(target);
    placeRoot(actor,standing.add(hip).sub(target));
    if(!rear){
      rig.arms[0].glove.getWorldPosition(target);rig.arms[1].glove.getWorldPosition(boot);
      actor.fitBars(target,boot,smooth(u,.26,.80));
      for(const [i,sideName] of ["L","R"].entries()){
        actor.bones["Bip01"+sideName+"Thigh"].getWorldPosition(waist[i]);
        actor.bones.Bip01Spine1.getWorldPosition(target);
        waist[i].lerp(target,.51).add(size.set(i?.104:-.104,-.012,.044).applyQuaternion(frame));
      }
      waistReady=true;
    }
    const lifting=wearRoadHelmet(actor,bike,rear,u,helmetGrip);
    if(!rear)data.handlebars.getWorldQuaternion(forkBasis);
    for(const [i,name] of ["L","R"].entries()){
      const sign=i?1:-1,near=sign===side;
      // On the road the driver uses the moving handlebars and foot controls.
      // The person behind holds the waist and uses the separate rear pegs.
      if(rear){
        if(waistReady)hand.copy(waist[i]);
        else rig.hips.getWorldPosition(hand).add(size.set(sign*.17,.20,-.062).applyQuaternion(frame));
      }else{
        rig.arms[i].glove.getWorldPosition(hand);
        gripForward.set(0,-.22-braking*.11,-1).normalize().applyQuaternion(forkBasis);
        gripAcross.set(-sign,0,0).applyQuaternion(forkBasis);
        hand.addScaledVector(gripForward,-actor.palmLength[name]);
      }
      const contact=rear?smooth(u,near?.05:.22,near?.31:.56):smooth(u,near?.025:.10,near?.30:.44);
      actor.bones["Bip01"+name+"Hand"].getWorldPosition(target).lerp(hand,contact);
      if(name==="R" && lifting)target.lerp(helmetGrip,lifting);
      bike.localToWorld(pole.set(sign*(.46+.1*Math.abs(lean)),seat.y+.22,seat.z-.13));
      actor.reachFor(name,target,pole,.34*contact);
      if(!rear)actor.turnPalm(name,gripAcross,gripForward,contact*(name==="R"?1-lifting:1));
      actor.grasp(name,contact*(rear?.44:.67),!rear && name==="R" && braking>.55);
      if(rear){
        bike.localToWorld(boot.copy(seat)).add(size.set(sign*.225,-.51,.015).applyQuaternion(frame));
      }else{
        const peg=data.footrest||[.36,.49,.24];
        (data.leanRig??road).localToWorld(boot.set(peg[0]*sign,peg[1]+.09,peg[2]+.02));
        if(name==="L" && rig.footDown>.005){
          bike.localToWorld(target.set(-.31,.085,seat.z-.045));
          boot.lerp(target,rig.footDown);
        }
      }
      const plant=near?(rear?smooth(u,.10,.45):smooth(u,.60,.95)):swing;
      const standX=side*(rear?.52:.47);
      bike.localToWorld(target.set(standX+sign*.102,.092,seat.z+(rear?.10:.045)+(near?-.045:.08)));
      handAxes.copy(target).lerp(boot,plant);
      if(!near){
        // Clear the tail first and bring the knee forward onto the far side.
        const height=bike.localToWorld(size.set(0,seat.y+.165,seat.z)).y;
        handAxes.y+=arc*Math.max(.30,height-lerp(target.y,boot.y,.5));
        bike.getWorldQuaternion(parentRotation);
        handAxes.add(size.set(side*.045*arc,0,.32*arc).applyQuaternion(parentRotation));
      }else handAxes.y+=(rear?.13:.05)*Math.sin(plant*Math.PI);
      bike.localToWorld(pole.set(sign*(.35+.13*arc+.05*Math.abs(lean)),seat.y-.21,seat.z-.47));
      actor.stepFoot(name,handAxes,(near?.11:.34)*arc,weight,pole);
    }
  }
  return {stand,perform,bagHandle};
}
