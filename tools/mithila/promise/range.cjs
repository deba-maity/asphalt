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
 await wait(()=>window.ramayanaInputState?.part==='range',120000);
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
 await wait(()=>window.ramayanaInputState.leg===1);
 await pause(380);await shot('trail');
 if(touch){
   const s=await state();
   await tap([.625,.71]);
   await pause(1070);
   const fresh=await state();
   assert(Math.hypot(fresh.hero[0]-s.hero[0],fresh.hero[2]-s.hero[2])>.4,'Ground tap did not move Rama');
   await shot('tap-walk');
 }else{
   await page.keyboard.down('w');
   await wait(()=>window.ramayanaInputState.hero[2]<76.28);
   await page.keyboard.up('w');
   await page.keyboard.down('a');await pause(1650);await shot('stride');
   await pause(2600);await page.keyboard.up('a');await pause(360);
   const s=await state();
   assert(s.hero[0]<-4,'Did not reach tree');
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
 }
 console.log('Passed archery and camera controls');
};
