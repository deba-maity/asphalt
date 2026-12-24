// A local stream only. No game or cache files are modified. Prove that
// update mismatches and network errors have different controls, preserve
// progress, and remain usable on a 667 x 375 touch viewport.
const assert=require('node:assert/strict');
module.exports=async({page,pause,shot,state,wait,kind})=>{
  assert.equal(new URL(page.url()).hostname,'127.0.0.1');
  const stale=kind==='changed';
  // The first road file may already have exhausted its retries before
  // the engine has resolved the saved chapter. Interrupt a later file
  // so the observed recovery always belongs to the selected journey.
  const target=await page.evaluate(()=>(assets.guard.saver||assets.guard).chunks[0].file);
  let attempts=0,release;
  const hold=new Promise(resolve=>{release=resolve});
  await page.route('**/'+target+'*',async route=>{
    if(++attempts>3){
      await hold;
      return route.continue().catch(()=>{});
    }
    if(!stale)return route.abort('connectionreset');
    const res=await route.fetch();
    const copy=Buffer.from(await res.body());
    copy[copy.length-1]^=1;
    await route.fulfill({response:res,body:copy});
  });
  const saves=()=>page.evaluate(()=>Object.keys(localStorage)
    .filter(k=>k.endsWith('.cfg')).sort().map(k=>[k,localStorage.getItem(k)]));
  async function tap(name,edge){
    const s=await state();
    const rect=await page.locator('canvas').boundingBox();
    const [nx,ny]=s.buttons[name];
    const [w,h]=s.button_sizes[name];
    assert(Math.min(w*rect.width,h*rect.height)>=43.999,name+' target too small');
    console.log(name,'touch target',w*rect.width,h*rect.height);
    await page.touchscreen.tap(rect.x+nx*rect.width,rect.y+ny*rect.height+edge);
  }
  try{
    await page.locator('#saver').setChecked(true);
    await page.locator('#play-mithila').click();
    await wait(()=>window.ramayanaInputState?.mode==='error',125000);
    await pause(310);
    const stored=await saves();
    const failure=await state();
    assert.equal(attempts,3);
    assert.equal('Reload page' in failure.buttons,stale);
    await shot('loading-error');
    if(stale){
      const fresh=page.waitForNavigation({waitUntil:'domcontentloaded'});
      await tap('Reload page',21.5);
      await fresh;
      await page.locator('#play-menu').waitFor();
    }else{
      await tap('Retry',-21.5);
      await wait(()=>window.ramayanaInputState.mode==='download',7000);
      await pause(310);
      await shot('retrying');
      await tap('Back',21.5);
      await wait(()=>window.ramayanaInputState.mode==='menu',7000);
      assert.equal(await page.evaluate(()=>stream.progress().total),0);
    }
    assert.deepEqual(await saves(),stored);
    await shot('returned');
  }finally{release()}
};
