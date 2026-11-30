import * as THREE from "three";
import { mergeGeometries } from "three/addons/utils/BufferGeometryUtils.js";
import models from "./models/street-traffic.json";
import service from "./models/service-traffic.json";

const rigs=new Map(), finishes=new Map(), parked=new Map();
function bytes(encoded,Type){
  const raw=Uint8Array.from(atob(encoded),letter=>letter.charCodeAt(0));
  return new Type(raw.buffer);
}
function parts(type) {
  if(rigs.has(type)) return rigs.get(type);
  const rigid=(models[type] || service[type]).map(part=>{
    const geometry=new THREE.BufferGeometry();
    const mm=bytes(part.position,Int16Array);
    geometry.setAttribute("position",new THREE.Float32BufferAttribute(Float32Array.from(mm,mm=>mm/1000),3));
    geometry.setAttribute("normal",new THREE.Int8BufferAttribute(bytes(part.normal,Int8Array),3,true));
    geometry.setAttribute("color",new THREE.Uint8BufferAttribute(bytes(part.color,Uint8Array),3,true));
    geometry.setIndex(new THREE.Uint16BufferAttribute(bytes(part.index,Uint16Array),1));
    return {mount:part.mount,point:part.point,geometry};
  });
  rigs.set(type,rigid);return rigid;
}
function bodyPaint(type,color){
  const key=type+color;
  if(finishes.has(key)) return finishes.get(key);
  const original=parts(type)[0].geometry, result=new THREE.BufferGeometry();
  result.setIndex(original.index);result.setAttribute("position",original.attributes.position);result.setAttribute("normal",original.attributes.normal);
  const pixels=original.attributes.color.array.slice(),value=new THREE.Color(color);
  for(let i=0;i<pixels.length;i+=3){
    if(pixels[i]!==255 || pixels[i+1]!==0 || pixels[i+2]!==255) continue;
    pixels[i]=Math.round(255*value.r);pixels[i+1]=Math.round(255*value.g);pixels[i+2]=Math.round(255*value.b);
  }
  result.setAttribute("color",new THREE.Uint8BufferAttribute(pixels,3,true));finishes.set(key,result);
  return result;
}

export function createStreetCar(root,data,paint,color){
  const type=data.spec.commuter;
  paint.vertexColors=true;paint.color.set(0xffffff);paint.emissive.set(0);
  paint.metalness=.35;paint.roughness=.42;paint.clearcoat=.3;
  for(const {mount,point,geometry} of parts(type)){
    const pivot=new THREE.Group();pivot.position.fromArray(point);root.add(pivot);
    const piece=new THREE.Mesh(mount==="Body"?bodyPaint(type,color):geometry,paint);
    piece.userData.vehiclePart=true;pivot.add(piece);
    if(mount==="Body"){data.body=pivot;data.bodyRest=pivot.position.y;}
    else data.wheels.push({pivot,spin:piece,front:mount.startsWith("Wheel_F"),radius:pivot.position.y});
  }
}

export function parkedCar(type,color){
  const key=type+color;
  if(!parked.has(key)){
    const pieces=parts(type).map(({mount,point,geometry})=>{
      const copy=(mount==="Body"?bodyPaint(type,color):geometry).clone();
      // translate() normalizes transformed normals in place. Keep the compact
      // signed-byte normals intact when only the positions need translating.
      const pos=copy.attributes.position;
      for(let i=0;i<pos.count;i++) pos.setXYZ(i,pos.getX(i)+point[0],pos.getY(i)+point[1],pos.getZ(i)+point[2]);
      return copy;
    });
    const geometry=mergeGeometries(pieces);
    for(const piece of pieces) piece.dispose();
    geometry.userData.sharedScenery=true;parked.set(key,geometry);
  }
  return parked.get(key);
}
