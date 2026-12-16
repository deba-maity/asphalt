// Walk, turn, interrupt and skip during the live opening exchange.
const fs=require("node:fs"),path=require("node:path");
module.exports=async({page,wait,pause,shot,button,state,width,height,output,opt})=>{
  const mode=opt("road-trial","walk");
  const quality=Number(opt("quality",0));
  if(quality){
    await button("Display and sound");
    await wait(()=>window.ramayanaInputState.mode==="settings");
    await button(["Smooth","HD","Ultra HD"][quality]);
    await pause(440);
    await button("Back");
    await pause(480);
  }
  await button("Begin in Mithila");
  await wait(()=>window.ramayanaInputState?.film_ready);
  const start=Date.now();
  const rows=[];
  const capture=async()=>{
    const s=await state();
    if(!s.camera||s.scene!=="road")return;
    rows.push({t:Date.now()-start,c:s.camera,p:s.hero,partner:s.companion,v:s.walk_speed,clip:s.rig.clip,line:s.line});
  };
  const until=async end=>{
    do{await capture();await pause(40)}while(Date.now()-start<end);
  };
  const delay=Number(opt("delay",3430));
  await until(delay);
  const initial=await state();
  if(initial.scene!=="road"||initial.camera.manual)throw Error("Unplanned camera control");
  if(mode==="walk"||mode==="run"){
    if(mode==="run")await page.keyboard.down("Shift");
    await page.keyboard.down("w");
    await until(delay+338);
    await shot("start");
    await until(delay+1020);
    await shot("tracking");
    await until(delay+2320);
    await page.keyboard.up("w");
    if(mode==="run")await page.keyboard.up("Shift");
    await until(delay+2760);
    const end=await state();
    if(Math.hypot(...end.hero.map((x,i)=>x-initial.hero[i]))<2.3||end.camera.manual)throw Error("Failed movement handoff");
  }else if(mode==="orbit"){
    await page.mouse.move(width*.48,height*.43);
    await page.mouse.down({button:"right"});
    await page.mouse.move(width*.72,height*.508,{steps:18});
    await page.mouse.up({button:"right"});
    await until(delay+773);
    const stop=await state();
    if(!stop.camera?.manual)throw Error("Orbit did not take control");
    await until(delay+3040);
    const end=await state();
    if(!end.camera.manual||Math.abs(end.camera.yaw-stop.camera.yaw)>.003)throw Error("Directed move reclaimed camera");
  }else if(mode==="next"){
    await button("Next");
    await wait(()=>window.ramayanaInputState.line===1);
    await until(delay+410);
    await shot("change");
    await until(delay+2330);
  }else throw Error("Unknown trial "+mode);
  await capture();
  await shot("after");
  await button("Skip scene");
  await wait(()=>window.ramayanaInputState.scene==="ford"&&window.ramayanaInputState.ready,87000);
  await pause(540);
  await shot("ford");
  const ready=await state();
  if(ready.scene!=="ford"||ready.part!=="roam")throw Error("No control at the river");
  fs.writeFileSync(path.join(output,"road.json"),JSON.stringify(rows));
  const diff=(a,b)=>a.map((v,i)=>v-b[i]);
  const len=a=>Math.hypot(...a);
  const dist=(a,b)=>len(diff(a,b));
  const dot=(a,b)=>a.reduce((s,v,i)=>s+v*b[i],0);
  const forward=r=>diff(r.c.focus,r.c.eye);
  let closest=Infinity,peak=0;
  for(const [i,r] of rows.entries()){
    const v=forward(r);
    for(const p of [r.p,r.partner])closest=Math.min(closest,dist(r.c.eye,[p[0],Math.max(1,Math.min(1.75,r.c.eye[1])),p[2]]));
    if(i>0){
      const u=forward(rows[i-1]);
      peak=Math.max(peak,Math.acos(Math.min(1,Math.max(-1,dot(u,v)/len(u)/len(v))))*180/Math.PI);
    }
    if(!v.every(Number.isFinite)||len(v)<.41)throw Error("Degenerate camera");
  }
  console.log(mode,"passed",rows.length,"samples, nearest body axis",closest.toFixed(3),"peak angle per observer sample",peak.toFixed(2));
};
