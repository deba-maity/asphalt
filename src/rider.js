import * as THREE from 'three';
import { damp } from './timing.js';
import { fitHelmet, fitJacket, fitLimbs, distantRider } from './riding-gear.js';

const sphere=new THREE.SphereGeometry(1,16,10);
const up=new THREE.Vector3(0,1,0);
// Pose calculation is synchronous. Reuse the working vectors across riders so
// a group of bikes can lean and steer without allocating every physics tick.
const shoulder = new THREE.Vector3();
const jointStart = new THREE.Vector3();
const jointBend = new THREE.Vector3();
const jointEnd = new THREE.Vector3();
const direction = new THREE.Vector3();
const inverseFrame = new THREE.Quaternion(),inverseBank=new THREE.Quaternion();
const bootContact=new THREE.Vector3(),groundContact=new THREE.Vector3();
const kneeDirection=new THREE.Vector3();
const fallbackPeg=[.36,.49,.24];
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
  const {riderSuit:suit}=materials;
  const rider={frame,group,lod,lean:0,tuck:0,brace:0,footDown:1,gaze:0,arms:[],legs:[]};
  rider.hips=articulated(group,sphere,suit,[.25,.16,.23]);
  rider.torso=new THREE.Group();group.add(rider.torso);
  fitJacket(rider.torso);
  rider.head=new THREE.Group();group.add(rider.head);
  fitHelmet(rider.head,materials);
  for(const side of [-1,1]) {
    const {arm,leg}=fitLimbs(group,side);
    rider.arms.push(arm);rider.legs.push(leg);
  }
  data.rider=rider;
  updateRider(data,26,0,false,false,1);
  lod.addLevel(distantRider(rider),28,.15);
  rider.footDown=1;rider.tuck=0;
  updateRider(data,0,0,false,false,1/60);
}

let pillionShape;
const pillionPaint=new Map();
// Both hands wrap the driver and both boots rest on the rear pegs. Bake the
// equipment into one shared mesh so a passenger costs one draw per bike.
function passengerShape(materials){
  if(pillionShape)return pillionShape;
  const mannequin=new THREE.Group(), torso=new THREE.Group(), head=new THREE.Group();
  const at=(x,y,z)=>new THREE.Vector3(x,y,z);
  torso.position.set(0,.29,-.095);torso.rotation.x=-.30;torso.scale.set(.88,.94,.91);
  head.position.set(0,.67,-.195);head.rotation.x=-.10;head.scale.setScalar(.94);
  mannequin.add(torso,head);fitJacket(torso);fitHelmet(head,materials);
  articulated(mannequin,sphere,materials.riderSuit,[.21,.135,.20]);
  for(const side of [-1,1]){
    const {arm,leg}=fitLimbs(mannequin,side);
    const elbow=at(side*.255,.215,-.22),hand=at(side*.207,.25,-.46);
    link(arm.upper,at(side*.203,.49,-.16),elbow,.083);
    link(arm.lower,elbow,hand,.067);arm.elbow.position.copy(elbow);arm.glove.position.copy(hand);
    const knee=at(side*.24,-.09,-.35),boot=at(side*.245,-.54,-.02);
    link(leg.upper,at(side*.15,-.012,.018),knee,.12);
    link(leg.lower,knee,boot,.081);leg.knee.position.copy(knee);leg.boot.position.copy(boot);
  }
  mannequin.updateMatrixWorld(true);
  const positions=[],normals=[],colors=[],p=new THREE.Vector3(),n=new THREE.Vector3(),c=new THREE.Color();
  const normalMatrix=new THREE.Matrix3();
  mannequin.traverse(mesh=>{
    if(!mesh.isMesh)return;
    const geo=mesh.geometry,position=geo.getAttribute("position"),normal=geo.getAttribute("normal"),color=geo.getAttribute("color");
    normalMatrix.getNormalMatrix(mesh.matrixWorld);
    const count=geo.index?.count??position.count;
    for(let j=0;j<count;j++){
      const i=geo.index?geo.index.getX(j):j;
      p.fromBufferAttribute(position,i).applyMatrix4(mesh.matrixWorld);positions.push(p.x,p.y,p.z);
      n.fromBufferAttribute(normal,i).applyNormalMatrix(normalMatrix);normals.push(n.x,n.y,n.z);
      c.copy(mesh.material.color);
      if(color){c.r*=color.getX(i);c.g*=color.getY(i);c.b*=color.getZ(i);}
      colors.push(c.r,c.g,c.b);
    }
  });
  pillionShape=new THREE.BufferGeometry();
  for(const [name,values] of [["position",positions],["normal",normals],["color",colors]])
    pillionShape.setAttribute(name,new THREE.Float32BufferAttribute(values,3));
  return pillionShape;
}

export function seatPillion(data,materials,person){
  if(!data.rider)return null;
  if(!person){data.pillion?.removeFromParent();data.pillion=null;return null;}
  if(!pillionPaint.has(person.id)){
    const tint=new THREE.Color(0xffffff).lerp(new THREE.Color(person.color),.39);
    const material=new THREE.MeshStandardMaterial({color:tint,vertexColors:true,metalness:.21,roughness:.47});
    material.userData.sharedVehicle=true;pillionPaint.set(person.id,material);
  }
  if(data.pillion?.userData.role===person.id)return data.pillion;
  data.pillion?.removeFromParent();
  const passenger=new THREE.Group(),shell=new THREE.Mesh(passengerShape(materials),pillionPaint.get(person.id));
  passenger.add(shell);passenger.userData.proxy=shell;passenger.userData.role=person.id;
  passenger.name=person.name+" · pillion";passenger.userData.vehiclePart=true;
  const driver=data.rider;
  passenger.position.set(0,driver.hips.position.y+.095,driver.hips.position.z+.46);
  driver.frame.add(passenger);data.pillion=passenger;return passenger;
}

export function updateRider(data, speed, steering, boosting, braking, dt, time=0) {
  const r = data.rider;
  if (!r) return;
  const pace = Math.abs(speed);
  r.backing=damp(r.backing||0,THREE.MathUtils.smoothstep(-speed,.02,.32),9,dt);
  r.backMetres=(r.backMetres||0)+Math.max(0,-speed)*dt;
  r.backFeet??=[{},{}];
  for(const [i,step] of r.backFeet.entries()){
    const phase=(r.backMetres/.72+(i?.5:0))%1,stance=.62;
    const swing=THREE.MathUtils.clamp((phase-stance)/(1-stance),0,1);
    // As the bike rolls back the planted shoe stays on the same patch of
    // pavement. The other foot lifts, reaches back and takes the next push.
    step.z=phase<stance?.20-.72*phase:-.246+.446*THREE.MathUtils.smoothstep(swing,0,1);
    step.lift=.071*Math.sin(swing*Math.PI);
    step.roll=.13*Math.sin(swing*Math.PI*2);
  }
  const corner = -steering * Math.min(1, pace / 15);
  r.lean = damp(r.lean, corner, 7, dt);
  r.gaze = damp(r.gaze, steering * (.12 + .27 * Math.min(1, pace/12)), 6, dt);
  const breathing = Math.sin(time * 1.77) * (.002 + .007 * (1 - Math.min(1, pace/10)));
  r.tuck = damp(r.tuck, (boosting ? .20 : .065) * Math.min(1, pace / 27), 5, dt);
  r.brace = damp(r.brace, braking ? Math.min(1, pace / 9) : 0, 9, dt);
  r.footDown = damp(r.footDown, 1 - THREE.MathUtils.smoothstep(pace, .65, 3.5), 9, dt);
  const suspension=data.suspension;
  r.frame.rotation.x = -.018*r.brace+.012*Math.min(1,r.tuck*5)+(suspension?.pitch||0);
  r.frame.position.y = .64-.016*r.brace+(suspension?.heave||0);
  const standing=data.spec.profile==="dirt" && data.onGravel ? THREE.MathUtils.smoothstep(pace,5,15) : 0;
  r.standing=damp(r.standing||0,standing,4,dt);
  const profile=data.spec.profile;
  const upright=profile==="cruiser" ? .18 : profile==="naked" || profile==="dirt" ? .11 : 0;
  const hipZ = data.hipZ ?? (profile==="cruiser" ? .50 : .38);
  const seatLift=(data.saddleY??1.34)-1.34-.032;
  const hip = r.hips.position.set(r.lean * .105 - r.footDown * .035, .70+seatLift+.13*r.standing, hipZ + r.brace * .035-.055*r.standing);
  if(data.pillion){
    const pressure=data.nitroPressure??Number(boosting);
    const acceleration=THREE.MathUtils.clamp((speed-(r.priorPillionSpeed??speed))/Math.max(dt,.001),-18,19);
    r.priorPillionSpeed=speed;
    r.pillionLoad=damp(r.pillionLoad||0,acceleration/19,5,dt);
    r.pillionBank=damp(r.pillionBank||0,r.lean,3.9,dt);
    r.windTuck=damp(r.windTuck||0,THREE.MathUtils.smoothstep(pace,6,35),3.8,dt);
    if(pressure<.07)r.boostArmed=true;
    if(r.boostArmed!==false && pressure>.18 && boosting && acceleration>1.2 && speed>2){
      r.startleAge=0;r.boostArmed=false;
    }
    r.startleAge=(r.startleAge??3)+dt;
    const age=r.startleAge,smooth=THREE.MathUtils.smoothstep;
    r.startle=smooth(age,0,.16)*(1-smooth(age,.19,.51));
    r.clutch=damp(r.clutch||0,pressure*smooth(age,.16,.65),6,dt);
    r.followGrip=damp(r.followGrip||0,r.clutch,6,dt);
    data.pillion.rotation.z=r.pillionBank*.075;
    data.pillion.rotation.x=-r.tuck*.30+r.startle*.08-r.clutch*.13;
    data.pillion.position.set(r.pillionBank*.075,hip.y+.095,hip.z+.46+.018*r.pillionLoad);
  }
  shoulder.set(
    r.lean * .205, 1.10 + breathing + seatLift + upright + .079*r.standing - r.tuck * .68 + r.brace * .085, hipZ - .48 + upright*.65 - r.tuck + r.brace * .11,
  );
  r.torso.position.copy(hip).lerp(shoulder, .53);
  r.torso.quaternion.setFromUnitVectors(up, direction.subVectors(shoulder, hip).normalize());
  r.head.position.set(r.lean * .025, .23, -.12).add(shoulder);
  r.head.rotation.set(-.10 + breathing*.24 + r.tuck*.24 - r.brace*.05, r.gaze, r.lean*.18);
  inverseFrame.copy(r.frame.quaternion).invert();
  for (const arm of r.arms) {
    const start = jointStart.set(arm.side * .246, -.045, 0).add(shoulder);
    const hand = jointEnd.set(arm.side * (data.gripWidth ?? .46), data.gripHeight - data.handlebars.position.y, data.gripOffset ?? .58)
      .multiply(data.handlebars.scale).applyQuaternion(data.handlebars.quaternion).add(data.handlebars.position)
      .sub(r.frame.position).applyQuaternion(inverseFrame);
    const elbow = jointBend.lerpVectors(start, hand, .5);
    elbow.x += arm.side * (.07 + r.tuck * .18);
    elbow.y += -.11 + r.brace * .055;
    elbow.z += .06;
    link(arm.upper, start, elbow, .086);
    link(arm.lower, elbow, hand, .073);
    arm.elbow.position.copy(elbow);
    arm.glove.position.copy(hand);
    arm.glove.rotation.set(-.18 - r.tuck*.40 + r.brace*.19, data.handlebars.rotation.y, arm.side*(.13+r.tuck*.40));
  }
  for (const leg of r.legs) {
    const backStep=r.backFeet[leg.side<0?0:1];
    const planted=leg.side<0?r.footDown:r.backing;
    const inside = Math.max(0, r.lean * leg.side);
    const start = jointStart.set(leg.side * .18, -.03, 0).add(hip);
    const peg=data.footrest || fallbackPeg;
    // Chassis and rider share bank, while the body pitches around an origin
    // below the pelvis. Keep the sole on the actual peg through that motion.
    const resting=bootContact.set(leg.side*peg[0],peg[1],peg[2]);
    resting.sub(direction.set(0,.64,0).applyQuaternion(inverseFrame));
    if(planted>.0001) {
      groundContact.set(leg.side*.53,.003+backStep.lift*r.backing/.72,hipZ-.15+backStep.z*r.backing/.72);
      if(data.leanRig)groundContact.applyQuaternion(inverseBank.copy(data.leanRig.quaternion).invert());
      groundContact.sub(r.frame.position).applyQuaternion(inverseFrame);
      resting.lerp(groundContact,planted);
    }
    leg.boot.rotation.set(-.09*(1-planted)+r.brace*.045,-leg.side*(.04+planted*.09),-leg.side*inside*.07);
    leg.boot.position.copy(resting).sub(direction.set(0,-.057,-.060).applyQuaternion(leg.boot.quaternion));
    const ankle=jointEnd.set(0,.070,.043).applyQuaternion(leg.boot.quaternion).add(leg.boot.position);
    // Two-link leg IK keeps the knee forward and slightly out of the machine.
    direction.subVectors(ankle,start);
    const reach=Math.max(.001,direction.length());
    direction.multiplyScalar(1/reach);
    const pole=kneeDirection.set(leg.side*(.30+inside*.9),.12,-1);
    pole.addScaledVector(direction,-pole.dot(direction)).normalize();
    const femur=Math.max(.56,reach*.52),shin=Math.max(.53,reach*.50);
    const along=(femur*femur-shin*shin+reach*reach)/(2*reach);
    const knee=jointBend.copy(start).addScaledVector(direction,along)
      .addScaledVector(pole,Math.sqrt(Math.max(0,femur*femur-along*along)));
    link(leg.upper,start,knee,.127);
    link(leg.lower,knee,ankle,.088);
    leg.knee.position.copy(knee);
    leg.knee.rotation.z=-leg.side*(.10+inside*.23);
  }
}
