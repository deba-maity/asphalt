import * as THREE from "three";
import {liftStart} from "./street-sequence.js";
import {embraceSurface,garmentFingers,surfacePalm} from "./embrace-surface.js";

const smooth=THREE.MathUtils.smoothstep;

// Standing marks at the end of the kiss double as the beginning of the lift.
export const liftMark={x:-1.30,z:2.48};

const v=()=>new THREE.Vector3();
function velocity(time,from,to){
  const q=THREE.MathUtils.clamp((time-from)/(to-from),0,1);
  return 6*q*(1-q)/(to-from);
}
const turn=(a,b,w)=>a+Math.atan2(Math.sin(b-a),Math.cos(b-a))*w;

// Direction for each recorded line. Jules acknowledges the onlookers on
// “let them look”; Noor drops her eyes before asking him to come closer.
const invitations={
  jules:{crowd:.86,down:.03,brow:.39,smile:.72,touch:-.16},
  noor:{crowd:0,down:.21,brow:.08,smile:.30,touch:.12},
  mira:{crowd:0,down:.07,brow:.20,smile:.48,touch:-.06},
  hana:{crowd:.18,down:.02,brow:.31,smile:.63,touch:.02},
  sable:{crowd:0,down:.03,brow:.12,smile:.38,touch:.08},
  vega:{crowd:.12,down:.07,brow:.36,smile:.67,touch:-.11}
};

// Each face and contact is measured on the performer in the scene. A taller
// guest still brushes the shoulder and meets the mouth on her own terms.
export function victoryKiss(driver,guest,samplePerson){
  const actors=[driver,guest],start=[[-1.03,2.55],[-2.17,2.37]];
  const lips=[v(),v()],ankles=[[v(),v()],[v(),v()]],aim=v(),current=v(),adjust=v(),offset=v(),pole=v();
  const palmWidth=v(),fingerDirection=v(),surfaceNormal=v();
  const contacts={
    shoulderBlade:embraceSurface(guest,"shoulderBlade"),waist:embraceSurface(guest,"waist"),
    jacketShoulder:embraceSurface(driver,"jacketShoulder"),sleeve:embraceSurface(driver,"sleeve")
  };
  const pads={
    shoulderBlade:garmentFingers(guest,guest.role,"shoulderBlade"),waist:garmentFingers(guest,guest.role,"waist"),
    jacketShoulder:garmentFingers(driver,guest.role,"jacketShoulder"),sleeve:garmentFingers(driver,guest.role,"sleeve")
  };
  const invitation=invitations[guest.role]??invitations.mira;
  const across=v().set(start[1][0]-start[0][0],0,start[1][1]-start[0][1]).normalize();
  const yaw=Math.atan2(across.x,across.z);
  function touch(a,side,other,patch,bone,x,y,z,weight,curl){
    if(weight<.002)return;
    other.bones["Bip01"+bone].getWorldPosition(aim);
    aim.add(offset.set(x,y,z).applyQuaternion(other.root.quaternion));
    const left=side==="L";
    if(a===guest && left){
      palmWidth.set(.97,.08,-.18);fingerDirection.set(-.17,-.28,-.95);
    }else if(a===guest){
      palmWidth.set(.38,-.67,-.64);fingerDirection.set(.28,.72,-.62);
    }else{
      palmWidth.set(left?.07:.93,left?.94:.12,left?.25:-.30);
      fingerDirection.set(left?.23:-.30,left?.12:-.34,left?-.97:-.89);
    }
    palmWidth.applyQuaternion(other.root.quaternion);fingerDirection.applyQuaternion(other.root.quaternion);
    if(contacts[patch]){
      contacts[patch](aim,surfaceNormal);
      aim.addScaledVector(surfaceNormal,.011);
      surfacePalm(left,palmWidth,fingerDirection,surfaceNormal);
    }
    a.turnPalm(side,palmWidth,fingerDirection,weight*.96);a.grasp(side,weight*curl);
    a.bones["Bip01"+side+"Finger21"].getWorldPosition(current).lerp(aim,weight);
    a.root.localToWorld(pole.set(left?.39:-.39,a===guest?1.22:1.06,.16));
    a.holdHand(side,current,pole,.32,true);
    a.settleFingers(side,pads[patch],smooth(weight,.54,.94));
  }
  return function perform(t){
    const close=smooth(t,12.66,13.41)*(1-smooth(t,14.31,14.99));
    const release=smooth(t,14.66,15.39),leave=smooth(t,15.06,liftStart);
    const firstWords=smooth(t,10.26,10.66)*(1-smooth(t,11.02,11.64));
    for(let i=0;i<2;i++){
      const a=actors[i],dir=i?-1:1,length=i?.485:.273;
      const from=i?10.71:11.49,to=i?12.64:13.08;
      const step=smooth(t,from,to),travel=length*step-.048*release;
      const fromX=start[i][0]+across.x*dir*travel,fromZ=start[i][1]+across.z*dir*travel;
      const endX=liftMark.x-(i?.43:0),endZ=liftMark.z-(i?.22:0);
      const x=THREE.MathUtils.lerp(fromX,endX,leave),z=THREE.MathUtils.lerp(fromZ,endZ,leave);
      const along=length*velocity(t,from,to)-.048*velocity(t,14.66,15.39);
      const rate=velocity(t,15.06,liftStart),pace=Math.hypot(across.x*dir*along+(endX-fromX)*rate,across.z*dir*along+(endZ-fromZ)*rate);
      const face=yaw+(i?Math.PI:0),endYaw=i?Math.PI-1.37:-Math.PI;
      const shift=smooth(t,i?12.08:12.33,i?13.28:13.39)*(1-smooth(t,14.28,15.04));
      const eyes=smooth(t,i?13.12:13.22,i?13.34:13.42)*(1-smooth(t,i?14.36:14.26,i?14.69:14.62));
      samplePerson(a,t,x,0,z,turn(face,endYaw,leave),length*step+leave*Math.hypot(endX-fromX,endZ-fromZ),pace,{look:0});
      a.expression({brow:.21*(1-close)+(i?invitation.brow*firstWords:0),asymmetry:(i?.18:-.13)*release+(i?.25*firstWords:0),
        squint:.34*release,inhaling:.40*Math.sin((t-10.5)*2.05+i*.75)*(1-close)});
      // The first touch settles through the chest. The guest then turns her
      // head slightly, with the driver's response following half a beat later.
      const respond=smooth(t,i?13.37:13.53,i?13.94:14.10)*(1-smooth(t,14.28,14.83));
      a.kissPosture((i?.123:.15)*shift+.022*respond,(i?.205:.26)*shift+(i?.061:.045)*respond,eyes);
      for(const [j,side] of ["L","R"].entries())a.bones["Bip01"+side+"Foot"].getWorldPosition(ankles[i][j]);
      if(close)a.lipContact(lips[i]);
    }
    adjust.subVectors(lips[1],lips[0]).addScaledVector(across,-.0008).clampLength(0,.28);
    driver.root.position.addScaledVector(adjust,.48*close);guest.root.position.addScaledVector(adjust,-.52*close);
    for(const [i,a] of actors.entries()){
      for(const [j,side] of ["L","R"].entries())a.stepFoot(side,ankles[i][j],i?.08*close:0,close);
      const other=actors[1-i],looking=1-close;
      other.bones[i?"Bip01REye":"Bip01LEye"].getWorldPosition(aim);
      if(i){
        aim.x+=invitation.crowd*.42*firstWords;aim.z+=invitation.crowd*.88*firstWords;
        aim.y-=invitation.down*firstWords;
      }
      aim.y-=.082*smooth(t,12.05,12.36)*(1-smooth(t,12.57,12.83));
      a.attend(aim,looking*(1-leave)*(i?.71:.66),looking*(1-leave)*.87);
    }
    const embrace=smooth(t,12.10,13.18)*(1-smooth(t,14.78,15.70));
    touch(driver,"R",guest,"shoulderBlade","LClavicle",.060,-.089,-.081,embrace,.18);
    touch(driver,"L",guest,"waist","Spine1",-.158,-.065,-.034,smooth(t,12.74,13.53)*(1-smooth(t,14.56,15.31)),.31);
    const shoulder=smooth(t,11.85+invitation.touch,12.96+invitation.touch)*(1-smooth(t,14.94,15.59));
    touch(guest,"L",driver,"jacketShoulder","RClavicle",-.077,.017,-.025,shoulder,.14);
    touch(guest,"R",driver,"sleeve","LUpperArm",.037,-.083,.053,smooth(t,12.96,13.67)*(1-smooth(t,14.53,15.15)),.17);
    guest.speak(t<12.70?guest.role+"-victory":null,t-10.24,invitation.smile*(1-close));
    driver.speak(null,0,.45*release);
  };
}
