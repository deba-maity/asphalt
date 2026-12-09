import {GLTFLoader} from "three/addons/loaders/GLTFLoader.js";

let packedLoader;
async function loaderForPackedModels() {
  const {MeshoptDecoder} = await import("three/addons/libs/meshopt_decoder.module.js");
  const decoder = MeshoptDecoder.supported ? MeshoptDecoder :
    (await import("meshoptimizer/meshopt_decoder_reference.js")).MeshoptDecoder;
  return new GLTFLoader().setMeshoptDecoder(decoder);
}

export async function decodeModelResponse(response) {
  // Static hosts may serve the very same .gz file as an HTTP content encoding or as opaque bytes.
  const buffer=await response.arrayBuffer();
  const bytes=new Uint8Array(buffer);
  if(bytes[0]===0x67 && bytes[1]===0x6c && bytes[2]===0x54 && bytes[3]===0x46)return buffer;
  if(bytes[0]!==0x1f || bytes[1]!==0x8b)throw new Error("The vehicle or character file is incomplete");
  if(typeof DecompressionStream==="function"){
    const stream=new Blob([buffer]).stream().pipeThrough(new DecompressionStream("gzip"));
    return new Response(stream).arrayBuffer();
  }
  const {gunzipSync}=await import("three/addons/libs/fflate.module.js");
  return gunzipSync(bytes).buffer;
}

export async function loadModel(url) {
  const path = new URL(url, document.baseURI);
  if (!path.pathname.endsWith(".gz")) return new GLTFLoader().loadAsync(path.href);
  const response = await fetch(path);
  if (!response.ok) throw Error("Could not load model " + path.pathname);
  packedLoader ??= loaderForPackedModels().catch(error => { packedLoader=null; throw error; });
  const [loader,glb] = await Promise.all([packedLoader,decodeModelResponse(response)]);
  return loader.parseAsync(glb,new URL(".",path).href);
}
