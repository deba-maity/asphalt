// Precompute Three's roughness mip chain. A race only uploads the compact
// CubeUV texture; the car's clear coat never needs a second scene render.
import { chromium } from "playwright";
import { writeFile } from "node:fs/promises";

const origin=(process.argv[2] || "http://127.0.0.1:5173").replace(/\/$/,"");
const studio=process.argv[3] || "meridian";
const destinations={meridian:"horizons/meridian-light",workshop:"garage/workshop-light",meet:"cinematic/meet-filtered",curb:"cinematic/curb-filtered",bank:"cinematic/bank-filtered",
  coast:"horizons/coast-light",dock:"horizons/dock-light",mesa:"horizons/mesa-light"};
if(!Object.hasOwn(destinations,studio))throw Error("Unknown light probe: "+studio);
const browser=await chromium.launch({headless:true,args:["--use-angle=swiftshader","--enable-unsafe-swiftshader","--num-raster-threads=1"]});
try {
  const page=await browser.newPage();
  await page.route(origin+"/probe-baker",route=>route.fulfill({contentType:"text/html",body:"<title>Nightshift light probe baker</title>"}));
  await page.goto(origin+"/probe-baker");
  const {bytes,width,height,peak}=await page.evaluate(async studio=>{
    const THREE=await import("/node_modules/three/build/three.module.js");
    const renderer=new THREE.WebGLRenderer({antialias:false});
    async function photographedProbe(){
      const image=new Image();
      const district=["coast","dock","mesa"].includes(studio);
      image.src=district?"/src/horizons/"+studio+".webp":studio==="bank"?"/src/cinematic/meridian-hall.webp":"/scripts/art/"+studio+"-probe.webp";
      await image.decode();
      const canvas=document.createElement("canvas");canvas.width=256;canvas.height=128;
      const ctx=canvas.getContext("2d");ctx.drawImage(image,0,0,canvas.width,canvas.height);
      if(studio==="bank" || district){
        const env=new THREE.CanvasTexture(canvas);
        env.colorSpace=THREE.SRGBColorSpace;env.mapping=THREE.EquirectangularReflectionMapping;
        return env;
      }
      const rgba=ctx.getImageData(0,0,canvas.width,canvas.height).data;
      const linear=new Float32Array(rgba.length);
      const srgb=v=>v<=.04045?v/12.92:((v+.055)/1.055)**2.4;
      for(let i=0;i<rgba.length;i+=4){
        const luma=(rgba[i]*.2126+rgba[i+1]*.7152+rgba[i+2]*.0722)/255;
        // Recreate localized practical light sources above display white.
        const exposure=.90+6.7*smoothstep(.54,.99,luma)**2;
        for(let c=0;c<3;c++) linear[i+c]=srgb(rgba[i+c]/255)*exposure;
        linear[i+3]=1;
      }
      function smoothstep(a,b,v){const t=Math.min(1,Math.max(0,(v-a)/(b-a)));return t*t*(3-2*t);}
      const env=new THREE.DataTexture(linear,canvas.width,canvas.height,THREE.RGBAFormat,THREE.FloatType);
      env.colorSpace=THREE.LinearSRGBColorSpace;env.mapping=THREE.EquirectangularReflectionMapping;
      env.flipY=true;env.needsUpdate=true;
      return env;
    }
    const film=studio==="meet" || studio==="curb";
    const {RGBELoader}=await import("/node_modules/three/examples/jsm/loaders/RGBELoader.js");
    const env=film?await new RGBELoader().loadAsync("/src/cinematic/"+studio+"-light.hdr"):await photographedProbe();
    const pmrem=new THREE.PMREMGenerator(renderer), target=pmrem.fromEquirectangular(env);
    const {width,height}=target, raw=new Uint16Array(width*height*4);
    renderer.readRenderTargetPixels(target,0,0,width,height,raw);
    const bytes=new Uint8Array(raw.length);let peak=0;
    for(let i=0;i<bytes.length;i+=4){
      const rgb=[0,1,2].map(c=>THREE.DataUtils.fromHalfFloat(raw[i+c]));
      const value=Math.max(...rgb);if(!Number.isFinite(value)||value<=1e-16) continue;
      peak=Math.max(peak,value);
      const exponent=Math.floor(Math.log2(value))+1, factor=255/2**exponent;
      for(let c=0;c<3;c++) bytes[i+c]=Math.round(rgb[c]*factor);
      bytes[i+3]=exponent+128;
    }
    target.dispose();pmrem.dispose();env.dispose();renderer.dispose();renderer.forceContextLoss();
    const chunks=[];
    for(let i=0;i<bytes.length;i+=8192) chunks.push(String.fromCharCode(...bytes.subarray(i,i+8192)));
    return {bytes:btoa(chunks.join("")),width,height,peak};
  },studio);
  if(peak<=0 || (["meridian","workshop"].includes(studio)?height!==256:height<256)) throw Error("Invalid light probe "+JSON.stringify({width,height,peak}));
  // Radiance scanlines, in readPixels row order. The runtime sets flipY=false.
  const raw=Buffer.from(bytes,"base64"), out=[];
  for(let y=0;y<height;y++){
    out.push(2,2,width>>8,width&255);
    for(let c=0;c<4;c++){
      const line=Buffer.alloc(width);
      for(let x=0;x<width;x++) line[x]=raw[(y*width+x)*4+c];
      let i=0;
      const run=at=>{let n=1;while(n<127 && at+n<width && line[at+n]===line[at]) n++;return n;};
      while(i<width){
        const r=run(i);
        if(r>=4){out.push(128+r,line[i]);i+=r;continue;}
        const start=i;i+=r;
        while(i<width && i-start<128 && run(i)<4) i+=Math.min(run(i),128-(i-start));
        out.push(i-start,...line.subarray(start,i));
      }
    }
  }
  const header=Buffer.from("#?RADIANCE\nFORMAT=32-bit_rle_rgbe\n\n-Y "+height+" +X "+width+"\n");
  const output=new URL("../src/"+destinations[studio]+".hdr",import.meta.url);
  await writeFile(output,Buffer.concat([header,Buffer.from(out)]));
  console.log("Baked",width,"x",height,"CubeUV,",out.length,"bytes, peak",peak.toFixed(2));
} finally {await browser.close();}
