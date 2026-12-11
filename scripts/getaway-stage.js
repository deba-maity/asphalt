import * as THREE from "three";
import {getawayCastMember,getawayPerformer} from "../src/getaway-cast.js";
import {getawayProps} from "../src/getaway-props.js";
import {RoomEnvironment} from "three/addons/environments/RoomEnvironment.js";

const renderer=new THREE.WebGLRenderer({canvas:document.querySelector("canvas"),alpha:true,antialias:true,preserveDrawingBuffer:true});
renderer.setPixelRatio(1);renderer.setSize(960,540,false);renderer.shadowMap.enabled=true;
renderer.shadowMap.type=THREE.PCFSoftShadowMap;renderer.toneMapping=THREE.ACESFilmicToneMapping;renderer.toneMappingExposure=1.18;
const scene=new THREE.Scene(),camera=new THREE.PerspectiveCamera(37,16/9,.04,160);
const tex=new THREE.TextureLoader(),pmrem=new THREE.PMREMGenerator(renderer);
scene.environment=pmrem.fromScene(new RoomEnvironment(),.04).texture;scene.environmentIntensity=.44;
const [courier,lookout,sky,waterfront,airframe,jumpseats]=await Promise.all([
  getawayCastMember("courier",true),getawayCastMember("lookout",true),
  tex.loadAsync(new URL("../src/horizons/neon.webp",import.meta.url).href),
  tex.loadAsync(new URL("./art/kite-apron.webp",import.meta.url).href),tex.loadAsync(new URL("./art/kite-airframe.webp",import.meta.url).href),
  tex.loadAsync(new URL("./art/kite-jumpseats.webp",import.meta.url).href)
]);
for(const t of [sky,waterfront,airframe,jumpseats])t.colorSpace=THREE.SRGBColorSpace;
sky.mapping=THREE.EquirectangularReflectionMapping;
const apron=new THREE.Group(),props=getawayProps(),bag=props.bag;props.dress(courier);props.dress(lookout);
scene.add(apron,courier.root,lookout.root,bag);
const yardDriver=new URLSearchParams(location.search).has("walk")?await getawayPerformer("driver"):null;
if(yardDriver){scene.add(yardDriver.root);yardDriver.root.visible=false;}
const matte=(color,props={})=>new THREE.MeshStandardMaterial({color,roughness:.57,metalness:.15,...props});
const glow=color=>new THREE.MeshBasicMaterial({color});
function box(parent,mat,x,y,z,w,h,d){
  const m=new THREE.Mesh(new THREE.BoxGeometry(w,h,d),mat);m.position.set(x,y,z);m.castShadow=true;m.receiveShadow=true;parent.add(m);return m;
}
function plate(parent,map,x,y,z,w,h){
  const p=new THREE.Mesh(new THREE.PlaneGeometry(w,h),new THREE.MeshBasicMaterial({map,toneMapped:false}));p.position.set(x,y,z);parent.add(p);return p;
}
function deck(parent,material,y=0){const p=new THREE.Mesh(new THREE.PlaneGeometry(110,125),material);p.rotation.x=-Math.PI/2;p.position.y=y;p.receiveShadow=true;parent.add(p);}
function swatch(image,u,v,w,h,repeat){
 const c=document.createElement("canvas");c.width=512;c.height=256;
 c.getContext("2d").drawImage(image,u*image.width,v*image.height,w*image.width,h*image.height,0,0,c.width,c.height);
 const t=new THREE.CanvasTexture(c);t.colorSpace=THREE.SRGBColorSpace;t.wrapS=t.wrapT=THREE.MirroredRepeatWrapping;t.repeat.set(repeat,repeat);return t;
}
const wetRoof=swatch(waterfront.image,.19,.75,.40,.19,15);deck(apron,matte(0x82939c,{map:wetRoof,roughness:.63}));
const chopper=new THREE.Group();apron.add(chopper);
const width=11.8, height=width/3, doorX=0, centreX=(.5-.351)*width;
// Move the photographed cabin surfaces onto the floor, ceiling and walls.
// The skinned crew can now pass the near sill and stand inside the doorway.
const outer=document.createElement("canvas");outer.width=airframe.image.width;outer.height=airframe.image.height;
const paint=outer.getContext("2d");paint.drawImage(airframe.image,0,0);
const aperture=[[458,203],[739,202],[739,423],[732,429],[469,430],[458,422]];
paint.globalCompositeOperation="destination-out";paint.beginPath();
aperture.forEach(([x,y],i)=>i?paint.lineTo(x,y):paint.moveTo(x,y));paint.closePath();paint.fill();
const skin=new THREE.CanvasTexture(outer);skin.colorSpace=THREE.SRGBColorSpace;
const shell=plate(chopper,skin,centreX,height/2,0,width,height);
shell.material.transparent=true;shell.material.alphaTest=.05;
const lining=matte(0x20251f),metal=matte(0x615646,{metalness:.65});
plate(chopper,jumpseats,doorX,1.72,-1.13,2.79,1.78);
const cabinMat=new THREE.MeshBasicMaterial({map:airframe,toneMapped:false,side:THREE.DoubleSide});
const frontUV=[[458,203],[739,203],[739,429],[458,429]];
const rearUV=[[549,248],[683,249],[683,393],[549,393]];
const corners=frontUV.map(([u,v])=>[(u/outer.width-.351)*width,(1-v/outer.height)*height,0]);
for(let side=0;side<4;side++){
  const next=(side+1)%4,one=corners[side],two=corners[next],depth=1.14;
  const geometry=new THREE.BufferGeometry();
  geometry.setAttribute("position",new THREE.Float32BufferAttribute([...one,...two,two[0],two[1],-depth,one[0],one[1],-depth],3));
  const uv=[frontUV[side],frontUV[next],rearUV[next],rearUV[side]].flatMap(([u,v])=>[u/outer.width,1-v/outer.height]);
  geometry.setAttribute("uv",new THREE.Float32BufferAttribute(uv,2));geometry.setIndex([0,1,2,0,2,3]);
  geometry.computeVertexNormals();chopper.add(new THREE.Mesh(geometry,cabinMat));
}
const cabinLight=new THREE.PointLight(0xffc585,3.0,3.3,2);cabinLight.position.set(.12,2.37,-.18);chopper.add(cabinLight);
for(const side of [-1,1]){
  box(chopper,lining,side*.55,1.12,-.95,.64,.083,.32);
}
const rail=matte(0x817357,{metalness:.43});
const tread=matte(0x232824,{metalness:.50,roughness:.68});
box(chopper,tread,0,.312,.64,1.57,.076,.29);
for(const x of [-.68,.68]){
  const brace=box(chopper,tread,x,.60,.28,.055,.78,.054);
  brace.rotation.x=-.77;
}
for(const z of [.53,.59,.65,.71,.76])box(chopper,metal,0,.352,z,1.45,.008,.012);
box(chopper,rail,-.69,1.64,.015,.048,.57,.06);
for(const y of [1.40,1.89])box(chopper,metal,-.69,y,-.045,.07,.05,.15);
const doorTex=airframe.clone();doorTex.repeat.set(.120,.399);doorTex.offset.set(.439,.247);doorTex.needsUpdate=true;
const slider=plate(chopper,doorTex,1.42,1.68,.04,1.91,1.57);
const rotor=new THREE.Group();rotor.position.set((.383-.351)*width,height*.968,0);chopper.add(rotor);
const bladeMat=matte(0x202328,{side:THREE.DoubleSide,transparent:true,opacity:.65});
for(let i=0;i<4;i++){
 const pivot=new THREE.Group();pivot.rotation.y=i*Math.PI/2;rotor.add(pivot);
 box(pivot,bladeMat,2.28,0,0,4.45,.013,.16);
}
const wash=new THREE.Mesh(new THREE.RingGeometry(1.4,4.6,78),new THREE.MeshBasicMaterial({color:0x78858a,side:THREE.DoubleSide,transparent:true,opacity:.095,depthWrite:false}));
wash.rotation.x=-Math.PI/2;rotor.add(wash);
const city=plate(apron,waterfront,0,6.35,-18,57,32);city.material.fog=false;
const rampLight=glow(0xb4d0b8);
for(const x of [-5.6,5.6])for(const z of [-5,-2.5,0,2.5,5])box(apron,rampLight,x,.06,z,.11,.07,.21);
const stripe=matte(0x8b8775);for(const x of [-1.35,1.35])box(apron,stripe,x,.018,0,.25,.02,3.8);
box(apron,stripe,0,.019,0,2.7,.02,.25);
const hemi=new THREE.HemisphereLight(0xcbdced,0x776453,.94);scene.add(hemi);
const key=new THREE.DirectionalLight(0xffdfba,1.92);key.position.set(3,8,5);key.castShadow=true;
key.shadow.mapSize.set(1024,1024);Object.assign(key.shadow.camera,{left:-13,right:13,top:13,bottom:-13,far:48});key.shadow.normalBias=.018;scene.add(key);
const fill=new THREE.DirectionalLight(0x8fb2d2,.85);fill.position.set(-7,4,-2);scene.add(fill);
const red=new THREE.PointLight(0xf34b3d,4,13,1),blue=new THREE.PointLight(0x446ffb,8,17,1);red.position.set(-2,2,-1);blue.position.set(4,2,0);scene.add(red,blue);
const point=new THREE.Vector3();
const smooth=THREE.MathUtils.smoothstep, lerp=THREE.MathUtils.lerp;
function cameraAt(x,y,z,tx,ty,tz,fov){
 camera.position.set(x,y,z);camera.up.set(0,1,0);camera.lookAt(tx,ty,tz);camera.fov=fov;camera.updateProjectionMatrix();
}
function cast(p,t,x,y,z,yaw,d,s,pose={}){
 p.root.visible=true;p.root.position.set(x,y,z);p.root.rotation.y=yaw;p.pose(t,d,s,pose);
}
function base(pad){
 apron.visible=pad;courier.root.visible=lookout.root.visible=bag.visible=false;
 if(yardDriver)yardDriver.root.visible=false;
 scene.background=sky;renderer.setClearColor(0x1c242a,1);
}
const walkIn=[
  {from:[2.12,5.83],x:-.32,z:.95,start:2.46,feet:["L","R"]},
  {from:[3.30,6.15],x:.33,z:1.17,start:3.35,feet:["R","L"]},
];
const bootTargets=[new THREE.Vector3(),new THREE.Vector3()],hip=new THREE.Vector3(),knee=new THREE.Vector3(),ankle=new THREE.Vector3();
const grip=new THREE.Vector3(),carry=new THREE.Vector3(),step=new THREE.Vector3(),otherHand=new THREE.Vector3();
function skidStep(age,side,second,path){
  const delay=second?.57:0,first=smooth(age,.04+delay,.60+delay),last=smooth(age,.92+delay,1.47+delay);
  const y=.092+.35*first+.605*last+.144*Math.sin(Math.PI*first)+.145*Math.sin(Math.PI*last);
  const z=lerp(path.z+(second?.12:-.09),.60+(second?.11:0),first);
  return step.set(path.x+(side==="L"?-.115:.115),y,lerp(z,-.22-(second?.12:0),last));
}
function boardAircraft(actor,index,t){
  const path=walkIn[index],age=t-path.start;
  const dx=path.x-path.from[0],dz=path.z-path.from[1],length=Math.hypot(dx,dz),runYaw=Math.atan2(dx,dz);
  if(age<0){
    // Decelerate over the final two strides before loading the first skid.
    const end=.49,full=path.start-end,total=full+end*.5;
    const rem=THREE.MathUtils.clamp((path.start-t)/end,0,1);
    const distance=length*(t<full?t/total:1-end*.5*rem*rem/total);
    const portion=distance/length,turn=smooth(t,path.start-.71,path.start);
    const face=runYaw+Math.atan2(Math.sin(Math.PI-runYaw),Math.cos(Math.PI-runYaw))*turn;
    cast(actor,t,path.from[0]+dx*portion,.016,path.from[1]+dz*portion,face,distance,length/total*rem,{hurry:1,nod:.055*turn});
    if(index)actor.balanceLoad(.95);
    return;
  }
  const first=smooth(age,.42,1.15),second=smooth(age,1.40,2.11);
  const help=index?0:smooth(t,3.74,4.38)*(1-smooth(t,5.04,5.65));
  const sit=smooth(t,index?5.34:5.09,index?6.02:5.92);
  const turn=index?.10*smooth(age,.54,1.45)+1.24*sit:2.54*smooth(age,1.41,2.43);
  const shift=.04*Math.sin(Math.PI*smooth(age,1.96,2.40))*(index?-1:1);
  const x=path.x+(index?.14:-.10)*second+.09*help+shift;
  const z=lerp(lerp(path.z,.55,first),-.27,second)+.23*help-.35*sit;
  const bend=.14*Math.sin(Math.PI*first)+.13*Math.sin(Math.PI*second)+.18*help;
  cast(actor,t,x,.016+.35*first+.605*second-bend*.64-.15*second-.16*sit,z,Math.PI-turn,0,0,
    {crouch:bend+.34*second+.25*sit,reach:.22*Math.sin(Math.PI*second),nod:.14*help});
  let lower=0;
  for(const [j,side] of path.feet.entries()){
    skidStep(age,side,j,path);
    if(!index){
      const placement=smooth(age,2.01+j*.32,2.33+j*.32),dx=side==="L"?.15:-.15;
      step.x=lerp(step.x,path.x-.14+dx,placement);
      step.z=lerp(step.z,-.27+(j?.11:-.14),placement);
      step.y+=.095*Math.sin(placement*Math.PI);
    }
    const settle=smooth(t,5.12+(index?.34:0)+j*.24,5.44+(index?.34:0)+j*.24);
    step.z-=.25*settle;step.y+=.065*Math.sin(settle*Math.PI);
    bootTargets[j].copy(step);
    const prefix="Bip01"+side;
    actor.bones[prefix+"Thigh"].getWorldPosition(hip);actor.bones[prefix+"Calf"].getWorldPosition(knee);
    actor.bones[prefix+"Foot"].getWorldPosition(ankle);
    const reach=(hip.distanceTo(knee)+knee.distanceTo(ankle))*.988;
    const lateral=(step.x-hip.x)**2+(step.z-hip.z)**2;
    lower=Math.max(lower,hip.y-step.y-Math.sqrt(Math.max(.04,reach*reach-lateral)));
  }
  const weight=smooth(age,0,.20);
  actor.root.position.y-=Math.min(.18,lower)*weight;
  for(const [j,side] of path.feet.entries()){
    actor.stepFoot(side,bootTargets[j],.10*Math.sin(Math.PI*smooth(age,.08+j*.57,.63+j*.57)),weight);
  }
  if(!index){
    const holding=smooth(age,.02,.40)*(1-smooth(age,1.48,1.95));
    if(holding){
      grip.set(-.69,1.70,.03);actor.bones.Bip01LHand.getWorldPosition(point).lerp(grip,holding);
      actor.reachFor("L",point);actor.grasp("L",holding*.77);
    }
  }
}
function rescue(t){
 base(true);const rise=smooth(t,6.12,9);
 chopper.position.set(-rise*4.1,rise*4.25,-rise*5.1);
 chopper.rotation.set(.02*rise,-.12*rise,-.045*rise);rotor.rotation.y=t*27.5;
 slider.visible=t>5.45;slider.position.x=lerp(1.46,-.02,smooth(t,5.45,6.08));
 boardAircraft(lookout,0,t);boardAircraft(courier,1,t);
 const help=smooth(t,3.63,4.25)*(1-smooth(t,4.94,5.39));
 if(help){
   const weight=help;
   lookout.bones.Bip01RUpperArm.getWorldPosition(otherHand);
   courier.bones.Bip01LUpperArm.getWorldPosition(point);
   otherHand.lerp(point,.50);otherHand.y-=.23;otherHand.z+=.04;
   for(const [actor,side] of [[lookout,"R"],[courier,"L"]]){
     actor.bones["Bip01"+side+"Finger21"].getWorldPosition(grip).lerp(otherHand,weight);
     actor.grasp(side,.46*weight);actor.holdHand(side,grip);
   }
   courier.bones.Bip01LEye.getWorldPosition(point);lookout.attend(point,.72*help);
 }
 // The helper stays focused on the courier until the bag clears the sill.
 const check=smooth(t,2.99,3.48)*(1-smooth(t,5.37,5.93));
 if(check){courier.bones.Bip01LEye.getWorldPosition(point);lookout.attend(point,.65*check);}
 lookout.speak("partner-lift",t-3.12,.48);
 const load=smooth(t,4.67,5.60),swing=.085*Math.sin(t*6.35)*(1-load);
 carry.set(-.29,.84+swing+.23*load,.10+swing+.16*load);courier.root.localToWorld(carry);
 courier.reachFor("R",carry);courier.grasp("R",1-load);
 courier.bones.Bip01RFinger21.getWorldPosition(bag.position);bag.position.y-=.246;
 bag.position.lerp(point.set(.53,1.10,-.84),smooth(t,5.34,5.76));
 bag.rotation.set(swing+.23*Math.sin(Math.PI*load),courier.root.rotation.y,-swing);
 // Both people and the loaded bag remain inside until the moving door covers them.
 lookout.root.visible=courier.root.visible=bag.visible=t<6.09;
 if(t<2.42)cameraAt(2.57-.42*t,1.43,8.7-.46*t,.53,1.22,1.24,45);
 else if(t<3.28)cameraAt(-1.72,.67,2.56,-.22,.71,.40,49);
 else if(t<5.67){const u=smooth(t,3.28,5.25);cameraAt(1.04-.37*u,1.52+.11*u,3.65,-.04,1.50+.17*u,.12,43);}
 else cameraAt(1.5,.79+(t-5.67)*.20,12.28,chopper.position.x+.64,chopper.position.y+1.54,chopper.position.z,44);
 red.intensity=.6;blue.intensity=.4;
}
export {rescue,courier,lookout,bag};
window.movieFrame=(chapter,t)=>{
 rescue(t);
 renderer.render(scene,camera);return renderer.domElement.toDataURL("image/jpeg",.93).split(",")[1];
};
// Atlas of the same skinned driver for the interactive third-person paddock.
window.walkingAtlas=(conversation=false)=>{
 const w=conversation?288:152,h=conversation?424:224,cols=conversation?3:12;
 base(false);scene.background=null;renderer.setClearColor(0,0);renderer.setSize(w,h,false);
 red.visible=blue.visible=false;renderer.shadowMap.enabled=false;
 const out=document.createElement("canvas");out.width=w*cols;out.height=h*8;const ctx=out.getContext("2d");
 const portrait=new THREE.OrthographicCamera(-.705,.705,2.005,-.075,.01,20);
 portrait.position.set(0,.35,5);portrait.rotation.x=-.07;portrait.updateProjectionMatrix();
 for(let row=0;row<8;row++)for(let index=0;index<cols;index++){
  const col=conversation?[0,9,10][index]:index;
  const stride=col>=1&&col<=8?(col-1)/8:0;
  cast(yardDriver,col*.42,0,0,0,row*Math.PI/4,.8*stride,stride || col===1?1.48:0,{talk:col===9?.55:col===10?1:0,look:col===11?.21:0});
  renderer.render(scene,portrait);ctx.drawImage(renderer.domElement,index*w,row*h);
 }
 return out.toDataURL("image/webp",.88).split(",")[1];
};
