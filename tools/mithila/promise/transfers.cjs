// Exercise user-visible file selection, confirmation, download and undo
// in an isolated browser. No calls to the profile's internal methods.
const assert=require('node:assert/strict');
const fs=require('node:fs'),path=require('node:path');

module.exports=async({page,pause,state,button,folder})=>{
  const files=['first','second'].map(name=>path.join(folder,name+'.json'));
  const payloads=files.map(p=>JSON.parse(fs.readFileSync(p,'utf8')));
  const available=async(name,timeout=25000)=>{
    await page.waitForFunction(n=>!!window.ramayanaInputState?.buttons?.[n],name,{timeout});
    await pause(180);
  };
  const read=()=>page.evaluate(()=>Object.entries(localStorage)
    .filter(([key])=>key.startsWith('org.bowandbough.ramayana/')&&key.endsWith('.cfg'))
    .map(([key,value])=>[key,value]).sort());
  const choose=async file=>{
    await available('Import a file');
    const chooser=page.waitForEvent('filechooser',{timeout:15000});
    await button('Import a file');
    await (await chooser).setFiles(file);
  };
  const download=async expected=>{
    await available('Export this journey');
    const ready=page.waitForEvent('download',{timeout:12000});
    await button('Export this journey');
    const downloaded=await ready;
    const text=fs.readFileSync(await downloaded.path(),'utf8');
    assert.deepEqual(JSON.parse(text),expected,'Export changed the journey');
    return Buffer.byteLength(text);
  };
  await available('Save transfers',100000);
  await button('Save transfers');
  for(const [i,file] of files.entries()){
    const before=await read();
    await choose(file);
    await available('Replace current journey');
    assert.deepEqual(await read(),before,'File preview changed the save');
    await button('Replace current journey');
    await pause(520);
    assert.notDeepEqual(await read(),before,'Confirmation did not save the new journey');
    console.log('File',i+1,'exported and matched',await download(payloads[i]),'bytes');
  }
  const kept=await read();
  await choose({name:'incomplete.json',mimeType:'application/json',buffer:Buffer.from('[1]')});
  await pause(660);
  assert(!('Replace current journey' in (await state()).buttons));
  assert.deepEqual(await read(),kept);
  await button('Restore previous journey');
  await available('Restore these chapters');
  assert.deepEqual(await read(),kept);
  await button('Restore these chapters');
  await pause(490);
  console.log('Restored original',await download(payloads[0]),'bytes');
  await button('Back to title');
  await available('Save transfers');
  console.log('PASS file preview, replacement, exports, invalid input and restore');
};
