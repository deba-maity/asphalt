// Isolate the switch from playable court to dialogue and back to player control.
// Read sample buffers only after the following district has become playable.
const path=require('node:path');
const fs=require('node:fs');
module.exports=async({page,wait,pause,button,state,output,opt,shot})=>{
  const quality=Number(opt('quality',1));
  if(quality){
    await button('Display and sound');
    await wait(()=>window.ramayanaInputState.mode==='settings');
    await button(['Smooth','HD','Ultra HD'][quality]);
    await pause(450);
    await button('Back');
    await pause(450);
  }
  const result=[];
  const engine=()=>page.evaluate(()=>performance.now());
  const count=Number(opt('count',1));
  if(!process.argv.includes('--probe') || !process.argv.includes('--inspect-promise'))throw Error('Missing input and frame observer');
  for(let i=0;i<count;i++){
    await page.evaluate(()=>window.mithilaInspection={area:'janaka'});
    await wait(()=>window.ramayanaInputState.scene==='janaka'&&window.ramayanaInputState.film_ready,110000);
    await pause(2900);
    await button('Skip scene');
    await wait(()=>window.ramayanaInputState.stage==='lift'&&window.ramayanaInputState.surface?.presented,55000);
    await pause(1040);
    await page.keyboard.down('Space');
    await wait(()=>window.ramayanaInputState.part===1,24000);
    await page.keyboard.up('Space');
    await wait(()=>window.ramayanaInputState.ready,7000);
    await page.keyboard.down('Space');
    await wait(()=>window.ramayanaInputState.part===2,13000);
    await page.keyboard.up('Space');
    const finish=await engine();
    await wait(()=>window.ramayanaInputState.scene==='thunder'&&window.ramayanaInputState.film_ready,40000);
    const first=await engine();
    await wait(()=>window.ramayanaInputState.scene==='vigil',48000);
    const leave=await engine();
    await wait(()=>window.ramayanaInputState.scene==='vigil'&&window.ramayanaInputState.ready,90000);
    const walk=await engine();
    await pause(700);
    const trial=await page.evaluate(()=>{
      const {samples,marks}=window.ramayanaProbe();
      return {lines:Object.fromEntries(Object.entries(samples).filter(([k])=>k.startsWith('thunder|story|'))),
              switches:marks.filter(m=>m[1].startsWith('thunder|story|')).slice(-3)};
    });
    const lines=Object.fromEntries(Object.entries(trial.lines).map(([k,frames])=>
        [k,frames.slice(result.reduce((n,record)=>n+(record.lines[k]?.length||0),0))]));
    const all=Object.values(lines).flat();
    if(Object.keys(lines).length!==3 || all.length<60)throw Error('Missing frame intervals');
    const sample={first_ms:first-finish,film_ms:leave-first,walk_ms:walk-leave,lines,cuts:trial.switches};
    result.push(sample);
    const duration=all.reduce((a,n)=>a+n,0);
    console.log(i+1,'frames',all.length,'fps',(1000*all.length/duration).toFixed(2),'maximum',Math.max(...all),'above100',all.filter(x=>x>100).length);
    fs.writeFileSync(path.join(output,'handoff.json'),JSON.stringify(result));
    if((await state()).part!=='roam')throw Error('Movement was not returned');
  }
  await shot('returned');
};
