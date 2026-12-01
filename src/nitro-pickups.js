import * as THREE from "three";
import { mergeGeometries } from "three/addons/utils/BufferGeometryUtils.js";

const refill=36, radius=2.65;

// Prefer a nearly straight piece of each sector. Offsetting alternate bottles
// gives the driver a choice of line without placing them on shoulders or ramps.
export function bottleStations(world) {
  const points=world.samples, distances=world.sampleDistances, length=world.courseLength;
  const count=Math.max(5,Math.round(length/700)), result=[];
  for(let n=0;n<count;n++){
    const due=(world.timingOffset+length*(n+.43)/count)%length;
    let best=Infinity,index=-1;
    for(let i=0;i<points.length;i++){
      const gap=Math.abs(distances[i]-due),offset=Math.min(gap,length-gap);
      if(offset>90)continue;
      const a=points[(i-1+points.length)%points.length],b=points[i],c=points[(i+1)%points.length];
      const ax=b.x-a.x,az=b.z-a.z,bx=c.x-b.x,bz=c.z-b.z;
      const angle=Math.abs(Math.atan2(ax*bz-az*bx,ax*bx+az*bz));
      const cost=offset+angle*200;
      if(cost<best){best=cost;index=i;}
    }
    if(index<0)continue;
    const at=points[index],ahead=points[(index+1)%points.length],dx=ahead.x-at.x,dz=ahead.z-at.z;
    const unit=Math.hypot(dx,dz)||1,lane=(n%2?1:-1)*3.3;
    result.push({x:at.x+dz/unit*lane,z:at.z-dx/unit*lane,y:world.roadSurfaceY,yaw:Math.atan2(dx,dz),lap:-1});
  }
  return result;
}

export function crossedBottle(bottle,fromX,fromZ,actor){
  if(bottle.lap===actor.lap || actor.roadBranch || !actor.onRoad || Math.abs(actor.surfaceY-bottle.y)>1.25)return false;
  const end=actor.mesh.position,dx=end.x-fromX,dz=end.z-fromZ,len=dx*dx+dz*dz;
  if(len>40*40)return false;
  const t=len?Math.max(0,Math.min(1,((bottle.x-fromX)*dx+(bottle.z-fromZ)*dz)/len)):0;
  return (fromX+dx*t-bottle.x)**2+(fromZ+dz*t-bottle.z)**2<=radius*radius;
}

// A metal bottle, two luminous bands and a projected halo. The rigid model is
// merged once and reused. Only nearby, available bottles enter the draw list.
export function addNitroPickups(world) {
  const items=bottleStations(world), group=new THREE.Group();group.name="Nitro recharges";world.group.add(group);
  const pieces=[];
  function metal(shape,color,y){
    shape.translate(0,y,0);
    const vertices=new Float32Array(shape.attributes.position.count*3),paint=new THREE.Color(color);
    for(let i=0;i<vertices.length;i+=3)paint.toArray(vertices,i);
    shape.setAttribute("color",new THREE.BufferAttribute(vertices,3));pieces.push(shape);
  }
  metal(new THREE.CylinderGeometry(.38,.35,1.05,16),0x238398,.96);
  metal(new THREE.CylinderGeometry(.16,.38,.26,16),0xabc9c7,1.615);
  metal(new THREE.CylinderGeometry(.14,.14,.18,12),0x3f5258,1.83);
  metal(new THREE.CylinderGeometry(.22,.18,.09,12),0xe49b52,1.955);
  metal(new THREE.CylinderGeometry(.36,.29,.12,16),0x48616b,.375);
  const geometry=world.trackGeometry(mergeGeometries(pieces));pieces.forEach(g=>g.dispose());
  const mat=world.material({vertexColors:true,roughness:.34,metalness:.56,emissive:0x10414b,emissiveIntensity:.55});
  const bright=world.basic({color:0x70f9ff,toneMapped:false});
  const strips=[.58,1.32].map(y=>new THREE.CylinderGeometry(.386,.386,.09,16,1,true).translate(0,y,0));
  const glow=world.trackGeometry(mergeGeometries(strips));strips.forEach(g=>g.dispose());
  const halo=world.trackGeometry(new THREE.RingGeometry(1.16,1.36,36));halo.rotateX(-Math.PI/2);
  const ringMat=world.basic({color:0x62e6ef,transparent:true,opacity:.64,depthWrite:false,toneMapped:false});
  const label=document.createElement("canvas");label.width=128;label.height=64;
  const pen=label.getContext("2d");pen.fillStyle="#143b46";pen.fillRect(0,0,128,64);
  pen.fillStyle="#d0ffff";pen.font="bold 43px sans-serif";pen.textAlign="center";pen.fillText("N₂O",64,48);
  const ink=new THREE.CanvasTexture(label);ink.colorSpace=THREE.SRGBColorSpace;
  const print=world.basic({map:ink,color:0xffffff,toneMapped:false,side:THREE.DoubleSide});
  const patch=world.trackGeometry(new THREE.CylinderGeometry(.389,.389,.4,12,1,true,-1,2));
  for(const it of items){
    const anchor=new THREE.Group(),bottle=new THREE.Group();
    anchor.position.set(it.x,it.y+.032,it.z);anchor.visible=false;
    const band=new THREE.Mesh(patch,print);band.position.y=.95;band.rotation.y=Math.PI;
    bottle.add(new THREE.Mesh(geometry,mat),new THREE.Mesh(glow,bright),band);
    anchor.add(new THREE.Mesh(halo,ringMat),bottle);group.add(anchor);it.anchor=anchor;it.bottle=bottle;
  }
  return {
    items,
    collect(actor,x,z) {
      for(const it of items){
        if(!crossedBottle(it,x,z,actor))continue;
        it.lap=actor.lap;it.anchor.visible=false;
        const old=actor.boost;actor.boost=Math.min(100,old+refill);
        return Math.round(actor.boost-old);
      }
      return null;
    },
    update(actor,time,reducedMotion,view) {
      const pos=actor.mesh.position,near=Math.min(240,view)**2;
      for(const it of items){
        it.anchor.visible=it.lap!==actor.lap && (pos.x-it.x)**2+(pos.z-it.z)**2<near;
        if(!it.anchor.visible)continue;
        it.bottle.position.y=reducedMotion?.04:.12+.105*Math.sin(time*2.2+it.x);
        it.bottle.rotation.y=it.yaw+(reducedMotion?0:Math.sin(time*.9)*.19);
      }
    },
  };
}
