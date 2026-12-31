// Local, normal release. No engine switches, inspection commands or fixture saves.
// node tools/mithila/promise/sample.cjs --normal --compact --start=mithila --touch --network --mbps=5 --saver=1 --label=arrival
const assert=require('node:assert/strict');
const fs=require('node:fs');
const path=require('node:path');

module.exports=async({page,pause,shot,output,touch,opt})=>{
  const chapter=opt('start');
  const scene={mithila:'tataka',kosala:'ayodhya',dandaka:'atri'}[chapter];
  const saver=opt('saver','0')==='1';
  const keep=opt('keep','1')==='1';
  const quality=opt('quality','0');
  const visits=[];
  const browser=await page.context().newCDPSession(page);
  // Even a warm visit cannot rely on Chromium's ordinary HTTP cache.
  await browser.send('Network.enable');
  await browser.send('Network.setCacheDisabled',{cacheDisabled:true});
  const snapshots=async name=>{
    const selector='#play-'+chapter;
    const button=page.locator(selector);
    await button.waitFor({state:'visible'});
    const resumed=name!=='cold';
    assert.equal((await button.innerText()).startsWith('Continue '),resumed);
    await page.locator('#quality').selectOption(quality);
    if(resumed){
      assert.equal(await page.locator('#saver').isChecked(),saver);
      assert.equal(await page.locator('#keep').isChecked(),keep);
    }else{
      await page.locator('#saver').setChecked(saver);
      await page.locator('#keep').setChecked(keep);
    }
    await pause(270);
    const size=await button.locator('small').textContent();
    await shot(name+'-choice');
    const before=await page.evaluate(()=>{
      const packs=performance.getEntriesByType('resource').filter(r=>r.name.includes('/packs/'));
      return {packs:packs.length,qa:!!window.ramayanaInputState};
    });
    assert.deepEqual(before,{packs:0,qa:false});
    await button.evaluate(b=>b.addEventListener('click',()=>performance.mark('selection'),{once:true}));
    if(touch)await button.tap();
    else await button.click();
    await page.waitForFunction(mark=>performance.getEntriesByName(mark).length>0,
      'ramayana:presented:'+scene,{timeout:420000});
    const result=await page.evaluate(({scene,chapter})=>{
      const start=performance.getEntriesByName('selection')[0].startTime;
      const displayed=performance.getEntriesByName('ramayana:presented:'+scene)[0].startTime;
      const network=[...performance.getEntriesByType('navigation'),...performance.getEntriesByType('resource')]
        .filter(r=>r.responseEnd<=displayed);
      const packs=network.filter(r=>r.name.includes('/packs/'));
      const cfg=localStorage.getItem('org.bowandbough.ramayana/mithila.cfg')||'';
      const field=chapter==='kosala'?'ayodhya_v1':'dandaka_v1';
      const book=cfg.split('\n'+field+'=')[1]?.split(/\n(?:\w+=|\[\w+\])/)[0]||'';
      const checkpoint=chapter==='mithila'?/^scene="([a-z_]+)"/m.exec(cfg)?.[1]:/"area"\s*:\s*"([a-z_]+)"/.exec(book)?.[1];
      const total=(a,key)=>a.reduce((sum,x)=>sum+x[key],0);
      return {qa:!!window.ramayanaInputState,checkpoint,start,displayed,
        choiceToDraw:displayed-start,transferred:total(network,'transferSize'),
        payloads:packs.length,payloadBytes:total(packs,'encodedBodySize'),
        lastPayload:packs.length?Math.max(...packs.map(r=>r.responseEnd)):0,
        packs:packs.map(r=>[new URL(r.name).pathname,r.encodedBodySize,r.startTime,r.responseEnd]),
        memory:window.mithilaFootprint()};
    },{scene,chapter});
    visits.push({name,chapter,quality,touch,saver,keep,size,...result});
    fs.writeFileSync(path.join(output,'first-play.json'),JSON.stringify(visits,null,2));
    await pause(525);
    await shot(name+'-play');
    console.log(name,scene,Math.round(result.choiceToDraw),'ms to first uncovered draw',result.payloads,'payloads',result.payloadBytes,'bytes');
    assert.equal(result.qa,false);
    assert.equal(result.checkpoint,scene);
    if(keep&&resumed){
      assert.equal(result.payloads,name==='evicted'?1:0);
      if(name==='warm')assert.equal(size,'Cached');
      else assert.equal(size,(Math.ceil(result.payloadBytes/100000)/10).toFixed(1)+' MB');
    }
    else assert.ok(result.payloads>0);
    if(saver&&process.argv.includes('--campaign')&&chapter==='mithila'){
      assert.equal(await page.evaluate(()=>window.qaMounted('guard')),false);
      if(!resumed){
        // The current campaign includes the full desktop actors, while
        // archived exports used reduced meshes. Keep both budgets checked.
        const full=await page.evaluate(()=>!!assets['models-RamaForest']?.sceneSize);
        assert.ok(result.payloadBytes<(full?160000000:35000000),'forest approach exceeds Data Saver budget');
        if(full)assert.equal(await page.evaluate(()=>Object.values(assets).some(p=>!!p.saver)),false);
      }
    }
    if(name==='cold'&&saver){
      assert.ok(result.payloadBytes<=Number.parseFloat(size)*1e6+1,'chooser understated payload size');
    }
  };
  await snapshots('cold');
  await page.reload();
  await snapshots('warm');
  if(keep&&opt('evict')==='1'){
    const count=await page.evaluate(async()=>{
      const storage=await caches.open('org.bowandbough.ramayana.chunks.v1');
      const first=(await storage.keys()).find(r=>new URL(r.url).pathname.includes('/packs/by-digest/'));
      return first&&await storage.delete(first);
    });
    assert.equal(count,true);
    await page.reload();
    await snapshots('evicted');
  }
  if(saver&&process.argv.includes('--campaign')&&chapter==='mithila'&&!touch){
    await page.keyboard.down('w');
    try{
      await page.waitForFunction(()=>window.qaMounted('guard'),null,{timeout:90000});
    }finally{await page.keyboard.up('w')}
    for(const pack of ['sage','silk','malini','guard']){
      assert.equal(await page.evaluate(key=>window.qaMounted(key),pack),true);
    }
    console.log('Ridge packs mounted after setting out.');
  }
};

// This is the shipped HTML and engine. Only the isolated tab's save is
// seeded. No engine command, QA controller or scene switch is needed.
module.exports.bookmark=async({page,touch})=>{
  const key='org.bowandbough.ramayana/mithila.cfg';
  const seed=['[journey]','scene="road"','recent="drumsbelow"','books_v1={',
    '"night": {"area": "drumsbelow", "leg": 0},',
    '"dawn": {"area": "crowned"}','}'].join('\n');
  await page.evaluate(([key,value])=>localStorage.setItem(key,value),[key,seed]);
  await page.reload();
  const button=page.locator('#places button').first();
  assert.equal(await button.getAttribute('id'),'play-resume');
  assert.equal(await button.locator('span').textContent(),'Continue Chapter IX');
  assert.equal(await page.evaluate(()=>performance.getEntriesByType('resource').some(r=>r.name.includes('/packs/'))),false);
  await page.locator('#saver').setChecked(true);
  const bytes=parseFloat(await button.locator('small').textContent())*1e6;
  if(touch)await button.tap();
  else await button.click();
  await page.waitForFunction(()=>performance.getEntriesByName('ramayana:presented:drumsbelow').length>0,null,{timeout:360000});
  const result=await page.evaluate(key=>({
    config:localStorage.getItem(key),
    debug:!!window.ramayanaInputState,
    packs:performance.getEntriesByType('resource').filter(r=>r.name.includes('/packs/')).reduce((s,r)=>s+r.encodedBodySize,0)
  }),key);
  assert.equal(result.debug,false);
  assert.match(result.config,/"crowned"/);
  assert.match(result.config,/scene="road"/);
  assert.match(result.config,/"drumsbelow"/);
  assert.ok(result.packs>0&&result.packs<=bytes+1,'Incorrect resumed area download estimate');
  console.log('PASS Chapter IX resumed at drumsbelow, I and X preserved, downloaded',result.packs,'bytes');
};

// Simulate a browser with space for the old local value but no room
// to replace it. Wait for a real, durable IndexedDB checkpoint, then
// reopen the game in another chapter with ordinary storage restored.
module.exports.quota=async({page})=>{
  const key='org.bowandbough.ramayana/mithila.cfg';
  await page.evaluate(key=>{
    localStorage.setItem(key,'[journey]\nscene=""\n');
    const write=Storage.prototype.setItem;
    Storage.prototype.setItem=function(k,v){
      if(this===localStorage&&k===key){
        window.blockedWrites=(window.blockedWrites||0)+1;
        throw new DOMException('Full','QuotaExceededError');
      }
      return write.apply(this,arguments);
    };
  },key);
  const play=async (chapter,area)=>{
    await page.locator('#saver').setChecked(true);
    await page.locator('#play-'+chapter).click();
    await page.waitForFunction(id=>performance.getEntriesByName('ramayana:presented:'+id).length>0,area,{timeout:240000});
  };
  await play('mithila','tataka');
  assert.ok(await page.evaluate(()=>window.blockedWrites>0));
  const onDisk=()=>page.evaluate(async()=>{
    const databases=await indexedDB.databases();
    const {name}=databases.find(db=>db.name==='/userfs')||{};
    if(!name)return 'No user files in '+JSON.stringify(databases);
    return new Promise(resolve=>{
      const req=indexedDB.open(name);
      req.onerror=()=>resolve('No database');
      req.onsuccess=()=>{
        const db=req.result;
        const storage=db.transaction('FILE_DATA').objectStore('FILE_DATA');
        const keys=storage.getAllKeys();
        keys.onsuccess=()=>{
          const name=keys.result.find(k=>k.endsWith('/mithila.cfg'));
          if(!name)return resolve('Pending '+JSON.stringify(keys.result));
          const read=storage.get(name);
          read.onsuccess=()=>{
            const disk=new TextDecoder().decode(read.result.contents);
            resolve(disk.match(/^(scene|recent|revision)=.*$/gm)?.join(' ')||'Empty data');
          };
          read.onerror=()=>resolve('Unreadable');
        };
        keys.onerror=()=>resolve('Unreadable');
        db.close();
      };
    });
  });
  let snapshot=await onDisk();
  for(let i=0;i<60&&!snapshot.includes('scene="tataka"');i++){
    await page.waitForTimeout(500);
    snapshot=await onDisk();
  }
  assert.match(snapshot,/scene="tataka"/);
  console.log('Verified on disk after local storage rejected the write',snapshot);
  await page.reload();
  await play('kosala','ayodhya');
  const updated=await page.evaluate(key=>localStorage.getItem(key),key);
  console.log('Restored values',updated.match(/^(scene|recent|revision)=.*$/gm)?.join(' '));
  assert.match(updated,/recent="ayodhya"/);
  assert.ok(updated.includes('scene="tataka"'),'Old local data overwrote a newer checkpoint on disk');
  console.log('PASS restored the fallback save, then wrote both chapters to local storage');
};
