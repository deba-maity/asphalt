// Drives the release build with real browser input. Only the optional shot
// fixture loads a mark. Full runs always start on the ordinary title screen.
const path=require('node:path'),fs=require('node:fs');
const norm=(x,z)=>Math.hypot(x,z);
const delta=(a,b)=>Math.atan2(Math.sin(b-a),Math.cos(b-a));
const gap=(p,q)=>norm(p[0]-q[0],p[1]-q[1]);
const clamp=(x,lo,hi)=>Math.min(hi,Math.max(lo,x));
module.exports=async env=>{
 const {page,wait,pause,shot,state,button,width,height,output,touch,opt,log,args}=env;
 const client=await page.context().newCDPSession(page);
 const flag=k=>args.includes('--'+k);
 const started=Date.now(),sec=()=>+(0.001*(Date.now()-started)).toFixed(2);
 const finger=(x,y,id=7)=>({id,x:Math.round(x*width),y:Math.round(y*height),force:1,radiusX:3,radiusY:3});
 const touchEvent=(type,...touchPoints)=>client.send('Input.dispatchTouchEvent',{type,touchPoints});
 const point=async p=>touch?page.touchscreen.tap(p[0]*width,p[1]*height):page.mouse.click(p[0]*width,p[1]*height);
 const find=(s,re)=>Object.entries(s.buttons).find(([k])=>re.test(k))?.[1];
 const click=async (s,re)=>{const p=find(s,re);if(!p)throw Error('No '+re+' in '+Object.keys(s.buttons));return point(p);};
 const input=path.join(output,'events.jsonl');
 const quality=Number(opt('quality','0'));
 const init=()=>{
  fs.writeFileSync(input,'');
  log('Controls '+(touch?'touch':'keyboard')+' '+width+' x '+height);
 };
 const record=async(s,name,photo=true)=>{
  const item={wall:sec(),name,scene:s.scene,part:s.part,step:s.leg,key:s.scene_key,line:s.line,title:s.title,play:s.play,film:s.film,hero:s.hero,company:s.company,camera:s.camera,vessel:s.vessel,actions:s.decisions,calls:s.stats,pixels:s.surface?.pixels};
  fs.appendFileSync(input,JSON.stringify(item)+'\n');
  log([sec(),name,s.title].join(' '));
  if(photo&&!flag('fast-probe'))await shot(name);
 };
 let pressed=new Set(),joystick,shift=false;
 const origin=finger(.151,.656);
 async function keys(next){
  for(const k of pressed)if(!next.includes(k))await page.keyboard.up(k);
  for(const k of next)if(!pressed.has(k))await page.keyboard.down(k);
  pressed=new Set(next);
 }
 async function stop(){
  if(pressed.size)await keys([]);
  if(joystick){await touchEvent('touchEnd');joystick=null;}
 }
 async function axis(s,x,z,run=false,turn=false){
  if(!touch){
   const next=[];
   if(run)next.push('Shift');
   if(Math.abs(z)>(turn?.2:.39))next.push(z<0?'w':'s');
   if(Math.abs(x)>(turn?.17:.39))next.push(x<0?'a':'d');
   await keys(next);
  }else{
   const radius=(run?94:turn?84:70)/Math.max(1,norm(x,z));
   const p=finger(.151+radius*x/s.logical[0],.656+radius*z/s.logical[1]);
   if(joystick&&norm(joystick.x-p.x,joystick.y-p.y)<1.9)return;
   if(!joystick)await touchEvent('touchStart',origin);
   await touchEvent('touchMove',p);joystick=p;
  }
 }
 const walk=async(s,p,run)=>{
    const x=p[0]-s.hero[0],z=p[1]-s.hero[2],d=Math.max(.05,norm(x,z)),a=s.camera.yaw;
    return axis(s,(Math.cos(a)*x-Math.sin(a)*z)/d,(Math.sin(a)*x+Math.cos(a)*z)/d,run);
 };
 const interact=async s=>{
   await stop();
   if(!touch)return page.keyboard.press('e');
   const act=Object.entries(s.buttons).find(([key,p])=>p[0]>.63&&p[1]>.80&&!/Centre|Roll/.test(key));
   if(!act)throw Error('Missing touch action '+JSON.stringify(s.buttons));
   await point(act[1]);
 };
 const drag=async (s,x,y)=>{
   const pixels=(a,b)=>finger(.46+a/s.logical[0],.54+b/s.logical[1],2);
   const start=pixels(0,0),end=pixels(clamp(x,-441,441),clamp(y,-198,198));
   if(touch){
    await touchEvent('touchStart',start);
    await touchEvent('touchMove',end);
    await touchEvent('touchEnd');
   }else{
    await page.mouse.move(start.x,start.y);
    await page.mouse.down();await page.mouse.move(end.x,end.y,{steps:3});await page.mouse.up();
   }
 };
 async function until(fn,timeout=23000){
  const end=Date.now()+timeout;
  let s,trace=Date.now()+6000;
  while(Date.now()<end){
   s=await state();
   if(s&&fn(s))return s;
   if(Date.now()>trace){
     log("Waiting "+JSON.stringify(s)?.slice(0,550));
     trace=Date.now()+14500;
     // Avoid a GPU readback while the first scene compiles. Its loading
     // card doesn't change and a stalled screenshot hides the real result.
     if(s?.part!=='load')await shot("wait-"+Math.floor(sec()));
   }
   await pause(93);
  }
  throw Error('Timed out at '+JSON.stringify(s).slice(0,900));
 }
 init();
 if(quality>0){
  await button('Display and sound');
  await until(s=>s.mode==='settings');
  await button(['Smooth','HD','Ultra HD'][quality]);
  await pause(529);await button('Back');await pause(448);
 }
 const menu=await state();
 if(flag('lost-chapter')){
  // Simulate a failed Chapter II pack, including the loader’s own retries.
  // The first two packs must stay mounted while the player tries again.
  if(new URL(page.url()).hostname!=='127.0.0.1')throw Error('Use the local build for network faults');
  let losses=0;
  const block=async route=>{losses++;await route.abort('connectionreset');};
  const piece='**/packs/kosala-1.bin*';
  await page.route(piece,block);
  await click(menu,/Ayodhya/);
  await until(s=>s.mode==='error'&&s.buttons.Back,157000);
  if(losses!==3)throw Error('Failed to use three attempts '+losses);
  await pause(633);await shot('download-retry');
  const loaded=await page.evaluate(()=>window.qaPackList());
  if(!loaded[1]||!loaded[2]||loaded[3]||loaded[4])throw Error('Wrong packs '+JSON.stringify(loaded));
  await page.unroute(piece,block);
  await button('Back');await until(s=>s.mode==='menu');
  await pause(619);
  console.log('Recovery after '+losses+' failed requests, retained shared packs');
 }
 const forest=flag('dandaka')||flag('forest-route');
 await click(await state(),forest?/Dandaka/:/Ayodhya/);
 const begin=await until(s=>s.mode==='travel'&&s.ready&&s.surface?.presented,150000);
 await record(begin,'first-frame');
 const api={...env,record,axis,walk,interact,stop,drag,until,point,click,sec,flag,touchEvent,finger};
 if(forest){
    if(begin.scene!=='atri')throw Error('Expected Dandaka, opened '+begin.scene);
    if(!(flag('forest-route')&&flag('offline-web'))){
      const active=await page.evaluate(()=>window.qaPackList());
      if(!active[1]||!active[2]||active[3]||!active[4]||!active[5])throw Error('Unexpected direct-start packs '+active);
    }
    if(flag('forest-route'))return require('../dandaka/route.cjs')(api);
    if(flag('forest-switch'))return require('./forest_switch.cjs')(api);
    if(flag('inspect-promise')&&opt('list',''))return require('./inspect.cjs')(api);
    if(!flag('smoke'))throw Error('Use --forest-switch, --smoke or --inspect-promise --list=... with --dandaka');
 }
 if(flag('inspect-promise')&&flag('welcome-test')){
    // Let Guha walk out first. Approach the person with normal inputs
    // and stop at conversational distance, outside the static camp ring.
    await page.evaluate(()=>{window.mithilaInspection={area:'ingudi',leg:1,x:-25,z:56,yaw:0};});
    const ready=await until(s=>s.scene==='ingudi'&&s.leg===1&&s.ready&&s.surface.presented,76000);
    await record(ready,'before-welcome');
    await pause(3025);
    let met=false;
    for(let i=0;i<70;i++){
       const current=await state();
       const host=current.company.guha;
       if(!host)throw Error('Guha has not entered');
       if(current.to_go<=1.71){
          await stop();await pause(177);
          const here=await state();
          const post=norm(here.hero[0]-here.target[0],here.hero[2]-here.target[1]);
          await record(here,'at-host');
          if(post<=2.57||here.to_go>1.71)throw Error('Did not isolate host reach '+post+' '+here.to_go);
          console.log('Conversation available',here.to_go,'m from Guha,',post,'m from the marker');
          await interact(here);
          met=true;
          break;
       }
       await walk(current,[host[0],host[2]],true);
       await pause(55);
    }
    await stop();
    if(!met)throw Error('Could not reach Guha');
    const answer=await until(s=>s.part==='scene'&&s.scene_key==='intent');
    await pause(710);
    await record(answer,'greeting');
    return;
 }
 if(flag('inspect-promise')&&flag('turn-test'))return require('./interruptions.cjs')(api);
 if(flag('inspect-promise')&&flag('pins-test'))return require('./pins.cjs')(api);
 if(flag('inspect-promise')&&flag('switch-test'))return require('./switch.cjs')(api);
 if(flag('inspect-promise')&&flag('strip-test'))return require('./strip.cjs')(api);
 if(flag('inspect-promise')&&flag('vatsa-test'))return require('./woods.cjs')(api);
 if(flag('inspect-promise')&&flag('crossings'))return require('./crossings.cjs')(api);
 if(flag('inspect-promise')){
    const visits={'hut-test':['hermitage',6],'storm-test':['monsoon',3],'arrival-test':['paduka',3]};
    for(const [key,[area,leg]] of Object.entries(visits)){
       if(!flag(key))continue;
       await page.evaluate(query=>{window.mithilaInspection=query;},{area,leg,distance:1.6,yaw:Math.PI});
       await until(s=>s.scene===area&&s.leg===leg&&s.ready&&s.surface.presented&&s.play_time>.68,61000);
       return require('./journey.cjs')(api);
    }
    return require('./inspect.cjs')(api);
 }
 if(flag('smoke')){
  await pause(1060);await shot('opening');
  await click(await state(),/Skip scene/);
  const r=await until(s=>s.part==='roam');
  await pause(720);await record(r,'south-gate');
  await button('Map');await until(s=>s.map);
  await pause(420);await shot('city-plan');
  await button('Close');await until(s=>!s.map);
  await button('Pause');await until(s=>s.mode==='pause');
  await pause(360);await shot('pause');
  console.log(sec(),'opening ok');
  return;
 }
 return require('./journey.cjs')(api);
};
