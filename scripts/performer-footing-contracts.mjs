import assert from "node:assert/strict";
import {chromium} from "playwright";
import {createServer} from "vite";

const server=await createServer({logLevel:"error",server:{host:"127.0.0.1",port:0,watch:null,hmr:false}});
await server.listen();
const browser=await chromium.launch({args:process.platform==="win32"?["--use-angle=d3d11"]:[]});
try{
  const page=await browser.newPage();
  await page.goto(new URL("scripts/getaway-stage.html",server.resolvedUrls.local[0]).href);
  await page.waitForFunction(()=>!!window.movieFrame);
  const results=await page.evaluate(async()=>{
    const {Vector3,Group}=await import("/node_modules/three/build/three.module.js");
    const {getawayPerformer}=await import("/src/getaway-cast.js");
    const {rescue,courier,lookout,bag}=await import("/scripts/getaway-stage.js");
    const p=new Vector3(),q=new Vector3(),bagLast=new Vector3();
    const support=[0,0,0,0],cabin=[0,0,0,0];let joined=0,bagJump=0;
    for(let frame=0;frame<363;frame++){
      const t=frame/60;rescue(t);
      for(const [i,actor] of [lookout,courier].entries())for(const [j,side] of ["L","R"].entries()){
        actor.bones["Bip01"+side+"Foot"].getWorldPosition(p);
        if(p.y>.40 && p.y<.47 && p.z>.39 && p.z<.87)support[i*2+j]++;
        if(p.y>1.005 && p.y<1.085 && p.z<0)cabin[i*2+j]++;
      }
      lookout.bones.Bip01RFinger21.getWorldPosition(p);courier.bones.Bip01LFinger21.getWorldPosition(q);
      if(t>4.2 && t<5.1 && p.distanceTo(q)<.042)joined++;
      if(frame>0)bagJump=Math.max(bagJump,bag.position.distanceTo(bagLast));bagLast.copy(bag.position);
    }
    const ground=[];
    for(const role of ["courier","officer","jules"]){
      const actor=await getawayPerformer(role),scene=new Group();scene.add(actor.root);
      const feet=["L","R"].map(side=>{
        const ankle=actor.bones["Bip01"+side+"Foot"];ankle.getWorldPosition(p);p.y=0;
        const heel=ankle.worldToLocal(p.clone().add(new Vector3(0,0,-.058)));
        const ball=ankle.worldToLocal(p.clone().add(new Vector3(0,0,.085)));
        return {ankle,heel,ball};
      });
      for(const [sx,sz] of [[0,0],[.16,-.13],[-.12,.21]]){
        let sink=0,contactFrames=0;
        actor.root.position.set(0,0,0);actor.root.rotation.y=0;actor.pose(-5,0,0);
        for(let i=0;i<300;i++){
          const t=i/60,yaw=.44*Math.sin(t*.9),pace=1.35;
          const pos=actor.root.position;pos.x+=Math.sin(yaw)*pace/60;pos.z+=Math.cos(yaw)*pace/60;
          pos.y=pos.x*sx+pos.z*sz;actor.root.rotation.y=yaw;actor.pose(t,t*pace,pace,{gradeX:sx,gradeZ:sz});
          if(i<30)continue;
          let floor=Infinity;
          for(const f of feet)for(const mark of [f.heel,f.ball]){
            f.ankle.localToWorld(p.copy(mark));floor=Math.min(floor,p.y-p.x*sx-p.z*sz);
          }
          sink=Math.max(sink,-floor);if(Math.abs(floor)<.018)contactFrames++;
        }
        ground.push({role,sx,sz,sink,contactFrames});
      }
      actor.dispose();
    }
    return {support,cabin,joined,bagJump,ground};
  });
  assert(results.support.every(n=>n>18) && results.cabin.every(n=>n>22),"Every boot must load the skid and then the cabin floor");
  assert(results.joined>=32 && results.bagJump<.09,"Crew must stay in contact through the lift with the holdall");
  for(const row of results.ground)assert(row.sink<.019 && row.contactFrames>=230,JSON.stringify(row));
  console.log(JSON.stringify(results));
}finally{await browser.close();await server.close();}
