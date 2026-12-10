import assert from "node:assert/strict";
import {chromium,firefox,webkit} from "playwright";
import {createServer} from "vite";

const server=await createServer({logLevel:"error",server:{port:0,host:"127.0.0.1",hmr:false,watch:null}});
await server.listen();
const engine={chromium,firefox,webkit}[process.env.TEST_ENGINE||"chromium"];
const browser=await engine.launch(engine===chromium && process.platform==="win32"?{args:["--use-angle=d3d11"]}:{});
try{
  const page=await browser.newPage({viewport:{width:950,height:590}}),errors=[];
  page.setDefaultTimeout(60000);page.on("pageerror",e=>errors.push(e.message));
  await page.addInitScript(()=>{
    const pad=window.pubPad={index:1,axes:[0,0,0,0],buttons:Array.from({length:17},()=>({pressed:false,value:0}))};
    window.pubReads=0;Object.defineProperty(navigator,"getGamepads",{value:()=>{window.pubReads++;return [null,pad];}});
  });
  await page.goto(server.resolvedUrls.local[0]);
  const press=id=>page.evaluate(async id=>{
    const frame=()=>new Promise(requestAnimationFrame),button=window.pubPad.buttons[id],prev=window.pubReads;
    button.value=1;button.pressed=true;for(let n=0;n<14 && window.pubReads<=prev+1;n++)await frame();
    if(window.pubReads===prev)throw Error("Gamepad was disconnected");
    button.pressed=false;button.value=0;await frame();await frame();
  },id);
  const act=(name,id)=>page.locator('[data-action="'+name+'"]'+(id?'[data-id="'+id+'"]':"")).first().click();
  await act("modes");await act("choose-mode","sprint");await act("choose-map","neon");await act("start");
  await page.locator(".film-explore").waitFor();await press(2);
  const panel=page.locator(".pub-controls");await panel.waitFor({state:"visible"});
  await page.evaluate(()=>{window.pubPad.axes[0]=.72;});await page.waitForTimeout(1100);
  await page.evaluate(()=>{window.pubPad.axes[0]=0;});await press(2);
  await panel.locator(".pub-names:visible").waitFor();
  const focused=()=>page.evaluate(()=>document.activeElement.textContent.trim().toLowerCase());
  const first=await focused();await press(15);const second=await focused();assert.notEqual(first,second);
  await press(0);await page.waitForFunction(id=>document.querySelector(".pub-controls")?.dataset.person===id,second);
  await press(1);await page.waitForFunction(()=>document.querySelector(".pub-controls")?.dataset.person==="");
  await press(0);await page.waitForFunction(id=>document.querySelector(".pub-controls")?.dataset.person===id,second);
  const choices=panel.locator(".pub-choices:visible");await choices.waitFor();
  for(const direction of [15,15,13,15,13,14]){
    if(await focused()==="so what happens if we win?")break;
    await press(direction);
  }
  assert.equal(await focused(),"so what happens if we win?");
  await press(0);await page.waitForFunction(id=>localStorage.getItem("nightshift-co-driver")===id,second);
  await page.locator('.street-film[data-shot="boarding"]').waitFor();
  await page.waitForFunction(()=>window.__nightshift.game.phase==="play",null,{timeout:90000});
  assert.equal(await page.evaluate(()=>window.__nightshift.game.player.passengerId),second);
  assert.deepEqual(errors,[]);console.log("Gamepad entered the pub, walked, chose two-way dialogue, and boarded with "+second+".");
}finally{await browser.close();await server.close();}
