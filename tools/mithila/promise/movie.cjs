// Browser recordings of the chapter itself. No system capture or external audio.
const fs=require('node:fs'),path=require('node:path');
module.exports=async({page,wait,pause,shot,state,output,button,opt,before})=>{
 const quality=Number(opt('quality',1));
 const clip=opt('scene','wedding');
 const observe=process.argv.includes('--observe');
 const stop=async()=>observe?undefined:page.evaluate(()=>window.finishRamayanaMotion());
 const roll=name=>observe?undefined:page.evaluate(n=>window.ramayanaMotion(n,true),name);
 const begin=Date.now(),events=[];
 function event(s) {
    const log=[(Date.now()-begin)*.001,s.scene,s.line,s.hand_distance,s.surface?.pixels,s.stats];
    events.push(log);
 }
 if(quality>0) {
   await button('Display and sound');
   await wait(()=>window.ramayanaInputState.mode==='settings');
   await button(['Smooth','HD','Ultra HD'][quality]);
   await pause(430);
   await button('Back');
   await pause(580);
 }
 const awaitFilm=scene=>page.waitForFunction(id=>window.ramayanaInputState.scene===id&&window.ramayanaInputState.film_ready,scene,{timeout:100000});
 const issue=async request=>{await page.evaluate(x=>window.mithilaInspection=x,request);};
 if(before){
   await button('Begin in Mithila');
   await awaitFilm('road');
   await pause(1490);
   await shot('road-before');
   await button('Skip scene');
   await awaitFilm('janaka');
   await pause(2650);
   await shot('welcome-before');
   await button('Skip scene');
   await wait(()=>window.ramayanaInputState.stage==='lift'&&window.ramayanaInputState.surface?.presented);
   await pause(1740);
   await page.keyboard.down('Space');
   await wait(()=>window.ramayanaInputState.part===1);
   await page.keyboard.up('Space');
   await wait(()=>window.ramayanaInputState.ready);
   await page.keyboard.down('Space');
   await wait(()=>window.ramayanaInputState.part===2);
   await page.keyboard.up('Space');
   await awaitFilm('thunder');
   await pause(1290);
   await button('Skip scene');
 }else if(clip==='arrival'){
   await button('Begin in Mithila');
   await awaitFilm('road');
   await pause(1490);
   await shot('road-after');
   await button('Skip scene');
   await wait(()=>window.ramayanaInputState.scene==='ford'&&window.ramayanaInputState.ready,95000);
   await pause(760);
   await roll('arrival-after');
   await pause(2220);
   await page.keyboard.down('w');
   await wait(()=>window.ramayanaInputState.to_go<1.65,14500);
   await page.keyboard.up('w');
   await pause(720);
   await page.keyboard.press('e');
   await wait(()=>window.ramayanaInputState.part==='scene',6000);
   await wait(()=>window.ramayanaInputState.part==='roam',29000);
   await pause(1700);
   await stop();
   return;
 }else if(clip==='river' || clip==='market'){
   const river=clip==='river';
   const area=river?'ford':'city';
   await issue({area,leg:river?1:2,round:0,option:0,distance:11,yaw:Math.PI});
   await page.waitForFunction(id=>window.ramayanaInputState.scene===id&&window.ramayanaInputState.ready,area);
   await pause(600);
   await issue({area,leg:river?1:2,round:0,option:0,distance:11,yaw:Math.PI});
   await pause(900);
   await roll(clip+'-after');
   await pause(1000);
   await page.keyboard.down('w');
   await wait(()=>window.ramayanaInputState.to_go<1.72,15000);
   await page.keyboard.up('w');
   await pause(800);
   await page.keyboard.press('e');
   if(river)await pause(4300);
   else {
     await wait(()=>window.ramayanaInputState.field==='dance',8000);
     await pause(2800);
     const t=Date.now(),m=[];
     let prior='',keys='';
     const change=async next=>{
       for(const k of keys)if(!next.includes(k))await page.keyboard.up(k);
       for(const k of next)if(!keys.includes(k))await page.keyboard.down(k);
       keys=next;
     };
     while(Date.now()-t<29000){
       const s=await state();
       m.push([Date.now()-t,s.hero,s.target,s.company]);
       if(s.field!=='dance')break;
       if(s.target.join(',')!==prior){
         prior=s.target.join(',');
         await change('');await pause(295);continue;
       }
       const x=s.target[0]-s.hero[0],z=s.target[1]-s.hero[2],radius=Math.hypot(x,z);
       const a=s.camera.yaw,u=(Math.cos(a)*x-Math.sin(a)*z)/radius,v=(Math.sin(a)*x+Math.cos(a)*z)/radius;
       await change((Math.abs(u)>.38?u>0?'d':'a':'')+(Math.abs(v)>.38?v>0?'s':'w':''));
       await pause(85);
     }
     await change('');
     fs.writeFileSync(path.join(output,'steps.json'),JSON.stringify(m));
     if((await state()).field==='dance')throw Error('Missed notes');
     await pause(1800);
   }
   await stop();
   return;
 }else await issue({area:clip});
 const clean=process.argv.includes('--record-only');
 const name=clip+(before?'-before':'-after');
 let head=0;
 if(clean){
   if(clip!=='wedding'||observe||before)throw Error('Requires a direct wedding recording');
   await wait(()=>window.ramayanaInputState.scene==='wedding'&&window.ramayanaInputState.mode==='story',85000);
   head=await page.evaluate(n=>{window.ramayanaMotion(n,true);return performance.now()},name);
 }
 await awaitFilm(clip);
 if(clean){
   const lead=await page.evaluate(()=>performance.now())-head;
   fs.writeFileSync(path.join(output,'prelude.json'),JSON.stringify({lead_ms:lead}));
 }else await roll(name);
 const start=Date.now(),visited=new Set(),contact=before?3:8;
 let closest=1,last=-1,entry=0,shotPose=false;
 while(Date.now()-start<94000) {
   const s=await state(),t=Date.now()-start;
   if(!s||s.scene!==clip||s.mode!=='story')break;
   event(s);
   if(s.line!==last){entry=t;last=s.line;console.log(t,s.scene,s.line);}
   if(!clean&&!observe&&t-entry>1620&&!visited.has(s.line)) {
      visited.add(s.line);
      await shot('line-'+s.line);
   }
   if(s.line===contact&&s.hand_distance<closest)closest=s.hand_distance;
   if(!clean&&!observe&&!shotPose&&s.line===contact&&s.hand_distance<.080&&t-entry>2100) {
      await shot('vow');shotPose=true;
   }
   await pause(90);
 }
 await stop();
 if(clip==='wedding'){
   await wait(()=>window.ramayanaInputState.mode==='chapter_end',15000);
   await pause(900);
   await shot('end');
   console.log('Minimum distance between hand markers',closest,'m');
   if(closest>.085)throw Error('Contact did not reach target');
 }
 fs.writeFileSync(path.join(output,'performance.json'),JSON.stringify(events));
};
