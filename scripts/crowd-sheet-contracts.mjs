import assert from "node:assert/strict";
import {chromium} from "playwright";
import {createServer} from "vite";

const server=await createServer({logLevel:"error",server:{host:"127.0.0.1",port:0,watch:null,hmr:false}});
await server.listen();
const browser=await chromium.launch({headless:true,args:process.platform==="win32"?["--use-angle=d3d11"]:[]});
try{
  const page=await browser.newPage();const failed=new Set();
  await page.route("**/test-textures",route=>route.fulfill({contentType:"text/html",body:"<canvas></canvas>"}));
  await page.route("**/*bad-sheet*",route=>{failed.add(route.request().url());return route.fulfill({contentType:"application/octet-stream",body:"invalid sheet"});});
  await page.goto(new URL("test-textures",server.resolvedUrls.local[0]).href);
  const report=await page.evaluate(async()=>{
    const {crowdSheet,outfits}=await import("/src/crowd-sheets.js");
    const T=await import("/node_modules/three/build/three.module.js");
    const renderer=new T.WebGLRenderer({canvas:document.querySelector("canvas"),alpha:true});
    const scene=new T.Scene(),camera=new T.OrthographicCamera(-1,1,1,-1,.1,8);
    const geometry=new T.PlaneGeometry(2,2),material=new T.MeshBasicMaterial({transparent:true});
    const panel=new T.Mesh(geometry,material);scene.add(panel);camera.position.z=2;
    const target=new T.WebGLRenderTarget(216,348);renderer.setRenderTarget(target);
    const fallback={extensions:{has:()=>false}},supports=renderer.extensions.has("EXT_texture_compression_bptc");
    function read(map){
      material.map=map;material.needsUpdate=true;
      // Resolve three adjacent frames and directions at their native texel scale.
      const uv=geometry.attributes.uv;
      uv.setXY(0,0,1);uv.setXY(1,3/16,1);uv.setXY(2,0,13/16);uv.setXY(3,3/16,13/16);uv.needsUpdate=true;
      renderer.render(scene,camera);const bytes=new Uint8Array(target.width*target.height*4);
      renderer.readRenderTargetPixels(target,0,0,target.width,target.height,bytes);return bytes;
    }
    const checks=[];
    for(const outfit of outfits){
      const source=await crowdSheet(outfit,fallback);
      try{
        if(source.texture.isCompressedTexture)throw Error("Original image fallback missing");
        if(!supports)continue;
        const native=await crowdSheet(outfit,renderer);
        try{
          if(!native.texture.isCompressedTexture)throw Error("Native sheet fell back on a compatible GPU");
          const a=read(source.texture),b=read(native.texture);
          let visible=0,disagreement=0,square=0;
          for(let i=0;i<a.length;i+=4){
            if((a[i+3]>94)!==(b[i+3]>94))disagreement++;
            if(a[i+3]<205 || b[i+3]<205)continue;
            visible++;for(let ch=0;ch<3;ch++)square+=(a[i+ch]-b[i+ch])**2;
          }
          checks.push({visible,coverageError:disagreement/(a.length/4),rmse:Math.sqrt(square/(3*visible))});
        }finally{native.release();}
      }finally{source.release();}
    }
    // Browsers without a decoder, and hosts that return an incomplete native
    // file, must both retain the original people on the curb.
    const outfit=outfits[0],bad={...outfit,blocks:new URL("bad-sheet.ktx.gz",document.baseURI).href};
    const compatible={extensions:{has:()=>true}},recovered=await crowdSheet(bad,compatible);
    const recoveredOK=!recovered.texture.isCompressedTexture;recovered.release();
    const descriptor=Object.getOwnPropertyDescriptor(window,"DecompressionStream");
    let noDecoder;
    try{
      Object.defineProperty(window,"DecompressionStream",{configurable:true,value:undefined});
      const noStream=await crowdSheet(outfit,compatible);noDecoder=!noStream.texture.isCompressedTexture;noStream.release();
    }finally{if(descriptor)Object.defineProperty(window,"DecompressionStream",descriptor);else delete window.DecompressionStream;}
    material.dispose();geometry.dispose();target.dispose();renderer.dispose();
    return {checks,supports,recoveredOK,noDecoder,outfits:outfits.length};
  });
  assert.equal(report.outfits,6);assert(report.recoveredOK && report.noDecoder);
  assert.equal(failed.size,1);
  if(report.supports){
    assert.equal(report.checks.length,6);
    for(const result of report.checks){
      assert(result.visible>1000 && result.coverageError<.003 && result.rmse<8,JSON.stringify(result));
    }
  }
  console.log(JSON.stringify(report));
}finally{await browser.close();await server.close();}
