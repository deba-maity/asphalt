// Fresh browser profile, no engine flags, no fixture or saved-game injection.
const path=require('node:path'),fs=require('node:fs');
module.exports=async({page,wait,pause,shot,output,width,height,touch,log,upgrade})=>{
 const t0=Date.now();
 const key='org.bowandbough.ramayana/mithila.cfg';
 const read=()=>page.evaluate(k=>localStorage.getItem(k),key);
 const elapsed=()=>Math.round((Date.now()-t0)/10)/100;
 const report=[];
 async function photo(id){
   const info={id,t:elapsed(),stored:await read(),assets:await page.evaluate(()=>performance.getEntriesByType('resource').reduce((acc,r)=>acc+r.transferSize,0))};
   report.push(info);
   fs.writeFileSync(path.join(output,'release.json'),JSON.stringify(report,null,2));
   console.log(id,info.t,info.assets);
   await shot(id);
 }
 const scale=Math.min(height/720,width/1280);
 const screen=async(x,y)=>{
   const u=x<640?x*scale:width-(1280-x)*scale,v=height/2+(y-360)*scale;
   if(touch)await page.touchscreen.tap(u,v);
   else await page.mouse.click(u,v);
 };
 const saved=async(value,ms=120000)=>{
  await page.waitForFunction(([k,v])=>(localStorage.getItem(k)||'').includes(v),[key,value],{timeout:ms});
 };
 async function title(){
   await wait(()=>!document.getElementById('arrival'),120000);
   await pause(1400);
   if(await page.evaluate(()=>!!window.ramayanaInputState))throw Error('Unexpected QA launch mode');
 }
 await photo('loading');
 await title();
 await photo('title');
 await screen(206,upgrade?287:(touch?271:259));
 await saved('scene="road"');
 await wait(()=>typeof chapters!=='undefined'&&chapters[1].mounted,120000);
 await pause(8600);
 await photo('opening');
 await screen(touch?1061:1100,58);
 await saved('scene="ford"');
 await wait(()=>typeof chapters!=='undefined'&&chapters[2].mounted,120000);
 await pause(11300);
 await photo('ford');
 // Exercise the optional practice exit through the real HUD.
 for(let i=0;i<10&&!(await read()).includes('"leg": 3');i++){
   if(touch)await screen(1076,54);
   else await page.keyboard.press('f');
   await pause(1300);
 }
 await saved('"leg": 3',15000);
 await pause(700);
 await photo('first-step');
 const checkpoint=await read();
 await page.reload();
 await title();
 await photo('continue');
 await screen(206,upgrade?287:(touch?271:259));
 await wait(()=>typeof chapters!=='undefined'&&chapters[2].mounted,120000);
 await pause(6200);
 await photo('after-reload');
 const result=await read();
 const progress=s=>s?.match(/"(area|leg|x|z)": [^,\r\n]*/g);
 if(!result?.includes('scene="ford"')||JSON.stringify(progress(result))!==JSON.stringify(progress(checkpoint)))
   throw Error('Resume mismatch. Saved data and screenshots in release.json');
 console.log('Reload preserved',progress(result));
};
