import * as THREE from "three";
import {getawayPerformer,mouthAt} from "../src/getaway-cast.js";
import {vehicles,patrolVehicle} from "../src/data.js";
import {createVehicle,loadVehicleDetail,animateVehicle,alignVehicleToSurface} from "../src/vehicle.js";
import {RoomEnvironment} from "three/addons/environments/RoomEnvironment.js";

const renderer=new THREE.WebGLRenderer({canvas:document.querySelector("canvas"),alpha:true,antialias:true,preserveDrawingBuffer:true});
renderer.setPixelRatio(1);renderer.setSize(960,540,false);renderer.shadowMap.enabled=true;
renderer.shadowMap.type=THREE.PCFSoftShadowMap;renderer.toneMapping=THREE.ACESFilmicToneMapping;renderer.toneMappingExposure=1.18;
const scene=new THREE.Scene(),camera=new THREE.PerspectiveCamera(37,16/9,.04,160);
const tex=new THREE.TextureLoader(),pmrem=new THREE.PMREMGenerator(renderer);
scene.environment=pmrem.fromScene(new RoomEnvironment(),.04).texture;scene.environmentIntensity=.44;
const [driver,partner,hall,asphalt,sky,shops,waterfront,airframe]=await Promise.all([
  getawayPerformer("driver"),getawayPerformer("partner"),
  tex.loadAsync(new URL("./art/reserve-hall.webp",import.meta.url).href),
  tex.loadAsync(new URL("../src/architecture/asphalt.webp",import.meta.url).href),
  tex.loadAsync(new URL("../src/horizons/neon.webp",import.meta.url).href),
  tex.loadAsync(new URL("../src/architecture/neighborhood.webp",import.meta.url).href),
  tex.loadAsync(new URL("./art/kite-apron.webp",import.meta.url).href),tex.loadAsync(new URL("./art/kite-airframe.webp",import.meta.url).href)
]);
for(const t of [hall,asphalt,sky,shops,waterfront,airframe])t.colorSpace=THREE.SRGBColorSpace;
asphalt.wrapS=asphalt.wrapT=THREE.RepeatWrapping;asphalt.repeat.set(15,14);
sky.mapping=THREE.EquirectangularReflectionMapping;
const bank=new THREE.Group(),street=new THREE.Group(),apron=new THREE.Group();scene.add(bank,street,apron,driver.root,partner.root);
const matte=(color,props={})=>new THREE.MeshStandardMaterial({color,roughness:.57,metalness:.15,...props});
const glow=color=>new THREE.MeshBasicMaterial({color});
const bronze=matte(0xc09658,{metalness:.7}),stone=matte(0x59605f),charcoal=matte(0x171f23),black=matte(0x22201e);
function box(parent,mat,x,y,z,w,h,d){
  const m=new THREE.Mesh(new THREE.BoxGeometry(w,h,d),mat);m.position.set(x,y,z);m.castShadow=true;m.receiveShadow=true;parent.add(m);return m;
}
function plate(parent,map,x,y,z,w,h){
  const p=new THREE.Mesh(new THREE.PlaneGeometry(w,h),new THREE.MeshBasicMaterial({map,toneMapped:false}));p.position.set(x,y,z);parent.add(p);return p;
}
function deck(parent,material,y=0){const p=new THREE.Mesh(new THREE.PlaneGeometry(110,125),material);p.rotation.x=-Math.PI/2;p.position.y=y;p.receiveShadow=true;parent.add(p);}
function label(parent,words,x,y,z,w,h,fg,bg){
  const c=document.createElement("canvas");c.width=640;c.height=88;const g=c.getContext("2d");
  g.fillStyle=bg;g.fillRect(0,0,640,88);g.fillStyle=fg;g.textAlign="center";g.textBaseline="middle";g.font="500 47px Georgia";g.fillText(words,320,45);
  const t=new THREE.CanvasTexture(c);t.colorSpace=THREE.SRGBColorSpace;return plate(parent,t,x,y,z,w,h);
}
function swatch(image,u,v,w,h,repeat){
 const c=document.createElement("canvas");c.width=512;c.height=256;
 c.getContext("2d").drawImage(image,u*image.width,v*image.height,w*image.width,h*image.height,0,0,c.width,c.height);
 const t=new THREE.CanvasTexture(c);t.colorSpace=THREE.SRGBColorSpace;t.wrapS=t.wrapT=THREE.MirroredRepeatWrapping;t.repeat.set(repeat,repeat);return t;
}
const marble=swatch(hall.image,.18,.82,.33,.17,16);
deck(bank,matte(0xa29380,{map:marble,roughness:.48,metalness:.22}));
plate(bank,hall,0,2.8,-4.9,22.5,9.55);
const pilasterMap=swatch(hall.image,.605,.168,.034,.490,1);
const pilaster=matte(0xc2b49a,{map:pilasterMap,roughness:.65});
for(const x of [-6.2,6.2]){
 const wall=plate(bank,hall,x,2.8,3,21,9.55);wall.rotation.y=x<0?Math.PI/2:-Math.PI/2;
 for(const z of [-3.6,.2,4.0,7.8]){
  box(bank,pilaster,x*.95,3.3,z,.44,6.6,.50);
  box(bank,pilaster,x*.95,.23,z,.54,.46,.60);
  box(bank,bronze,x*.95,.47,z,.55,.04,.61);
  box(bank,bronze,x*.95,5.65,z,.56,.14,.64);
 }
}
for(const z of [-3,-1,1,3,5,7])box(bank,bronze,0,.008,z,19,.01,.024);
for(const x of [-6,-3,0,3,6])box(bank,bronze,x,.01,0,.022,.012,20);
const verdigris=swatch(hall.image,.122,.178,.181,.158,1.55);
const counterStone=matte(0xb0b6a6,{map:verdigris,roughness:.34,metalness:.13});
box(bank,counterStone,-1.65,.55,-.76,3.45,1.10,.82);
box(bank,bronze,-1.65,1.081,-.76,3.52,.025,.89);
box(bank,counterStone,-1.65,1.11,-.76,3.51,.027,.88);
for(const x of [-3.12,-2.97,-.33,-.18])box(bank,bronze,x,.55,-.345,.018,1.08,.025);
label(bank,"MERIDIAN RESERVE",-1.65,.70,-.339,2.4,.3,"#f6daa0","#323937");
const cash=new THREE.Group();bank.add(cash);
const note=document.createElement("canvas");note.width=256;note.height=110;
const ink=note.getContext("2d");ink.fillStyle="#acb69c";ink.fillRect(0,0,256,110);
ink.strokeStyle="#555e50";ink.strokeRect(5,5,246,100);ink.strokeRect(10,10,236,90);
ink.fillStyle="#505d53";ink.font="bold 37px Georgia";ink.fillText("20",17,62);ink.fillText("20",186,77);
ink.font="13px Georgia";ink.textAlign="center";ink.fillText("MERIDIAN CREDIT",128,30);
ink.strokeStyle="#63766b";ink.lineWidth=.7;
for(let ring=0;ring<7;ring++){
  ink.beginPath();ink.ellipse(128,61,18+ring*1.7,11+ring,0,0,Math.PI*2);ink.stroke();
}
ink.beginPath();ink.moveTo(115,66);ink.lineTo(127,53);ink.lineTo(141,66);ink.closePath();ink.stroke();
ink.font="9px Georgia";ink.fillText("RESERVE SERIES",128,93);
const edges=document.createElement("canvas");edges.width=64;edges.height=128;
const edge=edges.getContext("2d");edge.fillStyle="#c4c6b0";edge.fillRect(0,0,64,128);
for(let y=0;y<128;y+=2){edge.fillStyle=y%6===0?"#838d78":"#9da18b";edge.fillRect(0,y,64,1);}
const edgeTex=new THREE.CanvasTexture(edges);edgeTex.colorSpace=THREE.SRGBColorSpace;
const noteMap=new THREE.CanvasTexture(note);noteMap.colorSpace=THREE.SRGBColorSpace;
const paper=matte(0xc9cab9,{map:edgeTex,roughness:.93}),band=matte(0xceac83,{roughness:.88});
for(let i=0;i<4;i++){
  const x=(i%2)*.15,z=Math.floor(i/2)*.08;
  box(cash,paper,x,.034,z,.148,.068,.073);const bill=plate(cash,noteMap,x,.069,z,.148,.073);bill.rotation.x=-Math.PI/2;box(cash,band,x,.036,z,.026,.073,.076);
}
const bag=new THREE.Group(),fabric=matte(0x3c3431,{roughness:.93});
const duffel=new THREE.Mesh(new THREE.CapsuleGeometry(.171,.36,6,16),fabric);duffel.rotation.z=Math.PI/2;duffel.scale.z=.82;bag.add(duffel);
for(const x of [-.14,.14]){
  const loop=new THREE.Mesh(new THREE.TorusGeometry(.117,.013,7,18,Math.PI),black);loop.position.set(x,.16,0);loop.rotation.y=Math.PI/2;bag.add(loop);
  box(bag,black,x,0,.135,.035,.24,.018);
}
const weave=document.createElement("canvas");weave.width=weave.height=128;
const wc=weave.getContext("2d");wc.fillStyle="#897966";wc.fillRect(0,0,128,128);
for(let i=0;i<128;i+=3){wc.fillStyle="#554e45";wc.fillRect(i,0,1,128);wc.fillStyle="#aea494";wc.fillRect(0,i,128,1);}
const canvasMap=new THREE.CanvasTexture(weave);canvasMap.wrapS=canvasMap.wrapT=THREE.RepeatWrapping;canvasMap.repeat.set(5,3);fabric.map=canvasMap;
bag.scale.setScalar(.81);const lip=new THREE.Mesh(new THREE.SphereGeometry(1,32,10),matte(0x201b1a));lip.scale.set(.211,.014,.072);lip.position.y=.166;bag.add(lip);
box(bag,bronze,0,.165,.072,.35,.012,.014);box(bag,black,0,.042,.132,.28,.13,.03);
const canvasTag=label(bag,"MR",-0.16,.02,.158,.078,.043,"#342f28","#ceb58c");
canvasTag.rotation.z=-.18;
scene.add(bag);
deck(street,matte(0x53606b,{map:asphalt,roughness:.47}));
const wetRoof=swatch(waterfront.image,.19,.75,.40,.19,15);deck(apron,matte(0x82939c,{map:wetRoof,roughness:.63}));
const fronts=await tex.loadAsync(new URL("../src/architecture/shops.webp",import.meta.url).href);
fronts.colorSpace=THREE.SRGBColorSpace;
const lampSteel=matte(0x3a434a);
for(const x of [-11.5,11.5]){
  for(let i=0;i<11;i++){
    const z=-80+i*11.3,w=10.9,h=8+(i%3)*2;
    box(street,stone,x+Math.sign(x)*3,h/2,z,6,h,w);
    const wall=plate(street,shops,x-Math.sign(x)*.04,h/2,z,w,h);wall.rotation.y=x<0?Math.PI/2:-Math.PI/2;
    const shop=plate(street,fronts,x-Math.sign(x)*.11,1.54,z,w,2.7);
    shop.rotation.y=wall.rotation.y;
    box(street,lampSteel,x*.87,2.30,z-4,.12,4.50,.13);
    box(street,lampSteel,x*.82,4.49,z-4,1.33,.10,.11);
    box(street,glow(i%2?0xffc689:0xb4d5ee),x*.76,4.45,z-4,.45,.12,.34);
    if(i%2===0){
      box(street,lampSteel,x*.92,.39,z+.9,.53,.73,.48);
      box(street,bronze,x*.94,.57,z+.2,.13,1.10,.13);
    }
  }
  box(street,stone,x,.13,0,3,.26,90);
}
const skylineMap=swatch(waterfront.image,.12,.01,.87,.43,1);
const skylineContext=skylineMap.image.getContext("2d");
const haze=skylineContext.createLinearGradient(0,0,0,60);
haze.addColorStop(0,"transparent");haze.addColorStop(1,"white");
skylineContext.globalCompositeOperation="destination-in";skylineContext.fillStyle=haze;
skylineContext.fillRect(0,0,512,60);skylineMap.needsUpdate=true;
const skyline=plate(street,skylineMap,0,7.4,-94,75,15);
skyline.material.transparent=true;skyline.material.depthWrite=false;
for(let z=-85;z<42;z+=7)box(street,matte(0xd5c19c),0,.021,z,.10,.015,3.7);
const policeSpec=patrolVehicle(vehicles[1]);await loadVehicleDetail(policeSpec,true);
const patrols=[0,1].map(()=>{
  const car=createVehicle(policeSpec,policeSpec.color,true);
  alignVehicleToSurface(car,.025);street.add(car);
  const roof=car.userData.roofY || 1.53;
  car.userData.filmStrobes=[[-.36,0x2479ff],[.36,0xfb3749]].map(([x,color])=>
    box(car,glow(color),x,roof+.074,-.085,.205,.047,.11));
  return car;
});
// Keep the pilots' door, steps and rotor in one local coordinate system.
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
const point=new THREE.Vector3(),origin=new THREE.Vector3(),tmp=new THREE.Vector3();
const clamp=THREE.MathUtils.clamp, smooth=THREE.MathUtils.smoothstep, lerp=THREE.MathUtils.lerp;
function cameraAt(x,y,z,tx,ty,tz,fov){
 camera.position.set(x,y,z);camera.up.set(0,1,0);camera.lookAt(tx,ty,tz);camera.fov=fov;camera.updateProjectionMatrix();
}
function cast(p,t,x,y,z,yaw,d,s,pose={}){
 p.root.visible=true;p.root.position.set(x,y,z);p.root.rotation.y=yaw;p.pose(t,d,s,pose);
}
function handBag(){
 partner.bones.Bip01RHand.getWorldPosition(point);bag.position.copy(point);bag.position.y-=.24;
 bag.rotation.set(Math.sin(partner.root.position.z*4.2)*.15,partner.root.rotation.y+.25,Math.sin(partner.root.position.z*4)*.12);bag.visible=true;
}
function base(section){
 bank.visible=section==="bank";street.visible=section==="street";apron.visible=section==="pad";
 driver.root.visible=partner.root.visible=bag.visible=false;scene.background=section==="bank"?new THREE.Color(0x3b3832):sky;
 renderer.setClearColor(0x1c242a,1);
}
function rollIn(t){
 if(t<3.65){
   base("bank");const reach=smooth(t,.45,1.20)*(1-smooth(t,2.0,2.85));
   const pivot=smooth(t,2.62,3.59);
   cast(partner,t,-1.36+.19*pivot,-.042*reach,-.12+.17*pivot,Math.PI-.52-2.72*pivot,0,0,
     {reach:reach*.78,crouch:reach*.15,talk:smooth(t,2.2,2.54)*(1-smooth(t,3.13,3.55)),mouth:mouthAt("partner-bag",t-2.35),look:-.19+.49*pivot});
   const ready=smooth(t,1.55,2.74),go=smooth(t,2.80,3.59);
   cast(driver,t,.73-.24*go,-.025*go,.61+.29*go,2.28-2.19*go,go*.46,go*1.08,
     {look:-.38+.32*Math.sin(t*2.1)-.28*ready,reach:ready*(1-go)*.38,crouch:go*.09});
   const reachCash=smooth(t,.12,.70),lift=smooth(t,.73,1.85),drop=smooth(t,1.75,2.08);
   const hand=tmp.set(lerp(-1.22,-1.13,reachCash)-lift*.48,lerp(1.04,1.20,reachCash)+.23*Math.sin(lift*Math.PI)+.17*lift-.055*drop,lerp(-.22,-.53,reachCash)-lift*.12);
   if(t<2.18)partner.reachFor("R",hand);
   cash.visible=t<2.04;cash.position.set(-1.17-.48*lift,1.123+.23*Math.sin(lift*Math.PI)+.17*lift-.055*drop,-.57-lift*.12);
   bag.visible=true;bag.position.set(-1.65,1.258,-.68);
   if(t>2.15 && t<2.79)partner.reachFor("R",tmp.set(-1.65,1.47,-.65));
   if(t>2.30){partner.bones.Bip01RHand.getWorldPosition(point);point.y-=.24;bag.position.lerp(point,smooth(t,2.30,3.03));}
   if(t<.82)cameraAt(3.21-t*.36,1.59+t*.08,4.06-t*.26,-.92,1.33,-.60,46);
   else if(t<2.05)cameraAt(-.55-t*.115,1.65,-.06,-1.34,1.22,-.6,45);
   else cameraAt(.98-(t-1.32)*.28,1.53,2.91,-.78,1.20,-.2,40);
 }else if(t<7.02){
   base("bank");const u=t-3.65;
   // Push off a half step apart, then the driver checks over his shoulder while the bag travels with its holder.
   const run=(delay,speed)=>{const age=Math.max(0,u-delay);return speed*(age-.40*(1-Math.exp(-age/.40)));};
   const d=run(0,3.45),other=run(.12,3.70);
   cast(partner,t,-1.17+.18*Math.sin(u*.74),0,.05+d,.045,d,3.45*(1-Math.exp(-u/.40)),{look:.12*Math.sin(u*1.42)});
   cast(driver,t,.49+.10*Math.sin(u*.92),0,.90+other,-.04,other+.18,3.70*(1-Math.exp(-Math.max(0,u-.12)/.40)),
     {look:-.50*smooth(u,.51,1.08)*(1-smooth(u,1.21,1.85))});
   handBag();cash.visible=false;
   if(u<1.25)cameraAt(-2.85+u*.4,1.24,2.77+u*.81,-.35,1.15,d+.44,45);
   else if(u<2.12)cameraAt(-2.15,.37,d-.18,-.40,.53,d+.49,49);
   else cameraAt(.85,1.40,d+3.38,-.30,1.21,d+.42,45);
 }else{
   base("street");const u=t-7.02;
   for(let i=0;i<2;i++){
    const v=i?11.2:15.5,brake=Math.max(0,u-1.55),z=-25+v*u-1.48*brake*brake-i*7;
    const car=patrols[i],steer=(i?1:-1)*.14*Math.sin(u*1.24);
    car.position.set(-2.2+i*4.7+(i?.33:-.62)*smooth(u,.52,2.31),.04,z);
    car.rotation.y=Math.PI+steer;car.rotation.x=-.038*smooth(u,1.54,1.95)*(1-smooth(u,2.48,3.39));
    animateVehicle(car,v-2.96*brake,false,t,steer,brake>.18,false,1/24);
    car.userData.filmStrobes.forEach((light,j)=>{light.visible=Math.sin(t*17+i*1.9+j*Math.PI)>.25;});
   }
   blue.position.set(-1.5,1,-22+u*13);red.position.set(-3.2,1,blue.position.z);
   cameraAt(1.30,.75,4.35+u*1.6,-1.48,.88,-15+u*7,45);
 }
 red.intensity=3+5*Math.max(0,Math.sin(t*11));blue.intensity=2+8*Math.max(0,Math.sin(t*11+2.2));
}
function rescue(t){
 base("pad");const climbStart=2.85,rise=smooth(t,6.12,9);
 chopper.position.set(-rise*4.1,rise*4.25,-rise*5.1);
 chopper.rotation.set(.02*rise,-.12*rise,-.045*rise);rotor.rotation.y=t*27.5;
 slider.visible=t>5.15;slider.position.x=lerp(1.46,-.02,smooth(t,5.15,6.03));
 for(const [i,p] of [partner,driver].entries()){
  const u=Math.max(0,t-i*.65),run=Math.min(u,climbStart),v=smooth(u,climbStart,climbStart+1.48);
  const x=lerp(2.75+i*.75,.16,run/climbStart),z=lerp(4.85+i*.35,.48,run/climbStart)-.99*v;
  cast(p,t,x,.02+.88*v,z,-2.66-v*.32,run*1.99,run<climbStart?2.0:0,{climb:Math.sin(v*Math.PI),reach:.61*Math.sin(v*Math.PI)});
  p.root.visible=u<climbStart+1.47;
 }
 handBag();bag.visible=partner.root.visible;
 if(t<2.58)cameraAt(2.55-.48*t,1.46,8.9-.43*t,.66,1.32,1.12,46);
 else if(t<5.35)cameraAt(1.11-(t-2.58)*.18,1.47,3.85,-.04,1.49,.10,42);
 else cameraAt(1.5,.79+(t-5.35)*.20,12.28,chopper.position.x+.64,chopper.position.y+1.54,chopper.position.z,44);
 red.intensity=.6;blue.intensity=.4;
}
window.movieFrame=(chapter,t)=>{
 if(chapter==="bank")rollIn(t);else rescue(t);
 renderer.render(scene,camera);return renderer.domElement.toDataURL("image/jpeg",.93).split(",")[1];
};
// Atlas of the same skinned driver for the interactive third-person paddock.
window.walkingAtlas=(conversation=false)=>{
 const w=conversation?288:152,h=conversation?424:224,cols=conversation?3:12;
 base("none");scene.background=null;renderer.setClearColor(0,0);renderer.setSize(w,h,false);
 red.visible=blue.visible=false;renderer.shadowMap.enabled=false;
 const out=document.createElement("canvas");out.width=w*cols;out.height=h*8;const ctx=out.getContext("2d");
 const portrait=new THREE.OrthographicCamera(-.705,.705,2.005,-.075,.01,20);
 portrait.position.set(0,.35,5);portrait.rotation.x=-.07;portrait.updateProjectionMatrix();
 for(let row=0;row<8;row++)for(let index=0;index<cols;index++){
  const col=conversation?[0,9,10][index]:index;
  const stride=col>=1&&col<=8?(col-1)/8:0;
  cast(driver,col*.42,0,0,0,row*Math.PI/4,.8*stride,stride || col===1?1.48:0,{talk:col===9?.55:col===10?1:0,look:col===11?.21:0});
  renderer.render(scene,portrait);ctx.drawImage(renderer.domElement,index*w,row*h);
 }
 return out.toDataURL("image/webp",.88).split(",")[1];
};
