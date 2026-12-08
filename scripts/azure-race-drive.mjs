// End-to-end, real-time winnability check. Read course geometry for steering and send only browser keyboard events.
import assert from "node:assert/strict";
import {setTimeout as sleep} from "node:timers/promises";
import {chromium} from "playwright";
import {createServer} from "vite";

const laps = Number(process.env.LIVE_DRIVE_LAPS || 3);
const useCuts = process.env.LIVE_DRIVE_MAIN !== "1";
const server = await createServer({logLevel:"error",server:{host:"127.0.0.1",port:0,hmr:false,watch:null}});
let browser;
try {
  await server.listen();
  browser = await chromium.launch({headless:true,args:["--mute-audio"]});
  const page = await browser.newPage({viewport:{width:800,height:500},reducedMotion:"reduce"});
  page.setDefaultTimeout(90000);
  const errors = [];
  page.on("pageerror", e=>errors.push(e.message));
  await page.addInitScript(()=>{
    localStorage.setItem("nightshift-quality","battery");
    localStorage.setItem("nightshift-audio","false");
    const prefix="lets-race-baby.career.v1.",id="azure-test-driver";
    localStorage.setItem(prefix+"guest",id);
    localStorage.setItem(prefix+"save."+id,JSON.stringify({owned:["car3"]}));
  });
  await page.goto(server.resolvedUrls.local[0]);
  const act = (action,id) => page.locator('[data-action="'+action+'"]'+(id?'[data-id="'+id+'"]':'')).first().click();
  await act("modes");await act("choose-mode","race");
  await page.locator("#race-laps").selectOption(String(laps));
  await page.locator("#route-guide").selectOption(useCuts?"cuts":"main");
  await act("choose-map","coast");await act("choose-vehicle","car3");await act("start");
  await page.locator(".yard-map-button").click();await page.locator('[data-person="mira"]').click();await act("confirm-passenger");await act("confirm-passenger");await act("skip-boarding");
  await page.locator("#hud").waitFor();
  await page.evaluate(useCuts=>{
    const {game} = window.__nightshift, {world} = game, points=[];
    const stride = world.samples.length / world.controlRoute.length;
    for(let i=0;i<world.controlRoute.length;i++) {
      const road = useCuts && world.shortcutRoads.find(r=>r.from===i);
      if(!road){points.push(...world.samples.slice(i*stride,(i+1)*stride));continue;}
      for(let j=1;j<road.points.length;j++){
        const a=road.points[j-1],b=road.points[j],n=Math.ceil(a.distanceTo(b)/7);
        for(let k=0;k<n;k++)points.push(a.clone().lerp(b,k/n));
      }
      i=road.to-1;
    }
    let nearest=0;
    window.readDriveInputs = () => {
      const p=game.player,pos=p.mesh.position;
      let best=Infinity,found=nearest;
      for(let d=-3;d<=10;d++){
        const index=(nearest+d+points.length)%points.length,dist=pos.distanceToSquared(points[index]);
        if(dist<best){best=dist;found=index;}
      }
      nearest=found;
      let length=0,look=nearest;
      while(length<Math.max(13,p.speed*.7)) {
        const next=(look+1)%points.length;
        length+=points[look].distanceTo(points[next]);look=next;
      }
      const target=points[look],yaw=Math.atan2(pos.x-target.x,pos.z-target.z)-p.mesh.rotation.y;
      const error=Math.atan2(Math.sin(yaw),Math.cos(yaw)),bend=Math.abs(error);
      const speed=bend>.48?11:47;
      const keys=[];
      if(p.speed<speed)keys.push("ArrowUp");
      if(p.speed>speed+1)keys.push("ArrowDown");
      if(error>.033)keys.push("ArrowLeft");
      if(error<-.033)keys.push("ArrowRight");
      if(bend<.10 && p.speed>24)keys.push("ShiftLeft");
      return {keys,phase:game.phase,elapsed:Math.round(game.elapsed),lap:p.lap,gate:p.next,cut:p.cut?.road.label,
        service:!!p.pit,speed:Math.round(p.speed*3.6),time:p.finishedAt,
        place:game.standings().findIndex(row=>row.actor===p)+1};
    };
  },useCuts);
  const start=Date.now(),forks=new Set();let held=new Set(),nextLog=0,last,services=0,inPit=false;
  while(Date.now()-start<18*60*1000){
    last=await page.evaluate(()=>window.readDriveInputs());
    if(last.time!=null)break;
    if(last.service && !inPit)services++;inPit=last.service;
    if(last.cut)forks.add(last.cut);
    const wanted=new Set(last.keys);
    for(const key of held)if(!wanted.has(key))await page.keyboard.up(key);
    for(const key of wanted)if(!held.has(key))await page.keyboard.down(key);
    held=wanted;
    if(last.elapsed>=nextLog){console.log(JSON.stringify(last));nextLog+=20;}
    await sleep(40);
  }
  for(const key of held)await page.keyboard.up(key);
  assert.ok(last?.time>0,"Vanta crossed the finish line");
  await page.getByRole("button",{name:"View results"}).click();
  await page.getByRole("heading",{name:"FIRST PLACE"}).waitFor();
  console.log("AZURE RUN",JSON.stringify({laps,useCuts,finish:last.time,place:last.place,wallSeconds:(Date.now()-start)/1000,
    services,cuts:[...forks],errors}));
  assert.equal(last.place,1);assert.deepEqual(errors,[]);
  assert.equal(forks.size,useCuts?2:0);
}finally{await browser?.close();await server.close();}
