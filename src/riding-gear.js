import * as THREE from "three";
import { mergeGeometries } from "three/addons/utils/BufferGeometryUtils.js";

function shell(rings,steps=20,start=0,end=Math.PI*2,inflate=1) {
  const positions=[],uv=[],indices=[];
  for(const [i,[y,w,d,z=0]] of rings.entries()){
    for(let s=0;s<=steps;s++){
      const a=start+(end-start)*s/steps;
      positions.push(Math.sin(a)*w*inflate,y,z+Math.cos(a)*d*inflate);uv.push(s/steps,i/(rings.length-1));
      if(i && s) {
        const p=i*(steps+1)+s;
        indices.push(p-steps-2,p-steps-1,p,p-steps-2,p,p-1);
      }
    }
  }
  const geo=new THREE.BufferGeometry();geo.setAttribute("position",new THREE.Float32BufferAttribute(positions,3));
  geo.setAttribute("uv",new THREE.Float32BufferAttribute(uv,2));geo.setIndex(indices);geo.computeVertexNormals();
  return geo;
}
const jacketRows=[
  [-.33,.142,.107,0],[-.29,.19,.13,0],[-.22,.20,.153,0],
  [-.08,.222,.158,-.01],[.085,.263,.16,-.01],[.18,.286,.146,.004],
  [.228,.265,.125,.008],[.245,.182,.112,.011],[.249,.132,.102,.012],
];
const lidRows=[
  [-.205,.12,.153,-.045],[-.175,.161,.202,-.048],[-.115,.179,.221,-.036],
  [-.06,.192,.22,-.016],[.035,.198,.219,.009],[.111,.182,.202,.021],
  [.173,.145,.162,.02],[.207,.093,.103,.01],[.221,.014,.017,.004],
];
const jacket=shell(jacketRows), leftPanel=shell(jacketRows.slice(3,8),11,.94,2.37,1.014);
const rightPanel=shell(jacketRows.slice(3,8),11,Math.PI*2-2.37,Math.PI*2-.94,1.014);
const backPanel=shell(jacketRows.slice(1,8),12,-.50,.5,1.023);
const helmet=shell(lidRows), visor=shell(lidRows.slice(3,6),24,Math.PI*.55,Math.PI*1.45,1.035);
const helmetFlash=shell(lidRows.slice(1,8),8,-.34,-.17,1.032);
const helmetFlash2=shell(lidRows.slice(1,8),8,.17,.34,1.032);
const cuff=new THREE.CylinderGeometry(.98,1.06,.17,12);
const cap=new THREE.SphereGeometry(1,12,7);
const fineShell=new THREE.MeshStandardMaterial({color:0xb9b7a9,roughness:.26,metalness:.40});
const leather=new THREE.MeshStandardMaterial({color:0x313a3e,roughness:.69,metalness:.09});
const stripe=new THREE.MeshStandardMaterial({color:0x778783,roughness:.51,metalness:.17});
const visorGlass=new THREE.MeshStandardMaterial({color:0x263f4b,roughness:.14,metalness:.87,envMapIntensity:1.6});
const patch=new THREE.MeshStandardMaterial({color:0x877764,roughness:.65,metalness:.07});
for(const mat of [fineShell,leather,stripe,visorGlass,patch]) mat.userData.sharedVehicle=true;

function piece(parent,geo,material,scale=[1,1,1],position=[0,0,0]){
  const mesh=new THREE.Mesh(geo,material);mesh.scale.set(...scale);mesh.position.set(...position);
  mesh.userData.vehiclePart=true;parent.add(mesh);return mesh;
}

export function fitJacket(parent,materials) {
  piece(parent,jacket,leather);
  piece(parent,leftPanel,patch);piece(parent,rightPanel,patch);
  piece(parent,backPanel,materials.riderArmor);
  // Streamlined back protector follows the torso, behind the nape.
  const hump=piece(parent,cap,materials.riderArmor,[.125,.21,.085],[0,.09,.148]);hump.rotation.x=-.17;
  for(const sign of [-1,1]) {
    piece(parent,cap,stripe,[.07,.024,.044],[sign*.16,.191,.115]);
  }
}
export function fitHelmet(parent,materials) {
  piece(parent,helmet,fineShell);piece(parent,visor,visorGlass);
  piece(parent,helmetFlash,materials.riderArmor);piece(parent,helmetFlash2,materials.riderArmor);
  // Rubber neck roll, moulded chin vent, tear-off pivots and spoiler lip.
  piece(parent,cap,materials.rubber,[.143,.058,.145],[0,-.178,-.003]);
  piece(parent,cap,materials.riderArmor,[.097,.035,.037],[0,-.128,-.230]);
  piece(parent,cap,materials.riderArmor,[.14,.027,.075],[0,.088,.18]);
  for(const sign of [-1,1]) piece(parent,cap,materials.riderArmor,[.017,.037,.037],[sign*.19,.006,-.033]);
}
export function fitJointGear(arm,leg,materials) {
  // Longitudinal dimensions below are fractions of the animated limb length.
  piece(arm.upper,cuff,patch,[1.02,1,1.02],[0,.20,0]);
  piece(arm.lower,cuff,materials.riderArmor,[1.1,1.62,1.12],[0,.32,0]);
  piece(leg.upper,cuff,leather,[1.02,1.72,1.02],[0,-.25,0]);
  piece(leg.lower,cuff,materials.riderArmor,[1.08,1.65,1.15],[0,.26,0]);
  piece(leg.boot,cap,materials.riderArmor,[.105,.055,.192],[0,-.042,-.008]);
  piece(leg.knee,cap,stripe,[.026,.071,.064],[leg.side*.089,0,.012]);
  piece(arm.glove,cap,materials.riderArmor,[.069,.030,.067],[0,.052,0]);
}

const proxySphere=new THREE.SphereGeometry(1,8,5), proxyLimb=new THREE.CylinderGeometry(.8,1,1,6);
const proxyMaterial=new THREE.MeshStandardMaterial({vertexColors:true,roughness:.63,metalness:.13});
proxyMaterial.userData.sharedVehicle=true;
const proxies=new Map();
export function distantRider(rider) {
  const key=rider.arms.map(a=>a.glove.position.toArray().join(",")).join("+");
  if(proxies.has(key)) {
    const mesh=new THREE.Mesh(proxies.get(key),proxyMaterial);
    mesh.userData.vehiclePart=true;return mesh;
  }
  const meshes=[];
  function shape(node,geo,scale,color){
    node.updateMatrix();const transform=new THREE.Matrix4().makeScale(...scale).premultiply(node.matrix);
    const part=geo.clone().applyMatrix4(transform);
    const shade=new THREE.Color(color), values=[];
    for(let i=0;i<part.getAttribute("position").count;i++) values.push(shade.r,shade.g,shade.b);
    part.setAttribute("color",new THREE.Float32BufferAttribute(values,3));meshes.push(part);
  }
  shape(rider.torso,proxySphere,[.255,.33,.16],0x485052);
  shape(rider.hips,proxySphere,[.21,.16,.20],0x242c30);
  shape(rider.head,helmet,[1,1,1],0xaaa99b);
  shape(rider.head,visor,[1,1,1],0x233b47);
  for(const arm of rider.arms){
    shape(arm.upper,proxyLimb,[1,1,1],0x655f52);shape(arm.lower,proxyLimb,[1,1,1],0x313a3b);
  }
  for(const leg of rider.legs){
    shape(leg.upper,proxyLimb,[1,1,1],0x30383c);shape(leg.lower,proxyLimb,[1,1,1],0x242b31);
    shape(leg.boot,proxySphere,[.10,.08,.19],0x1d2224);
  }
  const geometry=mergeGeometries(meshes);
  for(const piece of meshes) piece.dispose();
  proxies.set(key,geometry);
  const mesh=new THREE.Mesh(geometry,proxyMaterial);
  mesh.userData.vehiclePart=true;return mesh;
}
