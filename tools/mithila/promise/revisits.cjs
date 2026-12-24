const assert=require('node:assert/strict');
// node tools/mithila/promise/sample.cjs --compact --inspect-promise --memory --revisits=3 --label=repeat
// Add --steps=all for every scene. These are inspection jumps, not a playthrough.
module.exports=async({page,wait,pause,issue,save,shot,downloads,opt})=>{
 const snap=[],cdp=await page.context().newCDPSession(page);
 await cdp.send('Runtime.enable');
 const capture=async(label,time,first)=>{
  await pause(390);
  const metrics=await page.evaluate(()=>{
   const s=window.ramayanaInputState;
   return {scene:s.scene,ready:s.ready,part:s.part,round:s.presentation?.serial,engine:s.resources,stats:s.stats,
    stage:s.surface?.pixels,logical:window.mithilaFootprint?.(),gl:window.ramayanaAllocations?.(),
    draw:window.ramayanaProbe?.().links.length,t:performance.now(),
    mounted:Object.keys(assets).filter(key=>stream.isMounted(key))};
  });
  const heap=await cdp.send('Runtime.getHeapUsage');
  const nodes=await cdp.send('Memory.getDOMCounters');
  const m={label,time,first,heap,nodes,payloads:downloads.length,...metrics};
  snap.push(m);save('revisits',snap);
  const gpu=m.gl.buffers+m.gl.textures+m.gl.surfaces;
  console.log(m.label,m.scene,'control',Math.round(m.first-m.time),'ms',m.engine,'GL MB',Math.round(gpu*.000001),'FS MB',Math.round(m.logical.files*.000001),'pending',m.logical.decoded,'downloads',downloads.length);
  if(m.logical.decoded>0&&+opt('saver','1'))throw Error('Unexpected Data Saver idle preload');
  if(m.engine&&m.engine[2]>0)console.warn('orphan nodes',m.engine[2]);
 };
 await wait(()=>{const s=window.ramayanaInputState;return s?.ready&&s?.surface?.presented},220000);
 await capture('entry',0,await page.evaluate(()=>performance.now()));
 const pending=opt('steps','ayodhya,tataka,wedding,atri');
 const route=pending==='all'?await page.evaluate(()=>Object.keys(routes.scenes).filter(k=>k!=='end')):pending.split(',');
 const names=await page.evaluate(()=>Object.keys(routes.scenes));
 for(const area of route)assert.ok(names.includes(area)&&area!=='end','Invalid area '+area);
 const passes=+opt('revisits',opt('loops','3'));
 assert.ok(Number.isInteger(passes)&&passes>0);
 let n=-1;
 for(let iteration=0;iteration<passes;iteration++){
   for(const area of route){
    const request=await page.evaluate(()=>performance.now());
    await issue({area,leg:0});
    await page.waitForFunction(area=>{
      const s=window.ramayanaInputState;
      return !window.mithilaInspection&&s?.scene===area&&(s?.ready||s?.film_ready)&&s?.surface?.presented;
    },area,{timeout:233000});
    const t=await page.evaluate(()=>performance.now());
    await capture('pass'+iteration+'-'+area,request,t);
    if(iteration===0&&+opt('capture','0'))await shot(area);
   }
   if(n>=0)assert.equal(downloads.length,n,'Revisit fetched more packs');
   n=downloads.length;
 }
};