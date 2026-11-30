import * as THREE from "three";
import catalog from "./models/meridian-blocks.json";

const templates=new Map();
function decode(text,Type) {
  const buffer=Uint8Array.from(atob(text),letter=>letter.charCodeAt(0)).buffer;
  return new Type(buffer);
}
function blockParts(model) {
  if(templates.has(model)) return templates.get(model);
  const pieces=Object.entries(catalog[model]).map(([surface,raw])=>{
    const geo=new THREE.BufferGeometry();
    geo.setAttribute("position",new THREE.Int16BufferAttribute(decode(raw.p,Int16Array),3,true));
    geo.setAttribute("normal",new THREE.Int8BufferAttribute(decode(raw.n,Int8Array),3,true));
    if(raw.uv) geo.setAttribute("uv",new THREE.Uint16BufferAttribute(decode(raw.uv,Uint16Array),2,true));
    if(raw.c) geo.setAttribute("color",new THREE.Uint8BufferAttribute(decode(raw.c,Uint8Array),3,true));
    geo.setIndex(new THREE.Uint16BufferAttribute(decode(raw.i,Uint16Array),1));
    geo.userData.sharedScenery=true;
    return {surface,geo};
  });
  templates.set(model,pieces);return pieces;
}

export function placeCityBlock(world,model,point,yaw,width,height,depth) {
  for(const {surface,geo} of blockParts(model)) {
    const mat=world.cityMats.block[surface];
    world.addBuildingPart("architecture-"+model+"-"+surface,mat,point,[width,height,depth],yaw,geo);
  }
}

export function architecturalModel(record) {
  if(record.id%3===1) return;
  switch(record.family) {
    case "glassTower":return "tower";
    case "steppedTower":return "deco";
    case "officeSlab":return "office";
    case "hotel":return record.id%2?"office":"walkup";
    case "mixedUse":return record.id%2?"deli":"walkup";
    case "residential":return "walkup";
    case "commercial":return "deli";
  }
}
