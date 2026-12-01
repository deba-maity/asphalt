import assert from "node:assert/strict";
import {chromium} from "playwright";
import {createServer} from "vite";

const server=await createServer({logLevel:"error",server:{host:"127.0.0.1",port:0,hmr:false,watch:null}});
let browser;
try {
  await server.listen();
  browser=await chromium.launch({headless:true});
  const origin=server.resolvedUrls.local[0];
  const page=await browser.newPage({viewport:{width:844,height:390},deviceScaleFactor:2,isMobile:true,hasTouch:true});
  page.setDefaultTimeout(90000);
  await page.addInitScript(()=>{
    Object.defineProperty(navigator,"hardwareConcurrency",{get:()=>4});
    Object.defineProperty(navigator,"deviceMemory",{get:()=>2});
  });
  const errors=[];
  page.on("pageerror",error=>errors.push(error.message));
  await page.goto(origin);
  await page.waitForFunction(()=>window.__nightshift);
  const click=(action,id)=>page.locator('[data-action="'+action+'"]'+(id?'[data-id="'+id+'"]':'')).first().tap();
  await page.evaluate(()=>{
    const g=window.__nightshift.game;
    if (g.qualityChoice!=="auto" || g.qualityMode!=="battery" || localStorage.getItem("nightshift-quality")!==null)
      throw Error("Fresh low-memory phone did not receive automatic compact graphics");
    g.frame=()=>{};
  });
  await page.getByRole("button",{name:/settings/i}).tap();
  const profile=page.locator("#quality-mode");
  assert.equal(await profile.inputValue(),"auto");
  await profile.selectOption("quality");
  await page.reload();await page.waitForFunction(()=>window.__nightshift);
  const manual=await page.evaluate(()=>{
    const g=window.__nightshift.game;
    g.audio.setEnabled(false);g.frame=()=>{};
    return [g.qualityChoice,g.qualityMode,g.targetFPS,g.renderer.getContext().getContextAttributes().antialias];
  });
  assert.deepEqual(manual.slice(0,3),["quality","quality",60]);
  await click("modes");await click("choose-mode","time");await click("choose-map","coast");await click("start");
  await page.waitForFunction(()=>window.__nightshift.game.world);
  const high=await page.evaluate(()=>{
    const {game:g,ui}=window.__nightshift;
    g.phase="play";ui.updateHUD(g.hudState());
    return {compact:g.world.lowPower,atlas:g.world.textureProfile,scale:g.renderer.getPixelRatio(),far:g.camera.far,scene:g.scene.children.length};
  });
  assert(!high.compact && high.atlas==="quality" && high.scene>0);
  await page.getByRole("button",{name:"Pause race"}).tap();
  await page.locator(".pause-graphics summary").tap();
  await page.locator("#pause-graphics").selectOption("battery");
  const paused=await page.evaluate(()=>{
    const g=window.__nightshift.game;
    return [g.paused,g.targetFPS,g.world.lowPower,g.renderer.getPixelRatio(),g.camera.far];
  });
  assert(paused[0] && paused[1]===30 && !paused[2] && paused[3]<high.scale && paused[4]<high.far);
  await click("restart-solo");
  await page.waitForFunction(()=>window.__nightshift.game.world?.lowPower && window.__nightshift.game.world.textureProfile==="battery");
  const compact=await page.evaluate(()=>{
    const g=window.__nightshift.game;
    return {aa:g.renderer.getContext().getContextAttributes().antialias,scale:g.renderer.getPixelRatio()};
  });
  assert.equal(compact.aa,false);
  await page.evaluate(()=>{
    const {game:g,ui}=window.__nightshift;g.phase="play";ui.updateHUD(g.hudState());
  });
  await page.getByRole("button",{name:"Pause race"}).tap();await page.locator(".pause-graphics summary").tap();
  await page.locator("#pause-graphics").selectOption("quality");await click("restart-solo");
  await page.waitForFunction(()=>window.__nightshift.game.world?.textureProfile==="quality" && !window.__nightshift.game.world.lowPower);
  const switched=await page.evaluate(()=>{
    const g=window.__nightshift.game;
    const aa=g.renderer.getContext().getContextAttributes().antialias;
    g.automaticQuality="balanced";g.applyQuality("auto");g.phase="play";
    for(let frame=0;frame<1400;frame++)g.updateAdaptiveQuality(65,.070);
    if(g.qualityMode!=="battery" || localStorage.getItem("nightshift-quality")!=="auto")
      throw Error("Sustained frame pressure should lower the session's automatic profile");
    g.applyQuality("quality");
    for(let frame=0;frame<1400;frame++)g.updateAdaptiveQuality(65,.070);
    if(g.qualityMode!=="quality")throw Error("Manual High was silently overridden");
    return aa;
  });
  assert.equal(switched,manual[3],"Switching back to High restores the hardware's original multisampling capability");
  assert.deepEqual(errors,[]);
  console.log("GRAPHICS CONTRACTS PASS",JSON.stringify({manual,high,compact,restoredAntialias:switched}));
} finally {await browser?.close();await server.close();}
