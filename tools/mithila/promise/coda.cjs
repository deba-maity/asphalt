// Start from the actual wedding card. Fresh input only, including the hold
// across the transition from stringing the bow to listening for the answer.
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');

module.exports=async env=>{
 const {page,state,pause,shot,output,touch,opt,button,width,height,log}=env;
 const cdp=await page.context().newCDPSession(page);
 const phases=[],events=[];
 const stamp=Date.now();
 const left=opt('sky',touch?'left':'right')==='left';
 const point=[left?.231:.757,.277];
 let down=false;
 const hold=async pressed=>{
  if(pressed===down)return;
  if(touch){
   const p={x:Math.round(width*point[0]),y:Math.round(height*point[1]),id:9,radiusX:3,radiusY:3};
   await cdp.send('Input.dispatchTouchEvent',{type:pressed?'touchStart':'touchEnd',touchPoints:pressed?[p]:[]});
  }else if(pressed)await page.keyboard.down('Space');
  else await page.keyboard.up('Space');
  down=pressed;
 };
 const phase=async(id,age=.4,extra=()=>true)=>{
   const start=Date.now();
   do{
     const s=await state();
     if(s.save_error||s.mode==='error')throw Error('Coda load error '+s.save_error);
     if(s.mode==='travel'&&s.scene==='homeward'&&s.ready&&s.part===id&&s.time>=age&&extra(s)){
       if(phases.at(-1)!==id){
         phases.push(id);
         events.push({wall:(Date.now()-stamp)/1000,part:id,step:s.leg,heard:s.heard,clearance:s.clearance,lane:s.lane,play:s.play,film:s.film});
         log('HOME '+JSON.stringify(events.at(-1)));
       }
       return s;
     }
     await pause(64);
   }while(Date.now()-start<(id==='approach'?166000:18500));
   throw Error('Waiting for '+id+' after '+phases.join('/')+' '+JSON.stringify(await state()).slice(0,640));
 };
 const act=async verb=>{
   if(!touch)return page.keyboard.press('e');
   const s=await state(),p=s.buttons[verb];
   assert(p,verb+' absent '+JSON.stringify(s.buttons));
   await page.touchscreen.tap(p[0]*width,p[1]*height);
 };
 try{
  const end=await state();
  assert.equal(end.mode,'chapter_end');
  assert(end.buttons['The road home']);
  await button('The road home');
  await phase('shelter');
  const gustStart=Date.now();
  while(Date.now()-gustStart<68000){
    const s=await state();
    if(s.part!=='shelter')break;
    const guard=s.squall;
    if(guard&&s.to_act<=0){
      const side=guard.mode===1?(left?-1:1):guard.wind;
      if(guard.mode===3)await act('Step forward');
      else if(guard.mode===1&&guard.course)await act('Lift together');
      else if(guard.mode===1||side!==guard.position){
        if(touch)await act(side===-1?'Left':'Right');
        else await page.keyboard.press(side===-1?'1':'3');
      }
    }
    await pause(105);
  }
  await phase('approach');await act('Approach');
  await phase('approach',.5,s=>s.to_go<1.31);await act('Meet him');
  await phase('challenge',.62);await shot('home-challenge');await act('Accept');
  await phase('receive',1.16);await shot('home-offer');
  await phase('brace',.45);await hold(true);
  await phase('question',.37);await hold(false);await act('Listen');
  const answer=await phase('answer',process.argv.includes('--skip')?1.64:6.27);
  assert(!answer.heard);
  await shot('home-answer');await act('Turn away');
  await phase('aim_away',.47);
  if(touch)await act(left?'Left':'Right');
  else await page.keyboard.press(left?'1':'3');
  await phase('aim_away',.68,s=>s.lane===(left?-1:1));
  await hold(true);await pause(860);await shot('home-aim');await hold(false);
  const flight=await phase('release',.27);assert(flight.clearance>1.2&&flight.heard);
  await phase('peace',1.53);await shot('home-calm');await act('Yield bow');
  await phase('relinquish',1.65);await shot('home-relinquish');
  const final=await phase('farewell',.75);
  assert(final.heard&&final.bow_aside&&final.clearance>1.2);
  await shot('home-sita');await act('Go home');
  await page.waitForFunction(()=>window.ramayanaInputState.mode==='chapter_end',null,{timeout:16500});
  await pause(620);
  const result=await state();
  assert(result.buttons['Continue to Ayodhya']&&!result.buttons['The road home']);
  assert.equal(result.checkpoint,'end');
  await shot('home-end');
  const proof={left,touch,events,clearance:final.clearance,checkpoint:result.checkpoint,buttons:Object.keys(result.buttons)};
  fs.writeFileSync(path.join(output,'home.json'),JSON.stringify(proof,null,2));
  console.log('PASS road home',left?'left':'right',proof.clearance);
 }finally{await hold(false);}
 if(!process.argv.includes('--continue-ii'))return;
 const folder=path.join(output,'ayodhya');
 fs.mkdirSync(folder,{recursive:true});
 return require('../kosala/play.cjs')({...env,args:process.argv.slice(2),output:folder,
    opt:(key,d)=>key==='quality'?'0':opt(key,d),shot:name=>shot('ayodhya-'+name)});
};
