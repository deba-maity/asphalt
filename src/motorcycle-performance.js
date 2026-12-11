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
  const supportHip=new THREE.Vector3(),supportKnee=new THREE.Vector3(),supportAnkle=new THREE.Vector3();
  function saddle(rear){
    seat.copy(rig.hips.position);
    if(rear){seat.x*=.33;seat.y+=.089-.13*(rig.standing||0);seat.z+=.465;}
    rig.frame.localToWorld(seat);bike.worldToLocal(seat);
    return seat;
  }
  function pavement(x,z,height,out){
    out.set(x,height+(data.contactMinY??0),z).applyQuaternion(road.quaternion);
    return bike.localToWorld(out);
  }
  function stand(rear,side,out){
    saddle(rear);
    return pavement(side*(rear?.75:.47),seat.z+(rear?.30:.045),0,out);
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
  function perform(actor,rear,progress,time,side=-1,exitTurn=0){
    if(!actor||!rig)return;
    const u=clamp(progress,0,1),settle=smooth(u,.20,.90),brace=smooth(u,.03,.32);
    const swing=smooth(u,.27,.79),arc=Math.sin(Math.PI*swing),weight=smooth(u,0,.13);
    const lean=rig.lean||0,tuck=rig.tuck||0,braking=rig.brace||0,standUp=rig.standing||0;
    const pushing=rear?0:(rig.backing||0),backStride=(rig.backMetres||0)*Math.PI*2/.72;
    const root=actor.root;root.visible=true;
    stand(rear,side,standing);saddle(rear);
    road.getWorldQuaternion(frame);if(data.leanRig)data.leanRig.getWorldQuaternion(frame);
    bike.getWorldQuaternion(orientation).slerp(frame,settle).multiply(turn);
    if(root.parent){
      root.parent.getWorldQuaternion(parentRotation);
      root.quaternion.copy(parentRotation.invert()).multiply(orientation);
      root.parent.getWorldScale(worldScale);root.scale.set(1/worldScale.x,1/worldScale.y,1/worldScale.z);
    }else{root.quaternion.copy(orientation);root.scale.setScalar(1);}
    root.rotateY(side*(1-settle)*.36+exitTurn*(1-smooth(u,0,.28)));
    placeRoot(actor,standing);
    actor.pose(time+(rear?.43:0),0,0,{onFoot:false,look:(rear?-.09:.05)+lean*.18,nod:.014*Math.sin(time*2.14)});
    const profile=data.spec?.profile;
    const reach=profile==="cruiser"?.55:profile==="dirt"||profile==="naked"?.79:1;
    const forward=rear?.64+tuck*.45:(reach+tuck*1.55-braking*.19+standUp*.17)*(1-.43*pushing);
    const glance=rear?.16*Math.sin(time*.61+.73)+.20+rig.gaze*.64:rig.gaze+pushing*(.92+.12*Math.sin(backStride*.25));
    actor.leanOnBike(brace*forward,!rear,brace*lean,brace*braking,brace*glance);
    actor.bones.Bip01Pelvis.getWorldPosition(hip);
    target.copy(seat);
    if(!rear){
      // Slide off the edge of a tall saddle at a standstill. A short rider
      // balances it on the ball of one boot with the other still on its peg.
      const high=clamp(seat.y-.88,0,.27);
      target.x-=(.075+high*.64)*rig.footDown*(1-pushing);
      target.x+=Math.sin(backStride)*.035*pushing;
      target.y-=(.048+high*.86)*rig.footDown+.037*pushing;
      target.z-=.064*pushing;
    }
    target.z-=rear?.005:reach<.8?.072:.037;
    // The chopper's forward controls sit ahead of its long bench. Slide
    // toward the tank to ride, then sit back to paddle it in reverse.
    if(!rear && data.spec?.asset==="chopper")target.z-=.135*(1-pushing);
    bike.localToWorld(target);
    target.y+=Math.sin(Math.PI*settle)*(rear?.16:.12);
    hip.lerp(target,settle);
    actor.bones.Bip01Pelvis.getWorldPosition(target);
    placeRoot(actor,standing.add(hip).sub(target));
    if(!rear && rig.footDown>.25 && u>.55){
      const support=pushing>.5 && rig.backFeet[0].lift>rig.backFeet[1].lift?1:0;
      const leg=support?"Bip01R":"Bip01L";
      actor.bones[leg+"Thigh"].getWorldPosition(supportHip);actor.bones[leg+"Calf"].getWorldPosition(supportKnee);
      actor.bones[leg+"Foot"].getWorldPosition(supportAnkle);
      const reach=supportHip.distanceTo(supportKnee)+supportKnee.distanceTo(supportAnkle);
      const offset=(rig.backFeet?.[support]?.z??0)*pushing;
      pavement(support?.31:-.31,seat.z-.045+offset,.085,target);target.sub(supportHip);
      const excess=clamp(target.length()-.985*reach,0,.16)*smooth(rig.footDown,.25,.94)*smooth(u,.55,.92);
      if(excess)placeRoot(actor,root.getWorldPosition(boot).addScaledVector(target.normalize(),excess));
    }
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
    const lifting=wearRoadHelmet(actor,bike,rear,u,helmetGrip),helmetHand=actor.role==="courier"?"L":"R";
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
      if(name===helmetHand && lifting)target.lerp(helmetGrip,lifting);
      bike.localToWorld(pole.set(sign*(.46+.1*Math.abs(lean)),seat.y+.22,seat.z-.13));
      actor.reachFor(name,target,pole,.34*contact);
      if(!rear)actor.turnPalm(name,gripAcross,gripForward,contact*(name===helmetHand?1-lifting:1));
      actor.grasp(name,contact*(rear?.44:.67),!rear && name==="R" && braking>.55);
      const peg=rear?data.rearFootrest:(data.footrest??[.36,.49,.24]);
      if(peg){
        (data.leanRig??road).localToWorld(boot.set(sign*peg[0],peg[1],peg[2]));
        boot.add(size.set(0,actor.ankleHeight[name],.085).applyQuaternion(frame));
      }else{
        bike.localToWorld(boot.copy(seat)).add(size.set(sign*.225,-.51,.015).applyQuaternion(frame));
      }
      if(!rear){
        const planted=name==="L"?rig.footDown:pushing;
        if(planted>.005){
          const step=rig.backFeet?.[i];
          pavement(sign*.31,seat.z-.045+(step?.z??0)*pushing,.085+(step?.lift??0)*pushing,target);
          boot.lerp(target,planted);
        }
      }
      if(!rear && data.fallLeft>0 && sign===-data.fallSide){
        const brace=smooth(data.fallLeft,.08,.60)*(1-smooth(data.fallLeft,1.12,1.40));
        pavement(sign*.48,seat.z+.18,actor.ankleHeight[name],target);
        boot.lerp(target,brace*.90);
      }
      const plant=near?(rear?smooth(u,.10,.45):smooth(u,.60,.95)):swing;
      const standX=side*(rear?.75:.47);
      pavement(standX+sign*.102,seat.z+(rear?.30:.045)+(near?-.045:.08),.092,target);
      handAxes.copy(target).lerp(boot,plant);
      if(!near){
        // Clear the tail first and bring the knee forward onto the far side.
        const height=bike.localToWorld(size.set(0,seat.y+.165,seat.z)).y;
        handAxes.y+=arc*Math.max(.30,height-lerp(target.y,boot.y,.5));
        bike.getWorldQuaternion(parentRotation);
        handAxes.add(size.set(side*.045*arc,0,.32*arc).applyQuaternion(parentRotation));
      }else handAxes.y+=(rear?.13:.05)*Math.sin(plant*Math.PI);
      bike.localToWorld(pole.set(sign*(.35+.13*arc+.05*Math.abs(lean)),seat.y-.21,seat.z-.47));
      actor.stepFoot(name,handAxes,(near?.11:.34)*arc+(rig.backFeet?.[i]?.roll??0)*pushing,weight,pole);
    }
  }
  return {stand,perform,bagHandle};
}
