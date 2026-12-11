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

// Fetches can overlap. Only constructing a fleet or street-life model takes
// the shared parse slot, so a slow download cannot hold up a new selection.
const parseQueue=[];
let parsing=false;
function nextModel() {
  if(parsing || !parseQueue.length)return;
  parsing=true;
  const {parse,resolve,reject}=parseQueue.shift();
  Promise.resolve().then(parse).then(resolve,reject).finally(()=>{
    parsing=false;
    setTimeout(nextModel,0);
  });
}

export async function loadModel(url,urgent) {
  const path=new URL(url,document.baseURI);
  const response=await fetch(path);
  if(!response.ok)throw Error("Could not load model "+path.pathname);
  let loader,glb;
  if(path.pathname.endsWith(".gz")){
    packedLoader??=loaderForPackedModels().catch(error=>{packedLoader=null;throw error;});
    [loader,glb]=await Promise.all([packedLoader,decodeModelResponse(response)]);
  }else{
    loader=new GLTFLoader();
    glb=await response.arrayBuffer();
  }
  const parse=()=>loader.parseAsync(glb,new URL(".",path).href);
  if(urgent===undefined)return parse();
  return new Promise((resolve,reject)=>{
    const entry={parse,resolve,reject};
    if(urgent)parseQueue.unshift(entry);else parseQueue.push(entry);
    nextModel();
  });
}
