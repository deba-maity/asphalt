// The starting film is photographed offline. Browsers play the encoded clip
// before constructing a race, so its lighting and cast cost no race frames.
import * as THREE from "three";
import { filmStage } from "./film-stage.js";
import { vehicles } from "../src/data.js";
import { createVehicle, loadVehicleDetail, animateVehicle } from "../src/vehicle.js";
import { loadGridPerson } from "../src/grid-people.js";
import { makeSignalFlag } from "../src/signal-flag.js";

const output=document.querySelector("#output"),ctx=output.getContext("2d",{alpha:false});
const {width:w,height:h}=output;
const renderer=new THREE.WebGLRenderer({antialias:true,preserveDrawingBuffer:true});
renderer.setSize(w,h,false);renderer.setPixelRatio(1);
renderer.toneMapping=THREE.ACESFilmicToneMapping;renderer.toneMappingExposure=1.04;
const scene=new THREE.Scene();
const grid=await filmStage(renderer,scene);
const camera=new THREE.PerspectiveCamera(40,w/h,.075,330);grid.add(camera);
const cameraTarget=new THREE.Vector3();
const photo=new Image();photo.src=new URL("../src/cinematic/grid-meet.webp",import.meta.url).href;
const entry=vehicles.find(v=>v.id==="car0"),rival=vehicles.find(v=>v.id==="car7"),sport=vehicles.find(v=>v.id==="bike0");
const [,starter]=await Promise.all([Promise.all([entry,rival,sport,vehicles[3]].map(spec=>loadVehicleDetail(spec))),loadGridPerson("starter"),photo.decode()]);
const cast=[];
function park(spec,color,x,z,angle=0) {
  const ride=createVehicle(spec,color);ride.rotation.y=Math.PI+angle;ride.position.set(x,0,z);
  ride.traverse(node=>{if(node.isMesh){node.castShadow=!node.material.transparent;node.receiveShadow=true;}});
  grid.add(ride);cast.push(ride);return ride;
}
const hero=park(entry,"#ad3236",-1.5,-2.8), silver=park(rival,"#98a6ae",2.35,-3.7), bike=park(sport,"#d8dce0",4.6,-1.1,-.15);
park(vehicles[3],"#344d54",-4.8,-7.1,.04);
grid.add(starter.group);starter.group.position.set(.45,.015,.85);starter.group.rotation.y=.20;
starter.group.traverse(node=>{if(node.isMesh){node.castShadow=true;node.receiveShadow=true;}});
const flag=makeSignalFlag();starter.group.add(flag.group);flag.set("checkered",0);
const smooth=t=>{t=THREE.MathUtils.clamp(t,0,1);return t*t*(3-2*t);};
function lens(pos,target,fov) {
  camera.position.fromArray(pos);cameraTarget.fromArray(target);grid.localToWorld(cameraTarget);
  camera.fov=fov;camera.updateProjectionMatrix();camera.lookAt(cameraTarget);
}
const shade=ctx.createRadialGradient(w*.50,h*.46,h*.15,w*.5,h*.5,w*.67);
shade.addColorStop(0,"rgba(0,0,0,0)");shade.addColorStop(.67,"rgba(3,10,16,.05)");shade.addColorStop(1,"rgba(3,10,16,.44)");
const duration=7.84;
function frame(seconds) {
  const t=THREE.MathUtils.clamp(seconds,0,duration);
  if(t<1.80){
    const fraction=t/1.80,zoom=1.015+fraction*.048;
    const dw=photo.width/zoom,dh=dw*h/w;
    ctx.drawImage(photo,(photo.width-dw)*(.35+fraction*.20),(photo.height-dh)*.42,dw,dh,0,0,w,h);
  }else{
    starter.walkToMark((t-3.99)/1.18);
    const lift=smooth((t-4.80)/.93)*(1-.68*smooth((t-6.58)/.6));
    const wave=Math.sin((t-5.05)*4.0)*smooth((t-5)/.78);
    starter.pose(wave,lift,t);
    flag.group.rotation.set(.15-.18*lift,.10-.16*wave,1.35-.93*lift+.68*wave*lift);
    starter.holdFlag(flag.group);
    flag.set("checkered",t);
    const release=smooth((t-6.85)/.99);
    hero.position.z=-2.8+release*2.3;silver.position.z=-3.7+release*1.35;
    for(const ride of cast) animateVehicle(ride,release*6,false,t,0,t<5.9,false,.04);
    if(t<3.35){
      const k=(t-1.80)/1.55;
      lens([-4.76+k*.84,.65+k*.09,1.62+k*.20],[-1.56,.66,-2.38+k*.14],41);
    }else if(t<4.45) {
      const k=(t-3.35)/1.10;
      lens([7.24-k*.37,.91+k*.12,1.97+k*.12],[4.62,1.10,-1.07],38);
    }else if(t<6.80){
      const k=smooth((t-4.45)/2.35);
      lens([1.48-k*.59,1.04+k*.44,5.55-k*.45],[.21-.27*lift,1.04+.65*lift,.76],43-k*2);
    }else{
      const k=(t-6.8)/(duration-6.8);
      lens([-3.4-k*.75,.39+k*.10,3.05+k*1.3],[-.72,.87,-.75+k*1.10],49);
    }
    renderer.render(scene,camera);ctx.drawImage(renderer.domElement,0,0);
  }
  ctx.fillStyle=shade;ctx.fillRect(0,0,w,h);
  ctx.fillStyle="rgba(8,13,19,.08)";ctx.fillRect(0,0,w,h);
  const matte=25;ctx.fillStyle="#080c10";ctx.fillRect(0,0,w,matte);ctx.fillRect(0,h-matte,w,matte);
  const fade=t<.14?1-t/.14:t>duration-.16?(t-duration+.16)/.16:0;
  if(fade>0){ctx.fillStyle="rgba(7,10,14,"+fade+")";ctx.fillRect(0,0,w,h);}
  return {time:t,triangles:renderer.info.render.triangles,draws:renderer.info.render.calls};
}
window.gridFilm={duration,frame};
frame(.36);
