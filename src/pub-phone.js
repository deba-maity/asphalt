import {BoxGeometry,CircleGeometry,Euler,Group,MathUtils,PlaneGeometry,Quaternion,Vector3} from "three";

// Vega's garage photo stays in her left hand. She turns the actual screen
// toward the driver when her line mentions the car she rebuilt.
export function pubPhone(parent,map,{mesh,std,basic}){
  const phone=new Group();phone.name="Vega's garage photo";parent.add(phone);
  const casing=std(0x35423f,{metalness:.56,roughness:.36}),lens=std(0x101c20,{roughness:.15});
  mesh(phone,new BoxGeometry(.070,.145,.009),casing);
  mesh(phone,new PlaneGeometry(.063,.133),basic(0xd0d4d1,{map,toneMapped:false}),0,0,.0048);
  const camera=mesh(phone,new CircleGeometry(.006,12),lens,-.024,.058,-.0052);
  camera.rotation.y=Math.PI;
  const mark=new Vector3(),at=new Vector3(),elbow=new Vector3(),along=new Vector3(),across=new Vector3(),hand=new Vector3();
  const twist=new Quaternion(),angles=new Euler(),smooth=MathUtils.smoothstep;
  function perform(actor,driver,w,near,cue,reduced){
    phone.visible=actor.root.visible;if(!phone.visible)return;
    const speaking=w.partner===actor.role,phase=w.age%8.65;
    const show=cue?.id==="vega-pub"?smooth(w.age-cue.start,.16,.80)*(1-smooth(w.age-cue.start,cue.end-cue.start-.36,cue.end-cue.start+.11)):0;
    const read=(1-near)*(.68+.32*Math.cos(phase*.73));
    const breathing=reduced?0:.004*Math.sin(w.age*1.68);
    actor.root.localToWorld(phone.position.set(.125+.11*near-.15*show,1.00+.29*read+.31*show+breathing,.21+.085*read+.19*show));
    actor.root.getWorldQuaternion(phone.quaternion);
    twist.setFromEuler(angles.set(-.56+.26*show,Math.PI-2.82*show,-.07-.06*near,"YXZ"));phone.quaternion.multiply(twist);
    // Wrap the middle knuckle around the far edge, then pin the casing to
    // the resolved hand when the reaching elbow is close to its limit.
    mark.set(-.027,-.029,-.019).applyQuaternion(phone.quaternion).add(phone.position);
    along.set(-.95,.24,.12).normalize().applyQuaternion(phone.quaternion);
    across.set(.24,.95,0).normalize().applyQuaternion(phone.quaternion);
    actor.root.localToWorld(elbow.set(.37,1.01,.12));
    at.copy(mark).addScaledVector(along,-.08);actor.reachFor("L",at,elbow,.24);
    actor.turnPalm("L",across,along,.94);actor.grasp("L",.56);actor.holdHand("L",mark,elbow,.24,true);
    actor.bones.Bip01LFinger21.getWorldPosition(at);phone.position.add(at.sub(mark));
    phone.localToWorld(at.set(.032,-.024,.006));
    phone.localToWorld(elbow.set(.066,.011,-.015));
    actor.braceThumb("L",at,elbow);
    const swipe=reduced || speaking?0:smooth(phase,.24,.80)*(1-smooth(phase,2.83,3.43))*(1-near);
    if(swipe>.015){
      const slide=smooth(phase,1.1,1.76);
      at.set(-.011+.014*slide,-.028+.054*slide,.008+.008*(1-swipe)).applyQuaternion(phone.quaternion).add(phone.position);
      actor.bones.Bip01RHand.getWorldPosition(hand);
      actor.bones.Bip01RFinger12.getWorldPosition(mark);
      actor.root.localToWorld(elbow.set(-.34,1.04,.12));
      actor.reachFor("R",hand.addScaledVector(at.sub(mark),swipe),elbow,.23);actor.grasp("R",.46*swipe,true);
    }
    if(!speaking && read>.03)actor.attend(phone.position,read*.56,read*.92);
    if(show>.03){driver.bones.Bip01LEye.getWorldPosition(at);at.lerp(phone.position,.77);actor.attend(at,.32*show,.69*show);driver.attend(phone.position,.28*show,.75*show);}
  }
  function framePhoto(cue,age,portrait,position,look){
    if(cue?.id!=="vega-pub" || age-cue.start<.96 || age>cue.end-.62)return false;
    // Cut on the completed wrist turn. The insert looks down from the
    // driver's side, keeping the real hand, case and moving room in shot.
    phone.localToWorld(position.set(-.055,.094,portrait?.58:.67));
    phone.localToWorld(look.set(.008,.028,0));
    return true;
  }
  return {phone,perform,framePhoto};
}
