import assert from "node:assert/strict";
import {chromium} from "playwright";
import {createServer} from "vite";

const base=process.env.TEST_BASE_URL;
const server=base?null:await createServer({logLevel:"error",server:{host:"127.0.0.1",port:0,hmr:false,watch:null}});
let browser;
try {
  if(server)await server.listen();
  const url=base||server.resolvedUrls.local[0];
  const args=process.platform==="win32"?["--use-angle=d3d11"]:["--use-angle=swiftshader","--enable-unsafe-swiftshader"];
  browser=await chromium.launch({headless:true,args});
  for(const [mode,person,phone] of [["race","mira",false],["race","hana",false],["sprint","solo",true]]){
    const page=await browser.newPage({viewport:phone?{width:390,height:844}:{width:1024,height:640},hasTouch:phone});
    page.setDefaultTimeout(90000);
    const errors=[],movies=[],voices=[];
    page.on("pageerror",err=>errors.push(err.message));
    page.on("request",r=>{
      const name=new URL(r.url()).pathname;
      if(r.resourceType()==="media" && /\.(webm|mp4)$/.test(name))movies.push(name);
      if(r.resourceType()==="media" && /yard-brief|driver-question|driver-stakes|-stakes/.test(name))voices.push(name);
    });
    await page.goto(url);
    const act=(name,id)=>page.locator('[data-action="'+name+'"]'+(id?'[data-id="'+id+'"]':'')).first().click();
    await act("modes");await act("choose-mode",mode);await act("choose-map","neon");
    assert.equal(await page.locator("#co-driver").count(),0);
    await act("start");
    const meet=page.locator(".street-film[data-render=live]");
    await meet.locator("canvas:visible").waitFor();
    assert.equal(await meet.locator("video").count(),0);
    if(person==="hana"){
      await page.keyboard.down("KeyW");await page.locator('.street-film[data-shot="pub"]').waitFor();await page.keyboard.up("KeyW");
      await page.waitForTimeout(2200);
      assert.equal(await meet.getAttribute("data-shot"),"pub","Releasing movement leaves the driver free to pick a partner");
      async function approach(name){
        await meet.getByRole("button",{name:"Find crew"}).click();
        await meet.getByRole("button",{name,exact:true}).click();
        await meet.locator('.pub-controls[data-person="'+name.toLowerCase()+'"]').waitFor();
      }
      await approach("Vega");await meet.locator('[data-reply="night"]').click();
      await page.waitForFunction(()=>document.querySelector(".film-caption")?.textContent.includes("Driver · What brought you"));
      await page.waitForFunction(()=>document.querySelector(".film-caption")?.textContent.includes("Vega · That green car"));
      await meet.locator('[data-reply="later"]').click();
      await page.waitForFunction(()=>!document.querySelector(".pub-controls").dataset.person);
      await approach("Hana");await meet.locator('[data-reply="route"]').click();
      await page.waitForFunction(()=>document.querySelector(".film-caption")?.textContent.includes("What’s your call"));
      await page.waitForFunction(()=>document.querySelector(".film-caption")?.textContent.includes("amber boards"));
      await meet.locator('[data-reply="invite"]').click();
    }
    if(person==="mira"){
      await meet.getByRole("button",{name:"Find crew"}).click();
      await meet.getByRole("button",{name:"Mira",exact:true}).click();
      await meet.locator('.pub-controls[data-person="mira"] [data-reply="invite"]').click();
      await page.waitForFunction(()=>document.querySelector(".film-caption")?.textContent.includes("So what happens if we win?"));
    }
    if(person==="mira")await page.waitForFunction(()=>document.querySelector(".film-caption")?.textContent.includes("take me to the Marlow"));
    if(person==="solo")await meet.getByRole("button",{name:/Walk to (car|bike)/}).click();
    if(person==="hana")await page.waitForFunction(()=>document.querySelector(".film-caption")?.textContent.includes("So what happens if we win?"));
    if(person==="hana")await page.waitForFunction(()=>localStorage.getItem("nightshift-co-driver")==="hana" && document.querySelector(".pub-controls")?.hidden===false);
    await page.locator('.street-film[data-shot="boarding"]').waitFor();
    await page.locator('#hud[data-grid-start] #countdown.visible').waitFor();
    assert.equal(await page.locator('.street-film').count(),0);
    if(person==='hana')assert.equal(await page.evaluate(()=>localStorage.getItem('nightshift-co-driver')),'hana');
    await page.locator("#hud").waitFor();
    await page.waitForFunction(()=>document.querySelector("#countdown")?.textContent==="");
    if(!base){
      const grid=await page.evaluate(()=>{const g=window.__nightshift.game;return {cars:g.actors.length,location:g.startGrid.group.position.distanceTo(g.world.finishLine),people:g.startGrid.group.children[0].children.reduce((n,m)=>n+(m.count??0),0),passenger:g.player.passengerId};});
      assert(grid.cars>=2 && grid.people>=50 && grid.location<.01);assert.equal(grid.passenger,person==="solo"?null:person);
    }
    assert.deepEqual(movies,[]);assert.deepEqual(errors,[]);
    if(person==="solo")assert.deepEqual(voices,[]);
    else assert(voices.some(name=>name.includes(person+"-stakes")) && voices.some(name=>name.includes("driver-stakes")),"Both characters play their spoken lines");
    console.log(mode,person,"live start passed");
    await page.close();
  }
}finally{
  await browser?.close();await server?.close();
}
