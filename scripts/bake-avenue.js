// Called inside the no-window district baker. Paint light in world metres,
// with the same projection used by road and vehicle shaders.
import { districtSize } from "../src/data.js";

export function bakeAvenue(world) {
  const size=1536,scale=size/districtSize,canvas=document.createElement("canvas");
  canvas.width=canvas.height=size;
  const ctx=canvas.getContext("2d",{alpha:false});
  ctx.fillStyle="#000";ctx.fillRect(0,0,size,size);
  ctx.globalCompositeOperation="lighter";
  function pool(x,z,yaw,rx,rz,rgb,level){
    ctx.save();ctx.translate(size*.5+x*scale,size*.5+z*scale);ctx.rotate(-yaw);ctx.scale(rx*scale,rz*scale);
    const gradient=ctx.createRadialGradient(0,0,0,0,0,1);
    for(const [stop,weight] of [[0,1],[.20,.81],[.48,.40],[.76,.105],[1,0]])
      gradient.addColorStop(stop,"rgba("+rgb+","+level*weight+")");
    ctx.fillStyle=gradient;ctx.fillRect(-1,-1,2,2);ctx.restore();
  }
  for(const {x,z,yaw,kind,sign=0} of world.streetEmitters) {
    if(kind==="lobby"){
      pool(x,z,yaw,5.8,5.0,"255,183,109",.47);
      continue;
    }
    const lamp=kind!=="shop",rgb=kind==="white"?"160,207,241":lamp?"246,167,86":"245,157,83";
    if(lamp){
      // The lamp lens faces into the carriageway. The broad throw lights the
      // centre lane; the core reflection stays near the physical lamp.
      const acrossX=Math.cos(yaw)*sign,acrossZ=-Math.sin(yaw)*sign;
      pool(x+acrossX*5.5,z+acrossZ*5.5,yaw,19.8,25.5,rgb,.52);
      pool(x+acrossX*1.8,z+acrossZ*1.8,yaw,2.9,12,rgb,.68);
    } else {
      pool(x,z,yaw,10.5,12.4,rgb,.53);
    }
  }
  for(const b of world.cityBuildings) if(b.frontage){
    const f=b.d/2+2.1;
    pool(b.center.x-Math.sin(b.yaw)*f,b.center.z-Math.cos(b.yaw)*f,b.yaw,b.w*.48,10,"229,169,111",.4);
  }
  return canvas.toDataURL("image/webp",.91).split(",")[1];
}
