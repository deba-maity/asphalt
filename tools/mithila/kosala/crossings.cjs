// A real keyboard or touch crossing, including the midstream prayer.
// Inspection loads the bank. All motion after that comes through controls.
module.exports=async({page,touch,until,pause,record,state,interact,sec,drag,axis,stop,click,flag})=>{
  for(const [area,leg,key] of [['ganga',6,'prayer'],['prayaga',3,'yamuna']]){
    await page.evaluate(p=>{window.mithilaInspection=p;},{area,leg,distance:1.02,yaw:Math.PI});
    let s=await until(s=>s.ready&&s.scene===area&&s.leg===leg&&s.surface?.presented&&s.play_time>.61,62000);
    await pause(484);await record(await state(),area+'-bank');
    await interact(s);
    await until(q=>q.part==='activity',6700);
    const limit=sec()+205;
    const seen=new Set();
    let prayer=false,finish=false,seenBehind=false;
    while(sec()<limit){
      await pause(touch?85:56);s=await state();
      if(s.leg!==leg){
        await stop();
        if(!prayer)throw Error('No prayer on '+area);
        if(s.leg!==leg+1)throw Error('Lost progress after landing');
        await pause(384);await record(await state(),area+'-ashore');
        finish=true;break;
      }
      if(s.part==='scene'){
        await stop();
        if(s.scene_key!==key)throw Error('Wrong scene at '+area);
        if(!prayer){
          prayer=true;
          if(Math.abs(s.hero[2])>14)throw Error('Prayer on the bank');
          await pause(1589);await record(await state(),area+'-prayer');
          if(flag('skip'))await click(await state(),/Skip scene/);
        }
        continue;
      }
      if(!s.vessel)continue;
      const r=s.vessel;
      if(r.index<2&&!seenBehind){
        await drag(s,-267,-196);await pause(513);await record(await state(),area+'-overboard');
        await drag(s,267,196);await pause(387);
        seenBehind=true;
      }
      if(!seen.has(r.index)&&[2,4,6,9].includes(r.index)){
        seen.add(r.index);await record(s,area+'-way-'+r.index);
      }
      const diff=Math.atan2(Math.sin(r.course-r.heading),Math.cos(r.course-r.heading));
      const x=Math.max(-1,Math.min(1,-2.41*(diff-r.rudder*.196)));
      const z=-Math.max(0,1-Math.abs(diff)*.871);
      if(r.idle>6.3)throw Error('Stranded '+JSON.stringify(r));
      await axis(s,x,z,false,true);
    }
    if(!finish)throw Error('No landing on '+area);
  }
  console.log('Two crossings, prayers amidships and two landings.');
};
