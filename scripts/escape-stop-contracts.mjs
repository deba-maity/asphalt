import assert from "node:assert/strict";
import {mkdir} from "node:fs/promises";
import {chromium} from "playwright";
import {createServer} from "vite";

const district=process.argv[2]||"neon";
const server=await createServer({logLevel:"error",server:{host:"127.0.0.1",port:0,hmr:false,watch:null}});
let browser;
try{
  await server.listen();
  browser=await chromium.launch({headless:true,channel:process.env.TEST_BROWSER_CHANNEL||undefined,
    args:process.env.TEST_BROWSER_CHANNEL==="msedge"?["--use-angle=d3d11","--mute-audio"]:["--use-angle=swiftshader","--enable-unsafe-swiftshader","--mute-audio"]});
  const page=await browser.newPage({viewport:{width:1120,height:660}});
  const errors=[];page.on("pageerror",e=>errors.push(e.message));
  await page.goto(server.resolvedUrls.local[0]);
  await page.waitForFunction(()=>window.__nightshift);
  await page.evaluate(()=>{
    const {game:g}=window.__nightshift;g.frame=()=>{};g.mountPreview=()=>{};g.clearPreview();
    g.callbacks.awaitingFilm=()=>false;
  });
  const action=(a,id)=>page.locator('[data-action="'+a+'"]'+(id?'[data-id="'+id+'"]':'')).first().click();
  async function launch(){
    await action("modes");await action("choose-mode","escape");await action("choose-map",district);await action("start");
    await page.waitForFunction(()=>window.__nightshift.game.running);
    assert.equal(await page.evaluate(()=>window.__nightshift.game.config.map.id),district);
    await page.evaluate(async()=>{
      const {game:g}=window.__nightshift;await g.getaway.arrest.ready;g.skipGetawayScene();
      while(g.phase==="countdown")g.simulate(1/60);
    });
  }
  async function shot(name){
    if(!process.env.FILM_PROOF)return;
    await mkdir(process.env.FILM_PROOF,{recursive:true});await page.screenshot({path:process.env.FILM_PROOF+"/"+name+".jpg",type:"jpeg",quality:88});
  }
  await launch();
  const parked=await page.evaluate(()=>{
    const {game:g}=window.__nightshift;
    const modes=new Set();let minHp=100,contain=false;
    for(let i=0;i<16*60 && g.phase==="play";i++){
      g.simulate(1/60);
      for(const a of g.actors)if(a.police)modes.add(a.patrolPlan?.mode);
      contain ||= g.getaway.custodyTime>0;
      minHp=Math.min(minHp,g.player.health);
    }
    if(g.phase!=="arrest")throw Error("No automatic arrest");
    const stamp=g.elapsed;
    while(g.getaway.arrest.time<1.3)g.simulate(1/60);
    const opened=g.getaway.arrest.units.some(a=>["Driver door hinge","Passenger door hinge"].some(n=>Math.abs(a.mesh.getObjectByName(n)?.rotation.y)>.3));
    const arrest=g.getaway.arrest,last=arrest.officers.map(a=>a.root.rotation.y);
    let biggestTurn=0;
    while(arrest.time<3.9){
      g.simulate(1/60);
      for(const [i,a] of arrest.officers.entries()){
        const yaw=a.root.rotation.y;
        if(arrest.time>1.72 && a.root.visible)biggestTurn=Math.max(biggestTurn,Math.abs(Math.atan2(Math.sin(yaw-last[i]),Math.cos(yaw-last[i]))));
        last[i]=yaw;
      }
    }
    const officers=g.getaway.arrest.officers.filter(a=>a.root.visible);
    g.updateCamera(1/60);g.callbacks.hud(g.hudState());g.renderer.render(g.scene,g.camera);
    return {elapsed:+stamp.toFixed(2),opened,officers:officers.length,biggestTurn,roles:officers.map(a=>a.role),contain,plan:modes.has("contain"),minHp,said:g.getaway.arrest.spoken};
  });
  assert(parked.elapsed>=3.5 && parked.elapsed<=11);assert(parked.opened && parked.contain && parked.plan && parked.said && parked.officers>=1);
  assert(parked.biggestTurn<.21,"Officers turn through the corner on foot");
  assert.equal(new Set(parked.roles).size,parked.officers);
  await shot("parked-arrest");
  await page.evaluate(()=>{const g=window.__nightshift.game;while(g.phase==="arrest")g.simulate(1/60);});
  assert.equal(await page.locator(".result h1").innerText(),"BUSTED");await action("home");

  await launch();
  const shoulder=await page.evaluate(()=>{
    const {game:g}=window.__nightshift;
    const ch=g.getaway,arrest=ch.arrest,p=g.player;
    let unit=g.actors.find(a=>a.police);
    if(!unit){g.spawnAI(0,"police");unit=g.actors.find(a=>a.police);}
    const place=unit.mesh.position.clone().set(16,0,-4);
    unit.mesh.localToWorld(place);p.mesh.position.copy(place);
    p.mesh.position.y=unit.mesh.position.y;p.surfaceY=unit.surfaceY;p.speed=0;
    for(const other of g.actors)if(other.police && other!==unit)other.disabledFor=150;
    unit.speed=0;unit.hasVisual=true;unit.patrolPlan={mode:"contain"};
    const tick=()=>{g.time+=1/60;return ch.checkCapture(g,1/60);};
    const begin=()=>{for(let i=0;i<120 && !arrest.onFoot;i++)tick();if(!arrest.onFoot)throw Error("No shoulder approach");};
    // Someone on the overpass cannot box in a driver underneath it.
    p.mesh.position.y+=5;
    for(let i=0;i<70;i++)tick();
    const otherDeck=!!arrest.onFoot;
    p.mesh.position.y=place.y;begin();
    const start=unit.mesh.position.clone();
    for(let i=0;i<270;i++)tick();
    const tookSteps=arrest.officers[0].footfall.count;
    const feetOnStreet=arrest.officers[0].root.visible;
    p.speed=10;p.mesh.position.x+=11;
    for(let i=0;i<480 && arrest.onFoot;i++)tick();
    const free=g.phase==="play" && !arrest.onFoot && !unit.parkedForArrest && !unit.mesh.getObjectByName("Driver door hinge");
    p.speed=0;p.mesh.position.copy(place);begin();
    let before=arrest.officers[0].root.position.clone(),last=before.clone(),frameJump=0;
    for(let i=0;i<23*60 && g.phase==="play";i++){
      tick();const who=arrest.officers[0].root;
      if(arrest.time>1.75 && who.visible)frameJump=Math.max(frameJump,last.distanceTo(who.position));
      last.copy(who.position);
    }
    const contact=arrest.officers[0].root.position.distanceTo(p.mesh.position);
    const reached=g.phase==="arrest" && !arrest.onFoot;
    const stationary=unit.mesh.position.distanceTo(start);
    const second=arrest.time;arrest.step(g,1/60);
    const pop=last.distanceTo(arrest.officers[0].root.position);
    return {otherDeck,tookSteps,feetOnStreet,free,reached,contact,stationary,frameJump,pop,second};
  });
  assert(!shoulder.otherDeck && shoulder.free && shoulder.reached && shoulder.feetOnStreet,JSON.stringify(shoulder));
  assert(shoulder.tookSteps>=2 && shoulder.contact<3.3 && shoulder.pop<.03 && shoulder.frameJump<.09 && shoulder.stationary<.001,JSON.stringify(shoulder));
  await page.evaluate(()=>{const g=window.__nightshift.game;while(g.phase==="arrest")g.simulate(1/60);});
  await action("home");

  await launch();
  const air=await page.evaluate(async()=>{
    const {game:g}=window.__nightshift,ch=g.getaway,p=g.player,w=g.world;
    // Isolate the airborne opponent from the separately tested ground arrest.
    const {courseStation,underCover}=await import("/src/pursuit-course.js");
    const at=w.sampleDistances.find(s=>!underCover(w,courseStation(w,s),s));const pos=courseStation(w,at);
    p.courseDistance=at;p.roadBranch=null;p.speed=0;p.mesh.position.set(pos.x,pos.y,pos.z);p.mesh.rotation.y=Math.atan2(-pos.fx,-pos.fz);p.surfaceY=pos.y;
    const hp=[],warnings=[],tracers=[];let before=0;
    for(let i=0;i<40*60 && ch.airHits<2;i++){
      g.elapsed+=1/60;g.time+=1/60;ch.airAt(g,1/60);
      if(ch.target && !warnings.includes(ch.bursts))warnings.push(ch.bursts);
      if(ch.lines.visible && !tracers.includes(ch.bursts))tracers.push(ch.bursts);
      if(ch.airHits!==before){
        before=ch.airHits;hp.push(p.health);
        if(before===1){
          g.cameraReady=false;g.updateCamera(1/60);g.callbacks.hud(g.hudState());g.renderer.render(g.scene,g.camera);
          window.airFraming=ch.patrol.group.getWorldPosition(p.mesh.position.clone()).project(g.camera).toArray();
          const canvas=g.renderer.domElement;window.firstAirHit=canvas.toDataURL("image/jpeg",.86);
        }
      }
    }
    ch.checkCapture(g,1/60);
    if(g.phase!=="downed")throw Error("The second confirmed hit did not end the escape");
    g.updateCamera(1/60);g.callbacks.hud(g.hudState());g.renderer.render(g.scene,g.camera);
    return {hp,warnings:warnings.length,tracers:tracers.length,inFrame:window.airFraming.slice(0,2).every(axis=>Math.abs(axis)<.92),elapsed:+g.elapsed.toFixed(2)};
  });
  assert.deepEqual(air.hp,[1,0]);assert(air.warnings>=2 && air.tracers>=2 && air.inFrame);
  if(process.env.FILM_PROOF){
    const {writeFile}=await import("node:fs/promises");
    console.log("Helicopter position on screen",await page.evaluate(()=>window.airFraming));
    const image=await page.evaluate(()=>window.firstAirHit);
    await writeFile(process.env.FILM_PROOF+"/first-air-hit.jpg",Buffer.from(image.split(",")[1],"base64"));
  }
  await shot("air-patrol-ending");await page.evaluate(()=>{const g=window.__nightshift.game;while(g.phase==="downed")g.simulate(1/60);});
  assert.equal(await page.locator(".result h1").innerText(),"WASTED");assert.deepEqual(errors,[]);
  console.log(JSON.stringify({district,parked,shoulder,air}));
}finally{await browser?.close();await server.close();}
