// Mobile orientation and held input, using only browser events after loading
// an isolated mark. Run in a fresh touch context with the inspection fixture.
module.exports=async({page,state,pause,button,until,click,shot,width,height,axis,stop,record,interact,touch})=>{
 if(!touch)throw Error('Use --touch for orientation');
 const expect=(ok,problem)=>{if(!ok)throw Error(problem);};
 const visit=async(area,leg,distance)=>{
   await page.evaluate(q=>{window.mithilaInspection=q;},{area,leg,distance,yaw:Math.PI});
   await pause(810);
   return until(s=>s.scene===area&&s.leg===leg&&s.ready&&s.part==='roam'&&s.surface.presented,65000);
 };
 async function turn(name,held=false){
   await page.setViewportSize({width:height,height:width});await pause(1085);
   expect(await page.locator('#rotation').isVisible(),'Missing orientation message in '+name);
   if(held)await stop();
   await shot('portrait-'+name);
   const frozen=await until(s=>s.mode==='pause');
   await page.setViewportSize({width,height});await pause(1255);
   const still=await state();
   expect(still.mode==='pause'&&still.play===frozen.play&&still.film===frozen.film,'Unpaused during turn in '+name);
   await shot('pause-'+name);
   if(name==='opening'){
     expect(still.journal?.key==='home','Lost the balcony conversation');
     await button('Listen');
     await until(s=>s.journal?.voice);
     await pause(316);
     await shot('journal');
   }
   await button('Resume');
   const back=await until(s=>s.mode==='travel'&&s.ready);
   expect(back.move_finger===-1&&back.action_finger===-1&&!back.held,'Latched input on resume '+name);
   await pause(518);
   await record(await state(),'resumed-'+name);
   console.log('Verified rotation while',name);
 }
 await turn('opening');
 await click(await state(),/^Skip scene/);
 await until(s=>s.part==='roam');
 await pause(424);
 await button('Map');await until(s=>s.map);
 await button('Travel map');await until(s=>s.map&&s.buttons['Local map']);
 await turn('map');
 const chart=await state();
 expect(chart.map&&chart.buttons['Local map'],'Map dismissed during pause');
 await button('Close');await until(s=>!s.map);
 const road=await visit('ayodhya',3,13.9);
 await pause(540);
 await axis(road,0,-1,true);
 await until(s=>s.walk_speed>1.5,4900);
 await turn('running',true);
 await pause(860);
 expect((await state()).walk_speed<.1,'Kept running after turn');
 const chariot=await visit('tamasa',0,1.67);await pause(582);
 await interact(chariot);
 const initial=await until(s=>s.vessel,13029);
 await axis(initial,0,-1,false,true);
 await until(s=>s.vessel?.speed>.543,6902);
 await turn('driving',true);
 const rest=await until(s=>s.vessel&&Math.abs(s.vessel.speed)<.1,6043);
 expect(rest.vessel.index===initial.vessel.index,'Chariot left the start without input');
 await button('Pause');await until(s=>s.mode==='pause');
 await button('Display and sound');await until(s=>s.mode==='settings');
 await button('HD');await pause(847);await button('Back');
 await until(s=>s.mode==='pause');await button('Resume');
 const back=await until(s=>s.mode==='travel'&&s.quality===1&&s.vessel,24035);
 await record(back,'driving-hd');
 await axis(back,0,-1,false,true);
 await until(s=>s.vessel?.speed>1.5,5903);await stop();
 await record(await state(),'drive-again');
 console.log('Held input cleared, map retained, driving after quality change');
};
