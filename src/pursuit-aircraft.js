import * as THREE from "three";
import {makeSceneryKit} from "./district-landmarks.js";

const TAU = Math.PI*2;

// Loft the body along the spine. Each ring has its own sill, crown and beam,
// giving the cockpit a rounded nose and the cabin a broad, flat underside.
function fuselage(world, sections) {
  const positions=[],uv=[],indices=[],cols=32;
  for (const [z,r,bottom,top] of sections) {
    for (let col=0;col<cols;col++) {
      const angle=col*TAU/cols, c=Math.cos(angle), s=Math.sin(angle);
      const x=Math.sign(c)*Math.abs(c)**.78*r;
      const y=(bottom+top)*.5+Math.sign(s)*Math.abs(s)**.77*(top-bottom)*.5;
      positions.push(x,y,z);
      uv.push(THREE.MathUtils.clamp(.021+(2.85-z)*.092,0,1),THREE.MathUtils.clamp(.184+(y+.75)*.332,0,1));
    }
  }
  for(let row=0;row<sections.length-1;row++) for(let col=0;col<cols;col++) {
    const a=row*cols+col,b=row*cols+(col+1)%cols,c=a+cols,d=b+cols;
    indices.push(a,b,c,b,d,c);
  }
  const g=new THREE.BufferGeometry();
  g.setAttribute("position",new THREE.Float32BufferAttribute(positions,3));
  g.setAttribute("uv",new THREE.Float32BufferAttribute(uv,2));
  g.setIndex(indices);g.computeVertexNormals();
  return world.trackGeometry(g);
}

function panel(world, parent, points, material) {
  const g=new THREE.BufferGeometry();
  g.setAttribute("position",new THREE.Float32BufferAttribute(points.flat(),3));
  const indices=[];
  for(let i=1;i<points.length-1;i++)indices.push(0,i,i+1);
  g.setIndex(indices);g.computeVertexNormals();
  parent.add(new THREE.Mesh(world.trackGeometry(g),material));
}

function rotor(world, radius, blades, material, hub) {
  const group=new THREE.Group();
  const verts=[];
  for(let i=0;i<blades;i++) {
    const a=i*TAU/blades,c=Math.cos(a),s=Math.sin(a);
    for(const [x,z] of [[.12,-.10],[radius,-.27],[radius-.09,.02],[.12,-.10],[radius-.09,.02],[.18,.16]])
      verts.push(c*x-s*z, -.026*x/radius,s*x+c*z);
  }
  const g=new THREE.BufferGeometry();
  g.setAttribute("position",new THREE.Float32BufferAttribute(verts,3));
  g.computeVertexNormals();
  group.add(new THREE.Mesh(world.trackGeometry(g),material));
  const disk=new THREE.Mesh(world.trackGeometry(new THREE.RingGeometry(radius*.50,radius,48)),hub);
  disk.rotation.x=-Math.PI/2;group.add(disk);
  return group;
}

function stencil(world,text,pickup) {
  const c=document.createElement("canvas");c.width=256;c.height=64;
  const ctx=c.getContext("2d");
  ctx.clearRect(0,0,256,64);
  ctx.fillStyle=pickup?"#d8cca6":"#d2d7d9";
  ctx.font="bold 37px sans-serif";ctx.textAlign="center";ctx.fillText(text,128,45);
  const tex=new THREE.CanvasTexture(c);tex.colorSpace=THREE.SRGBColorSpace;
  return world.material({map:tex,transparent:true,depthWrite:false,roughness:.68});
}

export function buildAircraft(world,pickup=false) {
  const group=new THREE.Group();
  group.name=pickup?"Kite Two pickup helicopter":"Meridian patrol helicopter";
  world.group.add(group);
  const kit=makeSceneryKit(world);
  const bodyColor=pickup?0x637364:0x253845;
  const paint=world.material({color:bodyColor,roughness:.44,metalness:.40});
  const skinURL=pickup?new URL("./cinematic/kite-skin.webp",import.meta.url).href:new URL("./cinematic/patrol-skin.webp",import.meta.url).href;
  const liveryMap=new THREE.TextureLoader().load(skinURL);liveryMap.colorSpace=THREE.SRGBColorSpace;
  const livery=world.material({map:liveryMap,color:0xe2e5e6,roughness:.53,metalness:.25});
  const dark=world.material({color:0x263034,metalness:.63,roughness:.39});
  const pale=world.material({color:pickup?0xd6cda8:0xcbd4d3,roughness:.48,metalness:.22});
  const glass=world.material({color:0x344e5c,roughness:.15,metalness:.66,side:THREE.DoubleSide});
  const blade=world.material({color:0x354047,metalness:.5,roughness:.51,side:THREE.DoubleSide});
  const blur=world.basic({color:0x67757b,transparent:true,opacity:.115,depthWrite:false,side:THREE.DoubleSide});
  const amber=world.basic({color:pickup?0xffbf68:0xcb4050,toneMapped:false});
  const green=world.basic({color:pickup?0x89ae99:0x97b5d2,toneMapped:false});
  const body=new THREE.Mesh(fuselage(world,[
    [-3.0,.11,.20,.63],[-2.55,.62,-.27,.97],[-1.72,1.03,-.59,1.16],
    [-.9,1.16,-.72,1.20],[.59,1.16,-.75,1.11],[1.50,1.03,-.65,.97],
    [2.18,.84,-.51,.61],[2.60,.58,-.31,.24],[2.85,.055,-.12,.02],
  ]),livery);
  group.add(body);
  const rig=kit.assembly(group,"Cabin frame and landing gear");
  const skin=world.trackGeometry(new THREE.SphereGeometry(1,16,10));
  for(const s of [-1,1]) {
    const window=[[s*1.14,.06,.61],[s*1.09,.77,.62],[s*.96,.74,1.46],[s*.87,.02,1.98]];
    const door=[[s*1.16,.04,-1.32],[s*1.135,.73,-1.19],[s*1.15,.76,-.26],[s*1.18,.04,-.26]];
    const windshield=[[s*.055,.98,1.52],[s*.77,.84,1.50],[s*.79,.28,2.31],[s*.13,.19,2.64]];
    for(const pane of [window,door,windshield]) {
      // Move glazing slightly proud of the exterior shell; frames also mark
      // its boundaries from behind the aircraft, the usual driving viewpoint.
      const p=pane.map(([x,y,z])=>[x+(pane===windshield?0:s*.05),y+(pane===windshield?.16:0),z+(pane===windshield?.10:0)]);
      if(pane===windshield)panel(world,group,p,glass);
      for(let i=0;i<p.length;i++)rig.bar(dark,p[i],p[(i+1)%p.length],.035);
    }
    rig.bar(pale,[s*1.17,-.12,-1.48],[s*1.14,-.12,1.10],.066);
    rig.box(dark,[s*1.17,-.15,-.16],[.08,.10,.29]);
    rig.bar(dark,[s*.72,-.41,-1.18],[s*1.19,-1.18,-.96],.073);
    rig.bar(dark,[s*.73,-.41,.89],[s*1.19,-1.18,1.08],.073);
    rig.bar(pale,[s*1.20,-1.18,-1.99],[s*1.20,-1.18,1.79],.087);
    rig.bar(pale,[s*1.20,-1.18,1.79],[s*1.18,-.94,2.12],.084);
    rig.add(skin,dark,[s*.44,1.13,-.69],[.40,.36,1.25]);
    rig.add(skin,paint,[s*.43,1.28,-.33],[.38,.28,.93]);
    for(let l=0;l<5;l++)rig.box(dark,[s*.72,1.20,-.58+l*.15],[.08,.13,.060]);
    rig.add(skin,s>0?green:amber,[s*1.17,-.10,-1.30],[.11,.09,.12]);
  }
  rig.add(skin,pale,[0,-.55,.25],[.89,.23,1.48]);
  rig.add(skin,dark,[.55,-.72,1.27],[.28,.28,.30]);
  rig.add(skin,green,[.55,-.75,1.47],[.18,.16,.15]);
  rig.bar(dark,[0,1.22,-.30],[0,1.98,-.30],.12);
  rig.add(kit.pipe,dark,[0,1.84,-.3],[.31,.16,.31]);
  const boom=new THREE.Mesh(fuselage(world,[[-7.15,.12,.63,.85],[-6.42,.20,.54,.92],[-2.62,.47,.22,.89]]),livery);
  group.add(boom);
  for(const s of [-1,1]){
    panel(world,group,[[s*.06,.71,-7.12],[s*.06,2.38,-7.62],[s*.06,2.48,-7.16],[s*.06,.78,-6.45]],pale);
    rig.box(pale,[s*.72,.72,-5.77],[1.42,.09,.52],[0,s*.12,0]);
  }
  rig.add(skin,amber,[0,2.4,-7.39],[.095,.10,.13]);
  rig.finish();
  const label=stencil(world,pickup?"KITE 02":"AIR PATROL",pickup);
  for(const side of [-1,1]) {
    const plate=new THREE.Mesh(world.trackGeometry(new THREE.PlaneGeometry(1.38,.31)),label);
    plate.position.set(side*1.16,-.31,-.57);plate.rotation.y=side*Math.PI/2;group.add(plate);
  }
  const main=rotor(world,pickup?5.8:5.15,4,blade,blur);
  main.position.set(0,1.96,-.30);group.add(main);
  const tailPivot=new THREE.Group();tailPivot.position.set(.18,1.16,-6.96);tailPivot.rotation.z=-Math.PI/2;
  const tail=rotor(world,.86,3,blade,blur);tailPivot.add(tail);group.add(tailPivot);
  if(pickup) group.scale.set(1.18,1.17,1.20);
  let flash=null;
  if(!pickup){
    flash=new THREE.Mesh(world.trackGeometry(new THREE.OctahedronGeometry(.30)),world.basic({color:0xffdf9a,toneMapped:false}));
    flash.position.set(.57,-.88,1.42);flash.scale.set(.60,1.25,.72);group.add(flash);flash.visible=false;
  }
  group.visible=false;
  return {group,flash, animate(time,reduced) {
    main.rotation.y=time*(reduced?7:23);tail.rotation.y=-time*(reduced?10:36);
  }};
}
