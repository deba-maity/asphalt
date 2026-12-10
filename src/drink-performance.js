import {Euler,Quaternion,Vector3} from "three";

const lip=new Vector3(),rim=new Vector3(),grip=new Vector3(),finger=new Vector3();
const across=new Vector3(),long=new Vector3(),wrist=new Vector3();
const orientation=new Quaternion(),tilt=new Quaternion(),angles=new Euler();

// A drink stays in the right hand throughout the lift. Calibrate the near edge
// of its rim to the actor's lip so different faces and cup sizes can share it.
export function holdDrink(actor,cup,rest,sip,radius,rimHeight,toastTilt=0){
  actor.root.getWorldQuaternion(orientation);
  tilt.setFromEuler(angles.set(-.045-.74*sip,.02,toastTilt));
  cup.quaternion.copy(orientation).multiply(tilt);
  actor.bones.Bip01MBottomLip.getWorldPosition(lip);
  lip.add(rim.set(0,.005,.009).applyQuaternion(orientation));
  rim.set(0,rimHeight,-radius*.83).applyQuaternion(cup.quaternion);
  cup.position.copy(rest).lerp(lip.sub(rim),sip);
  grip.set(-radius*.88,-.002,radius*.43).applyQuaternion(cup.quaternion).add(cup.position);
  across.set(0,1,0).applyQuaternion(cup.quaternion);
  long.set(.57,0,.82).applyQuaternion(cup.quaternion);
  wrist.copy(grip).addScaledVector(long,-.082);
  actor.reachFor("R",wrist,undefined,.28);
  actor.turnPalm("R",across,long,.94);
  actor.grasp("R",.86);
  actor.holdHand("R",grip);
  actor.bones.Bip01RFinger21.getWorldPosition(finger);
  cup.position.add(finger.sub(grip));
}
