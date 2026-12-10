import assert from "node:assert/strict";
import {chromium} from "playwright";
import {createServer} from "vite";

const server=await createServer({logLevel:"error",server:{host:"127.0.0.1",port:0,hmr:false,watch:null}});
await server.listen();
const browser=await chromium.launch({args:process.platform==="win32"?["--use-angle=d3d11"]:[]});
try{
  const page=await browser.newPage();
  await page.route("**/boarding-camera",route=>route.fulfill({contentType:"text/html",body:"<main></main>"}));
  await page.goto(new URL("boarding-camera",server.resolvedUrls.local[0]).href);
  for(const vehicle of ["bike0","bike3","city-hatch","monster0"]){
    const rows=await page.evaluate(async vehicle=>{
      const {createStreetFilm}=await import("/src/street-film-stage.js");
      const {vehicles}=await import("/src/data.js"),{passengerById}=await import("/src/street-meet.js");
      const {Vector3,Raycaster}=await import("/node_modules/three/build/three.module.js");
      const {streetSequence}=await import("/src/street-sequence.js");
      const spec=vehicles.find(v=>v.id===vehicle),person=passengerById("jules");
      const sequence=streetSequence(person,undefined,spec.kind==="bike");
      const film=await createStreetFilm(document.createElement("canvas"),{spec,person,opening:true,compact:true,capture:true});
      try{
        const scene=film.driver.root.parent,eyes=new Vector3(),ray=new Raycaster();
        const rivals=[];scene.traverse(n=>{if(n.userData.footprint && n.parent!==scene)rivals.push(n);});
        let cam;scene.onBeforeRender=(_renderer,_scene,camera)=>{cam=camera;};
        const result=[];
        for(const [width,height] of [[320,180],[180,320]]){
          film.resize(width,height);
          let blocked=0,subjects=0,views=0;
          for(let t=sequence.board-.27;t<sequence.grid;t+=.11){
            film.draw("party",t,sequence);views++;
            const rival=rivals.find(n=>n.position.z>2);
            if(!cam || !rival)throw Error("Missing staging camera or approaching competitor");
            for(const actor of [film.driver,film.companion]){
              actor.bones.Bip01Head.getWorldPosition(eyes);
              const distance=cam.position.distanceTo(eyes);
              ray.set(cam.position,eyes.sub(cam.position).normalize());
              const hit=ray.intersectObject(rival,true)[0];
              subjects++;if(hit && hit.distance<distance-.08)blocked++;
            }
          }
          result.push({vehicle,width,height,views,subjects,blocked});
        }
        return result;
      }finally{film.dispose();}
    },vehicle);
    for(const result of rows){
      console.log(JSON.stringify(result));
      assert.equal(result.blocked,0,"A rival vehicle blocks the boarding shot");
    }
  }
}finally{await browser.close();await server.close();}
