// Use the game controls to leave two conversations and rotate the camera.
// Verify the moving instrument pointer against the direction of the next stop.
const path=require('node:path'),fs=require('node:fs');
module.exports=async({page,wait,pause,shot,state,button,width,height,output,touch})=>{
  const readings=[];
  const record=async name=>{
    const s=await state();
    const dx=s.target[0]-s.hero[0],dz=s.target[1]-s.hero[2];
    const direction=Math.atan2(dz,dx)+s.camera.yaw;
    const info={name,dir:direction,logical:s.logical,origin:[s.logical[0]-321,touch?161:138],dist:s.to_go,yaw:s.camera.yaw};
    if(s.field!=='search'||s.to_go<7.)throw Error('Not on the opening search '+name);
    await shot(name);
    readings.push(info);
    fs.writeFileSync(path.join(output,'cues.json'),JSON.stringify(readings,null,2));
  };
  const cdp=await page.context().newCDPSession(page);
  async function pan(dir){
    const finger=x=>({id:11,x:Math.round(width*x),y:Math.round(height*.57),force:1,radiusX:3,radiusY:3});
    const send=(type,...touchPoints)=>cdp.send('Input.dispatchTouchEvent',{type,touchPoints});
    if(touch){
      await send('touchStart',finger(.72));
      for(let i=1;i<=8;i++)await send('touchMove',finger(.72+dir*.18*i/8));
      await send('touchEnd');
    }else{
      const key=dir>0?'l':'j';
      await page.keyboard.down(key);await pause(710);await page.keyboard.up(key);
    }
    await pause(780);
  }
  for(const [area,leg,tag]of [['vigil',5,'reed'],['ford',0,'drum']]){
    await page.evaluate(q=>window.mithilaInspection=q,{area,leg,distance:1.92,yaw:Math.PI});
    await page.waitForFunction(q=>window.ramayanaInputState.scene===q.area&&window.ramayanaInputState.leg===q.leg&&window.ramayanaInputState.ready,{area,leg},{timeout:95000});
    await pause(970);
    await page.keyboard.press('e');
    await wait(()=>window.ramayanaInputState.part==='scene',7500);
    await pause(2150);
    await shot(tag+'-voice');
    await button('Skip scene');
    await page.waitForFunction(n=>window.ramayanaInputState.leg===n&&window.ramayanaInputState.part==='roam',leg+1,{timeout:11000});
    await pause(315);
    await record(tag+'-start');
    await pan(1);
    await record(tag+'-pan');
    await pan(-1);
    await record(tag+'-return');
  }
};
