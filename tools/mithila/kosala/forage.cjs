// Shared input for chapter traversal and the two isolated food checks.
// The browser gets screen coordinates, never a callable completion action.
module.exports=({state,stop,axis,point,click,until,pause,record,touch,page,touchEvent,finger,flag})=>{
 const seen=new Set();
 const photograph=async(s,k)=>{
   if(!flag('capture')||seen.has(k))return;
   seen.add(k);await record(s,k);
 };
 let green=false,miss=false;
 return async s=>{
   if(s.gather){
     if(s.gather.hand!==-1){
       if(s.gather.t>1.016)await photograph(s,'plucking-'+s.gather.hand);
       return;
     }
     if(s.to_act>0)return;
     const item=s.gather.items.find(([i])=>green?[0,2,5].includes(i):i===1);
     if(!item)throw Error('No available fig');
     await point(item[1]);
     if(!green){
       const test=await until(x=>x.gather?.green,4000);
       if(test.gather.picked.length!==0)throw Error('Unripe fig picked');
       await photograph(test,'unripe');
       green=true;
     }else{
       await until(q=>q.gather?.hand===item[0]||q.gather?.picked?.includes(item[0]),3200);
     }
     await pause(270);return;
   }
   const d=s.hunt;
   if(d.stage==='trail'){
     await photograph(s,s.scene==='hermitage'?'buck-trail':'wild-trail');
     if(!d.ready){
       if(d.alarm>0||s.hero[2]<d.edge+.2)await stop();
       else await axis(s,0,-1);
     }else{
       await stop();await pause(163);
       const actual=await state();
       if(actual.hunt?.ready){
         await click(actual,/Raise bow/);
         await pause(311);
       }
     }
     return;
   }
   if(d.stage!=='bow'||d.flight||d.pending||d.miss>0)return;
   if(d.shots>=9)throw Error('Hunt blocked');
   const target=(s)=>{
     const [x,y]=s.hunt.pos;
     return !miss&&flag('miss')?[.83,.677]:[x,y];
   };
   if(!d.held){
     const [x,y]=target(s);
     if(touch)await touchEvent('touchStart',finger(x,y,4));
     else{
       const v=page.viewportSize();
       await page.mouse.move(v.width*x,v.height*y);
       await page.mouse.down();
     }
     await pause(571);return;
   }
   if(d.draw<.95)return;
   await photograph(s,s.scene==='hermitage'?'buck-aim':miss?'bow-return':'wild-bow');
   const current=await state();
   if(!current.hunt?.held)return;
   const [x,y]=target(current);
   if(touch){
     await touchEvent('touchMove',finger(x,y,4));
     await touchEvent('touchEnd');
   }else{
     const v=page.viewportSize();
     await page.mouse.move(v.width*x,v.height*y);
     await page.mouse.up();
   }
   miss=true;await pause(461);
 };
};
