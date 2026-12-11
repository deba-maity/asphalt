// Validate the shipping models with the game's browser loader on both decoder paths.
import assert from "node:assert/strict";
import path from "node:path";
import {readFile,readdir} from "node:fs/promises";
import {gunzipSync} from "node:zlib";
import {chromium} from "playwright";
import {createServer} from "vite";

const assets=path.resolve(process.argv[2]||"dist/assets");
const packed=(await readdir(assets)).filter(name=>/\.glb-[\w-]+\.gz$/.test(name)).sort();
const modelRoot=path.resolve("src/models");
const sources=(await readdir(modelRoot,{recursive:true})).filter(file=>file.endsWith(".glb"));
assert.equal(packed.length,sources.length,"Every source rig is included in the production build");
const original=new Map(),unmatched=new Set(sources);
function accessorLayout(bytes){
  return JSON.stringify(JSON.parse(bytes.toString("utf8",20,20+bytes.readUInt32LE(12))).accessors);
}
for(const file of packed){
  const name=file.slice(0,file.indexOf(".glb-")+4);
  let candidates=[...unmatched].filter(source=>path.basename(source)===name);
  if(candidates.length>1){
    // The road and cinematic versions of two cars share their original filename.
    const layout=accessorLayout(gunzipSync(await readFile(path.join(assets,file))));
    const layouts=await Promise.all(candidates.map(async source=>accessorLayout(await readFile(path.join(modelRoot,source)))));
    candidates=candidates.filter((_,index)=>layouts[index]===layout);
  }
  assert.equal(candidates.length,1,"Unique source model for "+file);
  const source=candidates[0];
  unmatched.delete(source);
  original.set(file,path.join(modelRoot,source));
}
assert.equal(unmatched.size,0);
const server=await createServer({logLevel:"error",server:{host:"127.0.0.1",port:0,hmr:false,watch:null}});
let browser;
try {
  await server.listen();
  const origin=server.resolvedUrls.local[0];
  browser=await chromium.launch({headless:true});
  for(const fallback of [false,true]) {
    const page=await browser.newPage();
    page.setDefaultTimeout(90000);
    await page.route(origin+"model-check",r=>r.fulfill({contentType:"text/html",body:"<!doctype html><title>Model transport</title>"}));
    await page.route(origin+"check-assets/*",r=>{
      const name=new URL(r.request().url()).pathname.split("/").pop();
      return r.fulfill({path:path.join(assets,name),contentType:"application/octet-stream"});
    });
    await page.route(origin+"source-model/*",r=>{
      const packedFile=new URL(r.request().url()).searchParams.get("packed");
      return r.fulfill({path:original.get(packedFile),contentType:"application/octet-stream"});
    });
    if(fallback)await page.addInitScript(()=>{
      Object.defineProperty(window,"WebAssembly",{value:undefined,configurable:true});
      Object.defineProperty(window,"DecompressionStream",{value:undefined,configurable:true});
    });
    await page.goto(origin+"model-check");
    let views=0, bytes=0, clips=0;
    for(const file of packed) {
      const stats=await page.evaluate(async name=>{
        const {loadModel}=await import("/src/model-loader.js");
        const plain=await loadModel("/source-model/"+name.slice(0,name.indexOf(".glb-")+4)+"?packed="+encodeURIComponent(name));
        const compressed=await loadModel("/check-assets/"+name);
        const doc=plain.parser.json, result=compressed.parser.json;
        for(const key of ["nodes","meshes","accessors","skins","animations","materials","textures","images","samplers"]) {
          if(JSON.stringify(doc[key])!==JSON.stringify(result[key]))throw Error(name+" altered "+key);
        }
        if(plain.animations.length!==compressed.animations.length || doc.bufferViews.length!==result.bufferViews.length)
          throw Error(name+" scene or animation mismatch");
        let bytes=0;
        for(let i=0;i<doc.bufferViews.length;i++){
          const a=new Uint8Array(await plain.parser.getDependency("bufferView",i));
          const b=new Uint8Array(await compressed.parser.getDependency("bufferView",i));
          if(a.length!==b.length)throw Error(name+" truncated buffer "+i);
          for(let j=0;j<a.length;j++)if(a[j]!==b[j])throw Error(name+" byte mismatch "+i+"/"+j);
          bytes+=a.length;
        }
        for(const asset of [plain,compressed])asset.scene.traverse(node=>{
          node.geometry?.dispose();
          const mats=Array.isArray(node.material)?node.material:[node.material];
          for(const mat of mats)if(mat){for(const v of Object.values(mat))if(v?.isTexture)v.dispose();mat.dispose();}
        });
        return {views:doc.bufferViews.length,bytes,clips:plain.animations.length};
      },file);
      views+=stats.views;bytes+=stats.bytes;clips+=stats.clips;
    }
    await page.close();
    console.log(fallback?"JavaScript fallback":"Native stream and WebAssembly",packed.length+" rigs",views+" buffer views",bytes+" identical source bytes",clips+" animation clips");
  }
}finally{
  await browser?.close();
  await server.close();
}
