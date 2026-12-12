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
  for(const vehicle of ["bike0","bike3","bike7","city-hatch","monster0"]){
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
        const people=[];
        for(const actor of [film.driver,film.companion])actor.body.traverse(n=>{if(n.isSkinnedMesh)people.push(n);});
        const aim=new Vector3();
        let cam;scene.onBeforeRender=(_renderer,_scene,camera)=>{cam=camera;};
        const result=[];
        for(const [width,height] of [[320,180],[180,320]]){
          film.resize(width,height);
          let blocked=0,subjects=0,views=0,rackSeen=0,rackSamples=0;
          for(let t=sequence.board-.27;t<sequence.grid;t+=.11){
            film.draw("party",t,sequence);views++;
            const rival=rivals.find(n=>n.position.z>2);
            if(!cam || !rival)throw Error("Missing staging camera or approaching competitor");
            if(spec.kind==="bike" && t>=sequence.board+1.23 && t<sequence.board+2.05){
              // A jacket or a waiting rider can hide the shell even when
              // neither actor's head is blocked by the rival car.
              const shell=film.companion.roadHelmet;
              let visible=0;
              for(const [x,y,z] of [[0,.11,0],[.10,.04,0],[-.10,.04,0],[0,.04,.11],[0,.04,-.11]]){
                shell.localToWorld(aim.set(x,y,z));
                const distance=cam.position.distanceTo(aim);
                ray.set(cam.position,eyes.subVectors(aim,cam.position).normalize());
                const hit=ray.intersectObjects(people,false)[0];
                aim.project(cam);
                if(Math.abs(aim.x)<.99 && Math.abs(aim.y)<.99 && (!hit || hit.distance>distance-.04))visible++;
              }
              rackSamples++;if(visible>=2)rackSeen++;
            }
            const bones=[film.driver.bones.Bip01Head,film.companion.bones.Bip01Head];
            if(spec.kind==="bike" && t>=sequence.board+1.22)
              bones.push(film.companion.bones.Bip01Pelvis,film.companion.bones.Bip01LHand,film.companion.bones.Bip01RHand,film.companion.bones.Bip01LFoot);
            for(const bone of bones){
              bone.getWorldPosition(eyes);
              const distance=cam.position.distanceTo(eyes);
              ray.set(cam.position,eyes.sub(cam.position).normalize());
              const hit=ray.intersectObject(rival,true)[0];
              subjects++;if(hit && hit.distance<distance-.08)blocked++;
            }
          }
          result.push({vehicle,width,height,views,subjects,blocked,rackSeen,rackSamples});
        }
        return result;
      }finally{film.dispose();}
    },vehicle);
    for(const result of rows){
      console.log(JSON.stringify(result));
      assert.equal(result.blocked,0,"A rival vehicle blocks the boarding shot");
      assert.ok(!result.rackSamples || result.rackSeen>=result.rackSamples*.74,"The spare must be in sight while the passenger reaches for it");
    }
  }
}finally{await browser.close();await server.close();}
