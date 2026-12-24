// Exercise all three forest encounters using keyboard or actual touch events.
// Retain an event log and images for comparing the throws and the handoff.
const fs=require('node:fs'),path=require('node:path');

module.exports=async({page,wait,pause,shot,state,button,opt,output,errors,log,width,height,touch=false,connected=false})=>{
  const cdp=await page.context().newCDPSession(page);
  let moving=false;
  const contact=async(type,x,y)=>{
    const p={id:1,x:Math.round(x*width),y:Math.round(y*height)};
    await cdp.send('Input.dispatchTouchEvent',{type,touchPoints:type==='touchEnd'?[]:[p]});
  };
  async function tap(text){
    const s=await state(),p=s.buttons[text];
    if(!p)throw Error('No '+text+' on '+s.scene+' '+s.part+' '+JSON.stringify(s.buttons));
    await contact('touchStart',...p);await pause(79);await contact('touchEnd',0,0);
  }
  const quality=Number(opt('quality',0));
  if(quality>0){
   await button('Display and sound');
   await wait(()=>window.ramayanaInputState.mode==='settings');
   await button(['Smooth','HD','Ultra HD'][quality]);
   await pause(480);
   await button('Back');
   await pause(450);
  }
  await button('Begin with Tataka');
  await wait(()=>window.ramayanaInputState?.scene==='tataka'&&window.ramayanaInputState.ready,150000);
  const visited=new Set(),photos=new Set();
  const events=[];
  const shotOnce=async name=>{
    if(photos.has(name))return;
    photos.add(name);
    await shot(name);
  };
  await pause(370);
  await shotOnce('forest-path');
  let previous='',keys='',phaseAction=false,lastFire=0,repeats=0;
  const change=async next=>{
    if(next===keys)return;
    if(touch){
      if(!next){
        if(moving)await contact('touchEnd',0,0);
        moving=false;
      }else{
        const s=await state();
        const x=Number(next.includes('d'))-Number(next.includes('a'));
        const y=Number(next.includes('s'))-Number(next.includes('w'));
        if(!moving)await contact('touchStart',.17,.66);
        await contact('touchMove',.17+102*x/s.logical[0],.66+102*y/s.logical[1]);
        moving=true;
      }
      keys=next;return;
    }
    for(const k of keys)if(!next.includes(k))await page.keyboard.up(k);
    for(const k of next)if(!keys.includes(k))await page.keyboard.down(k);
    keys=next;
  };
  const move=async (s,x,z)=>{
    const yaw=s.camera?.yaw||0,dx=x-s.hero[0],dz=z-s.hero[2];
    const vx=Math.cos(yaw)*dx-Math.sin(yaw)*dz,vz=Math.sin(yaw)*dx+Math.cos(yaw)*dz;
    await change((Math.abs(vx)>.36?vx<0?'a':'d':'')+(Math.abs(vz)>.36?vz<0?'w':'s':''));
  };
  const press=async verb=>{
    lastFire=Date.now();
    if(!touch)return page.keyboard.press('e');
    if(verb)return tap(verb);
    const s=await state();
    const action=Object.entries(s.buttons).find(([k,p])=>p[0]>.71&&p[1]>.815&&!/Face|Pause|Dodge|Lower/.test(k));
    if(!action)throw Error('Missing action on '+s.scene+' '+s.part+' '+JSON.stringify(s.buttons));
    return tap(action[0]);
  };
  const pressSide=async side=>{
    if(touch){
      const k=Object.keys((await state()).buttons).find(k=>k.endsWith(['Left','Centre','Right'][side+1]));
      if(!k)throw Error('Missing direction '+side);
      await tap(k);
    }else await page.keyboard.press(String(2+side));
  };
  const seen=new Set();
  const startStep={};
  let clock=Date.now();
  let nocked=false;
  const start=Date.now();
  let finished=false;
  while(Date.now()-start<890000){
    const s=await state();
    if(errors.length)throw Error(errors[0]);
    if(s.scene==='road'){
      await wait(()=>window.ramayanaInputState.film_ready,85000);
      await pause(570);
      await shotOnce('road-checkpoint');
      if((await state()).checkpoint!=='road')throw Error('Missing road checkpoint');
      finished=true;
      break;
    }
    if(s.mode!=='travel'||!s.ready){await pause(60);continue;}
    if(!['tataka','siddhashrama','ahalya'].includes(s.scene)||s.checkpoint!==s.scene||s.save_error)throw Error('Unexpected scene or save '+s.scene+' '+s.checkpoint);
    const step=[s.scene,s.leg,s.part,s.wave??'',...(s.ward?[s.ward.stage]:[]),...(s.storm?[s.storm.row,s.storm.wave]:[]),...(s.approach?[s.approach.line,s.approach.stopped]:[])].join('-'),t=s.time;
    if(step!==previous){
      previous=step;
      phaseAction=false;
      if(s.scene==='tataka')visited.add(s.leg);
      seen.add(s.scene+'-'+s.leg);
      startStep[s.scene]??=Date.now();
      clock=Date.now();
      const event={step,t,hero:s.hero,target:s.target,play:s.play,film:s.film};
      events.push(event);
      log('FOREST '+JSON.stringify(event));
      console.log(step,s.hero.map(v=>Math.round(v*10)/10),Math.round(10*s.play)/10);
      if(s.part==='down'&&++repeats>3)throw Error('Too many retries');
    }
    if(Date.now()-clock>28500)throw Error('No progress at '+step+' '+JSON.stringify(s).slice(0,640));
    if(s.scene==='siddhashrama'){
      await change('');
      if(s.part==='approach'&&s.to_act<=0&&t>.32&&(s.to_go<1.95?Date.now()-lastFire>450:!phaseAction||s.walk_speed<.04&&Date.now()-lastFire>960)){
        await press();phaseAction=true;
      }else if(s.part==='perimeter'&&s.approach&&s.to_act<=0&&Date.now()-lastFire>156){
        const ring=s.approach;
        if(!ring.live)await press('Take guard');
        else if(ring.open){
          if(ring.held<0&&ring.draw)await press('Draw');
          else if(ring.held>.415)await press('Loose');
        }
      }else if(s.part==='ward'&&s.ward&&s.to_act<=0&&Date.now()-lastFire>180){
        if(!s.ward.started)await press('Take the cord');
        else if(s.ward.strength>.33&&s.ward.chosen<0&&!s.ward.fading){
          await pressSide(s.ward.current===0?-1:1);
          await press();
        }
      }else if(s.part==='stand'&&t>.55&&!phaseAction){
        await shotOnce('watch-'+s.leg);await press('Stand ready');phaseAction=true;
      }else if(s.part==='signal'&&s.leg===1&&s.wave===1&&t>.48)await shotOnce('incoming-lance');
      else if(s.part==='signal'&&s.leg>1&&t>.84&&!phaseAction){
        await press('Draw');nocked=true;
        if(s.leg>=3)await pressSide(s.leg===3?-s.incoming:s.wind);
        phaseAction=true;
      }else if(s.part==='attack'&&!phaseAction){
        if(s.leg===1){
          if(s.wave===1){
            if(t>.35){if(touch)await tap('Dodge');else await page.keyboard.press('r');phaseAction=true;}
          }else if(t>.215){await press('Intercept');phaseAction=true;}
        }else if(t>(s.leg===3?.725:.54)){
          if(!nocked)throw Error('No draw');
          await press('Loose');phaseAction=true;nocked=false;
        }
      }else if(['exchange','cast_out','burned','scattered'].includes(s.part)&&t>.31){
        await shotOnce(s.part);
      }else if(s.part==='return'&&t>.68&&!phaseAction){
        if(s.results.cast_out!==1||s.results.burned!==1||s.results.scattered!==1)throw Error('Wrong result '+JSON.stringify(s.results));
        await press('Hermitage'); phaseAction=true;
      }
    }else if(s.scene==='ahalya'){
      if(s.part==='approach'&&t>.32&&s.to_act<=0&&(s.to_go<1.54?Date.now()-lastFire>490:!phaseAction||s.walk_speed<.04&&Date.now()-lastFire>960)){
        await press();phaseAction=true;
      }else if(!phaseAction&&(
        (s.part==='welcome'&&t>.8)||(s.part==='water'&&t>2.24)||(s.part==='reflection'&&t>1.62)||
        (s.part==='linger'&&t>.47)||(s.part==='farewell'&&t>.69))){
        await shotOnce(s.part);await press();phaseAction=true;
      }else if(s.part==='reunion'&&t>4.7)await shotOnce(s.part);
      else if(s.part==='sky'&&t>1.3)await shotOnce(s.part);
    }else if(s.part==='approach'){
      const duck=s.hero[2]<73.65&&s.hero[2]>70.3;
      const low=Object.keys(s.buttons).some(k=>/^Stand(?:  |$)/.test(k));
      if(duck!==low){
        await change('');
        if(touch)await tap(duck?'Crouch':'Stand');
        else await page.keyboard.press('c');
        await pause(211);
      }
      // Aim through the middle of the arch, clear of both support roots.
      await change(s.hero[0]>-3.93?'wa':s.hero[0]<-4.72?'wd':'w');
    }else if(s.part==='flank'){
      await change('');
      if(s.to_act<=0&&Date.now()-lastFire>200){
        if(touch)await press('Left bank');
        else await page.keyboard.press('1');
      }
    }else if(s.part==='barrage'){
      if(s.storm?.air&&s.storm.ready&&s.storm.age>.095&&Date.now()-lastFire>150)await press('Intercept');
    }else if(s.part==='escort'){
      await change('w');
    }else if(s.part==='lesson'){
      await move(s,...s.target);
    }else{
      await change('');
      if(s.part==='string'&&!phaseAction){
        phaseAction=true;
        if(touch)await tap('Ring the string');
        else{
          await page.keyboard.down('Space');
          await pause(580);
          await shotOnce('ring-the-bow');
          await page.keyboard.up('Space');
        }
      }else if(s.part==='answer'&&t>.38){
        await shotOnce('first-throw');
      }else if(s.part==='guard'&&t>.36){
        await shotOnce('guard-'+s.leg);
      }else if(s.part==='shift'&&t>.37){
        await shotOnce('flank');
      }else if(s.part==='windup'&&s.leg===3&&t>.13&&t<.48){
        await shotOnce('unseen-throw');
      }else if(s.part==='flight'&&s.leg>0&&!phaseAction&&t>=.10){
        phaseAction=true;
        await press();
      }else if(s.part==='exposed'){
        if(t>.19)await shotOnce('opening-'+s.leg);
        if(t>.45&&Date.now()-lastFire>680){
          if(s.leg===3){
            await pressSide(Math.sign(s.target[0]));
            if(!touch)await press();else lastFire=Date.now();
          }else if(touch){
            await press();
            await pause(450);
            if((await state()).buttons.Loose)await press('Loose');
          }else{
            await page.keyboard.down('Space');
            await pause(625);
            await page.keyboard.up('Space');
            lastFire=Date.now();
          }
        }
      }else if(s.part==='counter'&&t>.8){
        await shotOnce('lakshmana');
      }else if(s.part==='charge'){
        if(t>.44&&t<1.)await shotOnce('charge');
        if(t>1.05&&Date.now()-lastFire>535)await press();
      }else if(s.part==='fall'&&t>.34){
        await shotOnce('victory');
      }else if(s.part==='grant'&&t>.64){
        await shotOnce('teaching');
        if(t>.97&&Date.now()-lastFire>600)await press();
      }else if(s.part==='invoke'&&t>.58){
        if(Date.now()-lastFire>600)await press();
      }else if(s.part==='outbound'&&t>.44){
        await press();
      }else if(s.part==='inbound'&&t>.1){
        await shotOnce('recall');
      }else if(s.part==='return'&&t>.71){
        await shotOnce('six-days-later');
        if(t>1.4&&Date.now()-lastFire>650)await press();
      }
    }
    await pause(36);
  }
  await change('');
  fs.writeFileSync(path.join(output,'forest.json'),JSON.stringify(events,null,2));
  if(!finished||visited.size!==7||!seen.has('siddhashrama-5')||!seen.has('ahalya-3'))throw Error('Incomplete forest trip '+previous+' / '+[...visited].join(','));
  console.log('PASS Tataka to road',photos.size,'captures',repeats,'retries');
  if(connected)await require('../promise/play.cjs')({page,wait,pause,shot,state,output,button,opt,width,height,touch,log,alreadyOnRoad:true});
};
