import assert from "node:assert/strict";
import {mkdir} from "node:fs/promises";
import {createServer} from "vite";
import {chromium,webkit,firefox} from "playwright";

const base=process.env.TEST_BASE_URL,server=base?null:await createServer({logLevel:"error",server:{port:0,host:"127.0.0.1",hmr:false,watch:null}});
const engine={chromium,firefox,webkit}[process.env.TEST_ENGINE || "chromium"];
let browser;
try{
  if(server)await server.listen();
  browser=await engine.launch({headless:true,args:engine===chromium && process.platform==="win32"?["--use-angle=d3d11"]:[]});
  const mobile=process.env.STORY_PHONE==="1",bike=mobile;
  const page=await browser.newPage({viewport:mobile?{width:390,height:844}:{width:1120,height:630},hasTouch:mobile});
  page.setDefaultTimeout(90000);
  await page.addInitScript(mode=>{localStorage.setItem("nightshift-quality",mode);},process.env.STORY_QUALITY || "battery");
  const errors=[],missing=[];page.on("pageerror",e=>errors.push(e.message));page.on("response",r=>{if(r.status()>=400)missing.push(r.status()+" "+r.url());});
  await page.addInitScript(vehicle => {
    // This fixture tests the escape film with specific passenger-seat geometry.
    const prefix="lets-race-baby.career.v1.",id="escape-film-fixture";
    localStorage.setItem(prefix+"guest",id);
    localStorage.setItem(prefix+"save."+id,JSON.stringify({owned:[vehicle]}));
  }, bike?"bike0":"car3");
  await page.goto(base || server.resolvedUrls.local[0]);
  const act=(name,id)=>page.locator('[data-action="'+name+'"]'+(id?'[data-id="'+id+'"]':'')).first().click();
  const shot=async name=>{if(process.env.STORY_SHOTS){await mkdir("artifacts/getaway-qa",{recursive:true});await page.screenshot({path:"artifacts/getaway-qa/"+(mobile?"phone-":"wide-")+name+".jpg"});}};
  await act("modes");await act("choose-mode","escape");await act("choose-map","neon");await act("choose-vehicle",bike?"bike0":"car3");await act("start");
  await page.waitForFunction(()=>document.querySelector("#hud")?.dataset.bankShot==="hand");
  const bankMovie=page.locator(".getaway-film video[src]:visible");
  const recorded=await bankMovie.count();
  if(recorded)assert.ok(await bankMovie.evaluate(v=>v.videoWidth>0 && v.currentTime>0 && v.buffered.length>0));
  else assert.ok(await page.locator("#stage canvas").isVisible());
  await shot("cash-transfer");
  await page.getByRole("button",{name:"Pause race"}).click();
  const stopped=await page.locator("#hud").getAttribute("data-bank-shot");
  const movieTime=recorded?await bankMovie.evaluate(v=>v.currentTime):0;
  await page.waitForTimeout(400);
  assert.equal(await page.locator("#hud").getAttribute("data-bank-shot"),stopped);
  if(recorded)assert.ok(await bankMovie.evaluate((v,t)=>v.paused && Math.abs(v.currentTime-t)<.08,movieTime));
  await act("resume");
  await page.waitForFunction(()=>document.querySelector("#hud")?.dataset.bankShot==="run");
  await shot("run");
  await page.locator('#hud[data-getaway-beat="departure"]').waitFor();await shot("run-to-vehicle");
  assert.equal(await page.locator(".getaway-film video[src]").count(),0);
  await page.waitForFunction(()=>!document.querySelector("#hud").dataset.getawayBeat && document.querySelector("#countdown")?.textContent==="" && document.querySelector("#wanted")?.innerText.includes("★"));
  await page.waitForTimeout(350);assert.equal(await page.locator("#wanted i").count(),3);
  if(!base){
    await page.waitForFunction(()=>window.__nightshift.game.actors.filter(a=>a.police).length===3);
    const air=await page.evaluate(async()=>{
      const {courseStation,underCover}=await import("/src/pursuit-course.js");
      const game=window.__nightshift.game, chase=game.getaway,world=game.world;
      const open=world.sampleDistances.find(s=>!underCover(world,courseStation(world,s),s));
      const roof=world.sampleDistances.find(s=>underCover(world,courseStation(world,s),s));
      const center=courseStation(world,open),probe=Object.create(game);
      const p=probe.player={...game.player,mesh:game.player.mesh.clone(false),speed:0,courseDistance:open,surfaceY:center.y,health:100};
      p.mesh.position.set(center.x,center.y,center.z);p.mesh.rotation.y=Math.atan2(-center.fx,-center.fz);
      probe.elapsed=0;probe.time=30;probe.heat=3;chase.nextBlock=null;chase.nextSalvo=Infinity;
      p.mesh.userData.footprint=game.player.mesh.userData.footprint;
      const barrier=Object.create(chase),block={...chase.blocks[0],passed:false,mesh:chase.blocks[0].mesh.clone(false)};
      barrier.blocks=[block];barrier.blocksHit=0;barrier.nextBlock=null;
      const previous=p.mesh.position.clone().set(block.x-block.fx,world.roadSurfaceY,block.z-block.fz);
      p.mesh.position.set(block.x+block.fx,world.roadSurfaceY,block.z+block.fz);
      Object.assign(p,{speed:20,health:1,velocityX:20*block.fx,velocityZ:20*block.fz,courseDistance:block.distance,surfaceY:world.roadSurfaceY});
      barrier.blocksAt(probe,previous);
      const slowed=barrier.blocksHit===1 && Math.abs(p.speed-9.6)<.01 && p.health===1 && !barrier.checkCapture(probe,1/60);
      Object.assign(p,{speed:0,health:100,velocityX:0,velocityZ:0,courseDistance:open,surfaceY:center.y});
      p.mesh.position.set(center.x,center.y,center.z);
      const savedRandom=chase.random;chase.random=()=>.5;
      const advance=n=>{for(let i=0;i<n;i++){probe.time+=1/60;probe.elapsed+=1/60;chase.airAt(probe,1/60);}};
      advance(598);
      const delayed=!chase.patrol.group.visible && !chase.target && !chase.airContact;
      advance(8);const arrived=chase.patrol.group.visible && !chase.target;
      advance(1050);
      const reported=chase.airContact && chase.drivers.lastSeen?.station===open;
      const mark=()=>{chase.target={...center};chase.salvoTime=2.38;chase.airHit=false;chase.pulse=chase.impactPulse=-1;};
      p.mesh.position.x-=center.fz*7;p.mesh.position.z+=center.fx*7;
      mark();advance(54);const miss=p.health===100;
      p.mesh.position.set(center.x,center.y,center.z);mark();advance(54);
      const hit=p.health===1;mark();advance(54);const secondHit=p.health===0;
      let breaksCover=false;
      if(roof!==undefined){
        const covered=courseStation(world,roof);p.courseDistance=roof;p.mesh.position.set(covered.x,covered.y,covered.z);
        advance(1);breaksCover=!chase.airContact && !chase.target;
      }
      probe.heat=2;p.courseDistance=open;p.mesh.position.set(center.x,center.y,center.z);advance(5);
      chase.random=savedRandom;
      return {slowed,delayed,arrived,reported,miss,hit,secondHit,breaksCover,stoodDown:!chase.target};
    });
    assert.deepEqual(air,{slowed:true,delayed:true,arrived:true,reported:true,miss:true,hit:true,secondHit:true,breaksCover:true,stoodDown:true},"Air reports, lane warnings and cover");
    console.log("AIR PATROL",air);
    // Enter the real pickup by crossing its scoring plane, using the selected vehicle.
    await page.evaluate(()=>{
      const g=window.__nightshift.game,p=g.player,w=g.world,pad=w.gateLines[0];
      p.next=0;p.cut=null;p.roadBranch=null;
      p.mesh.position.copy(pad.point).addScaledVector(pad.forward,.15);p.mesh.rotation.y=w.finishYaw;
      g.checkProgress(p,pad.point.x-pad.forward.x*.25,pad.point.z-pad.forward.z*.25);
    });
    if(bike){
      const turns=await page.evaluate(()=>{
        const game=window.__nightshift.game,crew=game.getaway.crew,forward=crew.heading.clone();
        const max=[0,0],previous=[null,null];
        for(let frame=0;frame<174;frame++){
          const t=frame/60;crew.stage(game,t,true);
          for(const [i,actor] of crew.actors.entries()){
            if(t<(i?2.15:1.36)-.30)continue;
            actor.root.getWorldDirection(forward);
            const yaw=Math.atan2(forward.x,forward.z);
            if(previous[i]!==null){
              const change=yaw-previous[i];
              max[i]=Math.max(max[i],Math.abs(Math.atan2(Math.sin(change),Math.cos(change)))*60);
            }
            previous[i]=yaw;
          }
        }
        crew.stage(game,0,true);return max;
      });
      assert(turns.every(rate=>rate<5.1),"Both riders must plant and turn toward the pickup at a walking rate "+JSON.stringify(turns));
    }
    await page.locator('#hud[data-getaway-beat="landing"]').waitFor();await page.waitForTimeout(740);await shot("get-out");
    assert(await page.evaluate(()=>window.__nightshift.game.getaway.crew.group.visible));
    await page.waitForFunction(()=>document.querySelector("#hud")?.dataset.getawayMovie==="pickup" && document.querySelector(".getaway-film video").currentTime>1.05);
    const movie=page.locator(".getaway-film video");
    assert(Math.abs(await movie.evaluate(v=>v.duration)-9)<.2);await shot("boarding");
    await page.getByRole("button",{name:"Pause race"}).click();
    const held=()=>movie.evaluate(v=>[v.paused,v.currentTime,window.__nightshift.game.getaway.pickupTime]);
    const paused=await held();assert(paused[0],"Pausing must stop the cabin sound and picture");
    await page.waitForTimeout(400);assert.deepEqual(await held(),paused,"Both cabin clocks must stay still while paused");
    await act("resume");
    await page.waitForFunction(t=>document.querySelector(".getaway-film video").currentTime>t+.35,paused[1]);
    await page.getByRole("heading",{name:"ESCAPED THE HEAT"}).waitFor();
    await act("home");
  }else{await page.getByRole("button",{name:"Pause race"}).click();await act("home");}
  await act("garage");await act("garage-yard");await page.locator(".yard-opening .skip-film").click();
  const avatar=page.locator(".yard-canvas");await avatar.waitFor();
  const before=await avatar.screenshot();
  await page.keyboard.down("ArrowRight");await page.waitForTimeout(550);await page.keyboard.up("ArrowRight");
  assert(!before.equals(await avatar.screenshot()),"Walking changes the third-person yard view");
  await shot("free-walk");await page.locator(".yard-map-button").click();await page.locator('[data-person="hana"]').click();
  await page.locator(".yard-brief").click();
  await page.waitForFunction(()=>document.querySelector(".yard-conversation p")?.textContent.includes("amber boards"));
  await shot("talk");await act("confirm-passenger");await page.locator(".boarding-bay").waitFor();
  await page.locator('[data-action="garage-race-setup"]').waitFor();
  assert.deepEqual(errors,[]);assert.deepEqual(missing,[]);
  console.log("GETAWAY FILMS + WALK PASS",JSON.stringify({mobile,threeStars:true,vehicle:bike?"bike0":"car3",pickup:!base}));
}finally{await browser?.close();await server?.close();}
