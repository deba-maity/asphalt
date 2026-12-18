// Enter Chapter II from a clean title and again after completing Chapter I.
// The scene shortcut is available in the local inspection harness only.
module.exports=async({page,state,button,shot,record,until,pause,click,log})=>{
 const packs=async()=>page.evaluate(()=>[...new Set(performance.getEntriesByType('resource')
   .map(entry=>entry.name.match(/\/packs\/([a-z]+)-\d+\.bin/)?.[1]).filter(Boolean))]);
 const direct=await packs();
 if(direct.includes('assembly')||!direct.includes('kosala'))throw Error('Wrong direct-start downloads '+direct);
 const title=async()=>{
   await button('Pause');
   await until(s=>s.mode==='pause');
   await button('Return to title');
   const menu=await until(s=>s.mode==='menu');
   await pause(450);
   return menu;
 };
 await button('Skip scene');
 const start=await until(s=>s.part==='roam'&&s.leg===1,17000);
 const menu=await title();
 if(!menu.buttons['Continue Ayodhya']||menu.buttons['Continue Ayodhya'][1]>=menu.buttons['Begin in Mithila'][1])throw Error('Save slot missing');
 if(menu.buttons['Revisit a place']){
   await button('Revisit a place');
   const list=await until(s=>s.mode==='chapters');
   if(Object.keys(list.buttons).some(n=>/two promises/i.test(n)))throw Error('Visit menu spoiled the next area');
   await pause(461);await shot('first-places');
   await click(list,/coronation road/i);
   const flashback=await until(s=>s.mode==='travel'&&s.ready&&s.surface.presented);
   if(flashback.saving||flashback.leg!==0||flashback.history!==0||flashback.saved.leg!==start.saved.leg)throw Error('Revisit changed the story');
   await pause(854);await record(await state(),'opening-revisited');
   await button('Pause');
   const paused=await until(s=>s.mode==='pause');
   await pause(402);await shot('revisit-pause');
   await click(paused,/Retry checkpoint/);
   await pause(620);await until(s=>s.mode==='travel'&&s.ready&&!s.saving&&s.leg===0);
   const otherTitle=await title();
   if(!otherTitle.buttons['Continue Ayodhya'])throw Error('Retry lost main progress');
   log('Replay via places, pause and retry protected both saves');
 }else if(start.visits!==undefined)throw Error('No visit menu');
 await button('Begin in Mithila');
 await until(s=>s.scene==='road'&&s.film_ready,50000);
 await pause(762);await shot('first-chapter');
 await button('Skip scene');
 const road=await until(s=>s.scene==='ford'&&s.ready&&s.surface.presented,70000);
 await record(road,'ford');
 await page.evaluate(()=>{window.mithilaInspection={area:'wedding'};});
 const ceremony=await until(s=>s.scene==='wedding'&&s.film_ready,75000);
 await pause(1342);await shot('wedding');
 await click(ceremony,/Skip scene/);
 const complete=await until(s=>s.mode==='chapter_end'&&s.buttons['Continue to Ayodhya'],12000);
 await pause(500);await shot('onward');
 await click(complete,/Continue to Ayodhya/);
 const restored=await until(s=>s.scene==='ayodhya'&&s.ready&&s.surface.presented,75000);
 await record(restored,'returned');
 if(start.leg!==restored.leg||restored.part!=='roam'||restored.checkpoint!=='ford')throw Error('Switch overwrote progress');
 const results=await title();
 if(!results.buttons['Continue Ayodhya']||!results.buttons['Continue Mithila'])throw Error('No independent saves');
 await shot('two-saves');
 const all=await packs();
 if(!all.includes('assembly'))throw Error('Missing court download');
 log('Chapter switch verified '+direct+' to '+all);
};
