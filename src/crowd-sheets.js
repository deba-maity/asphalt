import {CompressedTexture,LinearFilter,RGBA_BPTC_Format,SRGBColorSpace} from "three";
import {KTXLoader} from "three/addons/loaders/KTXLoader.js";
import {filmPhotoTexture} from "./film-photo.js";

const images=import.meta.glob("./cinematic/sideline/*.webp",{eager:true,query:"?url",import:"default"});
const native=import.meta.glob("./cinematic/sideline/*.ktx.gz",{eager:true,query:"?url",import:"default"});
export const outfits=Object.keys(images).map(path=>({image:images[path],blocks:native[path.replace(/\.webp$/,".ktx.gz")]}));

const maps=new Map();
async function loadBlocks(url){
  const response=await fetch(url);
  if(!response.ok)throw Error("Crowd texture unavailable");
  let buffer=await response.arrayBuffer();
  if(new Uint8Array(buffer)[0]===0x1f){
    const stream=new Blob([buffer]).stream().pipeThrough(new DecompressionStream("gzip"));
    buffer=await new Response(stream).arrayBuffer();
  }
  const {width,height,mipmaps,format}=new KTXLoader().parse(buffer,true);
  if(format!==0x8e8d || !width || !height || mipmaps.length!==1)throw Error("Invalid sRGB BC7 crowd sheet");
  return new CompressedTexture(mipmaps,width,height,RGBA_BPTC_Format);
}

// A single immutable wardrobe can appear on the film and road. The native
// atlas goes straight into GPU memory, with the original WebP on other GPUs.
export async function crowdSheet(outfit,renderer){
  const compressed=outfit.blocks && typeof DecompressionStream==="function" && renderer?.extensions.has("EXT_texture_compression_bptc");
  const url=compressed?outfit.blocks:outfit.image;
  let entry=maps.get(url);
  if(!entry){
    const load=compressed?loadBlocks(url).catch(()=>filmPhotoTexture(outfit.image)):filmPhotoTexture(outfit.image);
    const ready=load.then(texture=>{
      texture.colorSpace=SRGBColorSpace;texture.minFilter=LinearFilter;texture.generateMipmaps=false;
      if(texture.isCompressedTexture)texture.needsUpdate=true;
      return texture;
    });
    entry={ready,users:0};maps.set(url,entry);
  }
  clearTimeout(entry.timer);entry.users++;
  try{
    const texture=await entry.ready;
    return {texture,release(){
      if(--entry.users===0)entry.timer=setTimeout(()=>{maps.delete(url);texture.dispose();},15000);
    }};
  }catch(error){if(--entry.users===0)maps.delete(url);throw error;}
}
