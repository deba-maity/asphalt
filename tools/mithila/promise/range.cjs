// Browser inputs only. Use the inspection harness for close-ups of the two crossings.
const assert=require('node:assert/strict');
module.exports=async ({page,wait,pause,shot,state,button,width,height,touch,opt,log})=>{
 const tap=async([x,y])=>touch?page.touchscreen.tap(x*width,y*height):page.mouse.click(x*width,y*height);
 const check=async legend=>{
   const s=await state();
   const r=Math.hypot(...s.camera.eye.map((v,i)=>v-s.hero[i]-(i===1?1.19:0)));
   assert(r>=2.59,'Unsafe camera distance '+r);
   log(legend+' radius '+r+' yaw '+s.camera.yaw+' position '+s.hero.join('/'));
 };
 const visit=async (leg,distance,option=0)=>{
   await page.evaluate(x=>window.mithilaInspection=x,{area:'ford',leg,distance,option});
   await wait(()=>!window.mithilaInspection);
   await page.waitForFunction(n=>window.ramayanaInputState?.part==='roam'&&window.ramayanaInputState.leg===n,leg);
   await pause(850);
 };
 const q=Number(opt('quality','0'));
 if(q){
   await button('Display and sound');await pause(440);
   await button(q===1?'HD':'Ultra HD');await pause(550);await button('Back');await pause(550);
 }
 await button('Begin in Mithila');
 await wait(()=>window.ramayanaInputState?.film_ready);
 await button('Skip scene');
 await wait(()=>window.ramayanaInputState?.scene==='ford'&&window.ramayanaInputState?.ready&&window.ramayanaInputState.part==='roam',120000);
 await pause(950);
 await button('Bow practice');
 await wait(()=>window.ramayanaInputState?.part==='range',10000);
 await pause(1850);
 await shot('practice');
 const x=(await state()).targets[0];
 if(!touch){
   await page.mouse.move(x[0]*width,x[1]*height);await page.mouse.down();
   await wait(()=>window.ramayanaInputState.pull>.95);
   await shot('held');
   await page.keyboard.press('Escape');await page.mouse.up();
   await wait(()=>window.ramayanaInputState.mode==='pause');
   await button('Resume');await pause(615);
   assert((await state()).shots===0,'Unexpected shot on pause');
 }
 await tap([.74,.28]);
 await wait(()=>window.ramayanaInputState.shots===1&&window.ramayanaInputState.fire);
 assert((await state()).targets.length===3,'Miss counted as hit');
 for(let i=0;i<3;i++){
   const s=await state();
   await tap(s.targets[0]);
   if(i!==2)await page.waitForFunction(n=>window.ramayanaInputState.targets.length===n&&window.ramayanaInputState.fire,2-i);
 }
 await wait(()=>window.ramayanaInputState.score===30);
 await shot('three-hits');
 await wait(()=>window.ramayanaInputState.leg===1&&window.ramayanaInputState.part==='roam');
 await pause(380);await shot('trail');
 assert((await state()).water_gain<.01,'Audible water at the starting line');
 if(touch){
   await button('Map');await pause(300);await shot('map');await button('Close');await pause(390);
   await button('Bow practice');await wait(()=>window.ramayanaInputState.part==='range');
   await button('Leave range');await wait(()=>window.ramayanaInputState.part==='roam');
   await pause(480);
   await button('Roll');await wait(()=>window.ramayanaInputState.rolling);await shot('tuck');
   await wait(()=>!window.ramayanaInputState.rolling);
   assert((await state()).hero[2]<75,'Touch roll failed');
   const s=await state();
   await tap([.625,.71]);
   await pause(1070);
   const fresh=await state();
   assert(Math.hypot(fresh.hero[0]-s.hero[0],fresh.hero[2]-s.hero[2])>.4,'Ground tap did not move Rama');
   await shot('tap-walk');
 }else{
   await page.keyboard.down('w');
   await wait(()=>window.ramayanaInputState.hero[2]<75.40);
   await page.keyboard.up('w');
   await page.keyboard.down('a');await pause(1650);await shot('stride');
   await pause(2600);await page.keyboard.up('a');await pause(360);
   const s=await state();
   assert(s.hero[0]<-4,'Did not reach tree');
   await page.keyboard.press('r');await pause(320);
   assert(!(await state()).rolling,'Rolling through a tree');
   await page.mouse.move(width*.65,height*.36);
   await page.mouse.down();
   await page.mouse.move(width*.65+1.57/.005*width/s.logical[0],height*.36,{steps:11});
   await page.mouse.up();
   await pause(480);await check('tree');await shot('tree');
   assert(Math.abs((await state()).camera.yaw)>1.25);
   await page.mouse.wheel(0,-3150);await pause(500);await check('zoom');
   await page.keyboard.press('v');await pause(450);await check('centre');
   await page.keyboard.press('m');await pause(380);await shot('map');await page.keyboard.press('m');
   await visit(1,6);
   await shot('pontoon');
   await page.keyboard.down('w');await pause(4640);await page.keyboard.up('w');await shot('bridge');
   await visit(1,6,1);await shot('stones');
   await visit(2,1.7);
   await page.keyboard.press('e');await wait(()=>window.ramayanaInputState.part==='scene');
   await pause(720);await button('Skip scene');
   await wait(()=>window.ramayanaInputState.part==='range');await pause(850);
   await shot('gate');
   await tap((await state()).targets[0]);
   await wait(()=>window.ramayanaInputState.part==='reveal');await pause(650);await shot('release');
   await pause(2440);await shot('drain');
   await wait(()=>window.ramayanaInputState.part==='roam');
   await pause(510);await shot('cross');await check('cross');
   const bank=await state();
   assert(bank.water_gain>.08,'No river near the bank');
   await page.keyboard.down('Shift'); await page.keyboard.down('w');
   await wait(()=>window.ramayanaInputState.rig.clip==='agile/Sprint'&&window.ramayanaInputState.walk_speed>5.5,9000);
   log('sprint '+(await state()).walk_speed);
   await shot('sprint');
   await page.keyboard.press('r');
   await wait(()=>window.ramayanaInputState.rolling,5000);
   await wait(()=>window.ramayanaInputState.roll_age>.23,5000);
   await shot('tuck');
   await wait(()=>!window.ramayanaInputState.rolling,5000);
   await shot('recovery');
   await wait(()=>window.ramayanaInputState.hero[2]<-21.8,30000);
   await page.keyboard.up('w');await page.keyboard.up('Shift');await pause(700);
   const arrival=await state();
   log('station '+arrival.hero+' '+arrival.station);
   assert.equal(arrival.station,2);
   await shot('second-line');
   await page.keyboard.press('e');await wait(()=>window.ramayanaInputState.part==='range',6000);
   await pause(420);await shot('pendulum');
   for(let n=0;n<10;n++){
     await wait(()=>window.ramayanaInputState.fire||window.ramayanaInputState.part==='roam',7000);
     const start=await state();
     if(start.part==='roam')break;
     const x=start.targets[0][0];await pause(150);
     const live=await state(),point=live.targets[0];
     const dx=point[0]-x;
     point[0]+=Math.sign(dx)*.058;
     await tap(point);
     await wait(()=>!window.ramayanaInputState.fire,3000);
     await pause(450);
   }
   await wait(()=>window.ramayanaInputState.part==='roam',6000);
   const end=await state();
   assert.equal(end.leg,3);
   assert(Math.hypot(...end.hero.map((v,i)=>v-arrival.hero[i]))<.06,'Practice lost the return point');
   await shot('return');
 }
 console.log('Passed archery and camera controls');
};
