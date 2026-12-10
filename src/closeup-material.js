import * as THREE from "three";

const urls=import.meta.glob("./cinematic/faces/*.webp",{eager:true,query:"?url",import:"default"});
const portraits=new Map();

// Model and texture data stay shared between matching actors. Release the
// high-resolution GPU textures when the last close-up using this face ends.
export async function acquireCloseup(base){
  const skin=base.name.replace(/_head$/,""),stem="./cinematic/faces/"+skin;
  const colourUrl=urls[stem+"-colour.webp"],surfaceUrl=urls[stem+"-surface.webp"];
  if(!colourUrl || !surfaceUrl)return null;
  let entry=portraits.get(base);
  if(!entry){
    const loader=new THREE.TextureLoader();
    const ready=Promise.allSettled([loader.loadAsync(colourUrl),loader.loadAsync(surfaceUrl)]).then(results=>{
      if(results.some(r=>r.status==="rejected")){
        for(const r of results)if(r.status==="fulfilled")r.value.dispose();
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
  entry.refs++;
  try{
    const {material,colour,surface}=await entry.ready;
    return {material,release(){
      if(--entry.refs===0){portraits.delete(base);material.dispose();colour.dispose();surface.dispose();}
    }};
  }catch{
    if(--entry.refs===0)portraits.delete(base);
    return null;
  }
}

const jacketUrl=new URL("./cinematic/driver-jacket.webp",import.meta.url).href;
const jackets=new WeakMap();
export async function acquireDriverJacket(base){
  let entry=jackets.get(base);
  if(!entry){
    const ready=new THREE.TextureLoader().loadAsync(jacketUrl).then(map=>{
      map.colorSpace=THREE.SRGBColorSpace;map.flipY=false;
      const material=base.clone();
      material.map=map;material.roughness=.61;material.metalness=.045;
      return {material,map};
    });
    entry={ready,users:0};jackets.set(base,entry);
  }
  entry.users++;
  try{
    const {material,map}=await entry.ready;
    return {material,release(){if(--entry.users===0){jackets.delete(base);material.dispose();map.dispose();}}};
  }catch{
    if(--entry.users===0)jackets.delete(base);
    return null;
  }
}
