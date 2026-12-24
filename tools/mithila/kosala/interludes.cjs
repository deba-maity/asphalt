// During an interruption the normal Act and movement controls stay live.
// Use only the published QA observations and physical keyboard/pointer input.
module.exports = ({page,axis,stop,pause,interact,touch,touchEvent,finger,returnLamp=false,thread=false})=>{
 let lastRelease=0;
 const trim=n=>Math.max(-1,Math.min(1,n));
 const act=async(s)=>{
   await stop();
   if(s.to_act>0)return;
   await interact(s);
   await pause(184);
 };
 return async s=>{
   if(s.task==='lower'){
     if(s.to_act<=0)await act(s);
     return;
   }
   const r=s.river_road;
   if(!r||r.recover>0)return stop();
   if(s.task==='mercy'||s.task==='offer'){
     if(r.verb)return act(s);
     if(r.mode==='approach')return axis(s,trim(r.hand[0]),trim(r.hand[1]),false,true);
     if(r.mode==='lower')return axis(s,0,1,false,true);
     return stop();
   }
   if(['vine','haul','raft'].includes(s.task)){
     if(r.verb)return r.verb==='Skip'?stop():act(s);
     if(r.mode==='test')return r.cursor===0?axis(s,0,1,false,true):axis(s,-1,0,false,true);
     if(r.mode==='weave')return axis(s,-r.side,0,false,true);
     if(r.mode==='tie')return r.stroke<.933?axis(s,r.side,0,false,true):axis(s,0,1,false,true);
     if(r.mode==='push')return axis(s,0,-1,false,true);
     return stop();
   }
   if(['posts','frame','cover','roof'].includes(s.task)){
     if(r.mode==='select'){
       const target=r.wood<0?0:3;
       return r.at===target?act(s):axis(s,Math.sign(target-r.at),0,false,true);
     }
     if(r.verb)return r.verb==='Skip'?stop():act(s);
     if(r.mode==='hoist'&&Math.abs(r.skew)>.027)return axis(s,Math.sign(r.skew),0,false,true);
     if(['plant','hoist','cover'].includes(r.mode))return axis(s,0,-1,false,true);
     if(r.mode==='bind')return axis(s,0,1,false,true);
     if(r.mode==='plait')return axis(s,r.lay,0,false,true);
     return stop();
   }
   if(s.task==='street_exit'){
     if(r.verb)return act(s);
     return axis(s,0,-1,false,true);
   }
   if(s.task==='witness'||s.task==='shares'){
     if(r.mode==='pour'&&r.flow&&r.level<.681)return stop();
     if(r.verb)return act(s);
     if(['hear','order','seal','fetch','carry','reserve'].includes(r.mode)){
       const [x,y]=r.walk;
       return axis(s,trim(x),trim(y),false,true);
     }
     return stop();
   }
   if(['halt','grass','disarm'].includes(r.mode)){
     if(!r.verb||s.to_act>0||r.age<.37)return stop();
     if(r.mode==='grass'){
       const index=thread&&!r.seen_gold?1:0;
       if(touch){
         await stop();
         await touchEvent('touchStart',finger(...r.points[index],6));
         await pause(104);await touchEvent('touchEnd');await pause(170);return;
       }
       if(r.mark!==index)return axis(s,index?1:-1,0);
     }
     return act(s);
   }
   if(r.mode==='line'&&r.offset*r.wind<.91){
     await axis(s,r.wind,0);
   }else if(r.mode==='collect'&&r.offset<.841){
     await axis(s,1,0);
   }else if(r.mode==='warn'||r.mode==='watch'){
     if(r.focused&&r.age>1.2)return act(s);
     const [x,y]=r.point;
     if(touch){
       if(r.age<.31)return;
       await touchEvent('touchStart',finger(x,y,4));
       await pause(211);
       await touchEvent('touchEnd');
     }else{
       const dim=page.viewportSize();
       await page.mouse.move(x*dim.width,y*dim.height);
     }
   }else if(r.mode==='households'){
     if(r.houses!=='lift'&&r.verb)return act(s);
     if(!['find','take','guide','protect','carry','signal','lift'].includes(r.houses))return stop();
     const [x,y]=r.walk,scale=Math.max(1,Math.hypot(x,y));
     if(r.houses==='carry'&&Math.abs(x)<.39)return stop();
     return axis(s,Math.abs(x)>.22?x/scale:0,Math.abs(y)>.22?y/scale:0,false,true);
   }else if(r.mode==='advance'){
     const [x,y]=r.walk,scale=Math.max(1,Math.hypot(x,y));
     return axis(s,Math.abs(x)>.2?x/scale:0,Math.abs(y)>.2?y/scale:0,false,true);
   }else if(r.mode==='wheel'){
     if(r.verb)return act(s);
     if(!['timber','bring','shield'].includes(r.wheel))return stop();
     const [x,y]=r.walk;
     const scale=Math.max(1,Math.hypot(x,y));
     return axis(s,Math.abs(x)>.27?x/scale:0,Math.abs(y)>.27?y/scale:0,false,true);
   }else if(r.mode==='guard'){
     const gap=r.target-r.x;
     if(Math.abs(gap)>.44)return axis(s,trim(gap*1.4),0,false,true);
     await stop();
     if(!r.raised)await act(s);
   }else if(r.mode==='shoot'){
     await stop();
     if(r.flight&&r.ready){
       if(touch&&s.buttons.Duck){
         const [x,y]=s.buttons.Duck;
         await touchEvent('touchStart',finger(x,y,4));
         await pause(53);
         await touchEvent('touchEnd');
       }else await page.keyboard.press('c');
       return;
     }
     const hot=r.points[r.threat];
     const point=hot&&!hot[2]?hot:r.points.find(t=>!t[2]);
     if(!point||!r.ready||Date.now()-lastRelease<310)return;
     const [x,y]=point;
     if(touch){
       await touchEvent('touchStart',finger(x,y,4));
       await pause(578);
       await touchEvent('touchEnd');
     }else{
       const dim=page.viewportSize();
       await page.mouse.move(x*dim.width,y*dim.height);
       await page.mouse.down();
       await pause(576);
       await page.mouse.up();
     }
     lastRelease=Date.now();
   }else if(r.mode==='ride'){
     await axis(s,trim((r.target-r.x)*.91),-.81,false,true);
   }else if(r.mode==='drive'){
     if(Math.abs(r.walk[0])<.79)return stop();
     await axis(s,trim(r.walk[0]),0,false,true);
   }else if(r.mode==='cross'||r.mode==='reach'||r.mode==='potter'){
     if(r.mode==='potter'&&r.phase&&!['walk','carry'].includes(r.phase))return stop();
     const collect=returnLamp&&r.mode==='potter'&&r.phase==='walk';
     if(['Take reins','Check on them','Return lamp'].includes(r.verb)||collect&&r.verb==='Take lamp')return act(s);
     const [x,z]=collect?r.lamp:r.walk;
     if(Math.hypot(x,z)<.631)return stop();
     const tangent=Math.max(1,Math.hypot(x,z));
     await axis(s,Math.abs(x)>.327?x/tangent:0,Math.abs(z)>.327?z/tangent:0,false,true);
   }else if(r.verb)await act(s);
   else await stop();
 };
};
