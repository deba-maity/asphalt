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
    await page.goto(url);
    async function act(name,key){await page.locator('[data-action="'+name+'"]'+(key?'[data-id="'+key+'"]':'')).first().click();}
    await act("modes");await act("choose-mode","sprint");await act("choose-map","coast");await act("choose-vehicle",car);
    await act("start");
    const film=page.locator('.grid-intro[data-chapter="lineup"] video');
    await film.waitFor();
    await page.waitForFunction(()=>document.querySelector(".grid-intro video")?.currentTime>.15);
    events.push("opening film");
    if(process.env.BAY_PLAY_FILM!=="1")await act("skip-intro");
    const cast=page.locator(".walk-person");
    await cast.first().waitFor();assert.equal(await cast.count(),6);
    await cast.locator("img").evaluateAll(imgs=>Promise.all(imgs.map(i=>i.decode())));
    if(process.env.BAY_CAPTURES){await mkdir("artifacts/bay",{recursive:true});await page.screenshot({path:"artifacts/bay/"+id+"-grid.jpg"});}
    await page.locator('[data-person="'+id+'"]').click();
    await page.getByRole("button",{name:"Ask about the run"}).click();
    await page.waitForFunction(id=>document.querySelector('[data-person="'+id+'"]')?.dataset.expression==="true",id);
    await page.waitForFunction(()=>document.querySelector(".walk-role")?.textContent!=="You");
    await page.waitForFunction(id=>parseFloat(document.querySelector('[data-person="'+id+'"] .walk-expression')?.style.backgroundPositionX)>0,id);
    events.push("crew conversation");
    await act("confirm-passenger");
    const bay=page.locator(".boarding-bay");await bay.waitFor();
    await page.locator(".bay-canvas").waitFor();
    const save=async shot=>{if(process.env.BAY_CAPTURES)await page.screenshot({path:"artifacts/bay/"+id+"-"+shot+".jpg"});};
    await page.waitForTimeout(700);await save("walk");events.push("walk");
    if(width===1024){await page.keyboard.down("ArrowRight");await page.waitForTimeout(700);await page.keyboard.up("ArrowRight");}
    await page.locator(".bay-action").click();await page.locator('.boarding-bay[data-beat="door"]').waitFor();
    events.push("doors");await save("door");
    await page.locator(".bay-action").click();
    await page.locator('.boarding-bay[data-shot="'+(car.startsWith("bike")?"mount":"open")+'"]').waitFor();
    await page.waitForTimeout(330);await save("handle");
    await page.locator('.boarding-bay[data-shot="seated"]').waitFor();await save("seated");
    if(car.startsWith("bike"))await page.locator('.boarding-bay[data-shot="pillion"]').waitFor();
    else{
      await page.locator('.boarding-bay[data-shot="cabin"] .bay-cabin:visible').waitFor();
      assert.match(await page.locator(".bay-cabin").getAttribute("src"),new RegExp("boarded-"+id));
    }
    await save("riding");
    events.push("boarding");
    await page.locator('.grid-intro[data-chapter="flag"]').waitFor();
    assert.match(await page.locator(".grid-passenger").innerText(),new RegExp(id,"i"));
    await act("skip-intro");await page.locator("#hud").waitFor();events.push("flag and grid");
    if(!base)assert.deepEqual(await page.evaluate(()=>{
      const p=window.__nightshift.game.player;return [p.spec.id,p.passengerId,p.mesh.userData.pillion?.visible??false];
    }),[car,id,car.startsWith("bike")]);
    assert.deepEqual(errors,[]);assert.deepEqual(bad,[]);
    console.log("BOARDING PASS",id,car,width+"x"+height,events.join(", "));
    await page.close();
  }
}finally{await browser?.close();await server?.close();}
