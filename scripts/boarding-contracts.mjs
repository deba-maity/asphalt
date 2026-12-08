import assert from "node:assert/strict";
import {mkdir} from "node:fs/promises";
import {chromium,firefox,webkit} from "playwright";
import {createServer} from "vite";

const base=process.env.TEST_BASE_URL;
const server=base?null:await createServer({logLevel:"error",server:{host:"127.0.0.1",port:0,hmr:false,watch:null}});
let browser;
try{
  if(server)await server.listen();
  const url=base || server.resolvedUrls.local[0];
  const engine={chromium,firefox,webkit}[process.env.TEST_ENGINE || "chromium"];
  browser=await engine.launch({headless:true,...(engine===chromium?{args:["--mute-audio"]}:{})});
  const configs=[["car3","sable",1024,610],["bike0","noor",390,844],["car7","hana",844,390],
    ["car0","mira",1280,720],["heavy0","vega",320,640],["monster0","jules",1024,768]];
  const offset=Number(process.env.BAY_OFFSET || 0);
  for(const [car,id,width,height] of configs.slice(offset,offset+Number(process.env.BAY_CASES || configs.length))){
    const page=await browser.newPage({viewport:{width,height},hasTouch:width<1000});
    page.setDefaultTimeout(65000);
    const errors=[],bad=[],events=[];
    page.on("pageerror",e=>errors.push(e.message));page.on("console",m=>{if(m.type()==="error")errors.push(m.text());});
    page.on("response",r=>{if(r.status()>=400)bad.push([r.status(),r.url()]);});
    await page.addInitScript(car=>{
      const prefix="lets-race-baby.career.v1.",driver="boarding-fixture";
      localStorage.setItem(prefix+"guest",driver);
      localStorage.setItem(prefix+"save."+driver,JSON.stringify({owned:[car],vehicle:car}));
    },car);
    await page.goto(url);
    async function act(name,key){await page.locator('[data-action="'+name+'"]'+(key?'[data-id="'+key+'"]':'')).first().click();}
    await act("garage");await act("garage-yard");
    const opening=page.locator(".yard-opening .skip-film");
    if(await opening.isVisible())await opening.click();
    await page.locator(".yard-map-button").click();
    assert.equal(await page.locator(".yard-map [data-person]").count(),6);
    await page.locator('[data-person="'+id+'"]').click();
    await page.locator(".yard-brief").click();
    await page.waitForFunction(id=>document.querySelector(".yard-voice-film")?.currentSrc.includes(id+"-brief"),id);
    await act("confirm-passenger");events.push("crew conversation");
    const bay=page.locator(".boarding-bay");
    await bay.waitFor();await page.locator(".bay-canvas").waitFor();
    const save=async shot=>{if(process.env.BAY_CAPTURES){await mkdir("artifacts/bay",{recursive:true});await page.screenshot({path:"artifacts/bay/"+id+"-"+shot+".jpg"});}};
    await save("walk");events.push("walk");
    await page.locator('.boarding-bay[data-beat="board"]').waitFor();await save("boarding");events.push("boarding");
    await page.locator('[data-action="garage-race-setup"]').waitFor();
    await act("garage-race-setup");await act("choose-map","coast");
    assert.equal(await page.locator("#co-driver").inputValue(),id);
    await act("start");await page.locator(".street-film .skip-film").click();await page.locator("#hud").waitFor();
    if(!base)assert.deepEqual(await page.evaluate(()=>{
      const p=window.__nightshift.game.player;return [p.spec.id,p.passengerId,p.mesh.userData.pillion?.visible??false];
    }),[car,id,car.startsWith("bike")]);
    assert.deepEqual(errors,[]);assert.deepEqual(bad,[]);
    console.log("BOARDING PASS",id,car,width+"x"+height,events.join(", "));
    await page.close();
  }
}finally{await browser?.close();await server?.close();}
