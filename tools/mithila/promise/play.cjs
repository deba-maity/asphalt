// Control the ordinary web game without writing to it. All movement, interactions,
// checkpoints and shots travel through Chromium. Readback is diagnostic.
const path=require('node:path');
const fs=require('node:fs');
module.exports=async ({page,wait,pause,shot,state,output,button,opt,width,height,touch,log,alreadyOnRoad=false})=>{
 const cdp=await page.context().newCDPSession(page);
 const started=Date.now(),from=()=>Math.round((Date.now()-started)/100)/10;
 const journey=path.join(output,'input.jsonl');
 const quality=Number(opt('quality',0)),notes=[],events=[];
 const record=async (s,type)=>{
   const d={t:from(),type,scene:s.scene,leg:s.leg,mode:s.mode,part:s.part,field:s.field,site:s.site,title:s.title,
           xyz:s.hero,play:s.play,film:s.film,speed:s.walk_speed,quality:s.quality,surface:s.surface?.pixels,draw:s.stats};
   fs.appendFileSync(journey,JSON.stringify(d)+'\n');
   events.push(d);
   if(type==='objective'||type==='ending')console.log(from(),s.scene,s.leg,s.title);
   if(type==='objective'&&s.leg%3===0||type==='film'||type==='ending')await shot(type+'-'+s.scene+'-'+(s.leg||0));
 };
 const finger=(id,x,y)=>({id,x:Math.round(x*width),y:Math.round(y*height),radiusX:3,radiusY:3,force:1});
 const send=(type,...touchPoints)=>cdp.send('Input.dispatchTouchEvent',{type,touchPoints});
 const press=async p=>{
    if(touch)await page.touchscreen.tap(p[0]*width,p[1]*height);
    else await page.mouse.click(p[0]*width,p[1]*height);
 };
 const hold=async(name,down)=>{
    if(!touch)return down?page.keyboard.down('Space'):page.keyboard.up('Space');
    if(!down)return send('touchEnd');
    const s=await state();
    const point=Object.entries(s.buttons).find(([text])=>text.toLowerCase().includes(name.toLowerCase()));
    if(!point)throw Error('No '+name+' in '+JSON.stringify(s.buttons));
    return send('touchStart',finger(4,...point[1]));
 };
 const qa=process.argv.includes('--skip');
 let keys='',sprinting=false,joystick=null,origin=finger(7,.158,.658);
 const change=async (next,run=false)=>{
  if(sprinting!==run){
    if(run)await page.keyboard.down('Shift');
    else await page.keyboard.up('Shift');
    sprinting=run;
  }
  if(keys===next)return;
  for(const k of keys)if(!next.includes(k))await page.keyboard.up(k);
  for(const k of next)if(!keys.includes(k))await page.keyboard.down(k);
  keys=next;
 };
 const stop=async()=>{
    if(joystick){await send('touchEnd');joystick=null;}
    if(keys||sprinting)await change('');
 };
 const interact=async s=>{
    if(!touch)return page.keyboard.press('e');
    const b=Object.entries(s.buttons).find(([text,point])=>point[1]>.8&&point[0]>.65&&!text.includes('Centre'));
    if(!b)throw Error('Missing interact on touch '+JSON.stringify(s.buttons));
    return press(b[1]);
 };
 const walk=async (s,[gx,gz])=>{
    const yaw=s.camera.yaw,x=gx-s.hero[0],z=gz-s.hero[2],d=Math.max(.005,Math.hypot(x,z));
    const v=[(Math.cos(yaw)*x-Math.sin(yaw)*z)/d,(Math.sin(yaw)*x+Math.cos(yaw)*z)/d];
    if(touch){
      const a=opt('speed','walk')==='run'&&d>1.4?1:.83;
      const r=Math.max(.26,Math.min(a,d*2.1))*85;
      const [u,w]=[.158+v[0]*r/s.logical[0],.658+v[1]*r/s.logical[1]];
      const p=finger(7,u,w);
      if(!joystick)await send('touchStart',origin);
      else if(Math.hypot(p.x-joystick.x,p.y-joystick.y)<1.1)return;
      await send('touchMove',p);
      joystick=p;
    }else{
      await change((Math.abs(v[0])>.39?v[0]<0?'a':'d':'')+(Math.abs(v[1])>.39?v[1]<0?'w':'s':''),opt('speed','walk')==='run'&&d>3.45);
    }
 };
 if(quality>0&&!alreadyOnRoad){
   await button('Display and sound');
   await wait(()=>window.ramayanaInputState.mode==='settings');
   await button(['Smooth','HD','Ultra HD'][quality]);
   await pause(480);
   await button('Back');
   await pause(450);
 }
 const startAt=opt('from','');
 if(startAt){
   if(!process.argv.includes('--inspect-promise'))throw Error('--from needs an inspection build');
   const [area,leg]=startAt.split('-');
   const mark={area,leg:Number(leg),distance:Number(opt('distance','7'))};
   await page.evaluate(x=>window.mithilaInspection=x,mark);
 }else if(!alreadyOnRoad)await button('Begin in Mithila');
 let marker='',priorPhase='',active='',route=[],idx=0,oldPos=null,lastMoved=Date.now(),lastGoal='',taps=0,step=0;
 const stats={shots:0,encounters:0,actions:0,distance:0};
 const gaps={};
 function checkCast(s){
   if(!s.company||s.part!=='roam')return;
   const ids=Object.keys(s.company).sort();
   for(let i=0;i<ids.length;i++)for(let j=i+1;j<ids.length;j++){
     const [a,b]=[ids[i],ids[j]],p=s.company[a],q=s.company[b];
     const id=a+'-'+b,d=Math.hypot(p[0]-q[0],p[2]-q[2]);
     const g=gaps[id]??(gaps[id]={frames:0,below:0,duration:0,consecutive:0,worst:0,min:100});
     g.frames++;
     if(d<.53){
       if(!g.consecutive)g.start=from();
       g.below++;g.consecutive++;g.worst=Math.max(g.worst,from()-g.start);
       if(d<.36&&g.consecutive===5)log('Close '+s.scene+' '+s.leg+' '+id+' '+from());
     }else g.consecutive=0;
     if(d<g.min){g.min=d;g.at=[s.scene,s.leg,s.field,from()];}
   }
 }
 let p0=null,oldScene='';
 const dist=(p,q)=>Math.hypot(q[0]-p[0],q[1]-p[1]);
 let topSpeed=0,lastAt=Date.now(),limit=Date.now()+155000;
 let detours=0,blockedFrames=0;
 const trace=[];
 function recent(s){
   const now=Date.now(),interval=now-lastAt;
   lastAt=now;
   if(s?.ready&&s.camera){
     trace.push({t:from(),x:s.hero[0],z:s.hero[2],yaw:s.camera.yaw,route:idx,d:s.to_go,interval,keys});
     while(trace.length>100)trace.shift();
     if(interval>1400&&s.mode==='travel')log('Slow sample '+interval+' ms at '+marker+' in '+s.part);
   }
 }
 try{
  while(from()<5500){
    await pause(99);
    const s=await state();
    if(Date.now()>limit)throw Error('Timeout at '+JSON.stringify(s).slice(0,1200));
    if(!s)continue;
    if(s.save_error)throw Error(s.save_error);
    if(s.part==='roam')topSpeed=Math.max(topSpeed,s.walk_speed||0);
    if(s.part==='roam'&&s.alt&&process.argv.includes('--east'))Object.assign(s,s.alt);
    recent(s);checkCast(s);

    if(['chapter_end','end'].includes(s.mode)){
      await stop();await pause(1500);await record(s,'ending');
      const count=events.filter(e=>e.type==='objective').length;
      const data={elapsed:from(),touch,quality:s.quality??quality,speed:opt('speed','walk'),peak:topSpeed,...stats,objectives:count,play:s.play,film:s.film};
      fs.writeFileSync(path.join(output,'play.json'),JSON.stringify(data,null,2));
      console.log(data);
      if(!startAt){
        if(opt('speed','walk')==='run'&&topSpeed<4.5)throw Error('No sprint measured. Peak '+topSpeed);
        const route=events.filter(e=>e.type==='objective').map(e=>e.scene+'-'+e.site);
        const required=['ford-3','ford-6','ford-10','city-0','city-8','court-0','court-1','court-8','vigil-0','vigil-1','vigil-2','vigil-5','vigil-6','vigil-8','vigil-12'];
        if(required.join('/')!==route.join('/')||stats.shots<1||!stats.street||!stats.flame)throw Error('Incomplete chapter '+route.join('/')+' '+JSON.stringify(stats));
      }
      if(process.argv.includes('--probe')){
        const beforeReplay=await page.evaluate(()=>window.ramayanaProbe?.());
        if(beforeReplay)fs.writeFileSync(path.join(output,'chapter-trace.json'),JSON.stringify(beforeReplay));
      }
      if(process.argv.includes('--coda')||process.argv.includes('--continue-ii')){
        return await require('./coda.cjs')({page,wait,pause,shot,state,output,button,opt,width,height,touch,log});
      }
      if(process.argv.includes('--check-replay')){
        await button('Watch the wedding');
        await wait(()=>window.ramayanaInputState.scene==='wedding'&&window.ramayanaInputState.film_ready);
        await pause(1720);
        await shot('replay-vows');
        await button('Skip scene');
        await wait(()=>window.ramayanaInputState.mode==='chapter_end');
        await pause(660);
        const replayed=await state();
        if(replayed.checkpoint!==s.checkpoint)throw Error('Wedding changed the checkpoint.');
        await shot('replay-end');
        if(!startAt){
          await button('Return to title');
          await pause(700);
          await shot('finished-menu');
          await page.reload();
          await wait(()=>window.ramayanaInputState?.buttons?.['Watch the wedding']);
          await button('Watch the wedding');
          await wait(()=>window.ramayanaInputState.scene==='wedding'&&window.ramayanaInputState.film_ready,105000);
          await pause(1200);await button('Skip scene');
          await wait(()=>window.ramayanaInputState.mode==='chapter_end');await pause(650);
        }
        await button('Replay Mithila');
        await wait(()=>window.ramayanaInputState.scene==='road'&&window.ramayanaInputState.film_ready);
        await pause(1400);await shot('replay-chapter');
        const fresh=await state();
        if(fresh.checkpoint!=='road'||fresh.save_error)throw Error('Chapter restart lost checkpoint support.');
        console.log('Wedding and chapter replay passed.');
      }
      return;
    }
    if(s.mode==='story'&&s.film_ready){
      if(active!==s.scene){
        await stop();active=s.scene;
        limit=Date.now()+165000;
        await pause(1610);
        await record(s,'film');
        if(qa)await button('Skip scene');
        else if(s.scene==='road'){
           if(touch){
              joystick=finger(7,.158,.48);
              await send('touchStart',origin);
              await send('touchMove',joystick);
           }else await change('w',opt('speed','walk')==='run');
           await wait(()=>window.ramayanaInputState.gate||window.ramayanaInputState.scene!=='road',24000);
           await stop();
        }
      }
      continue;
    }
    if(s.mode==='stage'&&s.stage==='lift'&&s.surface?.presented&&active!=='lift'){
      await stop();active='lift';await pause(1050);
      await shot('trial');
      await hold('Lift',true);
      await wait(()=>window.ramayanaInputState.part===1,30000);
      await hold('Lift',false);
      await wait(()=>window.ramayanaInputState.ready,5000);
      await shot('trial-rise');
      await hold('Draw',true);
      await wait(()=>window.ramayanaInputState.part===2,9000);
      await hold('Draw',false);
      await shot('trial-storm');
      continue;
    }
    if(s.mode!=='travel'||!s.ready||s.part==='out'){
       await stop();continue;
    }
    const objective=s.scene+'-'+s.leg;
    const here=[s.hero[0],s.hero[2]];
    if(p0&&oldScene===s.scene)stats.distance+=dist(here,p0);
    p0=here;oldScene=s.scene;
    if(marker!==objective){
      await stop();
      marker=objective;priorPhase='';lastGoal='';
      limit=Date.now()+320000;
      await record(s,'objective');

      if(marker==='city-1'&&process.argv.includes('--reload-city')){
        // Reload a real save after the street conversation. The guide now
        // belongs at the palace, with the brothers still at the old corner.
        await page.reload();
        await wait(()=>{const b=window.ramayanaInputState?.buttons;return b?.['Continue Mithila']||b?.['Continue journey']});
        await pause(650);
        await button((await state()).buttons['Continue Mithila']?'Continue Mithila':'Continue journey');
        await wait(()=>window.ramayanaInputState?.scene==='city'&&window.ramayanaInputState.ready);
        await pause(850);
        const resumed=await state();
        const guide=resumed.company?.malini;
        if(resumed.leg!==1||resumed.part!=='roam'||resumed.title!==s.title||
           Math.hypot(resumed.hero[0]-here[0],resumed.hero[2]-here[1])>.65||
           !guide||Math.hypot(guide[0]-s.target[0],guide[2]-s.target[1])>1.5){
          throw Error('Incorrect street checkpoint or guide position');
        }
        await shot('market-resumed');
        console.log('Market checkpoint restored',resumed.hero,'guide at gate',guide);
        continue;
      }
      if(opt('stop')===marker){console.log('Reached requested objective.');return;}
    }
    if(s.scene==='vigil'&&s.site===5&&s.lighter?.lit){
      stats.street=s.lighter.street;
      stats.lampPairs=s.lighter.count;
    }
    if(s.part!=='roam'){
      await stop();
      if(priorPhase!==s.part){
         priorPhase=s.part;
         await record(s,s.part);
         taps=0;
         if(s.part==='scene')stats.encounters++;
         if(s.part==='puzzle')throw Error('Retired puzzle '+marker);
         await pause(850);continue;
      }
      if(s.part==='scene'&&qa&&s.buttons['Skip scene']){
        await button('Skip scene');await pause(420);
      }
      if(s.part==='offer'&&s.welcome){
        const a=s.welcome;
        if(s.to_act<=0){
          if(a.complete||a.water<.035)await interact(s);
          else if(a.pours[3*a.serving+a.cup]>.70){
            if(touch)await button(['Left cup','Middle cup','Right cup'][a.next]);
            else await page.keyboard.press(String(a.next+1));
          }else if(!a.flow)await interact(s);
        }
        await pause(140);
        continue;
      }
      if(s.part==='kindle'&&s.lighter){
        if(!s.lighter.guard&&s.to_act<=0&&s.lighter.time>.32){
          if(touch)await button('Shield flame');else await page.keyboard.press('e');
          stats.actions++;await pause(280);
        }else if(s.lighter.lit&&!stats.flame){
          stats.flame=s.lighter.contact>=0&&s.lighter.contact<.016;
          if(!stats.flame)throw Error('Missed taper '+JSON.stringify(s.lighter));
          await shot('lighting');
        }
      }
      if(s.part==='range'&&s.fire&&s.targets.length){
        if(++taps>8)throw Error('Target not struck '+marker);
        await press(s.targets[0]);
        stats.shots++;
        await pause(358);
        if(taps===1)await shot('draw-'+marker);
      }
      continue;
    }
    priorPhase=s.part;
    const goal=objective+s.field+s.site+s.target.join('/');
    if(goal!==lastGoal){
       lastGoal=goal;oldPos=here;lastMoved=Date.now();blockedFrames=0;detours=0;
       await stop();
       await record(s,'goal');
       route=s.route.slice();
       if(!route.length)route=[s.target];
       route[route.length-1]=s.target;
       idx=0;
       await pause(175);
       continue;
    }
    if(s.to_go<=1.59){
       await stop();
       if(s.to_act<=0){
         await pause(165);await interact(s);stats.actions++;
         await pause(350);
       }
       continue;
    }
    while(idx<route.length-1&&dist(route[idx],here)<.29)idx++;
    if(dist(oldPos,here)>.24){oldPos=here;lastMoved=Date.now();blockedFrames=0;}
    else blockedFrames++;
    const stalled=Date.now()-lastMoved;
    if(stalled>6800&&blockedFrames>45)throw Error('Walk blocked at '+JSON.stringify({marker,here,route,idx,d:s.to_go,field:s.field,keys,target:s.target}));
    if(blockedFrames%15===0&&blockedFrames>=15){
       await stop();await pause(390);
       // A pedestrian can reach a corner while the test is holding the same
       // two keys. Take one real sideways step before reading the next route.
       let next=s;
       if(blockedFrames>=30&&detours<2){
          const [x,z]=route[idx],sign=detours++===0?1:-1;
          log('Step around '+marker+' near '+JSON.stringify(here));
          await walk(s,[here[0]+sign*(z-here[1]),here[1]-sign*(x-here[0])]);
          await pause(790);await stop();await pause(352);next=await state();
       }
       if(next?.route?.length>=2){route=next.route.slice();route[route.length-1]=next.target;idx=0;}
       continue;
    }
    await walk(s,route[idx]);
  }
  throw Error('Run exceeded 5500 seconds');
 }finally{fs.writeFileSync(path.join(output,'spacing.json'),JSON.stringify(gaps,null,2));fs.writeFileSync(path.join(output,'recent.json'),JSON.stringify(trace,null,2));await stop();}
};
