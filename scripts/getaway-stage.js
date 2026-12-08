import * as THREE from "three";
import {getawayPerformer} from "../src/getaway-cast.js";
import {getawayProps} from "../src/getaway-props.js";
import {RoomEnvironment} from "three/addons/environments/RoomEnvironment.js";

const renderer=new THREE.WebGLRenderer({canvas:document.querySelector("canvas"),alpha:true,antialias:true,preserveDrawingBuffer:true});
renderer.setPixelRatio(1);renderer.setSize(960,540,false);renderer.shadowMap.enabled=true;
renderer.shadowMap.type=THREE.PCFSoftShadowMap;renderer.toneMapping=THREE.ACESFilmicToneMapping;renderer.toneMappingExposure=1.18;
const scene=new THREE.Scene(),camera=new THREE.PerspectiveCamera(37,16/9,.04,160);
const tex=new THREE.TextureLoader(),pmrem=new THREE.PMREMGenerator(renderer);
scene.environment=pmrem.fromScene(new RoomEnvironment(),.04).texture;scene.environmentIntensity=.44;
const [courier,lookout,sky,waterfront,airframe]=await Promise.all([
  getawayPerformer("courier"),getawayPerformer("lookout"),
  tex.loadAsync(new URL("../src/horizons/neon.webp",import.meta.url).href),
  tex.loadAsync(new URL("./art/kite-apron.webp",import.meta.url).href),tex.loadAsync(new URL("./art/kite-airframe.webp",import.meta.url).href)
]);
for(const t of [sky,waterfront,airframe])t.colorSpace=THREE.SRGBColorSpace;
sky.mapping=THREE.EquirectangularReflectionMapping;
const apron=new THREE.Group(),props=getawayProps(),bag=props.bag;props.dress(courier);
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
const shell=plate(chopper,airframe,centreX,height/2,0,width,height);
shell.material.transparent=true;shell.material.alphaTest=.05;
const interior=box(chopper,matte(0x1d2022),doorX,1.52,-.58,1.90,1.78,.10);
box(chopper,matte(0x8d6e49),doorX,.87,-.43,1.9,.12,1.0);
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
function rescue(t){
 base(true);const climbStart=2.85,rise=smooth(t,6.12,9);
 chopper.position.set(-rise*4.1,rise*4.25,-rise*5.1);
 chopper.rotation.set(.02*rise,-.12*rise,-.045*rise);rotor.rotation.y=t*27.5;
 slider.visible=t>5.15;slider.position.x=lerp(1.46,-.02,smooth(t,5.15,6.03));
 for(const [i,p] of [lookout,courier].entries()){
  const u=Math.max(0,t-i*.65),run=Math.min(u,climbStart),v=smooth(u,climbStart,climbStart+1.48);
  const x=lerp(2.75+i*.75,.16,run/climbStart),z=lerp(4.85+i*.35,.48,run/climbStart)-.99*v;
  cast(p,t,x,.02+.88*v,z,-2.66-v*.32,run*1.99,run<climbStart?2.0:0,{hurry:1,climb:Math.sin(v*Math.PI),reach:.61*Math.sin(v*Math.PI)});
  p.root.visible=u<climbStart+1.47;
 }
 const swing=.09*Math.sin(t*6.35);
 point.set(-.29,.84+swing,.10+swing);courier.root.localToWorld(point);
 courier.reachFor("R",point);courier.grasp("R",1);
 courier.bones.Bip01RFinger21.getWorldPosition(bag.position);bag.position.y-=.246;
 bag.rotation.set(swing,courier.root.rotation.y,-swing);bag.visible=courier.root.visible;
 if(t<2.58)cameraAt(2.55-.48*t,1.46,8.9-.43*t,.66,1.32,1.12,46);
 else if(t<5.35)cameraAt(1.11-(t-2.58)*.18,1.47,3.85,-.04,1.49,.10,42);
 else cameraAt(1.5,.79+(t-5.35)*.20,12.28,chopper.position.x+.64,chopper.position.y+1.54,chopper.position.z,44);
 red.intensity=.6;blue.intensity=.4;
}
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
