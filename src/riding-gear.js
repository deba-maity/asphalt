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
const backPanel=shell(jacketRows.slice(1,8),24,-1.14,1.14,1.027);
// The rear protector is moulded into the suit. Keep the panel UVs continuous over the hump.
const outer=backPanel.getAttribute("position"), panelUV=backPanel.getAttribute("uv");
for(let i=0;i<outer.count;i++){
  const u=panelUV.getX(i), v=panelUV.getY(i);
  const bump=Math.pow(Math.sin(Math.PI*u),4)*Math.exp(-Math.pow((v-.77)/.25,2));
  outer.setZ(i,outer.getZ(i)+.059*bump);
}
backPanel.computeVertexNormals();
const helmet=shell(lidRows), visor=shell(lidRows.slice(3,6),24,Math.PI*.55,Math.PI*1.45,1.035);
const helmetFlash=shell(lidRows.slice(1,8),8,-.34,-.17,1.032);
const helmetFlash2=shell(lidRows.slice(1,8),8,.17,.34,1.032);
const cap=new THREE.SphereGeometry(1,12,7);
const fineShell=new THREE.MeshStandardMaterial({color:0xb9b7a9,roughness:.26,metalness:.40});
const leather=new THREE.MeshStandardMaterial({color:0x313a3e,roughness:.69,metalness:.09});
const stripe=new THREE.MeshStandardMaterial({color:0x778783,roughness:.51,metalness:.17});
const visorGlass=new THREE.MeshStandardMaterial({color:0x263f4b,roughness:.14,metalness:.87,envMapIntensity:1.6});
const patch=new THREE.MeshStandardMaterial({color:0x604846,roughness:.65,metalness:.07});
let suitPanel;
for(const mat of [fineShell,leather,stripe,visorGlass,patch]) mat.userData.sharedVehicle=true;

function piece(parent,geo,material,scale=[1,1,1],position=[0,0,0]){
  const mesh=new THREE.Mesh(geo,material);mesh.scale.set(...scale);mesh.position.set(...position);
  mesh.userData.vehiclePart=true;parent.add(mesh);return mesh;
}

export function fitJacket(parent) {
  piece(parent,jacket,leather);
  piece(parent,leftPanel,patch);piece(parent,rightPanel,patch);
  if(!suitPanel) {
    const image=new THREE.TextureLoader().load(new URL("./garage/racing-leather.webp",import.meta.url).href);
    image.colorSpace=THREE.SRGBColorSpace;
    suitPanel=new THREE.MeshStandardMaterial({map:image,roughness:.64,metalness:.06});
    suitPanel.userData.sharedVehicle=true;
  }
  piece(parent,backPanel,suitPanel);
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
// Each joint is one rigid mesh. Cloth, protectors, seams and knuckles move with
// their limb without creating additional draws for each piece of equipment.
const suitSurface=new THREE.MeshStandardMaterial({vertexColors:true,roughness:.62,metalness:.10});
suitSurface.userData.sharedVehicle=true;
const limbSections={
  sleeve:shell([[-.56,.45,.47],[-.50,1.12,1.02],[-.35,1.31,1.17],[-.15,1.23,1.08],[.12,1.06,.95],[.38,.88,.91],[.54,.67,.73]],14),
  forearm:shell([[-.53,.74,.77],[-.38,1.14,1.14],[-.19,1.26,1.14],[.04,1.13,1],[.25,.90,.87],[.50,.72,.73],[.54,.59,.62]],14),
  thigh:shell([[-.55,.76,.71],[-.45,1.15,1.17],[-.22,1.20,1.19],[.04,1.09,1.12],[.25,.95,1.02],[.43,.78,.81],[.54,.69,.72]],16),
  shin:shell([[-.54,.68,.76],[-.41,1.0,.99],[-.20,1.19,1.12],[.01,1.09,1.04],[.22,.86,.87],[.48,.77,.79],[.53,.68,.72]],14),
};
const shoulder=shell([[-.49,1.09,1.01],[-.42,1.28,1.14],[-.29,1.34,1.19],[-.17,1.28,1.12]],12,-2.1,2.1,1.018);
const legPanels=new Map();
function trouserPanels(side){
  if(legPanels.has(side))return legPanels.get(side);
  const axis=side>0?Math.PI*.5:Math.PI*1.5;
  const grain=[[-.39,1.19,1.21],[-.22,1.22,1.21],[.01,1.13,1.15],[.16,1.03,1.09],[.31,.91,.98]];
  const inserts=[[shell(grain,9,axis-.48,axis+.33,1.016),0x42494d],
    [shell(grain,3,axis-.49,axis-.42,1.025),0x997a69]];
  legPanels.set(side,inserts);return inserts;
}
const gaiter=shell([[-.32,1.10,1.07],[-.25,1.21,1.16],[-.19,1.20,1.14],[-.07,1.16,1.10],[.22,.94,.94],[.49,.80,.86]],14,0,Math.PI*2,1.015);
const bootUpper=shell([[-.060,.085,.173,-.026],[-.044,.101,.194,-.036],[-.001,.098,.187,-.04],[.032,.088,.13,-.004],[.075,.075,.076,.041],[.119,.069,.068,.055]],16);
const sole=shell([[-.065,.075,.153,-.029],[-.062,.094,.191,-.035],[-.052,.102,.196,-.035],[-.037,.101,.193,-.035]],16);
const glove=shell([[-.052,.055,.069,-.004],[-.036,.074,.081,-.006],[.003,.081,.092,-.001],[.034,.072,.082,.009],[.051,.051,.057,.013]],14);
const knit=0x302e30, ink=0x292e31, steel=0x59626a, bone=0xb1a897, red=0x903d36, rubber=0x24292a;
const details=new Map();
function bake(name,parts){
  if(details.has(name))return details.get(name);
  const packed=[];
  for(const [geometry,tone,scale=[1,1,1],position=[0,0,0],angles=[0,0,0]] of parts){
    const matrix=new THREE.Matrix4().compose(new THREE.Vector3(...position),
      new THREE.Quaternion().setFromEuler(new THREE.Euler(...angles)),new THREE.Vector3(...scale));
    const copy=geometry.clone().applyMatrix4(matrix),color=new THREE.Color(tone);
    const values=new Float32Array(copy.getAttribute("position").count*3);
    for(let i=0;i<values.length;i+=3){values[i]=color.r;values[i+1]=color.g;values[i+2]=color.b;}
    copy.setAttribute("color",new THREE.BufferAttribute(values,3));packed.push(copy);
  }
  const geometry=mergeGeometries(packed);
  for(const part of packed)part.dispose();
  details.set(name,geometry);return geometry;
}
function joint(parent,name,parts){
  const pivot=new THREE.Group();parent.add(pivot);
  piece(pivot,bake(name,parts),suitSurface);return pivot;
}
export function fitLimbs(group,side){
  const arm={side},leg={side};
  arm.upper=joint(group,"sleeve",[[limbSections.sleeve,ink],[shoulder,bone]]);
  arm.lower=joint(group,"forearm",[[limbSections.forearm,knit],[gaiter,steel]]);
  arm.elbow=joint(group,"elbow"+side,[[cap,ink,[.074,.082,.077]],[cap,steel,[.043,.068,.063],[side*.052,0,.009]]]);
  const fingers=[];
  for(let i=0;i<4;i++)fingers.push([cap,knit,[.016,.027,.044-i*.002],[side*(-.053+i*.032),-.018,.059-i*.003],[-.56,0,0]]);
  arm.glove=joint(group,"glove"+side,[[glove,ink],[cap,steel,[.062,.019,.046],[0,.037,.003]],
    [cap,red,[.030,.013,.039],[side*.038,.026,-.037]],[cap,knit,[.029,.031,.068],[-side*.059,-.020,-.018],[0,side*.49,0]],...fingers]);
  leg.upper=joint(group,"trousers"+side,[[limbSections.thigh,ink],...trouserPanels(side)]);
  leg.lower=joint(group,"boot shaft",[[limbSections.shin,knit],[gaiter,rubber]]);
  leg.knee=joint(group,"knee"+side,[[cap,ink,[.095,.103,.094]],[cap,bone,[.031,.078,.068],[side*.075,.006,0]],
    [cap,steel,[.016,.058,.054],[side*.097,.004,-.002]]]);
  leg.boot=joint(group,"boot"+side,[[bootUpper,rubber],[sole,ink],
    [cap,steel,[.079,.030,.070],[0,-.013,-.141]],[cap,red,[.019,.037,.042],[side*.078,.006,.071]]]);
  return {arm,leg};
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
