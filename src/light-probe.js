import {CubeUVReflectionMapping,DataTexture,HalfFloatType,LinearFilter,LinearSRGBColorSpace,RGBAFormat} from "three";

let worker, idle, serial=0;
const requests=new Map();

function closeWorker(){
  clearTimeout(idle);
  worker?.terminate();
  worker=null;
}
function decode(url){
  clearTimeout(idle);
  if(!worker){
    worker=new Worker(new URL("./light-probe-worker.js",import.meta.url),{type:"module"});
    worker.onmessage=({data})=>{
      const request=requests.get(data.id);
      if(!request)return;
      requests.delete(data.id);
      if(data.error) request.reject(Error(data.error));
      else request.resolve(new DataTexture(data.data,data.width,data.height,RGBAFormat,HalfFloatType));
      if(!requests.size)idle=setTimeout(closeWorker,10000);
    };
    worker.onerror=()=>{
      closeWorker();
      for(const request of requests.values())request.reject(Error("Lighting worker unavailable"));
      requests.clear();
    };
  }
  return new Promise((resolve,reject)=>{
    const id=++serial;
    requests.set(id,{resolve,reject});
    try{worker.postMessage({id,url});}catch(error){requests.delete(id);reject(error);}
  });
}

// Decode the original RGBE texels away from the animation thread. Both paths
// produce the same half-float roughness levels and HDR lighting on the GPU.
export async function lightProbe(url){
  let texture;
  try{texture=await decode(url);}
  catch{
    const {RGBELoader}=await import("three/addons/loaders/RGBELoader.js");
    texture=await new RGBELoader().loadAsync(url);
  }
  texture.mapping=CubeUVReflectionMapping;
  texture.colorSpace=LinearSRGBColorSpace;
  texture.minFilter=texture.magFilter=LinearFilter;
  texture.generateMipmaps=false;
  texture.flipY=false;
  texture.needsUpdate=true;
  return texture;
}
