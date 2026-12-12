import * as THREE from "three";
import {wearRoadHelmet} from "./riding-helmet.js";
import {jacketHandholds,surfacePalm} from "./embrace-surface.js";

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
  const helmetGrip=new THREE.Vector3(),helmetSupport=new THREE.Vector3(),waist=[new THREE.Vector3(),new THREE.Vector3()];
  const shoulders=[new THREE.Vector3(),new THREE.Vector3()];
  const jacket=Array.from({length:36},()=>new THREE.Vector3()),normals=jacket.map(()=>new THREE.Vector3());
  const handholds=[new THREE.Vector3(),new THREE.Vector3()],clothNormals=[new THREE.Vector3(),new THREE.Vector3()];
  let lead=null,readCloth=null,clothReady=false;
  const grips=[0,0];let support=0;
  function clothPoint(side,pad,point,normal){
    const i=6*side+pad;
    point.copy(jacket[i]).lerp(jacket[12+i],grips[side]).lerp(jacket[24+i],support);
    normal.copy(normals[i]).lerp(normals[12+i],grips[side]).lerp(normals[24+i],support).normalize();
    // The thumb, index and middle pad sweep around the fuller front of
    // the jacket. Their arc is wider than the palm's path up the back.
    const curve=pad>=1 && pad<=3?.122:.072;
    point.addScaledVector(normal,curve*support*(1-support));
  }
  const fingerPads=[0,1].map(side=>(points,ns)=>{
    for(let i=0;i<5;i++)clothPoint(side,i+1,points[i],ns[i]);
  });
  for(let side=0;side<2;side++)fingerPads[side].closest=(pad,point,normal)=>readCloth.closest(side,pad,point,normal);
  let waistReady=false;
  const handAxes=new THREE.Vector3(),orientation=new THREE.Quaternion();
  const gripAcross=new THREE.Vector3(),gripForward=new THREE.Vector3(),forkBasis=new THREE.Quaternion();
  const rimForward=new THREE.Vector3(),rimAcross=new THREE.Vector3(),rimBasis=new THREE.Quaternion();
  const supportHip=new THREE.Vector3(),supportKnee=new THREE.Vector3(),supportAnkle=new THREE.Vector3();
  const rackShoulder=new THREE.Vector3(),rackElbow=new THREE.Vector3(),rackWrist=new THREE.Vector3();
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
    const fitting=clamp(progress,0,1);
    // Put the shell on while both boots still carry weight. Once one hand
    // has returned to the driver's shoulder the far leg can clear the seat.
    const u=rear?clamp((fitting-.32)/.68,0,1):fitting;
    const settle=smooth(u,.20,.90),brace=smooth(u,.03,.32);
    const swing=smooth(u,.27,.79),arc=Math.sin(Math.PI*swing),weight=smooth(u,0,.13);
    const lean=rig.lean||0,tuck=rig.tuck||0,braking=rig.brace||0,standUp=rig.standing||0;
    const pushing=rear?0:(rig.backing||0),backStride=(rig.backMetres||0)*Math.PI*2/.72;
    const flinch=rear?(rig.startle||0):0,hold=rear?(rig.clutch||0):0;
    const load=rear?(rig.pillionLoad||0):0,passengerBank=rig.pillionBank??lean;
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
    const watchRack=rear?(1-smooth(fitting,.12,.37)):0;
    const clearRim=rear?smooth(fitting,.17,.32)*(1-smooth(fitting,.43,.59)):0;
    actor.pose(time+(rear?.43:0),0,0,{onFoot:false,look:(rear?-.09:.05)+lean*.18-side*.20*watchRack,
      nod:.014*Math.sin(time*2.14)-flinch*.11+.16*watchRack-.12*clearRim,mouth:flinch*.27});
    const profile=data.spec?.profile;
    const reach=profile==="cruiser"?.55:profile==="dirt"||profile==="naked"?.79:1;
    const wind=rig.windTuck||0;
    const highStop=profile==="dirt"?rig.footDown:0;
    const forward=rear?.61+wind*(.37+.37*reach)+hold*.78-flinch*.49-load*.10+.50*highStop:(reach+tuck*1.55-braking*.19+standUp*.17)*(1-.43*pushing);
    const call=rear && rig.call,callAge=call?rig.callTime-call.time:0;
    const lookBack=call?smooth(callAge,0,.24)*(1-smooth(callAge,.93,1.65)):0;
    const peeking=wind*(.60-.56*passengerBank)+flinch*.24;
    const glance=rear?.11*Math.sin(time*.61+.73)+.16+rig.gaze*.64+flinch*.36-(call?.side||0)*lookBack*1.04:rig.gaze+pushing*(.92+.12*Math.sin(backStride*.25));
    actor.leanOnBike(brace*forward,!rear,brace*(rear?passengerBank:lean),brace*(braking+flinch*1.8),brace*glance,rear?brace*peeking:0);
    if(flinch>.015)actor.expression({brow:flinch*.83,inhaling:flinch,squint:-flinch*.15});
    if(call)actor.speak(call.stem,callAge,.19*lookBack);
    actor.bones.Bip01Pelvis.getWorldPosition(hip);
    target.copy(seat);
    if(rear){
      target.x+=(passengerBank-lean)*.046+.028*wind-.064*highStop;
      target.z+=.022*load+.022*flinch-.034*hold-.052*highStop;
      target.y+=.012*flinch-.010*hold;
    }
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
    if(data.spec?.asset==="chopper")target.z-=rear?.058:.135*(1-pushing);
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
      actor.bones.Bip01Pelvis.getWorldPosition(hip);actor.bones.Bip01Spine2.getWorldPosition(target);
      for(let i=0;i<2;i++){
        waist[i].copy(hip);
        waist[i].lerp(target,i?.53:.44).add(size.set(i?.165:-.165,0,.039).applyQuaternion(frame));
        actor.bones[i?"Bip01RUpperArm":"Bip01LUpperArm"].getWorldPosition(shoulders[i]);
        shoulders[i].add(size.set(i?.012:-.012,-.040,.072).applyQuaternion(frame));
      }
      waistReady=true;
    }
    if(rear){
      support=Math.max(rig.footDown*(profile==="dirt"?1:.50),flinch*(data.spec.asset==="chopper"?.62:.21));
      grips[0]=rig.followGrip||0;grips[1]=hold;
      for(let i=0;i<2;i++){
        const point=handholds[i],normal=clothNormals[i],sign=i?1:-1;
        if(!waistReady){rig.hips.getWorldPosition(point).add(size.set(sign*.17,.20,-.062).applyQuaternion(frame));continue;}
        if(clothReady){
          clothPoint(i,0,point,normal);point.addScaledVector(normal,.010);
        }else point.copy(waist[i]).lerp(shoulders[i],support*.61);
        if(sign===side)point.lerp(shoulders[i],smooth(fitting,.36,.55)*(1-smooth(u,.69,.98)));
      }
      if(rig.footDown>.02 || flinch>.01){
        actor.fitBars(handholds[0],handholds[1],smooth(fitting,.53,.85));
      }
    }
    const helmetHand=actor.role==="courier"?"L":"R";
    const lifting=wearRoadHelmet(actor,bike,rear,fitting,helmetGrip,helmetSupport);
    const fetchShell=lifting*(1-smooth(fitting,.16,.40));
    if(fetchShell>.001){
      // Step the weight over the planted near boot. On a tall dirt bike
      // the shell would otherwise leave the tail ahead of the rider's hand.
      const arm="Bip01"+helmetHand,other=helmetHand==="R"?"L":"R";
      actor.bones[arm+"UpperArm"].getWorldPosition(rackShoulder);
      actor.bones[arm+"Forearm"].getWorldPosition(rackElbow);actor.bones[arm+"Hand"].getWorldPosition(rackWrist);
      const reach=rackShoulder.distanceTo(rackElbow)+rackElbow.distanceTo(rackWrist);
      target.subVectors(helmetGrip,rackShoulder);
      const shift=clamp(target.length()-reach*.85,0,.32)*fetchShell;
      if(shift)placeRoot(actor,root.getWorldPosition(boot).addScaledVector(target.normalize(),shift));
      actor.bones["Bip01"+other+"Hand"].getWorldPosition(rackWrist);
      actor.fitBars(helmetHand==="L"?helmetGrip:rackWrist,helmetHand==="R"?helmetGrip:rackWrist,fetchShell);
      wearRoadHelmet(actor,bike,rear,fitting,helmetGrip,helmetSupport);
    }
    if(lifting)actor.roadHelmet.getWorldQuaternion(rimBasis);
    if(!rear)data.handlebars.getWorldQuaternion(forkBasis);
    for(const [i,name] of ["L","R"].entries()){
      const sign=i?1:-1,near=sign===side;
      // On the road the driver uses the moving handlebars and foot controls.
      // The person behind holds the waist and uses the separate rear pegs.
      if(rear){
        hand.copy(handholds[i]);
        gripForward.set(-sign*.21,.12,-1).normalize().applyQuaternion(frame);
        gripAcross.set(0,1,.12).normalize().applyQuaternion(frame);
        if(clothReady)surfacePalm(name==="L",gripAcross,gripForward,clothNormals[i]);
      }else{
        rig.arms[i].glove.getWorldPosition(hand);
        gripForward.set(0,-.22-braking*.11,-1).normalize().applyQuaternion(forkBasis);
        gripAcross.set(-sign,0,0).applyQuaternion(forkBasis);
      }
      hand.addScaledVector(gripForward,-actor.palmLength[name]);
      const contact=rear?smooth(u,near?.05:.22,near?.31:.56):smooth(u,near?.025:.10,near?.30:.44);
      actor.bones["Bip01"+name+"Hand"].getWorldPosition(target).lerp(hand,contact);
      const rimContact=name===helmetHand?lifting:rear && actor.role!=="courier"?lifting*smooth(fitting,.11,.28):0;
      if(rimContact){
        rimForward.set(0,.94,-.34).applyQuaternion(rimBasis);
        rimAcross.set(0,.34,.94).applyQuaternion(rimBasis);
        hand.copy(name===helmetHand?helmetGrip:helmetSupport).addScaledVector(rimForward,-actor.palmLength[name]);
        target.lerp(hand,rimContact);
      }
      bike.localToWorld(pole.set(sign*(.46+.1*Math.abs(lean)),seat.y+.22,seat.z+(rear?.12:-.13)));
      actor.reachFor(name,target,pole,Math.max(.34*contact,.78*rimContact));
      actor.turnPalm(name,gripAcross,gripForward,contact*(1-rimContact));
      if(rimContact)actor.turnPalm(name,rimAcross,rimForward,rimContact);
      const curl=rear && clothReady && !rimContact?.13+.10*hold+.035*flinch:rear?.44+.31*hold+.19*flinch:.67;
      actor.curlFingers(name,Math.max(contact*curl,rimContact*.53),!rear && name==="R" && braking>.55);
      if(rear && clothReady && (name!=="R" || actor.role!=="courier"))
        actor.gripJacket(name,fingerPads[i],smooth(fitting,.79,.98),curl);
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
      const kneeWidth=.35+.13*arc+.05*Math.abs(lean)-(rear?.045*hold:0);
      bike.localToWorld(pole.set(sign*kneeWidth,seat.y-.21,seat.z-.47));
      actor.stepFoot(name,handAxes,(near?.11:.34)*arc+(rig.backFeet?.[i]?.roll??0)*pushing,Math.max(weight,fetchShell),pole);
    }
    if(rear && call?.rivalPosition){
      // Catch the rival with the eyes first, then turn the helmet. Keep the
      // target attached to the other vehicle as it falls behind.
      const eyes=smooth(callAge,0,.075)*(1-smooth(callAge,.85,1.30));
      target.copy(call.rivalPosition);target.y+=call.rivalEyeHeight;
      actor.attend(target,.21*lookBack,.92*eyes,.36);
    }else if(rear && flinch>.02 && lead){
      lead.bones.Bip01Head.getWorldPosition(target);
      actor.attend(target,0,.7*flinch);
    }
    if(!rear && data.pillion){
      if(lead!==actor){lead=actor;readCloth=jacketHandholds(actor);}
      clothReady=!!readCloth?.(jacket,normals);
    }
  }
  return {stand,perform,bagHandle};
}
