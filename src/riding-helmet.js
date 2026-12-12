import * as THREE from "three";
import {mergeGeometries} from "three/addons/utils/BufferGeometryUtils.js";

const lining=new THREE.MeshStandardMaterial({color:0x252321,roughness:.84,side:THREE.DoubleSide});
const edge=new THREE.MeshStandardMaterial({color:0x767776,roughness:.43,metalness:.48});
const strap=new THREE.MeshStandardMaterial({color:0x332923,roughness:.84});
const shellColors={courier:0x59534c,lookout:0x333d47,knox:0xa26534,switch:0x638185,reyes:0xadaca2,jett:0x5c3952,nine:0x85433d,driver:0x3d424c,mira:0xe2d8c3,vega:0x783229,hana:0x263e53,sable:0x4a493b,jules:0x623e44,noor:0x52726e};
const enamels=new Map();
function cap(){
  const pos=[],normals=[],index=[],rim=[];
  for(let i=0;i<=36;i++){
    const az=i*Math.PI/18,front=Math.cos(az);
    const opening=1.56+.55*(1-THREE.MathUtils.smoothstep(front,.16,.83));
    for(let j=0;j<=12;j++){
      const angle=.012+(opening-.012)*j/12,x=Math.sin(az)*Math.sin(angle),y=Math.cos(angle),z=Math.cos(az)*Math.sin(angle);
      pos.push(.119*x,.142*y,.143*z);normals.push(x,y,z);
      if(j===12)rim.push(new THREE.Vector3(.119*x,.142*y,.143*z));
      const k=i*13+j;if(i && j)index.push(k-14,k-13,k,k-14,k,k-1);
    }
  }
  const geo=new THREE.BufferGeometry();geo.setAttribute("position",new THREE.Float32BufferAttribute(pos,3));geo.setAttribute("normal",new THREE.Float32BufferAttribute(normals,3));geo.setIndex(index);
  return {geo,bead:new THREE.TubeGeometry(new THREE.CatmullRomCurve3(rim),52,.0035,6,false)};
}
const shell=cap();
const head=new THREE.Vector3(),left=new THREE.Vector3(),right=new THREE.Vector3(),forward=new THREE.Vector3(),up=new THREE.Vector3();
const position=new THREE.Vector3(),park=new THREE.Vector3(),rotation=new THREE.Quaternion(),inverse=new THREE.Quaternion(),basis=new THREE.Matrix4(),vertical=new THREE.Vector3(0,1,0);
const dockAngle=new THREE.Quaternion().setFromEuler(new THREE.Euler(-.30,Math.PI-.24,.20,"YXZ"));
const dockFrame=new THREE.Quaternion(),unitScale=new THREE.Vector3();
function helmetTrim(){
  const pads=[],leather=[],metal=[shell.bead];
  function section(from,to){
    const delta=to.clone().sub(from),mid=from.clone().lerp(to,.5);
    const piece=new THREE.BoxGeometry(.009,delta.length(),.005);
    piece.applyQuaternion(new THREE.Quaternion().setFromUnitVectors(vertical,delta.normalize())).translate(mid.x,mid.y,mid.z);
    leather.push(piece);
  }
  for(const sign of [-1,1]){
    pads.push(new THREE.SphereGeometry(1,14,8).scale(.020,.063,.058).translate(sign*.097,-.043,-.014));
    metal.push(new THREE.SphereGeometry(1,8,6).scale(.003,.007,.007).translate(sign*.117,-.014,.006));
    const join=new THREE.Vector3(sign*.064,-.121,.031);
    section(new THREE.Vector3(sign*.106,-.046,.030),join);
    section(new THREE.Vector3(sign*.102,-.040,-.054),join);
    section(join,new THREE.Vector3(0,-.135,.049));
  }
  return [[pads,lining],[leather,strap],[metal,edge]].map(([parts,material])=>{
    const merged=mergeGeometries(parts);for(const p of parts)p.dispose();
    return [merged,material];
  });
}
const trim=helmetTrim(),hairFits=new WeakMap();
function tuckedHair(source){
  let fitted=hairFits.get(source);if(fitted)return fitted;
  fitted=source.clone();
  const p=fitted.attributes.position;
  // The crew's bind-space units are centimetres, Z up, +Y toward the nape.
  // Fold the bun/ponytail under the back rim. Leave the face and the strands
  // below the neckline in their authored positions.
  for(let i=0;i<p.count;i++){
    const back=p.getY(i),height=p.getZ(i);
    const fold=THREE.MathUtils.smoothstep(back,5.6,13.3)*THREE.MathUtils.smoothstep(height,145,155);
    if(fold)p.setXYZ(i,p.getX(i)*(1-.12*fold),back-Math.max(0,back-6.5)*.64*fold,height-Math.max(0,height-155)*.46*fold);
  }
  hairFits.set(source,fitted);
  source.addEventListener("dispose",()=>{fitted.dispose();hairFits.delete(source);});
  return fitted;
}
function enamel(color){
  if(!enamels.has(color))enamels.set(color,new THREE.MeshPhysicalMaterial({color,metalness:.09,roughness:.42,clearcoat:.40,clearcoatRoughness:.32,side:THREE.DoubleSide}));
  return enamels.get(color);
}
const sparePaints=new WeakMap();
function sparePaint(bike){
  if(!sparePaints.has(bike)){
    const finish=new THREE.Color(0x69545a);
    if(bike.userData.paint?.color)finish.lerp(bike.userData.paint.color,.33);
    sparePaints.set(bike,enamel(finish.getHex()));
  }
  return sparePaints.get(bike);
}
function roadShell(material){
  const g=new THREE.Group();g.name="Open-face road helmet";
  g.add(new THREE.Mesh(shell.geo,material));
  for(const [geometry,trimMaterial] of trim)g.add(new THREE.Mesh(geometry,trimMaterial));
  return g;
}
function make(actor){
  const g=roadShell(enamel(shellColors[actor.role]??shellColors.driver));
  actor.root.add(g);actor.root.userData.roadHelmet=g;
  const hair=[];
  actor.body.traverse(mesh=>{
    if(mesh.isSkinnedMesh && /^f\d+_(head|opacity)$/.test(mesh.material.name))hair.push({mesh,original:null,fitted:null});
  });
  actor.root.userData.fitHelmetHair=worn=>{
    for(const h of hair){
      if(worn && h.mesh.geometry!==h.fitted){h.original=h.mesh.geometry;h.fitted=tuckedHair(h.original);h.mesh.geometry=h.fitted;}
      if(!worn && h.mesh.geometry===h.fitted)h.mesh.geometry=h.original;
    }
  };
  // Fit once to the skull. Speaking or raising a brow must not rock the
  // shell on a seated passenger's head.
  const b=actor.bones,skull=b.Bip01Head,socket=new THREE.Object3D();
  actor.helmetSocket=socket;skull.add(socket);
  b.Bip01LEye.getWorldPosition(left);b.Bip01REye.getWorldPosition(right);
  head.addVectors(left,right).multiplyScalar(.5);right.subVectors(left,right).normalize();
  b.Bip01MUpperLip.getWorldPosition(left);up.subVectors(head,left);
  up.addScaledVector(right,-up.dot(right)).normalize();
  forward.crossVectors(right,up).normalize();up.crossVectors(forward,right).normalize();
  socket.position.copy(head).addScaledVector(forward,-.058).addScaledVector(up,.027);
  skull.worldToLocal(socket.position);
  skull.getWorldQuaternion(inverse).invert();
  socket.quaternion.copy(inverse).multiply(rotation.setFromRotationMatrix(basis.makeBasis(right,up,forward)));
  skull.getWorldScale(unitScale);socket.scale.set(1/unitScale.x,1/unitScale.y,1/unitScale.z);
  return g;
}
export function prepareRoadHelmet(actor){
  if(!Object.hasOwn(shellColors,actor.role) || actor.roadHelmet)return;
  actor.roadHelmet=make(actor);actor.roadHelmet.visible=false;
}
function dockPosition(bike,rear){
  const rig=bike.userData.rider;
  park.copy(rig.hips.position);
  park.x=rear?-.20:-.21;park.y+=rear?.13:.18;park.z+=rear?.49:-.37;
  return rig.frame.localToWorld(park);
}

// Leave the actual shell on the bike while its owner is across the room.
// An off-camera performer can be culled independently of the parked bike.
export function parkRoadHelmet(actor,bike,rear){
  prepareRoadHelmet(actor);
  const helmet=actor.roadHelmet;
  if(!helmet)return;
  actor.root.userData.fitHelmetHair(false);
  if(helmet.parent===bike && helmet.visible)return;
  if(rear)helmet.children[0].material=sparePaint(bike);
  dockHelmet(helmet,bike,rear);
}
function dockHelmet(helmet,bike,rear){
  bike.add(helmet);helmet.visible=true;
  helmet.position.copy(dockPosition(bike,rear));bike.worldToLocal(helmet.position);
  bike.getWorldScale(unitScale);helmet.scale.set(1/unitScale.x,1/unitScale.y,1/unitScale.z);
  helmet.quaternion.copy(dockAngle);
}
export function soloSpare(bike){
  const helmet=roadShell(sparePaint(bike));dockHelmet(helmet,bike,true);
  bike.userData.leanRig.attach(helmet);
  return helmet;
}
export function passParkedHelmet(from,to,bike){
  if(!to || from===to || from.roadHelmet?.parent!==bike)return;
  prepareRoadHelmet(to);
  if(!to.roadHelmet)return;
  // The driver brought one spare. Leave it on the rack through the guest
  // selection and give the chosen rider's socket ownership of that prop.
  const parked=from.roadHelmet,unused=to.roadHelmet;
  from.root.add(unused);unused.visible=false;
  from.root.userData.roadHelmet=from.roadHelmet=unused;
  to.root.userData.roadHelmet=to.roadHelmet=parked;
}

export function wearRoadHelmet(actor,bike,rear,progress,hand,otherHand){
  if(!Object.hasOwn(shellColors,actor.role))return 0;
  const helmet=actor.roadHelmet??=make(actor);helmet.visible=true;
  actor.root.userData.fitHelmetHair(progress>=.46);
  if(rear)helmet.children[0].material=sparePaint(bike);
  if(progress<=.08){
    parkRoadHelmet(actor,bike,rear);
  }else if(progress>=.51){
    if(helmet.parent!==actor.helmetSocket){
      actor.helmetSocket.add(helmet);
      helmet.position.set(0,0,0);helmet.quaternion.identity();helmet.scale.setScalar(1);
    }
  }else{
    if(helmet.parent!==actor.root){actor.root.add(helmet);helmet.scale.setScalar(1);}
    actor.helmetSocket.getWorldPosition(position);actor.helmetSocket.getWorldQuaternion(rotation);
    up.set(0,1,0).applyQuaternion(rotation);forward.set(0,0,1).applyQuaternion(rotation);
    const wear=THREE.MathUtils.smoothstep(progress,.08,.51);
    const arc=Math.sin(Math.PI*wear);
    dockPosition(bike,rear).lerp(position,wear).addScaledVector(up,.32*arc).addScaledVector(forward,.11*arc);
    bike.getWorldQuaternion(dockFrame).multiply(dockAngle).slerp(rotation,wear);
    actor.root.getWorldQuaternion(inverse).invert();helmet.quaternion.copy(inverse).multiply(dockFrame);
    helmet.position.copy(park);actor.root.worldToLocal(helmet.position);
  }
  if(progress>=.67)return 0;
  helmet.localToWorld(hand.set(actor.role==="courier"?.102:-.102,-.045,.022));
  if(otherHand)helmet.localToWorld(otherHand.set(actor.role==="courier"?-.102:.102,-.058,.025));
  return THREE.MathUtils.smoothstep(progress,0,.075)*(1-THREE.MathUtils.smoothstep(progress,.52,.67));
}
