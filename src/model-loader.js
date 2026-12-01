import {GLTFLoader} from "three/addons/loaders/GLTFLoader.js";

let packedLoader;
async function loaderForPackedModels() {
  const {MeshoptDecoder} = await import("three/addons/libs/meshopt_decoder.module.js");
  const decoder = MeshoptDecoder.supported ? MeshoptDecoder :
    (await import("meshoptimizer/meshopt_decoder_reference.js")).MeshoptDecoder;
  return new GLTFLoader().setMeshoptDecoder(decoder);
}

async function expand(response) {
  if (response.body && typeof DecompressionStream === "function") {
    return new Response(response.body.pipeThrough(new DecompressionStream("gzip"))).arrayBuffer();
  }
  const {gunzipSync} = await import("three/addons/libs/fflate.module.js");
  return gunzipSync(new Uint8Array(await response.arrayBuffer())).buffer;
}

export async function loadModel(url) {
  const path = new URL(url, document.baseURI);
  if (!path.pathname.endsWith(".gz")) return new GLTFLoader().loadAsync(path.href);
  const response = await fetch(path);
  if (!response.ok) throw Error("Could not load model " + path.pathname);
  packedLoader ??= loaderForPackedModels().catch(error => { packedLoader=null; throw error; });
  const [loader,glb] = await Promise.all([packedLoader,expand(response)]);
  return loader.parseAsync(glb,new URL(".",path).href);
}
