// Start Chapter III from the released menu. Only read the browser's
// persisted slot and pack state. Do not enable a QA scene or inject a save.
const assert=require('node:assert/strict');
const path=require('node:path');
const fs=require('node:fs');

module.exports=async({page,wait,pause,shot,output,width,height,touch})=>{
  const key='org.bowandbough.ramayana/mithila.cfg';
  const scale=Math.min(width/1280,height/720);
  const report=[];
  const started=Date.now();
  const save=()=>page.evaluate(k=>localStorage.getItem(k)||'',key);
  const tap=async(x,y)=>{
    const a=x*scale,b=height/2+(y-360)*scale;
    if(touch)await page.touchscreen.tap(a,b);
    else await page.mouse.click(a,b);
  };
  const mark=async name=>{
    const info=await page.evaluate(()=>({
      mounted:chapters.map(x=>Boolean(x?.mounted)),
      inspection:!!window.ramayanaInputState,
      bytes:performance.getEntriesByType('resource').reduce((sum,r)=>sum+r.transferSize,0)
    }));
    assert(!info.inspection);
    report.push({...info,name,seconds:(Date.now()-started)/1000});
    fs.writeFileSync(path.join(output,'release.json'),JSON.stringify(report,null,2));
    await shot(name);
  };
  const title=async()=>{
    await wait(()=>!document.getElementById('arrival'),130000);
    await pause(1730);
  };
  const entry=async()=>{
    await wait(()=>typeof chapters!=='undefined'&&[1,2,4,5].every(i=>chapters[i]?.mounted),160000);
    assert.equal(await page.evaluate(()=>Boolean(chapters[3].mounted)),false,'Unexpected assembly pack');
    await page.waitForFunction(k=>(localStorage.getItem(k)||'').includes('"area": "atri"'),key,{timeout:100000});
    await pause(9940);
  };
  await title();
  assert(!(await save()),'Expected a fresh browser profile');
  await mark('title');
  await tap(205,touch?442:367);
  await entry();
  const before=await save();
  assert(before.includes('dandaka_v1='));
  await mark('atri');
  await page.reload();
  await title();
  assert.equal(await save(),before);
  await mark('continue');
  await tap(205,touch?271:259);
  await entry();
  await mark('resumed');
  assert.equal(await save(),before,'Changed the checkpoint while resuming');
  console.log('Dandaka started and resumed',report.map(r=>[r.name,r.seconds]));
};
