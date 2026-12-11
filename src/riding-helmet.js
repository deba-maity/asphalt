import * as THREE from "three";

const lining=new THREE.MeshStandardMaterial({color:0x252321,roughness:.84,side:THREE.DoubleSide});
const edge=new THREE.MeshStandardMaterial({color:0xaea9a1,roughness:.34,metalness:.67});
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
      const k=i*13+j;if(i && j)index.push(k-14,k,k-13,k-14,k-1,k);
    }
  }
  const geo=new THREE.BufferGeometry();geo.setAttribute("position",new THREE.Float32BufferAttribute(pos,3));geo.setAttribute("normal",new THREE.Float32BufferAttribute(normals,3));geo.setIndex(index);
  return {geo,bead:new THREE.TubeGeometry(new THREE.CatmullRomCurve3(rim),52,.0035,6,false)};
}
const shell=cap(),ear=new THREE.SphereGeometry(1,14,8),band=new THREE.CylinderGeometry(.006,.007,1,6);
const head=new THREE.Vector3(),left=new THREE.Vector3(),right=new THREE.Vector3(),forward=new THREE.Vector3(),up=new THREE.Vector3();
const position=new THREE.Vector3(),park=new THREE.Vector3(),rotation=new THREE.Quaternion(),inverse=new THREE.Quaternion(),basis=new THREE.Matrix4(),vertical=new THREE.Vector3(0,1,0);
function section(parent,from,to){
  const obj=new THREE.Mesh(band,strap),v=to.clone().sub(from);obj.position.copy(from).add(to).multiplyScalar(.5);
  obj.scale.y=v.length();obj.quaternion.setFromUnitVectors(vertical,v.normalize());parent.add(obj);
}
function make(actor){
  const g=new THREE.Group();g.name="Open-face road helmet";actor.root.add(g);actor.root.userData.roadHelmet=g;
  const color=shellColors[actor.role]??shellColors.driver;
  if(!enamels.has(color))enamels.set(color,new THREE.MeshPhysicalMaterial({color,metalness:.21,roughness:.34,clearcoat:.60,side:THREE.DoubleSide}));
  g.add(new THREE.Mesh(shell.geo,enamels.get(color)),new THREE.Mesh(shell.bead,edge));
  for(const side of [-1,1]){
    const pad=new THREE.Mesh(ear,lining);pad.position.set(side*.097,-.043,-.014);pad.scale.set(.022,.063,.058);g.add(pad);
    section(g,new THREE.Vector3(side*.103,-.048,.013),new THREE.Vector3(side*.061,-.128,.045));
  }
  return g;
}
export function prepareRoadHelmet(actor){
  if(!Object.hasOwn(shellColors,actor.role) || actor.roadHelmet)return;
  actor.roadHelmet=make(actor);actor.roadHelmet.visible=false;
}
export function wearRoadHelmet(actor,bike,rear,progress,hand){
  if(!Object.hasOwn(shellColors,actor.role))return 0;
  const helmet=actor.roadHelmet??=make(actor);helmet.visible=true;
  const b=actor.bones;b.Bip01LEye.getWorldPosition(left);b.Bip01REye.getWorldPosition(right);
  head.addVectors(left,right).multiplyScalar(.5);right.subVectors(left,right).normalize();
  b.Bip01Head.getWorldPosition(left);forward.subVectors(head,left);forward.addScaledVector(right,-right.dot(forward));
  // The eye line is above the neck joint. Use the face plane for head pitch.
  b.Bip01MUpperLip.getWorldPosition(left);up.subVectors(head,left);up.addScaledVector(right,-up.dot(right)).normalize();
  forward.crossVectors(right,up).normalize();up.crossVectors(forward,right).normalize();
  const wear=THREE.MathUtils.smoothstep(progress,.025,.32);
  position.copy(head).addScaledVector(forward,-.058).addScaledVector(up,.027);
  const saddle=bike.userData.rider.hips.getWorldPosition(park);bike.worldToLocal(saddle);
  park.x=rear?-.10:-.24;park.z+=rear?.40:-.41;park.y+=rear?.12:.19;bike.localToWorld(park);
  park.lerp(position,wear);park.y+=Math.sin(wear*Math.PI)*.22;
  rotation.setFromRotationMatrix(basis.makeBasis(right,up,forward));
  actor.root.getWorldQuaternion(inverse).invert();helmet.quaternion.copy(inverse).multiply(rotation);
  helmet.rotateX((1-wear)*-.48+.18*Math.sin(wear*Math.PI));
  helmet.position.copy(park);actor.root.worldToLocal(helmet.position);
  helmet.localToWorld(hand.set(actor.role==="courier"?.102:-.102,-.045,.022));
  return THREE.MathUtils.smoothstep(progress,0,.06)*(1-THREE.MathUtils.smoothstep(progress,.27,.39));
}
