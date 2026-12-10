import assert from "node:assert/strict";
import {chromium} from "playwright";
import {createServer} from "vite";

const server=await createServer({logLevel:"error",server:{host:"127.0.0.1",port:0,hmr:false,watch:null}});
await server.listen();
const browser=await chromium.launch({args:process.platform==="win32"?["--use-angle=d3d11"]:[]});
try{
  for(const map of ["neon","mesa"]){
    const page=await browser.newPage();
    await page.goto(server.resolvedUrls.local[0]);
    const action=(name,id="")=>page.locator('[data-action="'+name+'"]'+(id?'[data-id="'+id+'"]':"")).first().click();
    await action("modes");await action("choose-mode","cruise");await action("choose-map",map);await action("start");
    await page.waitForFunction(()=>window.__nightshift.game.phase==="play",null,{timeout:80000});
    const results=await page.evaluate(async()=>{
      const game=window.__nightshift.game,life=game.world.streetLife,site=life.sites.find(s=>s.kind==="pair");
      const {Vector3}=await import("/node_modules/three/build/three.module.js");
      game.phase="pause";
      for(let i=0;i<150;i++){
        life.update(.4,0,site.focus,150,true,0);
        const cast=life.slots.filter(s=>s.site===site);
        if(cast.length===2 && cast.every(s=>s.figure))break;
        await new Promise(resolve=>setTimeout(resolve,80));
      }
      const query=new Vector3(),results=[];
      for(const slot of life.slots.filter(s=>s.site===site)){
        const {body}=slot.figure,shoes=[];
        body.traverse(mesh=>{
          if(!mesh.isSkinnedMesh)return;
          const ids=mesh.geometry.attributes.skinIndex,weights=mesh.geometry.attributes.skinWeight;
          const footBones=mesh.skeleton.bones.map(b=>/Bip01[LR](Foot|Toe)/.test(b.name.replace(/[^a-z0-9]/gi,"")));
          for(let i=0;i<ids.count;i++){
            let foot=0;for(let j=0;j<4;j++)if(footBones[ids.getComponent(i,j)])foot+=weights.getComponent(i,j);
            if(foot>.66)shoes.push({mesh,i});
          }
        });
        let sink=0,hover=0;
        for(let frame=0;frame<460;frame++){
          life.update(.04,frame/30,site.focus,150,true,0);body.updateMatrixWorld(true);
          let floor=Infinity;
          for(const {mesh,i} of shoes){
            mesh.getVertexPosition(i,query);mesh.localToWorld(query);floor=Math.min(floor,query.y-site.y);
          }
          sink=Math.max(sink,-floor);hover=Math.max(hover,floor);
        }
        results.push({model:slot.kind,vertices:shoes.length,sink,hover});
      }
      return results;
    });
    assert.equal(results.length,2);
    for(const row of results){assert(row.vertices>75 && row.sink<.007 && row.hover<.007,JSON.stringify(row));console.log(map,JSON.stringify(row));}
    await page.close();
  }
}finally{await browser.close();await server.close();}
