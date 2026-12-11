// Identify the actual sleeve, shoulder and waist triangles touched in the close-up.
import {chromium} from "playwright";
import {createServer} from "vite";
import {writeFile} from "node:fs/promises";
const server=await createServer({logLevel:"error",server:{host:"127.0.0.1",port:0,watch:null,hmr:false}});
await server.listen();const browser=await chromium.launch({headless:true,args:process.platform==="win32"?["--use-angle=d3d11"]:[]});
try{
  const page=await browser.newPage();
  await page.route("**/wardrobe-fitting",r=>r.fulfill({contentType:"text/html",body:"<canvas></canvas>"}));
  await page.goto(new URL("wardrobe-fitting",server.resolvedUrls.local[0]).href);
  const marks={};
  for(const role of ["mira","vega","hana","sable","jules","noor"]){
    Object.assign(marks,await page.evaluate(async role=>{
      const T=await import("/node_modules/three/build/three.module.js");
      const {createStreetFilm}=await import("/src/street-film-stage.js"),{vehicles}=await import("/src/data.js");
      const {passengerById}=await import("/src/street-meet.js");
      const canvas=document.createElement("canvas");
      const film=await createStreetFilm(canvas,{opening:false,won:true,spec:vehicles.find(v=>v.id==="city-hatch"),person:passengerById(role),capture:true,compact:true});
      // Fit from the uncorrected finger pose every time, including repeat bakes.
      for(const actor of [film.driver,film.companion])actor.settleFingers=()=>{};
      film.resize(160,90);film.draw("finish",13.82);
      const facingAt=new WeakMap();
      function patch(actor,bone,offset,facing,basis=actor,ahead){
        const goal=actor.bones["Bip01"+bone].getWorldPosition(new T.Vector3())
          .add(new T.Vector3(...offset).applyQuaternion(basis.root.quaternion));
        if(ahead)goal.addScaledVector(actor.bones["Bip01"+ahead].getWorldPosition(new T.Vector3())
          .sub(actor.bones["Bip01"+bone].getWorldPosition(new T.Vector3())),.37);
        const outward=new T.Vector3(...facing).normalize().applyQuaternion(basis.root.quaternion);
        return clothPoint(actor,goal,outward,.004,.35);
      }
      function clothPoint(actor,goal,outward,bias,minFacing){
        const tri=new T.Triangle(),point=new T.Vector3(),normal=new T.Vector3(),weights=new T.Vector3();
        let best=Infinity,hit;
        actor.root.updateWorldMatrix(true,true);
        actor.root.traverse(mesh=>{
          if(!mesh.isSkinnedMesh || /_(head|opacity|hands?)$/.test(mesh.material.name))return;
          const {position}=mesh.geometry.attributes,indices=mesh.geometry.index;
          const points=Array.from({length:position.count},(_,i)=>mesh.localToWorld(mesh.getVertexPosition(i,new T.Vector3())));
          for(let i=0;i<indices.count;i+=3){
            const vertices=[indices.getX(i),indices.getX(i+1),indices.getX(i+2)];
            tri.set(...vertices.map(v=>points[v]));tri.getNormal(normal);
            const alignment=normal.dot(outward);if(alignment<minFacing)continue;
            tri.closestPointToPoint(goal,point);
            const score=goal.distanceToSquared(point)+bias*(1-alignment)**2;
            if(score>=best)continue;
            best=score;tri.getBarycoord(point,weights);
            hit={surface:mesh.material.name,points:vertices.map(k=>new T.Vector3().fromBufferAttribute(position,k).toArray().map(n=>+n.toFixed(4))),
              weights:weights.toArray().map(n=>+n.toFixed(5))};
            facingAt.set(hit,normal.clone());
          }
        });
        if(!hit || best>.07)throw Error("Wardrobe fitting failed for "+actor.role+": "+best);
        return hit;
      }
      function fingerFits(holder,side,other,grip){
        const normal=facingAt.get(grip),tip=new T.Vector3(),previous=new T.Vector3();
        return Array.from({length:5},(_,finger)=>{
          const prefix="Bip01"+side+"Finger"+finger;
          holder.bones[prefix+"2"].getWorldPosition(tip);holder.bones[prefix+"1"].getWorldPosition(previous);
          tip.addScaledVector(previous.subVectors(tip,previous),.65);
          return clothPoint(other,tip,normal,.00013,-.05);
        });
      }
      try{
        const fitted={[role]:{
          shoulderBlade:patch(film.companion,"LClavicle",[.113,-.068,-.084],[.31,.20,-.93]),
          waist:patch(film.companion,"Spine1",[-.150,-.060,-.055],[-.86,.02,-.49])
        },driver:{
          jacketShoulder:patch(film.driver,"RClavicle",[-.101,.020,-.012],[-.35,.90,.13]),
          sleeve:patch(film.driver,"LUpperArm",[.093,-.074,.031],[.79,.06,.60])
        }};
        const d=film.driver,g=film.companion,guest=fitted[role],coat=fitted.driver;
        const pads=guest.fingerFits={
          shoulderBlade:fingerFits(d,"R",g,guest.shoulderBlade),waist:fingerFits(d,"L",g,guest.waist),
          jacketShoulder:fingerFits(g,"L",d,coat.jacketShoulder),sleeve:fingerFits(g,"R",d,coat.sleeve)
        };
        film.draw("finish",19.8);
        fitted[role].ribs=patch(g,"Spine2",[.102,-.014,.024],[.90,-.15,.35],d);
        fitted[role].thigh=patch(g,"LCalf",[.006,-.075,.044],[.04,-.85,.52],d,"LThigh");
        fitted.driver.collar=patch(d,"LClavicle",[.071,.020,-.030],[.30,.87,-.39]);
        // Across the top of the lapel the forearm can pass in front of the
        // passenger's ribs on its way to the jacket.
        const lapel=d.root.localToWorld(new T.Vector3(-.165,1.416,.082));
        const outward=new T.Vector3(-.13,.30,.94).normalize().applyQuaternion(d.root.quaternion);
        fitted.driver.chest=clothPoint(d,lapel,outward,.0017,.34);
        Object.assign(pads,{
          ribs:fingerFits(d,"L",g,guest.ribs),thigh:fingerFits(d,"R",g,guest.thigh),
          collar:fingerFits(g,"R",d,coat.collar),chest:fingerFits(g,"L",d,coat.chest)
        });
        return fitted;
      }finally{film.dispose();}
    },role));console.log(role);
  }
  await writeFile("src/cinematic/embrace-marks.json",JSON.stringify(marks)+"\n");
}finally{await browser.close();await server.close();}
