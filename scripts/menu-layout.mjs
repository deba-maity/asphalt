import assert from "node:assert/strict";
import {chromium} from "playwright";
import {createServer} from "vite";

// Mount the real UI independently of the renderer. Layout checks need fonts,
// scrolling and pointer media queries, but no graphics context or game loop.
const server = await createServer({configFile:false,optimizeDeps:{entries:["index.html"]},logLevel:"error",server:{host:"127.0.0.1",port:0,hmr:false,watch:null}});
const fixture = `<meta name="viewport" content="width=device-width,initial-scale=1"><div id="app"></div>
<script type="module">
import "/src/styles.css"; import "/src/menu.css"; import "/src/getaway.css"; import {UI} from "/src/ui.js";
const game = {
  readGamepad(){},clearPreview(){},mountPreview(){},stop(){},courseReady:()=>true,
  warmCourse:()=>Promise.resolve(),warmGrid(){},async start(config){this.config=config},phase:"play",
  qualityChoice:"auto",qualityMode:"battery",reducedMotion:true,audio:{enabled:false,unlock(){}},touch:{}
};
const network = {close(){},players:[{name:"MidnightDriver",vehicle:"Eclipse V8",color:"#44aa88"}],id:"p1",host:"p1",room:"NIGHT"};
window.ui = new UI(document.querySelector("#app"),game,network);
// The real 3D walk-back runs in boarding-contracts. This fixture has no renderer.
window.ui.showBoarding=()=>window.ui.launchGrid();
</script>`;

function layoutProblems() {
  const root = document.querySelector(".pause-overlay, .after-drive") || document.querySelector("#menu-layer .screen");
  const issues = [], lines = [], walker = document.createTreeWalker(root, NodeFilter.SHOW_TEXT);
  if (root.scrollWidth > root.clientWidth + 1) {
    const offenders = [...root.querySelectorAll("*")].filter(el=>el.getBoundingClientRect().right>root.clientWidth+1).slice(0,8);
    issues.push("Horizontal overflow " + root.scrollWidth + " / " + root.clientWidth + " " + offenders.map(el=>el.className || el.tagName).join(", "));
  }
  for (let node=walker.nextNode(); node; node=walker.nextNode()) {
    const el = node.parentElement;
    if (!node.textContent.trim() || el.closest("select,script,svg,.sr-only,[hidden]") || !el.checkVisibility()) continue;
    const range = document.createRange();
    range.selectNodeContents(node);
    for (const rect of range.getClientRects()) {
      if (rect.width > 2 && rect.height > 3) lines.push({el, rect, text:node.textContent.trim()});
    }
  }
  for (let i=0; i<lines.length; i++) for (let j=0; j<i; j++) {
    const a=lines[i], b=lines[j];
    if (a.el === b.el) continue;
    const w=Math.min(a.rect.right,b.rect.right)-Math.max(a.rect.left,b.rect.left);
    const h=Math.min(a.rect.bottom,b.rect.bottom)-Math.max(a.rect.top,b.rect.top);
    if (w>4 && h>4) issues.push([a.text,b.text,Math.round(w),Math.round(h)]);
  }
  return issues;
}

let browser;
try {
  await server.listen();
  const url = server.resolvedUrls.local[0] + "menu-test";
  browser = await chromium.launch({headless:true,args:["--disable-gpu"]});
  for (const [width,height] of [[1280,720],[844,390],[390,844],[320,568],[768,1024]]) {
    const page = await browser.newPage({viewport:{width,height},hasTouch:width<1000,isMobile:width<1000});
    const errors = [];
    page.on("pageerror",e=>errors.push(e.message));
    await page.route(url,route=>route.fulfill({contentType:"text/html",body:fixture}));
    await page.goto(url);
    await page.waitForFunction(()=>window.ui);
    const click = async(action,id) => {
      await page.locator(`[data-action="${action}"]${id ? '[data-id="'+id+'"]' : ""}`).click();
      if(action==="start" && !await page.locator(".grid-walk,.grid-intro").count())await page.locator("#hud").waitFor();
    };
    const check = async label => {
      assert.deepEqual(errors,[],label+" browser errors");
      await page.evaluate(()=>document.fonts.ready);
      assert.deepEqual(await page.evaluate(layoutProblems), [], label+" "+width+"×"+height);
    };
    await check("Home"); await click("modes"); await check("Modes");
    if(width===1280 || width===390){
      await page.evaluate(()=>{window.ui.game.reducedMotion=false});
      await click("choose-mode","sprint");await click("choose-map","coast");await click("start");await click("skip-intro");
      const grid=page.locator(".grid-walk");
      if(width===1280){
        await page.keyboard.down("d");
        await page.waitForFunction(()=>Number(document.querySelector(".grid-walk")?.dataset.x)>.53);
        await page.keyboard.up("d");await page.keyboard.down("w");
        await page.getByRole("button",{name:"Talk to Vega"}).waitFor();await page.keyboard.up("w");
        await page.keyboard.press("e");await page.getByRole("button",{name:/Ride with Vega/}).waitFor();
        await page.getByRole("button",{name:"Step back"}).click();
        await page.waitForFunction(()=>Number(document.querySelector(".grid-walk")?.dataset.z)>7.6);
      }else{
        const box=await page.locator(".walk-stick").boundingBox();
        const x=box.x+box.width/2,y=box.y+box.height/2;
        const touch=await page.context().newCDPSession(page);
        await touch.send("Input.dispatchTouchEvent",{type:"touchStart",touchPoints:[{x,y}]});
        await touch.send("Input.dispatchTouchEvent",{type:"touchMove",touchPoints:[{x,y:y-22}]});
        await page.waitForFunction(()=>Number(document.querySelector(".grid-walk")?.dataset.z)<5.6);
        await touch.send("Input.dispatchTouchEvent",{type:"touchEnd",touchPoints:[]});
        await touch.detach();
      }
      const start=Number(await grid.getAttribute("data-z"));
      await page.getByRole("button",{name:"Walk to Mira"}).click();
      await page.waitForFunction(z=>{
        const grid=document.querySelector(".grid-walk");
        return Number(grid?.dataset.z)<z-.2 && Number(grid?.dataset.z)>2.65 && grid.querySelector(".walk-dialogue").hidden;
      },start);
      await page.getByRole("button",{name:/Ride with Mira/}).click();
      assert.equal(await page.evaluate(()=>window.ui.passenger.id),"mira");
      await page.evaluate(()=>{window.ui.cancelIntro?.();window.ui.cancelIntro=null;window.ui.game.reducedMotion=true;window.ui.showModes()});
    }
    for (const mode of ["race","sprint"]) {
      await click("choose-mode",mode);
      if(mode==="race")await page.locator("#race-laps").selectOption("5");
      await check("Routes");
      await click("choose-map","neon");await check("Race garage");
      if(mode==="race")await page.locator("#pit-vignette").check();
      await click("start");await check("Meet "+mode);
      assert.equal(await page.locator(".walk-person").count(),6);
      await page.locator(".walk-person img").evaluateAll(list=>Promise.all(list.map(img=>img.decode())));
      await page.locator('[data-walk="replay"]').click(); await check("Opening film");
      await click("skip-intro"); await page.getByRole("button",{name:"Walk to Hana"}).click(); await click("confirm-passenger");
      await page.waitForFunction(id=>window.ui.game.config?.mode.id===id && window.ui.game.config.passengerId==="hana",mode);
      assert.equal(await page.evaluate(()=>window.ui.game.config.laps),mode==="race"?5:1);
      if(mode==="race"){
        await page.evaluate(()=>window.ui.updateService(5,{pit:{elapsed:.25},speed:29}));
        assert.equal(await page.locator(".pit-scene").count(),0);
        assert.equal(await page.locator(".pit-clock small").innerText(),"Pulling in");
        await page.evaluate(()=>window.ui.updateService(4.8));
        await page.locator(".pit-scene img").evaluate(image=>image.decode());
        assert.match(await page.locator(".pit-caption p").innerText(),/door won’t latch/);
        await page.evaluate(()=>window.ui.updateService(2.7));
        await page.locator(".pit-scene img").evaluate(image=>image.decode());
        assert.equal(await page.locator(".pit-caption small").innerText(),"Pit crew");
        await page.evaluate(()=>window.ui.updateService(1.0));
        await page.locator(".pit-scene img").evaluate(image=>image.decode());
        assert.match(await page.locator(".pit-scene img").getAttribute("alt"),/kiss/);
        await click("skip-pit-scene");
        assert.equal(await page.locator(".pit-clock strong").innerText(),"1.0 s");
        await page.evaluate(()=>window.ui.updateService(0));
      }
      assert.equal(await page.evaluate(()=>window.ui.game.config.passengerId),"hana");
      const dare = await page.evaluate(async ({mode,width}) => {
        if (mode !== "race") return null;
        const {createCrewDare} = await import("/src/crew-dare.js");
        const d=createCrewDare("hana","race"), ui=window.ui;
        const world={route:Array(100),courseLength:3000,corners:[{distance:1500,label:"TURN LEFT"}]};
        const p={next:50,lap:0,speed:30,courseDistance:1340};
        d.update(p,world,1,1/60);ui.updateDare(d,false);
        const pane=ui.darePanel.getBoundingClientRect();
        if(ui.darePanel.hidden || !ui.darePanel.textContent.includes("0/30 m") || pane.left<0 || pane.right>innerWidth+1 || pane.bottom>innerHeight) throw Error("Dare is not readable on the course");
        for(const control of ui.hud.querySelectorAll(".pause-button,.mini-wrap,.speed-pod,.touch-controls button")){
          const r=control.getBoundingClientRect();
          if(r.width && r.height && pane.left<r.right && pane.right>r.left && pane.top<r.bottom && pane.bottom>r.top)
            throw Error("Dare overlaps "+control.className+" at "+width);
        }
        if(width===1280) {
          d.update({...p,courseDistance:1485,dareDriftStep:18},world,1,1/60);
          d.update({...p,courseDistance:1505,dareDriftStep:17},world,1,1/60);
        } else d.update({...p,courseDistance:1550},world,1,1/60);
        ui.updateDare(d,false);
        return d.result();
      },{mode,width});
      await page.evaluate(dare=>window.ui.result({title:"FIRST PLACE",time:92,mode:"Race",dare,laps:[92],race:{rows:[[28,33,31]]},standings:[
        {me:true,name:"MidnightDriver",time:92,lap:1,passengerId:"hana"},{name:"Apex",time:null,lap:1,passengerId:"mira"},{name:"Nine",time:null,lap:1,passengerId:"jules"},{name:"Jett",time:null,lap:1,passengerId:"noor"},{name:"Reyes",time:null,lap:1,passengerId:"sable"},{name:"LongDriverName",time:null,lap:1,passengerId:"vega"}]}),dare);
      if(mode==="race" && [390,1280].includes(width)) {
        await page.locator(".after-yes").waitFor();
        await page.locator(".after-photo").evaluate(image=>image.decode());await check("Winner invitation");
        assert.match(await page.locator(".after-dialog p").innerText(),/shortcut/);
        await page.getByRole("button",{name:/Go with Hana/}).click();
        await page.waitForSelector('.after-drive[data-shot="key"]');await page.locator(".after-photo").evaluate(image=>image.decode());
        await page.waitForSelector('.after-drive[data-shot="door"]');await page.locator(".after-photo").evaluate(image=>image.decode());
        assert.equal(await page.locator(".after-dialog p").innerText(),dare.line);
        assert.equal(await page.locator(".after-dialog small").innerText(),"Hana");
        await page.locator(".finish-page").waitFor();
      } else await page.getByRole("button",{name:"View results"}).click();
      await page.locator(".sector-sheet summary").click();
      await check("Results with crew offer");
      if(dare)assert.match(await page.locator(".dare-result").innerText(),new RegExp("Dare "+dare.state));
      await click("accept-offer");
      assert.equal(await page.evaluate(()=>window.ui.game.config.passengerId),"vega");
      await page.evaluate(()=>window.ui.showModes());
    }
    await click("choose-mode","sprint");await click("choose-map","dock");await click("start");await click("skip-meet");
    await page.waitForFunction(()=>window.ui.game.config?.map.id==="dock" && !window.ui.game.config.passengerId);
    assert.equal(await page.evaluate(()=>window.ui.game.config.passengerId ?? null),null);
    if(width===1280){
      const coverage=await page.evaluate(async()=>{
        const ui=window.ui,story=ui.getawayStory;
        const g={config:ui.game.config,phase:"countdown",countdown:16.5,getaway:{pickupTime:0,pad:{visible:false}},audio:{enabled:false}};
        story.warmOpening();await story.image.decode();
        const ready=story.image.complete && story.image.naturalWidth>0 && story.root.hidden;
        const image=story.image,source=story.image.src;
        story.update(g,"");const bank=story.coversRoad(g) && story.image===image && story.image.src===source;
        g.countdown=5;story.update(g,"");const departure=story.coversRoad(g);
        g.phase="extraction";g.getaway.pickupTime=3.4;story.update(g,"");await story.image.decode();
        const boarding=story.coversRoad(g);g.getaway.pickupTime=8.9;const takeoff=story.coversRoad(g);story.clear();
        const before=ui.game.config,launch=ui.loadAndStart();
        const loading=!!ui.layer.querySelector(".boot-screen");ui.exitToHome();await launch;
        return [ready,bank,departure,boarding,takeoff,loading,ui.game.config===before];
      });
      assert.deepEqual(coverage,[true,true,false,true,false,true,true],"Only decoded presentation frames cover the road, and leaving the loading screen cancels deployment");
    }
    for(const district of ["neon","coast"]) {
      await page.evaluate(()=>window.ui.showModes());
      await click("choose-mode","escape");await click("choose-map",district);await click("start");
      const covered=await page.evaluate(()=>{
        const ui=window.ui;
        ui.getawayStory.update({phase:"play",getaway:{pickupTime:0,pad:{visible:false}}},"ROADBLOCK · RIGHT OPEN · 180 M");
        const radio=ui.getawayStory.dispatch.getBoundingClientRect();
        if(!radio.width || !radio.height || radio.left<0 || radio.right>innerWidth || radio.bottom>innerHeight)return ["offscreen"];
        const blocked=[...ui.hud.querySelectorAll(".speed-pod,.meter,.mini-wrap,.pause-button,#drive-state,.touch-controls button")].filter(node=>{
          const rect=node.getBoundingClientRect();
          return rect.width && rect.height && radio.left<rect.right && radio.right>rect.left && radio.top<rect.bottom && radio.bottom>rect.top;
        }).map(node=>node.id || node.className);
        ui.getawayStory.clear();
        return blocked;
      });
      assert.deepEqual(covered,[],"Chase radio clears the instruments at "+width+"×"+height+" in "+district);
    }
    for (const [label,method] of [["Garage","showVehicle"],["Settings","showSettings"],["LAN lobby","showLobby"],["Joined LAN lobby","showJoinedLobby"]]) {
      await page.evaluate(method=>window.ui[method](true),method); await check(label);
    }
    await page.evaluate(()=>{window.ui.pagesHosted=true;window.ui.showLobby()}); await check("Pages challenge lobby");
    await page.evaluate(()=>window.ui.pause(true)); await check("Pause");
    assert.deepEqual(errors,[]);
    await page.close();
  }
  const calendar=await browser.newPage();
  const clockURL=server.resolvedUrls.local[0]+"daily-calendar";
  await calendar.clock.install({time:new Date("2026-12-01T23:59:50Z")});
  await calendar.route(clockURL,route=>route.fulfill({contentType:"text/html",body:fixture}));
  await calendar.goto(clockURL);
  await calendar.waitForFunction(()=>window.ui?.offeredDaily?.date==="2026-12-01");
  await calendar.locator(".start-daily").focus();
  await calendar.clock.fastForward(15000);
  assert.equal(await calendar.locator(".start-daily time").getAttribute("datetime"),"2026-12-02");
  assert.equal(await calendar.evaluate(()=>document.activeElement.matches(".start-daily")),true);
  await calendar.close();
  console.log("Menu layouts, Sprint and Race cast, solo skip and crew rematches passed at five viewport sizes");
} finally { await browser?.close(); await server.close(); }
