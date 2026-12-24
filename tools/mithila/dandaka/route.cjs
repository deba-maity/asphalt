// Play Chapter III from its title entry or the end of Chapter II. Every
// transition, action and retry uses ordinary input in the running game.
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const decide=require('./decide.cjs');
const dist=(u,v)=>Math.hypot(u[0]-v[0],u[1]-v[1]);
const areas=['atri','viradha','dandaka','torrent','agastya','panchavati',
 'lances','refuge','janasthana','trishira','khara','homefire'];
const short=q=>q.slice(0,640);
module.exports=async env=>{
 const {page,until,state,log,shot,pause,click,point,axis,walk,stop,interact,
  output,sec,flag,opt,touch,fromAyodhya}=env;
 const out=path.join(output,'dandaka');
 fs.mkdirSync(out,{recursive:true});
 const events=path.join(out,'journey.jsonl');
 fs.writeFileSync(events,'');
 const observations=[];
 const save=(file,item)=>fs.writeFileSync(path.join(out,file+'.json'),JSON.stringify(item,null,2));
 const announce=(s,tag)=>{
   const info={t:sec(),tag,scene:s.scene,step:s.leg,part:s.part,voice:s.scene_key,
    task:s.activity?.mode,lead:s.lead,hero:s.hero,play:s.play,film:s.film,
    visited:s.visits,checkpoint:s.saved?.area};
   fs.appendFileSync(events,JSON.stringify(info)+'\n');
   log('DANDAKA '+JSON.stringify(info));
 };
 const milestones=new Set(),tasks=new Set(),scenes=new Set(),regions=new Set(),clips=new Set();
 const fixture=env.fixtureArea||'';
 const summary={fixture,touch,fast:opt('speed')==='run',skip:flag('skip'),east:flag('east'),
   continued:!!fromAyodhya,actions:0,retries:{},topSpeed:0,repairs:0};
 let marker='',part='',task='',started=sec(),lastInput=-10,nextTurn=0;
 let location,route=[],index=0,stamp=0,lastAt=0,detours=0,previous='';
 const picture=async name=>{
   if(clips.has(name))return;
   clips.add(name);
   await shot('forest-'+name);
 };
 const act=async(s,decision)=>{
   const a=s.activity;
   if(touch&&decision.axis){
     if(a.tracks?.state==='compare')decision={point:[a.tracks.pick===0?.7:.3,.47]};
     if(a.silk?.points)decision={point:a.silk.points[summary.east?0:2]};
     if(a.gift?.state==='gifts'&&a.gift.points)decision={point:a.gift.points[a.gift.considered.indexOf(false)]};
     if(a.arc?.active&&a.arc.marked<7)decision={point:[Math.max(.04,Math.min(.96,(a.arc.end||a.arc.right)[0]/s.logical[0]+.02*(a.arc.axis??1))),.42]};
   }
   if(decision.axis&&Math.hypot(...decision.axis)>.035)await axis(s,...decision.axis,false,true);
   else await stop();
   if(!(decision.act||decision.roll||decision.point))return;
   if(sec()-lastInput<(a.mode==='soar'?.44:.158))return;
   if(decision.point){
     assert(decision.point.every(x=>x>=0&&x<=1),'Target outside the screen in '+a.mode);
     await point(decision.point);
   }else if(decision.roll){
     if(touch)await click(s,/^(Roll|Dodge|Evade)/);
     else await page.keyboard.press('r');
   }else if(touch){
     const entry=Object.entries(s.buttons).find(([label,p])=>
       p[0]>.68&&p[1]>.826&&!/^(Centre|Roll|Dodge|Lower|Guide|Pause|Focus)$/.test(label));
     if(!entry)return;
     if(decision.axis)await stop();
     await point(entry[1]);
   }else await page.keyboard.press('e');
   summary.actions++;
   lastInput=sec();
 };
 const traverse=async s=>{
   const k=s.option||s,p=k.target,h=[s.hero[0],s.hero[2]];
   const id=marker+'-'+p.join('/');
   if(id!==previous){
     previous=id;
     await stop();
     route=k.route?.length?k.route.slice():[p];
     route[route.length-1]=p;
     index=0;location=h;lastAt=sec();detours=0;
   }
   if(k.to_go<1.7){
     await stop();
     if(s.to_act<=0&&sec()>nextTurn){
       await interact(s);summary.actions++;
       nextTurn=sec()+.45;
     }
     return;
   }
   while(index+1<route.length&&dist(h,route[index])<(summary.fast ? .548:.36))index++;
   if(dist(h,location)>.21){location=h;lastAt=sec();}
   if(sec()-lastAt>9.)throw Error('No stride at '+id+' '+JSON.stringify([h,route,index]));
   if(sec()-lastAt>1.86+detours*1.31){
     await stop();
     if(detours){
       const t=route[index],sign=detours%2?1:-1;
       await walk(s,[h[0]+sign*(t[1]-h[1]),h[1]-sign*(t[0]-h[0])],false);
       await pause(434);await stop();
     }
     detours++;summary.repairs++;
     const u=await state(),fresh=u.option||u;
     if(fresh.route?.length){route=fresh.route.slice();route[route.length-1]=p;index=0;}
     return;
   }
   const fast=summary.fast&&dist(h,route[index])>2.31&&k.to_go>2.92;
   await walk(s,route[index],fast);
   summary.topSpeed=Math.max(summary.topSpeed,s.walk_speed||0);
 };
 try{
  if(fromAyodhya)await click(await state(),/^Continue to Dandaka/);
  const first=await until(q=>q.mode==='travel'&&q.ready&&q.surface?.presented,173000);
  assert.equal(first.scene,fixture||'atri','A fresh Chapter III must open with Atri and Anasuya');
  await picture('chapter-three');
  while(sec()-started<5500){
   await pause(part==='activity'?42:82);
   const s=await state();
   if(!s)continue;
   if(s.save_error||s.mode==='error')throw Error(s.save_error||'Chapter III failed to load');
   if(s.mode==='chapter_end'){
     await stop();await pause(560);
     const card=await state();
     announce(card,'chapter end');
     await picture('stillness');
     const proof={...summary,objectives:milestones.size,places:[...regions],tasks:[...tasks],
       scenes:[...scenes],elapsed:sec()-started,play:card.play,film:card.film};
     save('report',proof);
     if(fixture){
       assert.deepEqual([...regions],areas.slice(areas.indexOf(fixture)));
       console.log('Reached end from checkpoint '+fixture+' in '+summary.actions+' actions');
       return;
     }
     assert.deepEqual([...regions],areas);
     assert.equal(milestones.size,54);
     assert(tasks.size>=33&&tasks.has('rearm')&&tasks.has('last')&&tasks.has('seat'));
     if(summary.fast)assert(summary.topSpeed>4.4);
     assert(card.buttons['Replay Dandaka']);
     await click(card,/Return to title/);
     const title=await until(q=>q.mode==='menu'&&q.buttons['Replay Dandaka']);
     if(fromAyodhya)assert(title.buttons['Replay Ayodhya']);
     await picture('completed-chapters');
     console.log('PASS Chapter III',JSON.stringify(proof));
     return;
   }
   if(marker&&sec()-stamp>260)throw Error('Time limit '+marker+' '+short(JSON.stringify(s)));
   if(s.mode!=='travel'||!s.ready||s.part==='out'){await stop();continue;}
   assert(areas.includes(s.scene),'Wrong area '+s.scene);
   const id=s.scene+'-'+s.leg,a=s.activity;
   observations.push({t:sec(),id,part:s.part,mode:a?.mode,verbs:Object.keys(s.buttons),position:s.hero,
     count:a?.count,age:a?.age,phase:a?.phase,duel:a?.melee,footing:a?.footing,align:a?.aligned,
     open:a?.open,ready:a?.ready,x:a?.x,z:a?.z,to_go:s.to_go,waypoint:route[index]});
   if(observations.length>207)observations.shift();
   if(id!==marker){
     await stop();
     marker=id;stamp=sec();part='';previous='';task='';
     regions.add(s.scene);milestones.add(id);
     assert(s.saving&&s.saved?.area===s.scene,'Campaign save lost at '+id);
     announce(s,'objective');
     if(opt('stop')===id)return;
     if(!s.leg&&s.part==='roam')await picture(id);
   }
   if(s.part!==part){
     await stop();part=s.part;previous='';
     lastInput=-10;
     if(part==='scene')announce(s,'dialogue');
   }
   if(s.part==='scene'){
     scenes.add(s.scene_key);
     if(!summary.skip&&flag('capture')&&s.line_time>.65)await picture(s.scene+'-'+s.scene_key+'-'+s.line);
     if(summary.skip&&s.line_time>=.23&&s.buttons['Skip scene']&&sec()>nextTurn){
       const live=await state();
       if(live.part==='scene'&&live.scene_key===s.scene_key&&live.buttons['Skip scene']){
         await click(live,/^Skip scene/);nextTurn=sec()+.37;
       }
     }
   }else if(s.part==='roam'){
     await traverse(s);
   }else if(s.part==='activity'&&a){
     if(task!==a.mode){
       await stop();task=a.mode;tasks.add(task);lastInput=-10;
       announce(s,'activity');
     }
     if(a.attempts>0)summary.retries[task]=Math.max(a.attempts,summary.retries[task]||0);
     if(a.attempts>6&&a.mode!=='build')throw Error('Repeated defeats '+marker+' '+JSON.stringify(a));
     if(a.flight?.amount>=5000&&a.flight.progress>.28&&a.flight.progress<.71)await picture('volley');
     const motion=decide(a,summary.east);
     await act(s,motion);
   }else if(s.part!=='activity')throw Error('Unexpected state '+s.part);
  }
  throw Error('Chapter III did not reach the evening fire');
 }finally{
  await stop();
  save('recent',observations);
 }
};
