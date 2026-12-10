import assert from "node:assert/strict";
import {chromium} from "playwright";
import {createServer} from "vite";

const server=await createServer({logLevel:"error",server:{host:"127.0.0.1",port:0,watch:null,hmr:false}});
await server.listen();
const browser=await chromium.launch({args:process.platform==="win32"?["--use-angle=d3d11"]:[]});
try{
  for(const map of ["neon","coast","dock","mesa"]){
    const page=await browser.newPage();
    await page.goto(server.resolvedUrls.local[0]);
    const select=(name,id="")=>page.locator('[data-action="'+name+'"]'+(id?'[data-id="'+id+'"]':"")).first().click();
    await select("modes");await select("choose-mode","sprint");await select("choose-map",map);await select("start");
    await page.locator(".street-film .skip-film").first().click();
    await page.waitForFunction(()=>window.__nightshift.game.startGrid?.group.children.some(o=>o.getObjectByProperty("isBone",true)),null,{timeout:80000});
    const result=await page.evaluate(async()=>{
      const {Vector3,Raycaster}=await import("/node_modules/three/build/three.module.js");
      const game=window.__nightshift.game,grid=game.startGrid,actor=grid.group.children.find(o=>o.getObjectByProperty("isBone",true));
      game.phase="pause";
      const replay=Object.create(game);
      const ray=new Raycaster(),p=new Vector3(),down=new Vector3(0,-1,0);let maxGradeGap=0;
      let last,backward=0,minimum=1,turnRate=0,walked=0,frames=0;
      for(let i=0;i<=174;i++){
        const time=-3+i/30;replay.phase=time<0?"countdown":"play";replay.countdown=-time;replay.time=time+3;replay.elapsed=Math.max(0,time);
        grid.update(replay);
        const {x,z}=actor.position,yaw=actor.rotation.y;
        actor.getWorldPosition(p);const ground=p.y;p.y+=2;ray.set(p,down);
        const hit=ray.intersectObjects(game.world.gridPavement,false)[0];if(hit)maxGradeGap=Math.max(maxGradeGap,Math.abs(hit.point.y-ground));
        if(last){
          const dx=x-last.x,dz=z-last.z,d=Math.hypot(dx,dz);
          const ang=Math.atan2(Math.sin(yaw-last.yaw),Math.cos(yaw-last.yaw));
          if(d>.006){
            const facing=(dx*Math.sin(yaw)+dz*Math.cos(yaw))/d;
            minimum=Math.min(minimum,facing);if(facing<0)backward++;frames++;walked+=d;
          }
          turnRate=Math.max(turnRate,Math.abs(ang)*30);
        }
        last={x,z,yaw};
      }
      return {backward,minimum,turnRate,walked,frames,maxGradeGap};
    });
    console.log(map,JSON.stringify(result));
    assert(result.walked>1.9 && result.frames>26 && result.minimum>.53 && result.backward===0 && result.turnRate<4 && result.maxGradeGap<.022,JSON.stringify(result));
    await page.close();
  }
}finally{await browser.close();await server.close();}
