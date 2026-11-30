import * as THREE from "three";
import { placeCityBlock } from "./meridian-blocks.js";

const paverURL=new URL("./architecture/pavers.webp",import.meta.url).href;
export function paverTexture(){
  const texture=new THREE.TextureLoader().load(paverURL);
  texture.colorSpace=THREE.SRGBColorSpace;
  texture.wrapS=texture.wrapT=THREE.RepeatWrapping;texture.anisotropy=4;
  return texture;
}

const pavementURL=new URL("./architecture/asphalt.webp",import.meta.url).href;
export function aggregateTexture(){
  const aggregate=new THREE.TextureLoader().load(pavementURL);
  aggregate.colorSpace=THREE.SRGBColorSpace;
  aggregate.wrapS=aggregate.wrapT=THREE.RepeatWrapping;
  aggregate.anisotropy=4;
  return aggregate;
}

export function streetFrontage(world,random,box) {
  const batches=new Map(), plots=[], dummy=new THREE.Object3D();
  const along=new THREE.Vector3(), cross=new THREE.Vector3(), point=new THREE.Vector3();
  function block(name,mat,centre,yaw,x,y,z,width,height,depth) {
    const sin=Math.sin(yaw),cos=Math.cos(yaw);
    dummy.position.set(centre.x+cos*x+sin*z,y,centre.z-sin*x+cos*z);
    dummy.rotation.set(0,yaw,0);dummy.scale.set(width,height,depth);dummy.updateMatrix();
    const key=name+mat.id;
    if(!batches.has(key)) batches.set(key,{name,mat,instances:[]});
    batches.get(key).instances.push(dummy.matrix.clone());
  }
  const parcelPoint=new THREE.Vector3();
  function frontageFits(centre,width,depth) {
    // Cover the complete rectangular footprint and awning with overlapping
    // circles. This allows a long shop parallel to a curb to fit its block.
    const slices=Math.ceil(width/(depth*.65));
    const radius=Math.hypot(width/slices,depth)/2+1.08;
    for(let s=0;s<slices;s++) {
      const station=width*((s+.5)/slices-.5);
      if(!world.cityParcelClear(parcelPoint.copy(centre).addScaledVector(along,station),radius)) return false;
    }
    return true;
  }
  let station=0;
  for(let i=0;i<world.samples.length;i++) {
    if(world.sampleDistances[i]<station) continue;
    station=world.sampleDistances[i]+(world.lowPower?49:41);
    const p=world.samples[i],next=world.samples[(i+1)%world.samples.length];
    along.subVectors(next,p).normalize();cross.set(-along.z,0,along.x);
    for(const side of [-1,1]){
      const width=13+random()*11,depth=10+random()*8,height=9+random()*12;
      const radius=Math.hypot(width,depth)/2+1.4;
      const pavement=15.7+random()*3.6;
      point.copy(p).addScaledVector(cross,side*(pavement+depth/2));
      if(!frontageFits(point,width,depth) || plots.some(q=>q.point.distanceToSquared(point)<(radius+q.radius+1.2)**2)) continue;
      const yaw=Math.atan2(along.x,along.z)-side*Math.PI/2;
      const centre=point.clone(),wall=world.cityMats.facade[random()>.38?1:3];
      plots.push({point:centre,radius});
      if(plots.length%5===2) {
        const houses=Math.max(2,Math.round(width/7.3)),bay=width/houses;
        const tangent=new THREE.Vector3(Math.cos(yaw),0,-Math.sin(yaw));
        for(let k=0;k<houses;k++) {
          const lot=centre.clone().addScaledVector(tangent,(k+.5-houses*.5)*bay);
          placeCityBlock(world,"row",lot,yaw,bay-.06,Math.min(16.3,height),depth);
        }
        continue;
      }
      // The long elevation faces the sidewalk. The storefront and awning are
      // on its actual front plane even where the circuit changes direction.
      block("frontage-facades",wall,centre,yaw,0,height/2,0,width,height,depth);
      block("frontage-shops",world.cityMats.storefront,centre,yaw,0,2.05,-depth/2-.04,width*.94,4.1,.13);
      block("frontage-cornice",world.cityMats.trim,centre,yaw,0,height-.20,0,width+.32,.40,depth+.30);
      block("frontage-awnings",world.cityMats.roof,centre,yaw,0,4.19,-depth/2-.47,width*.82,.17,1.12);
      if(height>16) {
        const upper=3.3+random()*4.5;
        block("frontage-facades",wall,centre,yaw,width*.09,height+upper/2,.35,width*.69,upper,depth*.77);
      }
      for(const x of [-.48,.48]) block("frontage-cornice",world.cityMats.trim,centre,yaw,x*width,2.02,-depth/2-.12,.34,4.0,.36);
      const door=centre.clone().addScaledVector(cross,-side*(depth/2+1.9));
      world.streetEmitters.push({x:door.x,z:door.z,yaw,kind:"shop"});
    }
  }
  for(const {name,mat,instances} of batches.values()) world.installInstance(name,box,mat,instances);
}

export function avenueLamps(world,box,poleGeo,metal) {
  const bases=[],arms=[],shades=[],warm=[],cool=[];
  const tangent=new THREE.Vector3(),cross=new THREE.Vector3(),dummy=new THREE.Object3D();
  function piece(instances,x,y,z,yaw,width,height,depth) {
    dummy.position.set(x,y,z);dummy.rotation.set(0,yaw,0);dummy.scale.set(width,height,depth);
    dummy.updateMatrix();instances.push(dummy.matrix.clone());
  }
  let nextStation=6, index=0;
  for(let i=0;i<world.samples.length;i++) {
    if(world.sampleDistances[i]<nextStation) continue;
    index++;
    nextStation=world.sampleDistances[i]+(world.lowPower?42:33);
    const p=world.samples[i],next=world.samples[(i+1)%world.samples.length];
    tangent.subVectors(next,p).normalize();cross.set(-tangent.z,0,tangent.x);
    const yaw=Math.atan2(tangent.x,tangent.z);
    const district=world.getDistrictForSegment(Math.floor(i*world.route.length/world.samples.length));
    const sodium=district?.type==="industrial" || index%5>=2;
    for(const sign of [-1,1]) {
      if(index%3!==0 && sign!==(index%2?1:-1)) continue;
      const base=p.clone().addScaledVector(cross,sign*14.65);
      if(!world.clearForRoadside(base,.80)) continue;
      const top=base.clone().addScaledVector(cross,-sign*1.85);
      piece(bases,base.x,3.54,base.z,yaw,.205,7.08,.205);
      piece(arms,(base.x+top.x)*.5,7.08,(base.z+top.z)*.5,yaw,2.05,.145,.16);
      piece(shades,top.x,7.06,top.z,yaw,.61,.19,1.09);
      piece(sodium?warm:cool,top.x,6.96,top.z,yaw,.49,.035,.88);
      world.streetEmitters.push({x:top.x,z:top.z,yaw,sign,kind:sodium?"sodium":"white"});
    }
  }
  world.installInstance("avenue-poles",poleGeo,metal,bases);
  world.installInstance("avenue-arms",box,metal,arms.concat(shades));
  world.installInstance("avenue-sodium",box,world.basic({color:0xffcc92}),warm);
  world.installInstance("avenue-led",box,world.basic({color:0xbcddef}),cool);
}
