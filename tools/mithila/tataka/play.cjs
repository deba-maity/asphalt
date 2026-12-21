// Exercise the released forest from a fresh title with keyboard input.
// Retain an event log and images for comparing the throws and the handoff.
const fs=require('node:fs'),path=require('node:path');

module.exports=async({page,wait,pause,shot,state,button,opt,output,errors,log})=>{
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
    for(const k of keys)if(!next.includes(k))await page.keyboard.up(k);
    for(const k of next)if(!keys.includes(k))await page.keyboard.down(k);
    keys=next;
  };
  const move=async (s,x,z)=>{
    const yaw=s.camera?.yaw||0,dx=x-s.hero[0],dz=z-s.hero[2];
    const vx=Math.cos(yaw)*dx-Math.sin(yaw)*dz,vz=Math.sin(yaw)*dx+Math.cos(yaw)*dz;
    await change((Math.abs(vx)>.36?vx<0?'a':'d':'')+(Math.abs(vz)>.36?vz<0?'w':'s':''));
  };
  const press=async()=>{lastFire=Date.now();await page.keyboard.press('e')};
  const start=Date.now();
  let finished=false;
  while(Date.now()-start<230000){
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
    if(s.scene!=='tataka'||s.checkpoint!=='tataka'||s.save_error)throw Error('Unexpected scene or save '+s.scene);
    const step=s.leg+'-'+s.part,t=s.time;
    if(step!==previous){
      previous=step;
      phaseAction=false;
      visited.add(s.leg);
      const event={step,t,hero:s.hero,target:s.target,play:s.play,film:s.film};
      events.push(event);
      log('FOREST '+JSON.stringify(event));
      console.log(step,s.hero.map(v=>Math.round(v*10)/10),Math.round(10*s.play)/10);
      if(s.part==='down'&&++repeats>3)throw Error('Too many retries');
    }
    if(s.part==='approach'){
      await change(s.hero[0]>-2.06?'wa':'w');
    }else if(s.part==='escort'){
      await change('w');
    }else if(s.part==='lesson'){
      await move(s,...s.target);
    }else{
      await change('');
      if(s.part==='string'&&!phaseAction){
        phaseAction=true;
        await page.keyboard.down('Space');
        await pause(580);
        await shotOnce('ring-the-bow');
        await page.keyboard.up('Space');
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
            await page.keyboard.press(String(2+Math.sign(s.target[0])));
            await press();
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
  if(!finished||visited.size!==7)throw Error('Incomplete forest trip '+previous+' / '+[...visited].join(','));
  console.log('PASS Tataka to road',photos.size,'captures',repeats,'retries');
};
