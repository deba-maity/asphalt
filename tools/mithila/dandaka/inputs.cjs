// Browser control test for the forest battles. Read the same QA snapshot as
// the route checker and press ordinary keys. Never set a battle result.
const assert=require('node:assert/strict');

module.exports=async({state,pause,page,axis,stop,record,interact},name,initial)=>{
 const mode=initial.activity?.mode;
 if(mode==='soar'){
   const start=Date.now();
   let mid=false,last='',marked=0,lastTap=-1e3,altitude=0;
   try{
     while(Date.now()-start<82000){
       const s=await state(),bird=s.activity?.soar;
       if(!bird)break;
       const desc=bird.state+'-'+bird.point;
       if(desc!==last){console.log(name,desc,'height',bird.altitude,'metres',bird.length);last=desc;}
       altitude=Math.max(altitude,bird.altitude);
       marked=Math.max(marked,s.activity.count);
       if(bird.state==='flight'){
         if(!mid&&bird.length>17){
           mid=true;
           await record(s,name+'-air');
         }
         if(bird.ready){
           await stop();
           if(s.activity.ready&&Date.now()-lastTap>410){
             await interact(s);lastTap=Date.now();
           }
         }else if(bird.point===0&&bird.distance>6){
           await axis(s,0,-1);
         }else{
           await stop();
           if(!bird.assist&&s.activity.ready&&Date.now()-lastTap>615){
             await interact(s);lastTap=Date.now();
           }
         }
       }else if(bird.state==='land'){
         await stop();await pause(870);await record(await state(),name+'-landing');
         await pause(2750);break;
       }
       await pause(66);
     }
   }finally{await stop();}
   const complete=!(await state()).activity?.soar;
   console.log(name,'marked',marked,'high point',altitude,'complete',complete);
   return marked===4&&complete;
 }
 if(mode==='silk'){
   assert.equal(initial.activity.silk.chosen,1);
   await pause(630);
   await axis(initial,1,0);
   try{
     await page.waitForFunction(()=>window.ramayanaInputState.activity?.silk?.chosen===2,null,{timeout:4200});
   }finally{await stop();}
   await pause(510);
   const bells=await state();
   assert.equal(bells.activity.silk.chosen,2);
   await record(bells,name+'-bells');
   await interact(bells);
   await page.waitForFunction(()=>window.ramayanaInputState.activity?.silk?.state==='receive',null,{timeout:6000});
   const receiving=await state();
   assert.equal(receiving.activity.silk.chosen,2);
   console.log(name,'bells chosen, handoff started',receiving.activity.silk);
   await pause(2630);
   await page.waitForFunction(()=>!window.ramayanaInputState.activity?.silk,null,{timeout:8000});
   return true;
 }
 const supported=['grip','intercept','flank','last','commanders','triple','mace'];
 assert(supported.includes(mode),'Unsupported combat mark '+name+' '+mode);
 const start=Date.now();
 let last='',previous=-100,actions=0,s=initial,attempts=0,done=0;
 const act=async(s,key='e')=>{
   if(Date.now()-previous<133)return;
   if(key==='e')await interact(s);
   else await page.keyboard.press(key);
   previous=Date.now();actions++;
 };
 const steer=async(s,x,z)=>{
   const major=Math.max(Math.abs(x),Math.abs(z));
   if(major<.048)return stop();
   return axis(s,Math.abs(x)<major*.48?0:x/major,Math.abs(z)<major*.48?0:z/major);
 };
 try{
  while(Date.now()-start<48000){
    const a=s.activity;
    if(s.leg!==initial.leg||s.part!=='activity'||!a||a.mode!==mode)break;
    const duel=a.melee;
    const desc=[mode,duel?.state||'aim',a.count,a.attempts].join(' ');
    if(last!==desc){console.log(name,desc,Math.round((Date.now()-start)/10)/100);last=desc;}
    done=Math.max(done,a.count);
    attempts=Math.max(attempts,a.attempts);
    if(done===a.total&&mode!=='last'){
      await stop();
      // Include the resolution of the action and any handoff to dialogue.
      await pause(1720);
      s=await state();
      break;
    }
    if(attempts>1)break;
    if(duel){
      if(a.open&&['intercept','grip'].includes(mode))await stop();
      else await steer(s,...duel.seek);
      if(a.ready){
        if(mode==='last'){
          if(duel.state==='windup'&&duel.progress>.782)await act(s);
          if(duel.state==='back'){await stop();await act(s);}
          if(duel.state==='open'&&(a.open||a.need_draw))await act(s);
        }else if(a.open)await act(s);
      }
    }else if(mode==='flank'){
      if(a.ready&&!a.flight_lane?.past&&a.phase>.696)await act(s,'r');
      if(!a.aligned)await steer(s,a.footing[0]-a.x,a.footing[1]-a.z);
      else {await stop();if(a.open&&a.ready)await act(s);}
    }
    await pause(49);s=await state();
  }
 }finally{await stop();}
 const advanced=s.leg!==initial.leg||s.part!=='activity'||done>=initial.activity.total;
 console.log(name,JSON.stringify({advanced,actions,attempts,done,mode,hits:s.activity?.hits}));
 if(!advanced)console.log('Activity remained',JSON.stringify(s.activity).slice(0,512));
 if(advanced)await pause(860);
 await record(await state(),name+'-result',false);
 return advanced;
};
