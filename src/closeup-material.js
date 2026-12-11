import * as THREE from "three";
import {decodeFilmPhoto} from "./film-photo.js";

async function characterMap(url){
  const {image,flipY}=await decodeFilmPhoto(url,false);
  const map=new THREE.Texture(image);
  map.flipY=flipY;map.needsUpdate=true;
  return map;
}
function freeMap(map){map.dispose();map.image.close?.();}

const urls=import.meta.glob("./cinematic/faces/*.webp",{eager:true,query:"?url",import:"default"});
const portraits=new Map();

// Retain the close-up briefly across a cut. The parked cinema context can
// then reuse the exact face material and uploaded textures for the finish.
export async function acquireCloseup(base){
  const skin=base.name.replace(/_head$/,""),stem="./cinematic/faces/"+skin;
  const colourUrl=urls[stem+"-colour.webp"],surfaceUrl=urls[stem+"-surface.webp"];
  if(!colourUrl || !surfaceUrl)return null;
  let entry=portraits.get(base);
  if(!entry){
    const ready=Promise.allSettled([characterMap(colourUrl),characterMap(surfaceUrl)]).then(results=>{
      if(results.some(r=>r.status==="rejected")){
        for(const r of results)if(r.status==="fulfilled")freeMap(r.value);
        throw new Error("Close-up texture unavailable for "+skin);
      }
      const [colour,surface]=results.map(r=>r.value);
      colour.colorSpace=THREE.SRGBColorSpace;colour.flipY=surface.flipY=false;
      const material=base.clone();material.map=colour;material.normalMap=material.roughnessMap=surface;
      material.roughness=1;material.normalScale.set(.56,-.56);
      material.onBeforeCompile=shader=>{
        const roughness=THREE.ShaderChunk.roughnessmap_fragment.replace("texelRoughness.g","texelRoughness.a");
        shader.fragmentShader=shader.fragmentShader.replace("#include <roughnessmap_fragment>",roughness);
      };
      material.customProgramCacheKey=()=>"rocketbox-roughness-alpha";
      return {material,colour,surface};
    });
    entry={ready,refs:0};portraits.set(base,entry);
  }
  clearTimeout(entry.expiry);entry.refs++;
  try{
    const {material,colour,surface}=await entry.ready;
    return {material,release(){
      if(--entry.refs===0)entry.expiry=setTimeout(()=>{
        portraits.delete(base);material.dispose();freeMap(colour);freeMap(surface);
      },8000);
    }};
  }catch{
    if(--entry.refs===0)portraits.delete(base);
    return null;
  }
}

const wardrobe={
  driver:{base:"m014_body",map:new URL("./cinematic/driver-jacket.webp",import.meta.url).href,roughness:.61,metalness:.045},
  patrolPartner:{base:"f004_body",map:new URL("./cinematic/patrol-jacket.webp",import.meta.url).href,roughness:.83,metalness:.014},
  mechanic:{base:"m013_body",map:new URL("./cinematic/pit-work-jacket.webp",import.meta.url).href,roughness:.88,metalness:.012},
};
const clothes=new WeakMap();
export async function dressPerformer(body,role){
  const outfit=wardrobe[role];if(!outfit)return;
  const meshes=[];body.traverse(n=>{if(n.isSkinnedMesh && n.material?.name===outfit.base)meshes.push(n);});
  const base=meshes[0]?.material;if(!base)return;
  let entry=clothes.get(base);
  if(!entry){
    const ready=characterMap(outfit.map).then(map=>{
      map.colorSpace=THREE.SRGBColorSpace;map.flipY=false;
      const material=base.clone();
      material.map=map;material.roughness=outfit.roughness;material.metalness=outfit.metalness;
      return {material,map};
    });
    entry={ready,users:0};clothes.set(base,entry);
  }
  clearTimeout(entry.expiry);entry.users++;
  try{
    const {material,map}=await entry.ready;
    for(const mesh of meshes)mesh.material=material;
    return {release(){if(--entry.users===0)entry.expiry=setTimeout(()=>{
      clothes.delete(base);material.dispose();freeMap(map);
    },8000);}};
  }catch{
    if(--entry.users===0)clothes.delete(base);
  }
}
