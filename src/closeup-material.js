import * as THREE from "three";
import {decodeFilmPhoto} from "./film-photo.js";
import {loadModel} from "./model-loader.js";

async function characterMap(url){
  const {image,flipY}=await decodeFilmPhoto(url,false);
  const map=new THREE.Texture(image);
  map.flipY=flipY;map.needsUpdate=true;
  return map;
}
function freeMap(map){map.dispose();map.image.close?.();}

const urls=import.meta.glob("./cinematic/faces/*.webp",{eager:true,query:"?url",import:"default"});
const portraits=new Map();
const meshes=import.meta.glob("./models/portraits/*.glb",{eager:true,query:"?url&race-model",import:"default"});
const features=new Map();

// Only the people in the close shot need the original eyelid, mouth and
// finger geometry. Both levels use the same bind pose, UVs and stage rig.
export async function acquirePortraitGeometry(role){
  const url=meshes["./models/portraits/"+role+".glb"];if(!url)return null;
  let entry=features.get(url);
  if(!entry){
    const ready=loadModel(url,true).then(model=>{
      const parts=new Map(),unused=new Set();
      model.scene.traverse(node=>{
        if(!node.isMesh)return;
        if(node.morphTargetDictionary){
          const geometry=node.geometry,uv=geometry.attributes.uv;
          geometry.userData.faceShapes=node.morphTargetDictionary;
          // The cast shares the authored facial UV layout. Locate the two
          // outer lip surfaces on the loaded mesh, including packed exports
          // whose vertex order differs from the authoring file.
          if(node.name.endsWith("_head") && node.morphTargetDictionary.blinkL!==undefined)geometry.userData.lipVertices=[.394,.418].map(v=>{
            let closest=Infinity,vertex=0;
            for(let i=0;i<uv.count;i++){
              const distance=(uv.getX(i)-.5)**2+(uv.getY(i)-v)**2;
              if(distance<closest){vertex=i;closest=distance;}
            }
            return vertex;
          });
        }
        parts.set(node.name,node.geometry);unused.add(node.material);
      });
      for(const material of unused)material.dispose();
      return parts;
    });
    entry={ready,refs:0};features.set(url,entry);
  }
  const shared=entry;clearTimeout(shared.expiry);shared.refs++;
  try{
    const parts=await shared.ready;
    return {parts,release(){
      if(--shared.refs===0)shared.expiry=setTimeout(()=>{
        features.delete(url);for(const g of parts.values())g.dispose();
      },15000);
    }};
  }catch{
    if(--shared.refs===0)features.delete(url);return null;
  }
}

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
        // The original eyes occupy their own UV island on every cast atlas.
        // Sample the packed skin surface once, then give just the cornea a
        // smooth convex reflection that travels with the person's eyeline.
        const roughness=`float roughnessFactor=roughness;
          vec4 portraitSurface=texture2D(roughnessMap,vRoughnessMapUv);
          vec2 eyeDisc=(vRoughnessMapUv-vec2(.264,.933))*vec2(18.,18.);
          float cornea=1.-smoothstep(.78,1.18,length(eyeDisc));
          roughnessFactor*=mix(portraitSurface.a,.16,cornea);`;
        const normals=THREE.ShaderChunk.normal_fragment_maps
          .replace("texture2D( normalMap, vNormalMapUv ).xyz","portraitSurface.xyz")
          .replace("mapN.xy *= normalScale;",`mapN.xy *= normalScale;
            mapN=mix(mapN,normalize(vec3(eyeDisc*vec2(.33,-.33),1.)),cornea);`);
        shader.fragmentShader=shader.fragmentShader.replace("#include <roughnessmap_fragment>",roughness)
          .replace("#include <normal_fragment_maps>",normals);
      };
      material.customProgramCacheKey=()=>"rocketbox-portrait-cornea";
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
