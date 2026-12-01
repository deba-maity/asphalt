import * as THREE from "three";
import { districtTexture } from "./district-images.js";

const tiles={
  concrete:[new URL("./architecture/marine-concrete.webp",import.meta.url).href,"#c0bbb0",.88,.04],
  gantry:[new URL("./architecture/gantry-steel.webp",import.meta.url).href,"#b66a41",.66,.32],
  rail:[new URL("./architecture/galvanized-steel.webp",import.meta.url).href,"#686d70",.64,.49],
  rock:[new URL("./architecture/canyon-face.webp",import.meta.url).href,"#bf8867",.98,0],
};

export function surfaceFinish(world,kind) {
  world.surfaceFinishes??=new Map();
  if(world.surfaceFinishes.has(kind))return world.surfaceFinishes.get(kind);
  const [url,base,roughness,metalness]=tiles[kind];
  const tile=districtTexture(url,base);tile.colorSpace=THREE.SRGBColorSpace;
  tile.wrapS=tile.wrapT=THREE.MirroredRepeatWrapping;tile.anisotropy=world.lowPower?2:4;
  const material=world.material({map:tile,color:0xffffff,roughness,metalness,
    ...(world.lowPower?{}:{bumpMap:tile,bumpScale:kind==="rock"?.13:.025})});
  material.userData.tileMetres=kind==="rock"?5.2:3.4;
  world.surfaceFinishes.set(kind,material);return material;
}

// Project after the part has its physical dimensions. A 60 m crane girder
// must not stretch one rivet or one flake of paint across its full length.
export function projectSurfaceUV(geometry,metres) {
  const p=geometry.attributes.position,n=geometry.attributes.normal;
  const uv=new Float32Array(p.count*2);
  for(let i=0;i<p.count;i++) {
    const nx=Math.abs(n.getX(i)),ny=Math.abs(n.getY(i)),nz=Math.abs(n.getZ(i));
    uv[2*i]=(nx>nz && nx>ny?p.getZ(i):p.getX(i))/metres;
    uv[2*i+1]=(ny>nx && ny>nz?p.getZ(i):p.getY(i))/metres;
  }
  geometry.setAttribute("uv",new THREE.BufferAttribute(uv,2));return geometry;
}
