// Record continuous in-game takes with the HUD, canvas and final mix.
// The staging request selects the start of a take. After that, all movement
// uses keyboard controls. Never seek during the captured dialogue.
const fs=require('node:fs');
const path=require('node:path');
module.exports=async({page,wait,pause,shot,state,output,button,opt})=>{
  if(!process.argv.includes('--inspect-promise'))throw Error('Requires the local inspection fixture');
  const selection=opt('takes','road,drummer,piper,audience,father').split(',');
  const report=[];
  const quality=Number(opt('quality',1));
  if(quality){
    await button('Display and sound');
    await wait(()=>window.ramayanaInputState.mode==='settings');
    await button(['Smooth','HD','Ultra HD'][quality]);
    await pause(450);
    await button('Back');
    await pause(450);
  }
  const goto=async args=>page.evaluate(x=>window.mithilaInspection=x,args);
  const waitFor=async (test,args,timeout=80000)=>page.waitForFunction(test,args,{timeout});
  const elapsed=()=>page.evaluate(()=>performance.now());
  async function start(tag){
    const t=await page.evaluate(name=>{window.ramayanaMotion(name,true);return performance.now()},tag);
    return {name:tag,start_ms:t,marks:[]};
  }
  async function mark(take,action){
    const s=await state();
    take.marks.push({time:Math.round(await elapsed()-take.start_ms),action,area:s.scene,line:s.line,phase:s.part,display:s.surface?.pixels});
  }
  async function finish(take){
    const end=await elapsed();
    await page.evaluate(()=>window.finishRamayanaMotion());
    const filename=path.join(output,take.name+'.webm');
    take.duration_ms=Math.round(end-take.start_ms);
    take.bytes=fs.statSync(filename).size;
    report.push(take);
    fs.writeFileSync(path.join(output,'takes.json'),JSON.stringify(report,null,2));
    console.log(take.name,take.duration_ms,'ms',take.bytes,'bytes');
    if(take.bytes<400000)throw Error('Missing video for '+take.name);
  }
  async function story(tag,area){
    await goto({area});
    await waitFor(id=>window.ramayanaInputState.scene===id&&window.ramayanaInputState.mode==='story',area,100000);
    const take=await start(tag);
    await waitFor(id=>window.ramayanaInputState.scene===id&&window.ramayanaInputState.film_ready,area,100000);
    take.visible_ms=await elapsed()-take.start_ms;
    await mark(take,'first line');
    for(const line of [1,2,3]){
      await waitFor(n=>window.ramayanaInputState.line===n,line,20000);
      await mark(take,'line');
    }
    if(area==='road'){
      // Give the speaker time to finish his line, then walk into the shot.
      await pause(3740);
      await page.keyboard.down('w');
      try{
        await wait(()=>window.ramayanaInputState.walk_speed>.2||window.ramayanaInputState.hero?.[2]<5.2||window.ramayanaInputState.gate,8000);
        await mark(take,'forward');
        await wait(()=>window.ramayanaInputState.hero?.[2]<.6||window.ramayanaInputState.gate,11400);
      }finally{await page.keyboard.up('w')}
      await pause(424);
    }else{
      // The sage's final line lasts 1.76 seconds, followed by a short hold.
      await pause(1880);
    }
    await finish(take);
  }
  async function walk(tag,area,leg,metres,lastLine){
    const begin={area,leg,option:0,distance:metres,yaw:Math.PI};
    await goto(begin);
    await waitFor(q=>window.ramayanaInputState.scene===q.area&&window.ramayanaInputState.ready&&window.ramayanaInputState.leg===q.leg,begin);
    await pause(640);
    await goto(begin);
    await wait(()=>!window.mithilaInspection);
    await pause(1200);
    const take=await start(tag);
    await pause(440);
    if((await state()).to_go>1.72){
      await page.keyboard.down('w');
      try{
        await wait(()=>window.ramayanaInputState.to_go<=1.72,13500);
      }finally{await page.keyboard.up('w')}
    }
    await pause(505);
    await mark(take,'talk');
    await page.keyboard.press('e');
    await wait(()=>window.ramayanaInputState.part==='scene',6500);
    await mark(take,'first line');
    for(let line=1;line<=lastLine;line++){
      await waitFor(n=>window.ramayanaInputState.line===n,line,20000);
      await mark(take,'line');
    }
    await wait(()=>window.ramayanaInputState.part!=='scene',16000);
    await mark(take,'return');
    await finish(take);
  }
  async function bow(){
    // Capture a real release and second pull at the latch. Only the
    // inspection request at the start chooses a scene.
    await goto({area:'lift'});
    await wait(()=>window.ramayanaInputState.stage==='lift'&&window.ramayanaInputState.surface?.presented,85000);
    await pause(850);
    const take=await start('bow');
    await page.evaluate(()=>{
      const records=window.bowTrack=[];
      function tick(){
        const s=window.ramayanaInputState;
        if(s?.stage!=='lift')return;
        if(s.braced)records.push([performance.now(),s.clock,s.part,s.grip_error,s.string_error]);
        requestAnimationFrame(tick);
      }
      requestAnimationFrame(tick);
    });
    await pause(510);
    const hold=async(test,ms)=>{
      await page.keyboard.down('Space');
      try{await wait(test,ms)}finally{await page.keyboard.up('Space')}
    };
    await mark(take,'approach');
    await hold(()=>window.ramayanaInputState.part===1,26000);
    await mark(take,'latch');
    await wait(()=>window.ramayanaInputState.ready,7000);
    await pause(380);
    await hold(()=>window.ramayanaInputState.clock>2.61,10000);
    await mark(take,'let down');
    await wait(()=>window.ramayanaInputState.part===1&&window.ramayanaInputState.clock<=1.921,7000);
    await mark(take,'recovered');
    await pause(220);
    await hold(()=>window.ramayanaInputState.part===2,10500);
    await mark(take,'break');
    await wait(()=>window.ramayanaInputState.clock>4.57||window.ramayanaInputState.stage!=='lift',8000);
    await finish(take);
    const samples=await page.evaluate(()=>window.bowTrack);
    fs.writeFileSync(path.join(output,'bow-track.json'),JSON.stringify(samples));
    await wait(()=>window.ramayanaInputState.scene==='thunder'&&window.ramayanaInputState.film_ready,55000);
  }
  const actions={
    bow,
    road:()=>story('road','road'),
    drummer:()=>walk('drummer','ford',1,11,3),
    piper:()=>walk('piper','ford',8,2.6,3),
    audience:()=>story('audience','janaka'),
    father:()=>walk('father','vigil',5,3.4,2)
  };
  for(const tag of selection){
    if(!Object.hasOwn(actions,tag))throw Error('Unknown recording');
    await actions[tag]();
  }
};
