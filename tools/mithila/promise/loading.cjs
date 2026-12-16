// Fresh and repeat navigation with a real browser cache and save.
const path=require('node:path'),fs=require('node:fs');
module.exports=async({page,wait,pause,button,state,output,shot})=>{
 const log=[];
 for(const pass of ['fresh','repeat']){
   if(pass==='repeat')await page.reload({timeout:95000});
   await wait(()=>window.ramayanaInputState?.mode==='menu'&&Object.keys(window.ramayanaInputState.buttons).length,100000);
   const menu=await page.evaluate(()=>performance.now());
   const b=(await state()).buttons;
   console.log(pass,Math.round(menu),Object.keys(b));
   await button(pass==='fresh'?'Begin in Mithila':'Continue journey');
   await wait(()=>window.ramayanaInputState?.film_ready,100000);
   const info=await page.evaluate(()=>({
     first:performance.now(),scene:window.ramayanaInputState.scene,
     resources:performance.getEntriesByType('resource').map(r=>[new URL(r.name).pathname,Math.round(r.startTime),Math.round(r.responseEnd),r.transferSize])
   }));
   if(info.scene!=='road')throw Error('Unexpected opening after '+pass+' launch '+info.scene);
   const bytes=info.resources.reduce((sum,r)=>sum+r[3],0);
   console.log(pass,Math.round(info.first),bytes);
   log.push({pass,menu,bytes,...info});
   fs.writeFileSync(path.join(output,'load.json'),JSON.stringify(log,null,2));
   await pause(600);
   await shot(pass+'-start');
 }
};
