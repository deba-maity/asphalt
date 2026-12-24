const fs=require('node:fs'),path=require('node:path');
const near=(a,b)=>Math.hypot(a[0]-b[0],a[1]-b[1]);
const clamp=(a,lo,hi)=>Math.min(hi,Math.max(lo,a));
const turn=(a,b)=>Math.atan2(Math.sin(b-a),Math.cos(b-a));
const tile=(s)=>[s.hero[0],s.hero[2]];
module.exports=async api=>{
 const {page,state,pause,shot,output,touch,args,opt,button,record,axis,walk,interact,stop,drag,until,point,click,sec,flag,log,touchEvent,finger}=api;
 const run=opt('speed')==='run', quick=flag('skip'), cue=flag('capture'), audit=flag('audit-chapter');
 const interludes=require('./interludes.cjs')({page,axis,stop,pause,interact,touch,touchEvent,finger,thread:flag('thread')});
 const forage=require('./forage.cjs')({page,state,stop,axis,point,click,until,pause,record,touch,touchEvent,finger,flag});
 const trace=[],marks=new Set(),scenes=new Set(),recorded=new Set(),timestamps={},samples={},spacing={},pauses=[];
 const notes=path.join(output,'checks.log');
 const line=str=>{log(str);fs.appendFileSync(notes,str+'\n');};
 // The walk, escort and three scenes in the king's memory share one
 // objective. Apply the same budget after a retry or a browser reload.
 let end=sec()+360,mark='',mode='',route=[],at=0,target='',lastAt=0,lastPos=null,nextShot=0,oldAim=null,lastShot=-9;
 let cursor=null,previousKey='',startFrame=0;
 async function auditPause(name,task){
   const before=sec();
   try{await task();}
   finally{pauses.push({name,mark,before,seconds:sec()-before});cursor=null;}
 }
 let actions=0,arrows=0,resets=0,look=0,nudge=0,city='',back=0;
 const compare=(s,key)=>{
   if(!s.surface)return;
   const stamp=s.surface.timing||[];
   const set=samples[key]??=[];
   const n=stamp[2],p=stamp[1];
   if(p!==undefined&&n>0){
    const count=cursor!==null&&previousKey===key?(p-cursor+n)%n:0;
    if(count>0)set.push(...stamp.slice(Math.max(3,stamp.length-count)));
    cursor=p;
    previousKey=key;
   }
   if(s.part==='roam'){
    const names=Object.keys(s.company);
    for(let i=0;i<names.length;i++)for(let j=0;j<i;j++){
     const a=names[i],b=names[j],p=s.company[a],q=s.company[b];
     const distance=Math.hypot(p[0]-q[0],p[2]-q[2]);
     const key=[a,b].sort().join('-');
     const g=spacing[key]??={min:99,below:0,total:0,step:''};
     g.total++;
     if(distance<.54)g.below++;
     if(distance<g.min){g.min=distance;g.step=mark;}
    }
   }
 };
 const save=()=>{
  const result={};
  for(const [key,a] of Object.entries(samples)){
   const values=a.filter(n=>n>0).sort((a,b)=>a-b),n=values.length;
   if(n<2)continue;
   result[key]={n,fps:+(1000*n/values.reduce((x,y)=>x+y,0)).toFixed(1),p50:values[n>>1],p95:values[Math.floor(.95*n)],p99:values[Math.floor(.99*n)],worst:values[n-1],over100:values.filter(x=>x>100).length};
  }
  for(const [file,data] of Object.entries({trace,spacing,timestamps,pauses,metrics:result}))fs.writeFileSync(path.join(output,file+'.json'),JSON.stringify(data,null,2));
 };
 const once=async(s,name,photo=true)=>{
  if(recorded.has(name))return;
  recorded.add(name);await record(s,name,photo);
 };
 async function reload(s){
   const leg=s.leg,id=s.scene,here=tile(s);
   const stored=await page.evaluate(()=>Object.entries(localStorage).map(([k,v])=>[k,v.length]));
   line('Local save slot '+JSON.stringify(stored));
   await page.reload();
   const title=await until(x=>x.mode==='menu',66000);
   if(!title.buttons['Continue Ayodhya'])throw Error('Resume not offered at '+id+'-'+leg);
   await button('Continue Ayodhya');
   const r=await until(x=>x.mode==='travel'&&x.ready&&x.surface?.presented,138000);
   if(r.scene!==id||leg!==r.leg||near(tile(r),here)>.85||r.checkpoint!==s.checkpoint||r.decisions?.meal!==s.decisions?.meal)throw Error('Resume changed position, prompt or slot');
   if(s.history!==r.history)throw Error('Reload changed story log at '+mark);
   line('Reload verified '+mark);
   await record(r,'reload-'+mark);
   mode='';target='';end=sec()+360;
 }
 async function journal(s){
    await stop();await button('Pause');
    const held=await until(q=>q.mode==='pause'&&q.journal,4400);
    const latest=held.journal.index, key=held.journal.key;
    if(held.part==='scene'&&key!==held.scene_key)throw Error('Journal lost live speaker');
    if(held.exchange&&key!==held.exchange[0])throw Error('Journal lost walking line');
    if(latest<2)throw Error('Not enough pages');
    await pause(235);await shot('diary-'+mark);
    await button('Earlier');await until(q=>q.journal?.index===latest-1);
    await button('First');await until(q=>q.journal?.index===0);
    await button('Listen');await until(q=>q.journal?.voice);
    await pause(580);await shot('reading-'+mark);
    const first=await state();
    if(first.journal.key!=='home'||first.play_time!==held.play_time)throw Error('Pause replay advanced the game');
    await button('Later');await until(q=>q.journal?.index===1&&!q.journal?.voice);
    await button('Latest');await until(q=>q.journal?.index===latest);
    await button('Listen');await until(q=>q.journal?.voice);
    await button('Resume');const playing=await until(q=>q.mode==='travel');
    if(playing.scene!==s.scene||playing.leg!==s.leg||playing.history!==s.history)throw Error('Resume changed the route');
    line('Verified story log '+mark+' '+key+' pages '+(latest+1));
 }
 async function retry(s){
  await button('Pause');
  const p=await until(x=>x.mode==='pause');
  await click(p,/Retry checkpoint/);
  await pause(520);
  const test=await until(x=>x.mode==='travel'&&x.part==='roam'&&x.ready,61000);
  if(test.scene!==s.scene||test.leg!==s.leg)throw Error('Retry at wrong location');
  await record(test,'retry-'+mark);
  line('Retry verified '+mark);
  mode='';target='';end=sec()+360;
 }
 async function direct(s,h,p,raw,key,sprint,small=false){
    if(key!==target){
       target=key;route=raw?.length?raw.slice():[p];
       route[route.length-1]=p;at=0;lastPos=h;lastAt=sec();nudge=0;
       await stop();
    }
    while(at+1<route.length&&near(h,route[at])<(sprint?.59:.36))at++;
    if(near(h,lastPos)>.19){lastPos=h;lastAt=sec();}
    if(sec()-lastAt>7.6)throw Error('Movement blocked '+JSON.stringify({mark,h,at,target,p,route}));
    if(sec()-lastAt>1.93+nudge*.97&&raw?.length&&!small){
       await stop();await pause(230);route=raw.slice();route[route.length-1]=p;at=0;nudge++;
       // A villager may have crossed the drawn trail since the last turn.
       // Try one sideways step, then read the route again. No teleport.
       if(nudge>1&&nudge<4&&s.part==='roam'){
          const sign=nudge===2?1:-1;
          await walk(s,[h[0]+sign*(p[1]-h[1]),h[1]-sign*(p[0]-h[0])],false);
          await pause(655);await stop();await pause(262);
          const next=await state();
          const changed=next?.option||next;
          if(changed?.route?.length){route=changed.route.slice();route[route.length-1]=p;}
       }
       line('Repath '+mark+' '+JSON.stringify(h));
       return;
    }
    const close=near(h,route[at]);
    await walk(s,route[at],sprint&&close>1.68);
 }
 async function range(s){
    if(!s.fire||!s.targets?.length||sec()-lastShot<.72)return;
    const aim=s.targets[0],prior=oldAim;
    oldAim=[...aim,sec()];
    if(!prior)return;
    const x=aim[0],y=aim[1],v=(x-prior[0])/Math.max(.05,sec()-prior[2]);
    // Draw, track the face across the sight, then loose ahead of it.
    if(!s.pull){
      if(touch)await touchEvent('touchStart',finger(x,y,5));
      else{await page.mouse.move(x*s.logical[0],y*s.logical[1]);await page.mouse.down();}
      await pause(423);
      if(!arrows)await once(s,'draw');
      return;
    }
    if(s.pull<.96||Math.abs(v)<.03)return;
    const aimX=clamp(x+.31*v,.07,.92);
    const aimY=clamp(y+(aimX-.5)**2*.85-(x-.5)**2*.85,.13,.91);
    if(touch){
     await touchEvent('touchMove',finger(aimX,aimY,5));
     await touchEvent('touchEnd');
    }else{
     const dim=page.viewportSize();
     await page.mouse.move(aimX*dim.width,aimY*dim.height);
     await page.mouse.up();
    }
    arrows++;oldAim=null;lastShot=sec();line('Shot '+arrows+' '+s.hits+' '+[x,v,aimX]);
    if(arrows>14)throw Error('Unable to complete practice');
 }
 try{
  while(sec()<6400){
   await pause(mode==='activity'&&/drive|decoy|ford|boat|raft|haul|wagon|barge/.test(city)?50:81);
   const s=await state();
   if(sec()>end)throw Error('Timed out at '+mark+' '+JSON.stringify(s).slice(0,420));
   if(!s)continue;
   if(s.save_error||s.mode==='error')throw Error(s.save_error||'error during loading');
   if(s.mode==='chapter_end'){
     await stop();await pause(680);
     const settled=await state();
     line('Ending layout '+JSON.stringify([s.buttons,settled.buttons]));
     await record(settled,'ending');
     const report={seconds:sec(),first:startFrame,testing:pauses.reduce((sum,r)=>sum+r.seconds,0),touch,run,quick,actions,scenes:scenes.size,objectives:marks.size,played:s.play,films:s.film,arrows,resets,look};
     fs.writeFileSync(path.join(output,'play.json'),JSON.stringify(report,null,2));console.log(report);
     if(flag('continue-iii'))return await require('../dandaka/route.cjs')({...api,fromAyodhya:true});
     await click(settled,/Return to title/);
     const t=await until(q=>q.mode==='menu');
     if(flag('arrival-test')){
         // A visual inspection does not overwrite the player's save.
         if(!t.buttons['Continue Ayodhya'])throw Error('Inspection changed existing save');
       }else if(!t.buttons['Replay Ayodhya'])throw Error('No replay after completion');
     await shot('after');
     return;
   }
   if(s.mode!=='travel'||!s.ready||s.part==='out'){await stop();continue;}
   const id=s.scene+'-'+s.leg,h=tile(s);
   trace.push([sec(),id,s.part,h,s.camera?.yaw,s.task||'',s.vessel||s.seek||s.escort?.index||s.line,at,s.to_go]);
   if(trace.length>266)trace.shift();
   compare(s,s.scene+'-'+s.part);
   if(id!==mark){
    await stop();
    mark=id;target='';mode='';end=sec()+360;
    if(!startFrame)startFrame=sec();
    marks.add(mark);timestamps[id]=[sec(),s.play,s.film];save();
    await record(s,'mark-'+mark,cue||s.leg===0);
    if(opt('stop')===id)return;
    if(audit&&s.part==='roam'){
     if(['ayodhya-2','farewell-1','sarayu-1','ganga-7','vatsa-1','monsoon-1','bereft-1','ingudi-2','chitrakuta-1','nandigrama-3'].includes(id)){
      await auditPause('map',async()=>{
       await button('Map');await until(q=>q.map);await pause(530);await shot('map-'+id);
       await button('Close');await until(q=>!q.map);
      });
     }
     if(['farewell-1','vatsa-2','prayaga-4','hermitage-3','hermitage-7','monsoon-3','paduka-1','nandigrama-1'].includes(id)){await auditPause('reload',()=>reload(s));continue;}
    }
    if(opt('reload')===id){await auditPause('reload',()=>reload(s));continue;}
    if(s.part==='roam')continue;
   }
   if(flag('journal-test')&&!recorded.has('journal-'+mark)&&(
    (mark==='ayodhya-4'&&s.exchange?.[2]>.57)||
    (mark==='ayodhya-5'&&s.part==='roam')||
    (mark==='ayodhya-7'&&s.scene_key==='king'&&s.line_time>.21))){
    recorded.add('journal-'+mark);await auditPause('dialogue',()=>journal(s));continue;
   }
   if(s.part!==mode){
    await stop();
    mode=s.part;target='';nextShot=sec()+1.17;city=s.field;
    if(mode==='activity'||mode==='range'){
      await once(s,'start-'+mark,cue);
      if(audit&&['tamasa-0','ganga-6','ayodhya-4'].includes(mark)&&!recorded.has('tested-'+mark)){
        recorded.add('tested-'+mark);await auditPause('retry',()=>retry(s));continue;
      }
    }
   }
   if(mode==='scene'){
    scenes.add(s.scene_key);
    if(cue&&flag('storm-test'))await once(s,s.scene_key+'-'+s.line+'-'+Math.floor(s.line_time/.83));
    if(cue&&s.line_time>.84)await once(s,'scene-'+s.scene+'-'+s.scene_key+'-'+s.line);
    if(quick&&s.buttons['Skip scene']){
      const live=await state();
      if(live.part==='scene'&&live.scene_key===s.scene_key&&live.buttons['Skip scene']){
        await click(live,/^Skip scene/);await pause(460);
      }
    }
   }else if(mode==='range'){await range(s);}
   else if(mode==='roam'){
    if(s.exchange&&s.exchange[2]>.679)await once(s,'foot-'+s.exchange[0]+'-'+s.exchange[1],cue);
    const q=s.option||s;
    if(q.to_go<=1.74){
      await stop();
      if(s.to_act<=0){
       await pause(144);await interact(await state());actions++;await pause(258);
      }
    }else{
     if(cue&&sec()>=nextShot&&q.to_go>4.7&&!recorded.has('walk-'+mark)){
       await once(s,'walk-'+mark);
     }
     await direct(s,h,q.target,q.route,id+q.title,run&&!(flag('journal-test')&&mark==='ayodhya-4'));
    }
   }else if(mode==='activity'){
    if(s.river_road||s.task==='lower'){
      const q=s.river_road;
      if(cue&&q&&q.age>.8)await once(s,s.task+'-'+q.mode);
      await interludes(s);
      continue;
    }
    if(s.preparing||s.insert>=0){
      if(cue&&s.insert>=1.)await once(s,'insert-'+s.task);
      continue;
    }
    if(s.hunt||s.gather){await forage(s);}
    else if(s.seek){
      if(s.focus>0){
       if(cue)await once(s,'look-'+mark+'-'+s.sight);
       continue;
      }
      if(Math.hypot(...s.seek)>.087){
        await drag(s,s.seek[0]/.0036,s.seek[1]/.0036);look++;await pause(163);
      }
    }else if(s.vessel){
     const r=s.vessel, diff=turn(r.heading,r.course);
     const x=clamp(-2.36*(diff-r.rudder*.19),-1,1);
     const z=-clamp(1-Math.abs(diff)*.81,0,1);
     if(cue&&r.time>=1.42&&[1,4,7].includes(r.index))await once(s,'ride-'+s.task+'-'+r.index);
     if(r.idle>3.9||sec()-back>28&&r.warnings>12&&r.speed<.16){
       await stop();await click(s,/Return to route/);await pause(434);resets++;back=sec();
       if(resets>5)throw Error('Route stuck '+JSON.stringify(r));continue;
     }
     await axis(s,x,z,false,true);
    }else if(s.herd){
     if(cue&&sec()>nextShot)await once(s,'herd-'+Math.floor(s.herd.progress/25));
     if(near(h,s.herd.stand)>.48)await walk(s,s.herd.stand,false);
     else await stop();
    }else if(s.escort){
     const e=s.escort;
     if(cue&&sec()>nextShot)await once(s,'escort-'+s.task+'-'+e.index);
     if(e.wait||e.end>0){await stop();continue;}
     await direct(s,h,e.goal,e.path,'escort-'+id+'-'+e.goal.join('-'),run&&s.task==='quiet');
    }
   }
  }
  throw Error('Time limit');
 }finally{save();await stop();}
};
