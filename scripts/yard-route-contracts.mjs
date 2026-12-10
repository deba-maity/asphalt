import assert from "node:assert/strict";
import {chromium} from "playwright";
import {createServer} from "vite";

const server=await createServer({logLevel:"error",server:{port:0,host:"127.0.0.1",hmr:false,watch:null}});
await server.listen();
const browser=await chromium.launch({args:process.platform==="win32"?["--use-angle=d3d11"]:[]});
try{
  const page=await browser.newPage();
  await page.goto(server.resolvedUrls.local[0]);await page.locator('[data-action="garage"]').first().click();
  await page.evaluate(()=>{
    const game=window.__nightshift.game,create=game.createYard.bind(game);
    game.createYard=(...args)=>window.testYard=create(...args);
  });
  await page.locator('[data-action="garage-yard"]').click();
  await page.waitForFunction(()=>window.testYard?.stops?.length===6);
  await page.evaluate(()=>window.testYard.ready);
  const results=await page.evaluate(()=>{
    const {stops,player,move,pathToPerson}=window.testYard,reports=[];
    const starts=[[-3.00266,1.34426],[-4.1,1.85],[-3.46,2.08],[0,6.3]];
    for(const [x,z] of starts)for(const person of stops){
      player.set(x,0,z);const route=pathToPerson(person);let deviation=0;
      for(const [tx,tz] of route){
        const dx=tx-player.x,dz=tz-player.z,n=Math.max(1,Math.ceil(Math.hypot(dx,dz)/.018));
        for(let i=0;i<n;i++)move(dx/n,dz/n,false);
        deviation=Math.max(deviation,Math.hypot(player.x-tx,player.z-tz));
      }
      reports.push({from:[x,z],guest:person.id,deviation,reached:route.length>0 && Math.hypot(player.x-person.x,player.z-person.z)<1.63});
    }
    return reports;
  });
  for(const r of results)assert(r.reached && r.deviation<.028,JSON.stringify(r));
  console.log("Walked",results.length,"garage routes through the player collision code. Maximum deviation",Math.max(...results.map(r=>r.deviation)));
}finally{await browser.close();await server.close();}
