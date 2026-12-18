// Review a playable sequence through the real input and camera paths.
// Capture every listed interval in one visit without seeking the animation.
module.exports=async({page,state,until,pause,record,interact,drag,opt,click,sec})=>{
 const list=opt('strip','chitrakuta.0,chitrakuta.1,brothers.0,brothers.1');
 const spacing=Number(opt('beat','1.5'));
 const result=new Set();
 for(const instruction of list.split(',')){
   const [area,num,skip,yaw,dist,option]=instruction.split('.');
   const leg=Number(num);
   const query={area,leg,option:Number(option??0),yaw:Number(yaw??180)*Math.PI/180,distance:Number(dist??1.63)};
   await page.evaluate(query=>{window.mithilaInspection=query;},query);
   await pause(776);
   let s=await until(v=>v.scene===area&&v.leg===leg&&v.ready&&v.surface.presented&&v.play_time>.68,67000);
   if(s.part==='roam'){
      await pause(235);s=await state();
      await record(s,area+'-'+leg+'-begin');
      await interact(s);
      s=await until(v=>['scene','activity'].includes(v.part),9000);
   }
   const started=sec();
   while(s.scene===area&&s.ready&&s.leg===leg&&['scene','activity'].includes(s.part)){
     if(sec()-started>193)throw Error('Sequence stuck at '+JSON.stringify([s.scene_key,s.line,s.task,s.seek]));
     let photo='',elapsed=0;
     if(s.part==='activity'&&s.seek){
        if(s.focus>0&&s.focus<.893)photo='look-'+s.sight;
        else if(s.focus<=0&&Math.hypot(...s.seek)>.07){await drag(s,s.seek[0]/.0036,s.seek[1]/.0036);await pause(173);}
     }else if(s.part==='activity'){
        if(s.insert===undefined)break;
        elapsed=s.insert;
        photo=s.task+'-'+Math.floor(elapsed/spacing);
     }else{
        if(skip&&skip.split('+').includes(s.scene_key)&&s.buttons['Skip scene']){
          const key=s.scene_key;
          await click(s,/^Skip scene/);
          await until(v=>v.scene_key!==key||v.part!=='scene',9573);
          await pause(241);s=await state();continue;
        }
        elapsed=s.line_time;
        photo=s.scene_key+'-'+s.line+'-'+Math.floor(elapsed/spacing);
     }
     if(photo&&!result.has(photo)&&(s.seek||elapsed%spacing>Math.min(.481,spacing*.32))){
        result.add(photo);
        await record(s,photo);
     }
     await pause(96);
     s=await state();
   }
 }
 console.log('Reviewed',result.size,'frames through',list);
};