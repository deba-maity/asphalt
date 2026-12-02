import * as THREE from "three";
import {filmStage} from "./film-stage.js";
import {vehicles} from "../src/data.js";
import {createVehicle,loadVehicleDetail,animateVehicle,alignVehicleToSurface} from "../src/vehicle.js";

const canvas=document.querySelector("#camera"),renderer=new THREE.WebGLRenderer({canvas,antialias:true,preserveDrawingBuffer:true});
renderer.setPixelRatio(1);renderer.setSize(1120,630,false);renderer.toneMapping=THREE.ACESFilmicToneMapping;renderer.toneMappingExposure=1.1;
const scene=new THREE.Scene(), cast=await filmStage(renderer,scene), camera=new THREE.PerspectiveCamera(38,16/9,.06,70);
const loader=new THREE.TextureLoader(),names=["sable","mira","jules","vega","hana","noor"];
const castURLs=import.meta.glob("../src/cinematic/{gait,walk}-*.webp",{eager:true,import:"default",query:"?url"});
const people=await Promise.all(names.map(async(name,i)=>{
  const walk=i===2 || i===5;
  const map=await loader.loadAsync(castURLs["../src/cinematic/"+(walk?"gait-":"walk-")+name+".webp"]);
  map.colorSpace=THREE.SRGBColorSpace;if(walk)map.repeat.set(.25,1);
  const figure=new THREE.Sprite(new THREE.SpriteMaterial({map,alphaTest:.07,toneMapped:false,depthWrite:false}));
  const h=1.68+i%3*.035;figure.scale.set((walk?300/432:map.image.width/map.image.height)*h,h,1);figure.center.set(.5,0);
  const left=i<3, x=left?-3.7:3.8,z=-1.35+(i%3)*1.65;
  figure.position.set(x,.025,z);cast.add(figure);return {figure,walk,x,z,map};
}));
const specs=["car2","car7","bike0"].map(id=>vehicles.find(v=>v.id===id));
await Promise.all(specs.map(v=>loadVehicleDetail(v,true)));
function park(i,x,z,yaw,color){
  const m=createVehicle(specs[i],color);m.position.set(x,0,z);m.rotation.y=yaw;alignVehicleToSurface(m,.025);
  m.traverse(o=>{if(o.isMesh){o.castShadow=!o.material?.transparent;o.receiveShadow=true;}});cast.add(m);return m;
}
const champion=park(0,0,-5.9,Math.PI,"#cdb991");
park(1,-3.0,-3.5,Math.PI+.27,"#495e74");park(2,3.12,-3,Math.PI-.24,"#f1ba67");
const aim=new THREE.Vector3();const smooth=THREE.MathUtils.smoothstep;
window.arrivalShot=t=>{
  const u=Math.min(1,t/2.85),motion=1-(1-u)**2.3;
  champion.position.z=-5.9+motion*6.35;champion.position.x=-.28+.36*motion;
  animateVehicle(champion,5.12*(1-u)**1.3,false,t,.10*(1-u),u>.62,false,1/25);
  for(const [i,p] of people.entries()){
    if(p.walk){
      p.map.offset.x=[0,1,2,1][(Math.floor(t*5)+i)%4]*.25;
      p.figure.position.z=p.z-.85+t*.54;p.figure.position.y=.025+Math.abs(Math.sin(t*7))*.015;
    }else p.figure.material.rotation=.012*Math.sin(t*1.6+i);
  }
  if(t<1.86){
    const k=smooth(t,0,1.86);camera.fov=39-k*3;
    camera.position.set(-2.90+k*.32,.86+k*.20,4.52+k*.65);aim.set(.05,.73,champion.position.z+.30);
  }else{
    const k=smooth(t,1.86,3);camera.fov=36+k*2;
    camera.position.set(3.03+k*.31,.42+k*.16,champion.position.z+2.86);
    aim.set(.38,.52,champion.position.z+1.15);
  }
  camera.lookAt(aim);camera.updateProjectionMatrix();renderer.render(scene,camera);
  return canvas.toDataURL("image/jpeg",.94).split(",")[1];
};
