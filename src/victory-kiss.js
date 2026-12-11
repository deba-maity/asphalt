import * as THREE from "three";

const smooth=THREE.MathUtils.smoothstep;
export const promenadeStart=16.15;
const v=()=>new THREE.Vector3();
function velocity(time,from,to){
  const q=THREE.MathUtils.clamp((time-from)/(to-from),0,1);
  return 6*q*(1-q)/(to-from);
}

// The two marks and both faces are measured in the same street coordinates.
// The guest closes the last step. Feet keep their marks during the lean so
// differing face heights are absorbed through the knees and upper body.
export function victoryKiss(driver,guest,samplePerson){
  const lips=[v(),v()],ankles=[[v(),v()],[v(),v()]],aim=v(),current=v(),adjust=v(),spare=v();
  const actors=[driver,guest],start=[[-1.03,2.55],[-2.17,2.37]];
  const across=spare.set(start[1][0]-start[0][0],0,start[1][1]-start[0][1]).normalize().clone();
  const yaw=Math.atan2(across.x,across.z);
  function mouth(actor,out){
    actor.bones.Bip01MUpperLip.getWorldPosition(out);
    actor.bones.Bip01MBottomLip.getWorldPosition(spare);return out.lerp(spare,.32);
  }
  return function perform(t){
    const gather=smooth(t,10.65,12.98),close=smooth(t,12.43,13.38)*(1-smooth(t,14.27,15.00));
    const touch=smooth(t,12.04,13.14)*(1-smooth(t,14.83,15.70));
    const lead=smooth(t,15.20,promenadeStart),release=smooth(t,14.68,15.54);
    for(let i=0;i<2;i++){
      const a=actors[i],dir=i?-1:1,length=i?.490:.265;
      const u=i?gather:smooth(t,11.40,13.02),from=i?10.65:11.40,to=i?12.98:13.02;
      const along=length*velocity(t,from,to)-.063*velocity(t,14.68,15.54);
      const leaving=velocity(t,15.20,promenadeStart);
      const pace=Math.hypot(across.x*dir*along+(i?-.21:-.12)*leaving,across.z*dir*along-.10*leaving);
      const step=length*u-.063*release,face=yaw+(i?Math.PI:0);
      const x=start[i][0]+across.x*dir*step+(i?-.21:-.12)*lead;
      const z=start[i][1]+across.z*dir*step-.10*lead;
      const targetYaw=face+Math.atan2(Math.sin(-2.75-face),Math.cos(-2.75-face))*lead*(i?.64:.37);
      samplePerson(a,t,x,0,z,targetYaw,length*u,pace,{look:0,nod:(i?-.055:.045)*close});
      a.kissPosture((i?.105:.14)*close,(i?.21:.26)*close,close);
      for(const [j,side] of ["L","R"].entries())a.bones["Bip01"+side+"Foot"].getWorldPosition(ankles[i][j]);
      mouth(a,lips[i]);
    }
    adjust.subVectors(lips[1],lips[0]);adjust.addScaledVector(across,-.008);
    adjust.clampLength(0,.265);
    driver.root.position.addScaledVector(adjust,.48*close);
    guest.root.position.addScaledVector(adjust,-.52*close);
    for(let i=0;i<2;i++){
      const a=actors[i],other=actors[1-i];
      for(const [j,side] of ["L","R"].entries())a.stepFoot(side,ankles[i][j],i?.14*close:0,close);
      if(touch>0){
        const side=i?"L":"R",otherSide=i?"R":"L";
        other.root.localToWorld(aim.set(otherSide==="L"?.225:-.225,i?1.37:1.08,i?.082:-.025));
        a.bones["Bip01"+side+"Hand"].getWorldPosition(current).lerp(aim,touch);
        a.reachFor(side,current);a.grasp(side,.37*touch);
        const second=smooth(t,i?12.58:12.87,i?13.31:13.52)*(1-smooth(t,14.57,15.34));
        if(second){
          const freeSide=i?"R":"L";
          other.root.localToWorld(aim.set(i?.16:-.19,i?1.48:1.29,i?.102:-.069));
          a.bones["Bip01"+freeSide+"Hand"].getWorldPosition(current).lerp(aim,second);
          a.reachFor(freeSide,current);a.grasp(freeSide,second*(i?.43:.30));
        }
      }
      other.bones.Bip01LEye.getWorldPosition(aim);a.attend(aim,(1-close)*.7);
    }
    guest.speak(t<12.65?guest.role+"-victory":null,t-10.24,.48*(1-close));
  };
}
