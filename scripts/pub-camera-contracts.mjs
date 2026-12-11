import assert from "node:assert/strict";
import {chromium} from "playwright";
import {createServer} from "vite";
const server=await createServer({logLevel:"error",server:{port:0,host:"127.0.0.1",hmr:false,watch:null}});
await server.listen();const browser=await chromium.launch({headless:true,args:process.platform==="win32"?["--use-angle=d3d11"]:[]});
try{
  const page=await browser.newPage();await page.route("**/pub-faces",r=>r.fulfill({contentType:"text/html",body:"<main></main>"}));
  await page.goto(new URL("pub-faces",server.resolvedUrls.local[0]).href);
  for(const [width,height] of [[240,135],[135,240]]){
    const rows=await page.evaluate(async({width,height})=>{
      const {createStreetFilm}=await import("/src/street-film-stage.js"),{vehicles}=await import("/src/data.js");
      const {Vector3}=await import("/node_modules/three/build/three.module.js"),canvas=document.createElement("canvas");
      const f=await createStreetFilm(canvas,{opening:true,spec:vehicles.find(v=>v.id==="city-hatch"),capture:true,compact:true});f.resize(width,height);
      f.draw("party",2.13);
      const w=f.pub.begin(2.15),p=new Vector3(),start=new Vector3(),end=new Vector3(),dir=new Vector3(),b=new Vector3();
      const result=[],photos=[];try{
        for(const guest of ["mira","jules","sable","vega","hana","noor"]){
          f.pub.leave();f.draw("party",w.age);if(!f.pub.visit(guest))throw Error("No route to "+guest);
          const idle={x:0,z:0};
          for(let i=0;i<850 && !w.partner;i++){f.pub.move(idle,.04);if(i%3===0)f.draw("party",w.age);}
          if(w.partner!==guest)throw Error("Route failed for "+guest);
          for(const [id,driver,subject] of [["driver-hello",true,"both"],["driver-invite",true,"driver"],[guest+"-stakes",false,guest]]){
            const since=w.age,line={id,driver,start:since,end:since+2.16};
            for(let k=0;k<34;k++){f.pub.move(idle,1/24);f.draw("party",w.age,undefined,null,false,line);}
            const relevant=subject==="both"?[f.driver,f.guests.get(guest)]:[subject==="driver"?f.driver:f.guests.get(guest)];
            for(const actor of relevant){
              start.copy(f.camera.position);actor.bones.Bip01LEye.getWorldPosition(end);p.copy(end).project(f.camera);
              let nearest=Infinity,blocker="";dir.subVectors(end,start).normalize();
              for(const [id,other] of f.guests){
                if(id===guest || !other.root.visible)continue;
                other.bones.Bip01Head.getWorldPosition(b);const along=b.sub(start).dot(dir);
                if(along<-.10 || along>=start.distanceTo(end)-.09)continue;
                const at=start.clone().addScaledVector(dir,Math.max(0,along)),dist=Math.hypot(at.x-other.root.position.x,at.z-other.root.position.z);
                if(dist<nearest){nearest=dist;blocker=id;}
              }
              result.push({width,height,guest,subject:actor.role,shot:id,x:p.x,y:p.y,clearance:nearest,blocker});
            }
          }
          if(guest==="vega"){
            const actor=f.guests.get(guest),phone=actor.root.parent.getObjectByName("Vega's garage photo");
            const line={id:"vega-pub",driver:false,start:w.age,end:w.age+3.87};
            for(let k=0;k<66;k++){
              f.pub.move(idle,1/24);f.draw("party",w.age,undefined,null,false,line);
              if(k!==32 && k!==58)continue;
              const center=phone.getWorldPosition(start),eye=f.driver.bones.Bip01LEye.getWorldPosition(end);
              phone.getWorldDirection(dir);
              const facing=dir.dot(eye.sub(center).normalize());
              const bottom=phone.localToWorld(p.set(0,-.066,.005)).project(f.camera).y;
              const top=phone.localToWorld(p.set(0,.066,.005)).project(f.camera).y;
              const thumb=phone.worldToLocal(actor.bones.Bip01LFinger02.getWorldPosition(b));
              photos.push({facing,height:top-bottom,thumbGap:thumb.distanceTo(p.set(.032,-.024,.006))});
            }
          }
        }
      }finally{f.dispose();}
      return {faces:result,photos};
    },{width,height});
    const failed=rows.faces.filter(r=>Math.abs(r.x)>.94 || Math.abs(r.y)>.92 || r.clearance<.25);
    console.log(width+"x"+height,rows.faces.length+" faces",failed);
    assert.equal(failed.length,0,"Both speaking and listening faces have a clear view");
    assert.equal(rows.photos.length,2);
    for(const shot of rows.photos){
      assert(shot.facing>.70 && shot.height>.31,"The driver sees the raised photograph in the insert");
      assert(shot.thumbGap<.024,"Vega's thumb holds the near edge of the phone");
    }
  }
}finally{await browser.close();await server.close();}
