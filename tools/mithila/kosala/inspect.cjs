// For visual review only. Enter through a normal chapter launch so
// streamed resources have been mounted before requesting an isolated mark.
module.exports=async({state,pause,button,page,until,interact,record,shot,opt,flag,axis,stop,drag,click})=>{
 const sequence=opt('list','ayodhya.7.king.1,ayodhya.7.boons.3,farewell.3.wife.1,ganga.0.friend.1,paduka.3.sandals.2,nandigrama.1.consecrate.0');
 const marks=sequence.split(',');
 for(const position of marks){
  const [area,n,key,number='0',yaw,delay='.53',distance]=position.split('.');
  const name=position.replaceAll('.','-');
  const query={area,leg:Number(n),distance:Number(distance??1.68),yaw:yaw?Number(yaw)*Math.PI/180:Math.PI};
  if(key==='walk'&&position.split('.').length>=9){
    const fields=position.split('.');query.x=Number(fields[7])/100;query.z=Number(fields[8])/100;
  }
  if(area==='vatsa'&&(key==='figs'||Number(yaw)===90))query.option=1;
  if(area==='nandigrama'&&key==='wagon')query.option=1;
  if(key==='flowers'||key==='flowers_again'){query.option=1;query.choices={road:'flowers'};}
  if(key==='act'&&area==='ayodhya'&&Number(yaw)===90)query.choices={road:'flowers'};
  await page.evaluate(p=>{window.mithilaInspection=p;},query);
  await pause(885);
  await until(s=>s.scene===area&&s.ready&&s.surface.presented&&s.leg===Number(n)&&s.play_time>.47,61000);
  await pause(463);
  let s=await state();
  // Large encounters can spend several frames compiling their materials.
  // Wait for the game's input lock to clear instead of pressing through it.
  const readyForInput=async current=>current.to_act>0
    ?until(v=>v.part!==current.part||v.scene_key!==current.scene_key||v.to_act<=0,18000)
    :current;
  const skip=async current=>{
    const active=await readyForInput(current);
    if(active.part!=='scene'||active.scene_key!==current.scene_key)return active;
    if(!active.buttons['Skip scene'])return null;
    await click(active,/^Skip scene/);
    return until(v=>v.part!=='scene'||v.scene_key!==active.scene_key,18000);
  };
  if(key==='map'){
    await button('Map');await until(q=>q.map);await pause(480);
  }else if(key&&key!=='walk'){
    if(!['scene','activity'].includes(s.part)){
      if(s.to_go>2.56)throw Error(name+' distance '+s.to_go);
      s=await readyForInput(s);
      if(s.part==='roam')await interact(s);
      s=await until(q=>['activity','scene','range'].includes(q.part),18000);
      await pause(305);s=await state();
    }
    if(key==='act'){
      for(let i=0;i<6&&s.part==='scene';i++){
        const next=await skip(s);
        if(!next)break;
        await pause(153);s=await state();
      }
      if(s.part==='activity'&&s.escort&&Number(number)>0){
        await axis(s,0,-1,false);await pause(Number(number)*1000);await stop();
      }
      if(s.part==='activity'&&s.vessel&&position.split('.').length>=8){
        await drag(s,Number(position.split('.')[7]),Number(position.split('.')[8]||0));
      }
      if(s.part==='activity'&&s.vessel&&Number(number)>0){
        await axis(s,0,-1,true,true);await pause(Number(number)*1000);await stop();
      }
    }else{
      for(let i=0;i<8&&s.part==='scene'&&s.scene_key!==key;i++){
        const next=await skip(s);
        if(!next)break;
        await pause(247);s=await state();
      }
      if(s.part==='activity'&&s.insert!==undefined)s=await until(q=>q.part==='scene',8200);
      if(s.scene_key!==key)throw Error('missing '+name+' got '+s.scene_key+' '+s.part);
      while(s.part==='scene'&&s.line<Number(number)){
        if(s.to_act<=0&&s.buttons.Next){
          const line=s.line;await click(s,/^Next$/);s=await until(v=>v.part!=='scene'||v.line!==line||v.scene_key!==s.scene_key,7000);
        }
        await pause(247);s=await state();
      }
    }
  }
  const wait=delay==='.53'?530:Number(delay);
  const clip=flag('movie')?Math.min(90000,Math.max(1,Number(opt('clip-ms','6500')))):0;
  if(clip)await page.evaluate(id=>window.ramayanaMotion(id,true),name);
  if(flag('forest-actions')&&key==='act'&&s.activity){
    const ok=await require('../dandaka/inputs.cjs')({state,pause,page,axis,stop,record,interact},name,s);
    if(clip)await page.evaluate(()=>window.finishRamayanaMotion());
    await record(await state(),name);
    if(!ok)throw Error('Incomplete control test for '+name);
    continue;
  }
  await pause(wait);
  s=await state();
  await record(s,name);
  if(clip){
    await pause(Math.max(0,clip-wait));
    await page.evaluate(()=>window.finishRamayanaMotion());
  }
  if(s.map){await button('Close');await pause(236);}
 }
 console.log('Reviewed '+marks.length+' shots.');
};
