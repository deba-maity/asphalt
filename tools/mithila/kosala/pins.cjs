// Both pins at every fork. Confirm the trail really changes, the sheet
// still pauses the world, and using a pin does not commit a story choice.
module.exports=async({page,state,record,until,click,pause,button,opt})=>{
 const list=opt('forks','ayodhya.3,vatsa.1,prayaga.6,hermitage.6,nandigrama.4');
 for(const mark of list.split(',')){
  const [area,k]=mark.split('.');
  const leg=Number(k);
  await page.evaluate(query=>{window.mithilaInspection=query;},{area,leg,yaw:Math.PI,distance:12});
  await pause(813);
  const s=await until(q=>q.scene===area&&q.leg===leg&&q.ready&&q.part==='roam'&&q.surface.presented&&q.play_time>.68,60000);
  await record(s,area+'-fork');
  const choices=JSON.stringify(s.decisions);
  await button('Map');
  let map=await until(v=>v.map&&v.buttons['Travel map']);
  await pause(455);await record(map,area+'-local');
  await button('Travel map');
  let chart=await until(v=>v.map&&v.buttons['Local map']);
  if(chart.play!==map.play)throw Error('Moved with map open');
  await pause(558);await record(chart,area+'-chart');
  await button('Local map');
  await until(v=>v.map&&v.buttons['Travel map']);
  const targets=[];
  for(const i of [1,0]){
    await pause(254);map=await state();
    await click(map,i?/^2 +/:/^1 +/);
    await pause(451);
    const next=await until(v=>!v.map&&v.title===s.names[i]);
    if(next.part!=='roam'||JSON.stringify(next.decisions)!==choices||!next.route.length)
       throw Error('Invalid navigation '+JSON.stringify([map.title,next.title,choices,next.decisions,next.route]));
    targets.push(next.target.join(','));
    await record(next,area+'-pin-'+i);
    if(i){await button('Map');await until(v=>v.map);await pause(372);await record(await state(),area+'-pinned-map');}
  }
  if(targets[0]===targets[1])throw Error('Targets unchanged');
  console.log('Verified both trails at',mark,targets.join(' or '));
 }
};
