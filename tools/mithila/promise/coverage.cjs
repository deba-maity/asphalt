const fs=require('node:fs');
const path=require('node:path');

module.exports=async({page,wait,pause,shot,state,output,button,opt})=>{
 const quality=Number(opt('quality','0'));
 if(quality){
  await button('Display and sound');
  await wait(()=>window.ramayanaInputState.mode==='settings');
  await button(['Smooth','HD','Ultra HD'][quality]);
  await pause(400);
  await button('Back');
 }
 const list=opt('shots','ford-1,ford-1-1,ford-2:scene,ford-3,city-0,city-1:scene,court-0,court-1:scene,court-2:scene,janaka-0,vigil-3,vigil-4:scene,vigil-5,wedding-0,wedding-1,wedding-2,wedding-3,wedding-5,wedding-8,wedding-9');
 const photos=[];
 const issue=async args=>{await page.evaluate(x=>window.mithilaInspection=x,args);};
 const capture=async id=>{
  // GPU readback can stall a browser frame. Preserve the same timing and
  // scene changes for the control run, with screenshot capture disabled.
  const start=await page.evaluate(()=>performance.now());
  if(opt('capture','on')!=='off')await shot(id);
  const end=await page.evaluate(()=>performance.now());
  fs.appendFileSync(path.join(output,'readbacks.jsonl'),JSON.stringify({id,start,end})+'\n');
  const s=await state();
  photos.push([id,s.scene,s.line,s.part,s.stats,s.surface?.pixels,s.to_go,s.time]);
  fs.writeFileSync(path.join(output,'photos.json'),JSON.stringify(photos,null,1));
  console.log(id,s.scene,s.part,s.line,s.stats,s.surface?.pixels);
 };
 for(const token of list.split(',')){
  const [name,type='walk',duration='',heading='',pitch='']=token.split(':');
  const [area,step='0',optIndex='0']=name.split('-');
  const leg=Number(step),option=Number(optIndex);
  if(['road','janaka','wedding','thunder','lift'].includes(area)){
   const prev=await state();
   if(prev.scene!==area||!prev.film_ready){
    await issue({area});
    await page.waitForFunction(id=>window.ramayanaInputState.scene===id&&window.ramayanaInputState.film_ready,area,{timeout:55000});
   }
   if(type==='memory' && area==='janaka'){
    const start=(await state()).film;
    for(let i=0;i<20;i++){
     const moment=start+1.75+i*.345;
     await page.waitForFunction(t=>window.ramayanaInputState.film>=t||window.ramayanaInputState.line>0,moment,{timeout:12000});
     await capture('assembly-'+i);
    }
    continue;
   }
   if(leg!==0){
    await issue({area:'line',leg});
    await page.waitForFunction(l=>window.ramayanaInputState.line===l,leg,{timeout:7000});
   }
   await pause(+(duration|| (leg===8?2420:1170)));
   await capture(token.replaceAll(':','-'));
   continue;
  }
  // Enter the optional range through its in-game action near the invitation.
  if(area==='ford'&&leg===0&&type==='range'){
   await issue({area,leg,option,distance:1.31,yaw:Math.PI});
   await wait(()=>window.ramayanaInputState.scene==='ford'&&window.ramayanaInputState.ready&&window.ramayanaInputState.part==='roam'&&!window.mithilaInspection,65000);
   await pause(930);await page.keyboard.press('e');
   await wait(()=>window.ramayanaInputState.scene==='ford'&&window.ramayanaInputState.part==='range',65000);
   await pause(+(duration||750));
   await capture(token.replaceAll(':','-'));
   continue;
  }
  const request={area,leg,option,distance:['scene','use'].includes(type)?1.94:+(duration||6),yaw:Math.PI};
  // Optional angles are in degrees, for checking scenery from the actual
  // orbit camera without overriding the framing of a spoken scene.
  if(heading)request.yaw=Number(heading)*Math.PI/180;
  if(pitch)request.pitch=Number(pitch)*Math.PI/180;
  await issue(request);
  await page.waitForFunction(({area,leg})=>{
   const s=window.ramayanaInputState;
   return s.ready&&s.scene===area&&s.part==='roam'&&s.leg===leg&&!window.mithilaInspection;
  },{area,leg},{timeout:65000});
  // A cold start restores position first. Apply custom camera angles after
  // the walk exists, as on a repeat shot in an already loaded district.
  if(heading||pitch) {
    await issue(request);
    await page.waitForFunction(()=>!window.mithilaInspection);
  }
  await pause(820);
  if(type==='depart'&&area==='city'&&leg===0){
   await wait(()=>window.ramayanaInputState.to_go<2.58&&window.ramayanaInputState.to_act<=0,9000);
   const mark=(await state()).company.malini;
   await page.keyboard.press('e');
   await wait(()=>window.ramayanaInputState.part==='scene');
   await pause(1210);
   await capture(name+'-guidance-'+duration);
   const here=(await state()).company.malini;
   if(Math.hypot(here[0]-mark[0],here[2]-mark[2])>.05)throw Error('Guide jumped into road');
   await page.keyboard.press('f');
   await wait(()=>window.ramayanaInputState.leg===1);
   let clearance=Infinity;
   await page.keyboard.down('Shift');
   await page.keyboard.down('w');
   try{
    for(let frame=0;frame<34;frame++){
     await pause(55);
     const {company:{rama,malini}}=await state();
     clearance=Math.min(clearance,Math.hypot(rama[0]-malini[0],rama[2]-malini[2]));
    }
   }finally{
    await page.keyboard.up('w');
    await page.keyboard.up('Shift');
   }
   if(clearance<.61)throw Error('Passed through guide '+clearance);
   await capture(name+'-leaving-'+duration);
   continue;
  }
  if(type==='watch'){
   for(let i=0;i<6;i++){
    await capture(name+'-pause-'+i);
    await pause(1110);
   }
   continue;
  }
  if(['scene','use'].includes(type)){
    await wait(()=>window.ramayanaInputState.to_go<2.58&&window.ramayanaInputState.to_act<=0,9000);
    await page.keyboard.press('e');
    await pause(+(duration||1660));
  }
  if(type==='map'){
    await button('Map');await wait(()=>window.ramayanaInputState.map);
    await pause(350);await capture(token.replaceAll(':','-'));
    await button('Close');await wait(()=>!window.ramayanaInputState.map);
    continue;
  }
  if(type==='sprint'){
    await page.keyboard.down('Shift');await page.keyboard.down('d');
    await wait(()=>window.ramayanaInputState.walk_speed>5.4,7500);
    for(let i=0;i<4;i++)await capture('run-'+i);
    await page.keyboard.press('r');await wait(()=>window.ramayanaInputState.rolling,3000);
    await page.keyboard.up('d');await page.keyboard.up('Shift');
    for(let i=0;i<6;i++)await capture('roll-'+i);
    continue;
  }
  await capture(token.replaceAll(':','-'));
 }
};
