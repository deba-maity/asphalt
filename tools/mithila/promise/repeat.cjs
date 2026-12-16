// Repeat a complete in-engine performance, sampling the same transition
// without screen capture, forced rendering, or changing animation speed.
const fs=require('node:fs'),path=require('node:path');
module.exports=async({page,wait,pause,state,output,shot,opt})=>{
 const records=[];
 for(let k=0;k<Number(opt('count',4));k++){
    await page.evaluate(()=>window.mithilaInspection={area:'lift'});
    await wait(()=>window.ramayanaInputState.stage==='lift'&&window.ramayanaInputState.surface?.presented);
    await pause(1040);
    await page.keyboard.down('Space');
    await wait(()=>window.ramayanaInputState.part===1,22000);
    await page.keyboard.up('Space');
    await wait(()=>window.ramayanaInputState.ready);
    await page.keyboard.down('Space');
    await wait(()=>window.ramayanaInputState.part===2,15000);
    await page.keyboard.up('Space');
    await wait(()=>window.ramayanaInputState.scene==='thunder'&&window.ramayanaInputState.film_ready);
    await pause(1200);
    const sample=await page.evaluate(()=>({t:performance.now(),mem:performance.memory?.usedJSHeapSize,
       frames:Object.fromEntries(Object.entries(window.ramayanaProbe().samples).filter(([key])=>key.startsWith('lift|')))}));
    for(const [name,frames]of Object.entries(sample.frames)){
      const values=frames.slice(records.at(-1)?.frames?.[name]?.length||0).sort((a,b)=>a-b);
      if(values.length>0)console.log(k,name,values.length,values[Math.floor(values.length*.95)],values.at(-1));
    }
    records.push(sample);
    fs.writeFileSync(path.join(output,'cycles.json'),JSON.stringify(records));
 }
};
