// Survey the existing streets, flyovers, buildings and landmark reservations.
import {chromium} from "playwright";
import {writeFile} from "node:fs/promises";
const base=process.argv[2] || "http://127.0.0.1:5173/";
const browser=await chromium.launch({headless:true});
try {
  const plans={};
  for(const compact of [false,true]){
    const page=await browser.newPage({hasTouch:compact});
    await page.addInitScript(compact=>{
      Object.defineProperty(navigator,"hardwareConcurrency",{get:()=>8});
      Object.defineProperty(navigator,"deviceMemory",{get:()=>8});
      Object.defineProperty(navigator,"maxTouchPoints",{get:()=>compact?5:0});
      const media=matchMedia.bind(window);
      window.matchMedia=query=>query==="(pointer: coarse)"?{matches:compact}:media(query);
    },compact);
    const survey=new URL("parcel-survey",base).href;
    await page.route(survey,route=>route.fulfill({contentType:"text/html",body:"<title>Meridian survey</title>"}));
    await page.goto(survey);
    plans[compact?"compact":"full"]=await page.evaluate(async()=>{
      const THREE=await import("/node_modules/three/build/three.module.js");
      const {World}=await import("/src/world.js"),{maps}=await import("/src/data.js");
      const w=await World.create(new THREE.Scene(),maps.find(m=>m.id==="neon"));
      const occupied=[],bounds=new THREE.Box3(),matrix=new THREE.Matrix4();
      w.group.updateMatrixWorld(true);
      // The later street frontages and outer skyline have their own meshes.
      for(const o of w.group.children){
        if(!o.isInstancedMesh || !/instances:(?:frontage-|architecture-|midtown-setback)/.test(o.name))continue;
        if(!o.geometry.boundingBox)o.geometry.computeBoundingBox();
        for(let i=0;i<o.count;i++){
          o.getMatrixAt(i,matrix);matrix.premultiply(o.matrixWorld);
          bounds.copy(o.geometry.boundingBox).applyMatrix4(matrix);
          occupied.push([bounds.min.x,bounds.min.z,bounds.max.x,bounds.max.z]);
        }
      }
      let state=572383;
      const next=()=>((state=(Math.imul(1664525,state)+1013904223)>>>0)/4294967296);
      const layouts=[],point=new THREE.Vector3(),grid=46;
      const margin=w.lowPower?173:224;
      const left=Math.floor((Math.min(...w.samples.map(p=>p.x))-margin)/grid), right=Math.ceil((Math.max(...w.samples.map(p=>p.x))+margin)/grid);
      const top=Math.floor((Math.min(...w.samples.map(p=>p.z))-margin)/grid), bottom=Math.ceil((Math.max(...w.samples.map(p=>p.z))+margin)/grid);
      for(let row=top;row<=bottom;row++)for(let col=left;col<=right;col++){
        const x=Math.round(col*grid+(next()-.5)*7),z=Math.round(row*grid+(next()-.5)*7);
        const style=Math.floor(next()*4);
        const width=19+Math.floor(next()*13),depth=13+Math.floor(next()*8);
        const height=[16,24,14,22][style]+Math.floor(next()*5);
        const turn=Math.floor(next()*4),r=Math.hypot(width,depth)*.5+1.3;
        const halfX=(turn%2?depth:width)*.5+1.5,halfZ=(turn%2?width:depth)*.5+1.5;
        point.set(x,0,z);
        const distance=w.distanceToRoad(point);
        if(distance<39 || distance>(w.lowPower?173:224) || !w.cityParcelClear(point,r))continue;
        if(occupied.some(([x0,z0,x1,z1])=>x+halfX>=x0 && x-halfX<=x1 && z+halfZ>=z0 && z-halfZ<=z1))continue;
        layouts.push([x,z,width,height,depth,turn,style]);
      }
      w.dispose();return layouts;
    });
    await page.close();
  }
  await writeFile(new URL("../src/models/neighborhood.json",import.meta.url),JSON.stringify(plans)+"\n");
  console.log("Surveyed lots",plans.full.length,plans.compact.length);
} finally {await browser.close();}
