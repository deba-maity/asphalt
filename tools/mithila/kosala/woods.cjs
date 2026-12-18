module.exports=async(api)=>{
 const {page,state,pause,record,interact,click,until,stop,sec,log}=api;
 const forage=require('./forage.cjs')(api);
 for(const [option,key] of [[1,'gather'],[0,'hunt']].filter(([k,v])=>!api.opt('only')||v===api.opt('only'))){
   await page.evaluate(option=>{window.mithilaInspection={area:'vatsa',leg:1,option,distance:1.47,yaw:Math.PI};},option);
   let s=await until(x=>x.scene==='vatsa'&&x.ready&&x.part==='roam'&&x.leg===1&&x.to_go<2.18&&x.play_time>.89,92000);
   const enter=async()=>{
     const pose=await until(x=>x.to_act<=0&&x.field===key&&x.part==='roam'&&x.surface?.presented);
     await pause(384);
     log('Interact '+key+' '+JSON.stringify([pose.play_time,pose.to_go,pose.buttons]));
     await interact(await state());
     await pause(696);
     const view=await state();
     if(view.part==='roam'&&view.to_act<=0){
       log('Check for tap during scene transition '+key+' '+JSON.stringify([view.play_time,view.field,view.to_go]));
       await interact(view);
     }
     const line=await until(q=>q.part==='scene');
     await click(line,/^Skip scene/);
     const active=await until(v=>v[key]&&v.part==='activity'&&v.to_act<=0,16000);
     await record(active,'enter-'+key);
     return active;
   };
   s=await enter();
   await click(s,/^Other path/);
   await until(x=>x.part==='roam'&&x.to_act<=0,8500);
   log('Left '+key+' at will');
   await pause(246);s=await enter();
   const time=sec()+108;
   while(sec()<time&&s.part==='activity'){
     await forage(s);await pause(72);s=await state();
   }
   await stop();
   if(s.leg!==2||s.decisions.meal!==(option?'figs':'venison'))throw Error('Failed '+key+' '+JSON.stringify([s.leg,s.decisions,s.hunt,s.gather]));
   if(key==='hunt'&&api.flag('miss')&&s.decisions.venison<2)throw Error('Miss did not register');
   await pause(661);
   await record(await state(),'complete-'+key);
   await click(await state(),/^Map/);
   await until(x=>x.map);await pause(480);
   await click(await state(),/^Close/);
   await until(x=>!x.map);await pause(243);
   log('Verified '+key+' '+JSON.stringify(s.decisions));
 }
};
