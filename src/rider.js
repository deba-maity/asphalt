import * as THREE from 'three';
import { damp } from './timing.js';
import { fitHelmet, fitJacket, fitJointGear, distantRider } from './riding-gear.js';

const sphere=new THREE.SphereGeometry(1,16,10);
const limb=new THREE.CylinderGeometry(.88,1,1,12);
const up=new THREE.Vector3(0,1,0);
// Pose calculation is synchronous. Reuse the working vectors across riders so
// a group of bikes can lean and steer without allocating every physics tick.
const shoulder = new THREE.Vector3();
const jointStart = new THREE.Vector3();
const jointBend = new THREE.Vector3();
const jointEnd = new THREE.Vector3();
const direction = new THREE.Vector3();
const inverseFrame = new THREE.Quaternion();
function mesh(parent,geometry,material,scale) {
  const result=new THREE.Mesh(geometry,material);result.scale.set(...scale);
  result.userData.vehiclePart=true;parent.add(result);return result;
}
function articulated(parent,geometry,material,scale) {
  const joint=new THREE.Group();parent.add(joint);
  mesh(joint,geometry,material,scale);return joint;
}
function link(object,a,b,radius) {
  object.position.copy(a).add(b).multiplyScalar(.5);
  direction.subVectors(b, a);
  const length = direction.length();
  object.quaternion.setFromUnitVectors(up, direction.normalize());
  object.scale.set(radius, length, radius);
}

export function createRider(frame,data,materials) {
  const group=new THREE.Group(), lod=new THREE.LOD();
  frame.add(lod);lod.addLevel(group,0);
  const {riderSuit:suit,riderArmor:armor,rubber}=materials;
  const rider={frame,group,lod,lean:0,tuck:0,brace:0,footDown:1,arms:[],legs:[]};
  rider.hips=articulated(group,sphere,suit,[.25,.16,.23]);
  rider.torso=new THREE.Group();group.add(rider.torso);
  fitJacket(rider.torso,materials);
  rider.head=new THREE.Group();group.add(rider.head);
  fitHelmet(rider.head,materials);
  for(const side of [-1,1]) {
    const arm={side,upper:articulated(group,limb,suit,[1,1,1]),lower:articulated(group,limb,suit,[1,1,1]),
      elbow:articulated(group,sphere,armor,[.085,.09,.09]),glove:articulated(group,sphere,rubber,[.09,.07,.10])};
    rider.arms.push(arm);
    const leg={side,upper:articulated(group,limb,suit,[1,1,1]),lower:articulated(group,limb,suit,[1,1,1]),
      knee:articulated(group,sphere,armor,[.105,.115,.10]),boot:articulated(group,sphere,rubber,[.115,.10,.22])};
    rider.legs.push(leg);
    fitJointGear(arm,leg,materials);
  }
  data.rider=rider;
  updateRider(data,26,0,false,false,1);
  lod.addLevel(distantRider(rider),28,.15);
  rider.footDown=1;rider.tuck=0;
  updateRider(data,0,0,false,false,1/60);
}

export function updateRider(data, speed, steering, boosting, braking, dt) {
  const r = data.rider;
  if (!r) return;
  const pace = Math.abs(speed);
  const corner = -steering * Math.min(1, pace / 15);
  r.lean = damp(r.lean, corner, 7, dt);
  r.tuck = damp(r.tuck, (boosting ? .20 : .065) * Math.min(1, pace / 27), 5, dt);
  r.brace = damp(r.brace, braking ? Math.min(1, pace / 9) : 0, 9, dt);
  r.footDown = damp(r.footDown, 1 - THREE.MathUtils.smoothstep(pace, .65, 3.5), 9, dt);
  r.frame.rotation.x = -.038 * r.brace + .013 * Math.min(1, r.tuck * 5);
  r.frame.position.y = .64 - .029 * r.brace;
  const profile=data.spec.profile;
  const upright=profile==="cruiser" ? .18 : profile==="naked" || profile==="dirt" ? .11 : 0;
  const hipZ = data.hipZ ?? (profile==="cruiser" ? .50 : .38);
  const seatLift=(data.saddleY??1.34)-1.34;
  const hip = r.hips.position.set(r.lean * .105 - r.footDown * .035, .70+seatLift, hipZ + r.brace * .035);
  shoulder.set(
    r.lean * .205, 1.10 + seatLift + upright - r.tuck * .68 + r.brace * .085, hipZ - .48 + upright*.65 - r.tuck + r.brace * .11,
  );
  r.torso.position.copy(hip).lerp(shoulder, .53);
  r.torso.quaternion.setFromUnitVectors(up, direction.subVectors(shoulder, hip).normalize());
  r.head.position.set(r.lean * .025, .23, -.12).add(shoulder);
  r.head.rotation.set(-.10 + r.tuck * .24 - r.brace * .05, steering * .37, r.lean * .18);
  inverseFrame.copy(r.frame.quaternion).invert();
  for (const arm of r.arms) {
    const start = jointStart.set(arm.side * .246, -.045, 0).add(shoulder);
    const hand = jointEnd.set(arm.side * (data.gripWidth ?? .46), data.gripHeight - data.handlebars.position.y, data.gripOffset ?? .58)
      .applyQuaternion(data.handlebars.quaternion).add(data.handlebars.position)
      .sub(r.frame.position).applyQuaternion(inverseFrame);
    const elbow = jointBend.lerpVectors(start, hand, .5);
    elbow.x += arm.side * (.07 + r.tuck * .18);
    elbow.y += -.11 + r.brace * .055;
    elbow.z += .06;
    link(arm.upper, start, elbow, .086);
    link(arm.lower, elbow, hand, .073);
    arm.elbow.position.copy(elbow);
    arm.glove.position.copy(hand);
  }
  for (const leg of r.legs) {
    const planted = leg.side < 0 ? r.footDown : 0;
    const inside = Math.max(0, r.lean * leg.side);
    const start = jointStart.set(leg.side * .18, -.03, 0).add(hip);
    const knee = jointBend.set(leg.side * (.36 + inside * .16 + planted * .08), .38 + seatLift*.6 - planted * .21, hipZ - .50 + planted * .16);
    const ankle = jointEnd.set(leg.side * (.36 + planted * .19), -.06 - planted * .45, hipZ - .12 - planted * .045);
    link(leg.upper, start, knee, .127);
    link(leg.lower, knee, ankle, .088);
    leg.knee.position.copy(knee);
    leg.boot.position.set(ankle.x, ankle.y - .02, ankle.z - .10);
  }
}
