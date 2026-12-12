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
  const errors=[],images=[];
  page.on("request",r=>{if(/\.webp(?:$|\?)/.test(r.url()))images.push(r.url())});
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
  await page.waitForFunction(()=>window.__nightshift.game.running && !document.querySelector("#hud").hidden);
  const high=await page.evaluate(()=>{
    const {game:g,ui}=window.__nightshift;
    g.phase="play";ui.updateHUD(g.hudState());
    window.retiredCanvas=g.renderer.domElement;
    window.previousDisplay=[new WeakRef(g.renderer),new WeakRef(g.renderer.domElement)];
    return {compact:g.world.lowPower,atlas:g.world.textureProfile,scale:g.renderer.getPixelRatio(),far:g.camera.far,scene:g.scene.children.length};
  });
  assert(!high.compact && high.atlas==="quality" && high.scene>0);
  await page.waitForLoadState("networkidle");
  assert(images.some(url=>url.includes("coast-shops.webp")) && !images.some(url=>url.includes("coast-shops-mobile.webp")),"Manual High uses the original storefronts on a phone");
  await page.getByRole("button",{name:"Pause race"}).tap();
  const original=await page.evaluate(()=>{
    const g=window.__nightshift.game;
    return {clock:g.elapsed,position:g.camera.position.toArray(),rotation:g.camera.quaternion.toArray(),fov:g.camera.fov};
  });
  await click("photo-mode");
  const camera=page.getByRole("dialog",{name:"Photo mode"});
  await camera.getByRole("button",{name:"Front",exact:true}).tap();
  await page.waitForFunction(()=>window.__nightshift.game.camera.fov===49);
  assert.notDeepEqual(await page.evaluate(()=>window.__nightshift.game.camera.position.toArray()),original.position);
  await page.setViewportSize({width:320,height:690});
  await camera.getByRole("button",{name:"Side",exact:true}).tap();
  await page.waitForFunction(()=>{
    const {game:g}=window.__nightshift,{mesh}=g.player;
    if(g.camera.aspect>.5 || !mesh.userData.footprint?.points.length)return false;
    const projected=mesh.position.clone();
    return mesh.userData.footprint.points.every(p=>{
      projected.set(p.x,.5,p.z);mesh.localToWorld(projected);projected.project(g.camera);
      return Math.abs(projected.x)<.99 && projected.z>0 && projected.z<1;
    });
  },null,{timeout:7000});
  await page.setViewportSize({width:844,height:390});
  await camera.getByRole("button",{name:"Front",exact:true}).tap();
  const download=page.waitForEvent("download");
  await camera.getByRole("button",{name:"Save photo"}).tap();
  const shot=await download, parts=[];
  assert.match(shot.suggestedFilename(),/^apex-alibi-coast-.*[.]jpg$/);
  for await(const chunk of await shot.createReadStream())parts.push(chunk);
  const jpeg=Buffer.concat(parts);
  assert.equal(jpeg.readUInt16BE(0),0xffd8);
  const visible=await page.evaluate(async image=>{
    const blob=await fetch("data:image/jpeg;base64,"+image).then(r=>r.blob());
    const bitmap=await createImageBitmap(blob), sample=document.createElement("canvas");
    sample.width=32;sample.height=24;
    const ctx=sample.getContext("2d");ctx.drawImage(bitmap,0,0,32,24);
    const pixels=ctx.getImageData(0,0,32,24).data;
    let lo=255,hi=0;
    for(let i=0;i<pixels.length;i+=4){lo=Math.min(lo,pixels[i]);hi=Math.max(hi,pixels[i]);}
    bitmap.close();return hi-lo;
  },jpeg.toString("base64"));
  assert.ok(visible>32,"Downloaded photo contains the rendered scene");
  await page.keyboard.press("Escape");
  await camera.waitFor({state:"detached"});
  const restored=await page.evaluate(()=>{
    const g=window.__nightshift.game;
    return {clock:g.elapsed,position:g.camera.position.toArray(),rotation:g.camera.quaternion.toArray(),fov:g.camera.fov};
  });
  assert.deepEqual(restored,original);
  assert.equal(await page.evaluate(()=>window.__nightshift.game.paused),true);
  await page.locator(".pause-graphics summary").tap();
  await page.locator("#pause-graphics").selectOption("battery");
  const paused=await page.evaluate(()=>{
    const g=window.__nightshift.game;
    return [g.paused,g.targetFPS,g.world.lowPower,g.renderer.getPixelRatio(),g.camera.far];
  });
  assert(paused[0] && paused[1]===30 && !paused[2] && paused[3]<high.scale && paused[4]<high.far);
  await page.evaluate(()=>{document.querySelector("#speed").textContent="198";document.querySelector("#countdown").textContent="";});
  await click("restart-solo");
  await page.waitForFunction(()=>window.__nightshift.game.running && window.__nightshift.game.world?.lowPower && window.__nightshift.game.world.textureProfile==="battery");
  const compact=await page.evaluate(()=>{
    const g=window.__nightshift.game;
    return {aa:g.renderer.getContext().getContextAttributes().antialias,scale:g.renderer.getPixelRatio()};
  });
  assert.equal(compact.aa,false);
  assert.equal(await page.locator("#speed").textContent(),"000","Before its first frame, the new grid already cleared the previous speed");
  assert.equal(await page.locator("#countdown").textContent(),"3");
  const debuggerSession=await page.context().newCDPSession(page);
  const old=await debuggerSession.send("Runtime.evaluate",{expression:"window.retiredCanvas"});
  const {listeners}=await debuggerSession.send("DOMDebugger.getEventListeners",{objectId:old.result.objectId});
  assert(!listeners.some(l=>l.type.startsWith("webglcontext")),"Changing antialiasing releases the retired canvas handlers");
  await debuggerSession.detach();
  await page.evaluate(()=>{delete window.retiredCanvas;});
  // A studio photo, an in-flight model and the native context-loss callback
  // may still be finishing while the new grid becomes playable.
  await page.waitForLoadState("networkidle");
  const memory=await page.context().newCDPSession(page);
  let freed=false;
  for(let check=0;check<15&&!freed;check++){
    await page.waitForTimeout(190);
    await memory.send("HeapProfiler.collectGarbage");
    freed=await page.evaluate(()=>window.previousDisplay.every(ref=>!ref.deref()));
  }
  await memory.detach();
  assert(freed,"A graphics-profile switch leaves the previous renderer and canvas collectible");

  await page.waitForLoadState("networkidle");
  assert(images.some(url=>url.includes("coast-shops-mobile.webp")),"A compact restart requests its roadside artwork");
  const reaction=await page.evaluate(async()=>{
    const life=window.__nightshift.game.world.streetLife,site=life.sites.find(s=>s.kind==="dog");
    life.update(.4,1,site.focus,150,true,0);
    let dog;
    for(let i=0;i<150;i++){
      dog=life.slots.find(s=>s.site===site && s.role==="dog");
      if(dog?.figure?.head)break;
      await new Promise(resolve=>setTimeout(resolve,75));
    }
    if(!dog?.figure?.head)throw Error("Street dog never loaded its rig");
    life.update(.1,1.1,site.focus,150,true,0);
    let turned=0;
    for(let i=1;i<=24;i++){
      const body=dog.figure.body,angle=body.rotation.y+.83,focus=body.position.clone();
      focus.x+=9*Math.sin(angle);focus.z+=9*Math.cos(angle);
      life.update(.05,1.1+i*.05,focus,150,true,24);
      turned=Math.max(turned,dog.figure.head.quaternion.angleTo(dog.figure.headPose));
    }
    life.update(.6,3,site.focus,150,false,0);
    const neutral=dog.figure.head.quaternion.angleTo(dog.figure.headPose);
    const sample=(focus,start)=>{
      let count=0,previous=dog.lastPose;
      for(let i=0;i<20;i++){
        life.update(.051,start+i*.051,focus,150,true,0);
        if(dog.lastPose!==previous)count++;
        previous=dog.lastPose;
      }
      return count;
    };
    const far=site.focus.clone();far.x+=57;
    return [turned,neutral,sample(far,5),sample(site.focus,7)];
  });
  assert(reaction[0]>.34 && reaction[1]<.001,"A passing car turns the dog's head and reduced motion restores its authored pose");
  assert(reaction[2]>=6 && reaction[2]<reaction[3] && reaction[3]===20,"The phone preserves the near gait and budgets far poses");
  await page.evaluate(()=>{
    const {game:g,ui}=window.__nightshift;g.phase="play";ui.updateHUD(g.hudState());
  });
  await page.getByRole("button",{name:"Pause race"}).tap();await page.locator(".pause-graphics summary").tap();
  await page.locator("#pause-graphics").selectOption("quality");await click("restart-solo");
  await page.waitForFunction(()=>window.__nightshift.game.running && window.__nightshift.game.world?.textureProfile==="quality" && !window.__nightshift.game.world.lowPower);
  const switched=await page.evaluate(()=>{
    const g=window.__nightshift.game;
    const aa=g.renderer.getContext().getContextAttributes().antialias;
    g.automaticQuality="balanced";g.applyQuality("auto");g.phase="play";
    for(let frame=0;frame<1400;frame++)g.updateAdaptiveQuality(65,.070);
    if(g.qualityMode!=="battery" || localStorage.getItem("nightshift-quality")!=="auto")
      throw Error("Sustained frame pressure should lower the session's automatic profile");
    g.automaticQuality="balanced";g.applyQuality("auto");
    g.updateAdaptiveQuality(580,.62);
    if(g.qualityTimer!==0)throw Error("One shader compilation hitch changed the frame budget");
    for(let frame=0;frame<310;frame++)g.updateAdaptiveQuality(450,.5);
    if(g.qualityMode!=="battery")throw Error("Repeated half-second frames left a struggling phone on Balanced");
    g.applyQuality("quality");
    for(let frame=0;frame<1400;frame++)g.updateAdaptiveQuality(65,.070);
    if(g.qualityMode!=="quality")throw Error("Manual High was silently overridden");
    return aa;
  });
  assert.equal(switched,manual[3],"Switching back to High restores the hardware's original multisampling capability");
  await page.close();
  const metered=await browser.newPage({viewport:{width:844,height:390},hasTouch:true,isMobile:true});
  metered.setDefaultTimeout(90000);
  await metered.addInitScript(()=>Object.defineProperty(navigator,"connection",{value:{saveData:true,effectiveType:"3g"}}));
  const requested=[];
  metered.on("pageerror",e=>errors.push(e.message));
  metered.on("request",r=>requested.push(r.url()));
  await metered.goto(origin);
  const tap=(action,id)=>metered.locator('[data-action="'+action+'"]'+(id?'[data-id="'+id+'"]':'')).first().tap();
  await tap("modes");await tap("choose-mode","time");await tap("choose-map","dock");
  await metered.waitForLoadState("networkidle");
  assert(!requested.some(url=>url.includes("dock-compact.json") || url.includes("dock-ground.webp")),
    "Browsing the garage on a metered phone downloaded the district");
  await tap("start");await metered.waitForFunction(()=>window.__nightshift.game.running && window.__nightshift.game.world?.map.id==="dock");
  await metered.waitForLoadState("networkidle");
  assert(requested.some(url=>url.includes("dock-compact.json")) && requested.some(url=>url.includes("dock-ground.webp")),
    "Deploy should fetch the chosen district and ground texture on a metered phone");
  await metered.waitForFunction(()=>window.__nightshift.game.phase==="play");
  const lost=await metered.evaluate(async()=>{
    const g=window.__nightshift.game, canvas=g.renderer.domElement;
    const control=g.renderer.getContext().getExtension("WEBGL_lose_context");
    if (!control) throw Error("Context-loss fixture requires the WebGL test extension");
    window.restoreGraphics=()=>control.restoreContext();
    const notified=new Promise(resolve=>canvas.addEventListener("webglcontextlost",resolve,{once:true}));
    control.loseContext();await notified;
    return {time:g.time,gate:g.player.next};
  });
  await metered.locator(".pause-overlay").waitFor();
  assert(await metered.locator('[data-action="resume"]').isDisabled());
  await metered.keyboard.press("Escape");
  await metered.waitForTimeout(350);
  assert(await metered.evaluate(({time,gate})=>{
    const g=window.__nightshift.game;return g.paused && g.displayLost && g.time===time && g.player.next===gate;
  },lost),"Losing the phone's graphics context should freeze the run");
  await metered.evaluate(()=>window.restoreGraphics());
  await metered.waitForFunction(()=>!window.__nightshift.game.displayLost);
  assert(await metered.locator('[data-action="resume"]').isEnabled());
  await tap("resume");
  await metered.waitForFunction(t=>window.__nightshift.game.time>t+.1,lost.time);
  await metered.close();
  assert.deepEqual(errors,[]);
  console.log("GRAPHICS CONTRACTS PASS",JSON.stringify({manual,high,compact,restoredAntialias:switched,meteredDeploy:true,restoredCheckpoint:lost.gate}));
} finally {await browser?.close();await server.close();}
