module.exports=async({page,wait,pause,button,state,shot,width,height})=>{
 const portrait=async()=>{await page.setViewportSize({width:height,height:width});await pause(1380);};
 const landscape=async()=>{await page.setViewportSize({width,height});await pause(1270);};
 await portrait();await shot('portrait');
 if(!await page.locator('#rotation').isVisible())throw Error('Rotation message missing');
 await landscape();
 await button('Begin in Mithila');
 await wait(()=>window.ramayanaInputState?.film_ready);
 await pause(1090);await shot('opening');
 for(const id of ['opening','ford']){
   await portrait();await shot(id+'-turn');
   await landscape();await shot(id+'-pause');
   if((await state()).mode!=='pause')throw Error('Missing pause during '+id);
   await button('Resume');await pause(980);
   await shot(id+'-resume');
   if(id==='opening'){
    await button('Skip scene');
    await wait(()=>window.ramayanaInputState.scene==='ford'&&window.ramayanaInputState.ready,95000);
    await pause(1900);
   }
 }
 // The ford now opens in optional archery practice. Leave the range
 // with its normal touch button before exercising the travel map.
 if((await state()).part==='range'){
   await button('Skip practice');
   await wait(()=>window.ramayanaInputState.part==='roam'&&window.ramayanaInputState.buttons.Map,20000);
 }
 await button('Map');await pause(470);await shot('map');
 await button('Close');await pause(490);
 await button('Pause');await pause(840);
 console.log('Pause controls',Object.keys((await state()).buttons));
 await button('Display and sound');await pause(960);await shot('display');
 await button('HD');await pause(1800);await shot('hd');
 await button('Back');await pause(510);
 await button('Resume');await pause(3500);await shot('recovered');
 const s=await state();
 if(!s.ready||s.quality!==1||s.map||s.move_finger!==-1)throw Error('Bad state after settings or rotation');
};
