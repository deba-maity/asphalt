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

const wardrobe={
  driver:{base:"m014_body",map:new URL("./cinematic/driver-jacket.webp",import.meta.url).href,roughness:.61,metalness:.045},
  patrolPartner:{base:"f004_body",map:new URL("./cinematic/patrol-jacket.webp",import.meta.url).href,roughness:.83,metalness:.014},
  mechanic:{base:"m013_body",map:new URL("./cinematic/pit-work-jacket.webp",import.meta.url).href,roughness:.88,metalness:.012},
  jules:{base:"f009_body",map:new URL("./cinematic/jules-jacket.webp",import.meta.url).href,roughness:.68,metalness:.035},
};
const clothes=new WeakMap();
export async function dressPerformer(body,role){
  const outfit=wardrobe[role];if(!outfit)return;
  const meshes=[];body.traverse(n=>{if(n.isSkinnedMesh && n.material?.name===outfit.base)meshes.push(n);});
  const base=meshes[0]?.material;if(!base)return;
  let entry=clothes.get(base);
  if(!entry){
    const ready=new THREE.TextureLoader().loadAsync(outfit.map).then(map=>{
      map.colorSpace=THREE.SRGBColorSpace;map.flipY=false;
      const material=base.clone();
      material.map=map;material.roughness=outfit.roughness;material.metalness=outfit.metalness;
      return {material,map};
    });
    entry={ready,users:0};clothes.set(base,entry);
  }
  entry.users++;
  try{
    const {material,map}=await entry.ready;
    for(const mesh of meshes)mesh.material=material;
    return {release(){if(--entry.users===0){clothes.delete(base);material.dispose();map.dispose();}}};
  }catch{
    if(--entry.users===0)clothes.delete(base);
  }
}
