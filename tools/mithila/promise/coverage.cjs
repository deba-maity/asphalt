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
 const list=opt('shots','ford-1:scene,ford-1:puzzle,ford-3,ford-5:puzzle,city-0,city-1:puzzle,city-3,city-5,city-6:puzzle,court-0,court-1,court-4:puzzle,court-6:puzzle,court-8:scene,janaka-0,vigil-3,vigil-8:scene,vigil-12,wedding-0,wedding-1,wedding-2,wedding-3,wedding-5,wedding-8,wedding-9');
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
   if(leg!==0){
    await issue({area:'line',leg});
    await page.waitForFunction(l=>window.ramayanaInputState.line===l,leg,{timeout:7000});
   }
   await pause(+(duration|| (leg===8?2420:1170)));
   await capture(token.replaceAll(':','-'));
   continue;
  }
  const site=['site','use','act','begin'].includes(type);
  const request={area,leg,option,distance:['scene','puzzle','reward','use','act','begin'].includes(type)?1.94:+(duration||6),yaw:Math.PI};
  // Optional angles are in degrees, for checking scenery from the actual
  // orbit camera without overriding the framing of a spoken scene.
  if(heading)request.yaw=Number(heading)*Math.PI/180;
  if(pitch)request.pitch=Number(pitch)*Math.PI/180;
  if(site)request.round=option;
  await issue(request);
  await page.waitForFunction(({area,leg})=>{
   const s=window.ramayanaInputState;
   return s.ready&&s.scene===area&&s.part==='roam'&&s.leg===leg&&!window.mithilaInspection;
  },{area,leg},{timeout:65000});
  // A cold start restores position first. Apply custom camera angles after
  // the walk exists, as on a repeat shot in an already loaded district.
  if(site||heading||pitch) {
    await issue(request);
    await page.waitForFunction(()=>!window.mithilaInspection);
  }
  await pause(820);
  if(['use','act','begin'].includes(type)){
    await wait(()=>window.ramayanaInputState.to_go<2.58&&window.ramayanaInputState.to_act<=0,9000);
    await page.keyboard.press('e');
    if(type==='act')await wait(()=>['valve','dance','mirror'].includes(window.ramayanaInputState.field),8500);
    await pause(+(duration|| (type==='begin'?720:1350)));
  }
  if(['scene','puzzle','reward'].includes(type)){
   await wait(()=>window.ramayanaInputState.to_act<=0,9000);
   await page.keyboard.press('e');
   await pause(280);
   if(type==='puzzle'||type==='reward'){
    const s=await state();
    if(s.part==='scene') await page.keyboard.press('f');
   }
   if(type==='reward'){
      await wait(()=>window.ramayanaInputState.part==='puzzle',7000);
      for(let i=0;i<200;i++){
        const current=await state();
        if(current.part==='reveal')break;
        if(current.part!=='puzzle')throw Error('Expected a reward '+JSON.stringify(current).slice(0,350));
        if(!current.solved&&!current.waiting&&current.to_act<=0&&current.hint>=0){
           const p=current.anchors[current.hint];
           const box=page.viewportSize();
           await page.mouse.click(p[0]*box.width,p[1]*box.height);
        }
        await pause(165);
      }
   }
   await pause(+(duration|| (type==='scene'?1660:720)));
  }
  await capture(token.replaceAll(':','-'));
 }
};
