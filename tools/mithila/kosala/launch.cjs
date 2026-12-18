// Use the public player exactly as served: no engine flags, no fixture,
// and a fresh isolated browser profile. A normal save must survive a reload.
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
module.exports=async env=>{
 const {page,wait,pause,shot,output,width,height,touch,upgrade}=env;
 const key='org.bowandbough.ramayana/mithila.cfg';
 const progress=()=>page.evaluate(k=>localStorage.getItem(k)||'',key);
 const started=Date.now(),measurements=[];
 const record=async name=>{
   const info=await page.evaluate(()=>({
     packs:chapters.map(group=>Boolean(group?.mounted)),
     transferred:performance.getEntriesByType('resource').reduce((sum,r)=>sum+r.transferSize,0),
     probe:!!window.ramayanaInputState,
     viewport:[innerWidth,innerHeight],
     location:location.href
   }));
   info.name=name;
   info.time=(Date.now()-started)/1000;
   assert(!info.probe,'Unexpected inspection mode');
   measurements.push(info);
   fs.writeFileSync(path.join(output,'release.json'),JSON.stringify(measurements,null,2));
   console.log(name,info.time,info.transferred);
   await shot(name);
 };
 const tap=async (x,y,right=false)=>{
   const scale=Math.min(height/720,width/1280);
   const a=right?width-x*scale:x*scale,b=.5*height+(y-360)*scale;
   if(touch)await page.touchscreen.tap(a,b);
   else await page.mouse.click(a,b);
 };
 async function title(){
   await wait(()=>!document.getElementById('arrival'),160000);
   await pause(1635);
 }
 async function mount(){
   await wait(()=>typeof chapters!=='undefined'&&chapters[1].mounted&&chapters[2].mounted&&chapters[4].mounted,156000);
   assert(!await page.evaluate(()=>!!chapters[3].mounted),'Mithila assembly downloaded on a fresh exile route');
   await page.waitForFunction(k=>(localStorage.getItem(k)||'').includes('"area": "ayodhya"'),key,{timeout:39000});
 }
 // For an upgrade the real previous release must create its own save.
 // The local server then changes builds without changing browser origins.
 const previous=save=>save.split('mithila_v2=')[1]?.split(/\n[\w]+=/)[0].trim();
 let old='';
 if(upgrade){
   await require('../promise/launch.cjs')(env);
   const saved=await progress();
   old=previous(saved);
   assert(old&&old.includes('"area": "ford"')&&!saved.includes('ayodhya_v1='),'Expected a Mithila-only checkpoint');
   upgrade();
   await page.reload();
 }
 await title();
 await record(upgrade?'upgraded-title':'title');
 if(upgrade)assert.equal(previous(await progress()),old,'Upgrade changed Mithila');
 else assert(!await progress(),'Expected a new browser slot');
 await tap(205,upgrade?(touch?442:367):(touch?356:313));
 await mount();
 await pause(8360);
 await record('balcony');
 for(let i=0;i<27&&!(await progress()).includes('"leg": 20');i++){
   await tap(204,51,true);
   await pause(1260);
 }
 const first=await progress();
 assert(first.includes('"leg": 20')&&first.includes('"home"'),'The first checkpoint is missing');
 await pause(855);
 await record('street');
 await page.reload();
 await title();
 await record('continue');
 await tap(205,touch?271:259);
 await mount();
 await pause(9150);
 await record('resumed');
 const saved=await progress();
 assert.equal(saved,first,'Continue changed the checkpoint');
 await tap(188,52,true);
 await pause(1200);
 await record('map');
 if(upgrade){
   assert.equal(previous(saved),old,'Ayodhya replaced the old Mithila slot');
   await page.reload();await title();await record('both');
   await tap(205,touch?341:313);
   await wait(()=>typeof chapters!=='undefined'&&chapters[2].mounted,120000);
   await pause(9600);await record('old-ford');
   const restored=await progress();
   assert(restored.includes('scene="ford"')&&restored.includes('"area": "ayodhya"'));
   assert.equal(previous(restored),old,'Changed the saved ford');
   assert(!await page.evaluate(()=>!!chapters[4].mounted),'Resuming the ford fetched Ayodhya');
   console.log('Upgraded the old save, played Ayodhya, and returned to the same ford');
 }
 console.log('Chapter II ready on both visits, separate save preserved');
};
