import * as THREE from "three";
import {loadModel} from "./model-loader.js";
import { clone } from "three/addons/utils/SkeletonUtils.js";

function castModel(role) {
  const models=import.meta.glob("./models/{starter,officer}.glb",{eager:true,query:"?url&race-model",import:"default"});
  return models["./models/"+role+".glb"];
}
const requests = new Map();
const shoulder = new THREE.Vector3(), wrist = new THREE.Vector3(), elbow = new THREE.Vector3();
const along = new THREE.Vector3(), outward = new THREE.Vector3();
const origin = new THREE.Vector3(), current = new THREE.Vector3(), target = new THREE.Vector3();
const turn = new THREE.Quaternion(), orientation = new THREE.Quaternion(), identity = new THREE.Quaternion();

function aim(bone, child, destination, space) {
  // Both directions are evaluated in the parent's current coordinate system,
  // so the bind roll survives and the same pose works on either character.
  const parent = bone.parent;
  bone.getWorldPosition(origin);
  child.getWorldPosition(current);
  target.copy(destination);
  space.localToWorld(target);
  parent.worldToLocal(origin); parent.worldToLocal(current); parent.worldToLocal(target);
  turn.setFromUnitVectors(current.sub(origin).normalize(), target.sub(origin).normalize());
  bone.quaternion.premultiply(turn).normalize();
}

function placeLimb(person, arm, x, y, z, bendX, bendY, bendZ) {
  person.group.worldToLocal(arm.upper.getWorldPosition(shoulder));
  wrist.set(x,y,z);
  along.subVectors(wrist,shoulder);
  const reach = THREE.MathUtils.clamp(along.length(), Math.abs(arm.a-arm.b)+.001, arm.a+arm.b-.001);
  along.normalize();
  wrist.copy(shoulder).addScaledVector(along,reach);
  outward.set(bendX,bendY,bendZ);
  outward.addScaledVector(along,-outward.dot(along)).normalize();
  const bend = (arm.a*arm.a-arm.b*arm.b+reach*reach)/(2*reach);
  elbow.copy(shoulder).addScaledVector(along,bend).addScaledVector(outward,Math.sqrt(Math.max(0,arm.a*arm.a-bend*bend)));
  aim(arm.upper,arm.lower,elbow,person.group);
  aim(arm.lower,arm.end,wrist,person.group);
}

function placeArm(person,arm,x,y,z,side) {
  placeLimb(person,arm,x,y,z,side*.85,-.62,-.46);
}

function jointChain(upper,lower,end) {
  const a=upper.getWorldPosition(origin).distanceTo(lower.getWorldPosition(target));
  const b=lower.getWorldPosition(origin).distanceTo(end.getWorldPosition(target));
  return {upper,lower,end,a,b};
}

// Rocketbox hands are authored X down the fingers, Y into the palm. Express
// the knuckle rotations in hand space because the bind roll differs per joint.
function curlFingers(hand,side,bone,hold) {
  const handFrame=hand.getWorldQuaternion(new THREE.Quaternion());
  const axis=new THREE.Vector3(), parentRotation=new THREE.Quaternion();
  for(let digit=0;digit<5;digit++){
    for(let joint=0;joint<3;joint++){
      const node=bone(side+"Finger"+digit+(joint || ""));
      if(!node)continue;
      const thumb=digit===0, bend=hold ? (thumb?[.25,.42,.36]:[.90,1.13,.64]) : (thumb?[.10,.19,.14]:[.14,.25,.18]);
      if(thumb) axis.set(0,side==="R"?.93:-.93,.37).normalize();
      else axis.set(0,0,1);
      node.parent.getWorldQuaternion(parentRotation);
      axis.applyQuaternion(handFrame).applyQuaternion(parentRotation.invert());
      node.quaternion.premultiply(turn.setFromAxisAngle(axis,bend[joint]));
    }
  }
}

export async function loadGridPerson(role) {
  if (!requests.has(role)) {
    requests.set(role, loadModel(castModel(role)).then(g => g.scene).catch(error => {
      requests.delete(role); throw error;
    }));
  }
  const object = clone(await requests.get(role));
  object.scale.setScalar(.01);
  const group = new THREE.Group();
  group.name = role === "starter" ? "Grid starter" : "Trackside officer";
  group.add(object);
  group.updateMatrixWorld(true);
  const bones = new Map();
  // GLTFLoader sanitizes spaces from node names; the original label is kept in userData.
  object.traverse(node => {
    if (node.isBone) bones.set((node.userData.name || node.name).replace(/[^a-z0-9]/gi,"").toLowerCase(),node);
    if (node.isSkinnedMesh) {
      // The source bind-pose sphere is Z-up. Character visibility is controlled
      // by a metre-scale distance gate or by the cinematic shot.
      node.frustumCulled = false;
    }
  });
  const bone = key => bones.get(("Bip01"+key).toLowerCase());
  const arms = {},legs=[];
  for (const side of ["L","R"]) {
    const upper=bone(side+"UpperArm"), lower=bone(side+"Forearm"), hand=bone(side+"Hand");
    arms[side]=jointChain(upper,lower,hand);
    const foot=bone(side+"Foot"),leg=jointChain(bone(side+"Thigh"),bone(side+"Calf"),foot);
    leg.standing=group.worldToLocal(foot.getWorldPosition(new THREE.Vector3()));
    leg.sole=foot.getWorldQuaternion(new THREE.Quaternion());legs.push(leg);
    curlFingers(hand,side,bone,role==="starter" && side==="R");
  }
  const head=bone("Head"), spine=bone("Spine2");
  const headRest=head.quaternion.clone(), spineRest=spine.quaternion.clone();
  const person={group,arms,role,hand:new THREE.Vector3(),pose,holdFlag,walkToMark,dispose};
  const hand=arms.R.end, handRest=hand.quaternion.clone();
  const pointer=bone("RFinger1"),little=bone("RFinger4"),middle=bone("RFinger2");
  const knuckle=middle ? hand.worldToLocal(middle.getWorldPosition(new THREE.Vector3())) : new THREE.Vector3(8,0,0);
  const handlePoint=knuckle.clone();handlePoint.x*=.87;handlePoint.y+=2.1;
  const fingerLine=new THREE.Vector3(),poleLine=new THREE.Vector3(),handFrame=new THREE.Quaternion();
  let gripSign;
  function holdFlag(flag){
    if(!pointer || !little)return;
    // A rounded staff passes across the knuckles. Turn the wrist toward its
    // axis and give the remaining small tilt to the pole itself.
    group.worldToLocal(little.getWorldPosition(fingerLine));
    group.worldToLocal(pointer.getWorldPosition(target));
    fingerLine.sub(target).normalize();
    poleLine.set(0,1,0).applyQuaternion(flag.quaternion);
    // The same end of the pole stays at the index finger throughout the wave.
    gripSign??=fingerLine.dot(poleLine)<0?-1:1;
    fingerLine.multiplyScalar(gripSign);
    turn.setFromUnitVectors(fingerLine,poleLine);
    const angle=turn.angleTo(identity);
    if(angle>.82)turn.identity().slerp(orientation.setFromUnitVectors(fingerLine,poleLine),.82/angle);
    fingerLine.applyQuaternion(turn);
    // Map the character-space rotation into the wrist parent's basis.
    group.getWorldQuaternion(handFrame);
    hand.parent.getWorldQuaternion(orientation).invert().multiply(handFrame);
    hand.quaternion.premultiply(handFrame.copy(orientation).multiply(turn).multiply(orientation.invert()));
    flag.quaternion.premultiply(turn.setFromUnitVectors(poleLine,fingerLine));
    person.hand.copy(group.worldToLocal(hand.localToWorld(target.copy(handlePoint))));
    flag.position.copy(person.hand);
  }
  let mark;
  function walkToMark(progress,distance=.64){
    // Walk into the light in two steps. Each support foot stays over one
    // point on the set while the hips travel past it, then the weight settles.
    mark??=group.position.clone();
    const p=THREE.MathUtils.clamp(progress,0,1),travel=distance*THREE.MathUtils.smootherstep(p,0,1);
    const sway=-.017*Math.sin(p*Math.PI*2),drop=-.047*Math.sin(p*Math.PI);
    group.position.copy(mark);group.translateZ(travel-distance);group.translateX(sway);group.position.y+=drop;
    for(const [i,leg] of legs.entries()){
      const swing=THREE.MathUtils.clamp(p*2-i,0,1),arch=Math.sin(Math.PI*swing);
      const step=(distance+(i===0?-.045:.025))*THREE.MathUtils.smootherstep(swing,0,1);
      const rest=leg.standing;
      placeLimb(person,leg,rest.x-sway,rest.y+.085*arch-drop,rest.z+step-travel,
        i===0?.06:-.06,0,1);
      leg.end.parent.getWorldQuaternion(orientation).invert();
      leg.end.quaternion.copy(orientation).multiply(group.getWorldQuaternion(turn)).multiply(leg.sole);
      leg.end.rotateZ(.12*Math.sin(2*Math.PI*swing));
    }
  }
  const nod = new THREE.Euler();
  function pose(wave=0, lift=0, seconds=0, facing=0) {
    hand.quaternion.copy(handRest);
    const breath = Math.sin(seconds*1.6);
    nod.set(.012*breath,0,.035*lift);
    spine.quaternion.copy(spineRest).multiply(orientation.setFromEuler(nod));
    nod.set(.025*lift+breath*.009,0,-.12+facing*.32);
    head.quaternion.copy(headRest).multiply(orientation.setFromEuler(nod));
    if(role==="officer") {
      placeArm(person, arms.R, -.15,1.24+.012*breath,.19,-1);
      placeArm(person, arms.L, .23,.94,.10,1);
    } else {
      placeArm(person, arms.L, .19,.99+.012*breath,.12,1);
      placeArm(person, arms.R, -.31-lift*.20+wave*.19,1.02+lift*.65+wave*.11,.20+lift*.03,-1);
    }
    person.hand.copy(group.worldToLocal(hand.localToWorld(target.copy(handlePoint))));
  }
  function dispose() {
    const skeletons = new Set();
    group.traverse(node => { if (node.skeleton) skeletons.add(node.skeleton); });
    for(const skeleton of skeletons) skeleton.dispose();
    group.removeFromParent();
  }
  pose();
  return person;
}
