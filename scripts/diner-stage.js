import * as THREE from "three";
import {getawayPerformer} from "../src/getaway-cast.js";

const photo = new URL("../src/cinematic/diner-outside.webp",import.meta.url).href;
const booth = new URL("../src/cinematic/diner-booth.webp",import.meta.url).href;
const clamp=THREE.MathUtils.clamp;
const mix=THREE.MathUtils.lerp;

export async function dinerStage() {
  const width=960,height=540, scene=new THREE.Scene(), camera=new THREE.PerspectiveCamera(37,width/height,.1,45);
  const renderer=new THREE.WebGLRenderer({antialias:true,alpha:true,preserveDrawingBuffer:true});
  renderer.setClearColor(0,0);renderer.setSize(width,height);renderer.outputColorSpace=THREE.SRGBColorSpace;
  renderer.toneMapping=THREE.ACESFilmicToneMapping;renderer.toneMappingExposure=.84;
  camera.position.set(0,1.64,10.5);camera.lookAt(0,1.38,0);camera.updateMatrixWorld();
  scene.add(new THREE.HemisphereLight(0xc9d3e5,0x68503d,.95));
  for(const [color,intensity,x,y,z] of [[0xffbb78,2.6,3,3,-1],[0xa9c0e3,.72,-3,4,2]]){
    const lamp=new THREE.DirectionalLight(color,intensity);lamp.position.set(x,y,z);scene.add(lamp);
  }
  const out=document.createElement("canvas");out.width=width;out.height=height;document.body.append(out);
  const ctx=out.getContext("2d",{alpha:false});const outside=new Image(),inside=new Image();
  outside.src=photo;inside.src=booth;await Promise.all([outside.decode(),inside.decode()]);
  const driver=await getawayPerformer("driver");scene.add(driver.root);
  let crew=null;
  const pos=new THREE.Vector3(), projected=new THREE.Vector3();
  function walk(actor,time,delay,startX,startZ,endX,endZ,phase) {
    const sec=Math.max(0,time-delay),total=4.35,through=clamp(sec/total,0,1);
    const d=Math.hypot(endX-startX,endZ-startZ),speed=d/total;
    pos.set(mix(startX,endX,through),.015+.11*THREE.MathUtils.smoothstep(through,.84,.97),mix(startZ,endZ,through));
    actor.root.position.copy(pos);actor.root.rotation.y=Math.atan2(endX-startX,endZ-startZ);
    actor.pose(sec+phase,d*through+phase,through>0 && through<1?speed:0,{look:.16*Math.sin(sec*2.3)*Math.sin(through*Math.PI),reach:phase && through>.84?.33:0});
    // The performers cross the open threshold while the camera cuts inside.
    actor.root.visible=through<1;
    if(!actor.root.visible)return;
    projected.copy(pos).project(camera);
    ctx.save();ctx.translate((projected.x+1)*width/2,(1-projected.y)*height/2);
    ctx.scale(1,.24);const grad=ctx.createRadialGradient(0,0,1,0,0,24);
    grad.addColorStop(0,"#100a06ab");grad.addColorStop(1,"#100a0600");
    ctx.fillStyle=grad;ctx.fillRect(-24,-24,48,48);ctx.restore();
  }
  function steam(time,x,y,strength){
    for(let j=0;j<3;j++){
      ctx.beginPath();for(let i=0;i<=22;i++){
        const h=i/22,xx=x+Math.sin(time*1.4+h*6+j)*h*7+Math.sin(h*9-time*.9+j*.7)*h*4;
        const yy=y-38*h; if(i===0)ctx.moveTo(xx,yy);else ctx.lineTo(xx,yy);
      }
      ctx.strokeStyle="rgba(232,220,204,"+(strength*(.046+.014*Math.sin(time+j)))+")";ctx.lineWidth=2.6+j;ctx.stroke();
    }
  }
  return {
    async cast(id){
      crew?.dispose();crew=await getawayPerformer(id);scene.add(crew.root);
    },
    frame(t){
      ctx.drawImage(outside,0,0,width,height);
      walk(driver,t,0,-2.6,1.95,2.69,-.6,0);
      walk(crew,t,.17,-1.95,2.35,2.73,-.49,.55);
      renderer.render(scene,camera);ctx.drawImage(renderer.domElement,0,0);
      if(t>=4.08){
        const f=THREE.MathUtils.smoothstep(t,4.08,4.48);ctx.save();ctx.globalAlpha=f;
        const zoom=1+.025*clamp((t-4.08)/3.6,0,1);
        ctx.translate(width/2,height/2);ctx.scale(zoom,zoom);ctx.translate(-width/2,-height/2);
        ctx.drawImage(inside,0,0,width,height);steam(t,215,285,f);steam(t,447,286,f*.77);ctx.restore();
      }
      return out.toDataURL("image/jpeg",.91).split(",")[1];
    }
  };
}
