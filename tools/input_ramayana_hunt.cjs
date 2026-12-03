// Trace a complete hunt with real browser input. The game's test surface is read-only.
module.exports=async function fullHunt({page,touch,state,wait,confirm,click,send,finger,box,output}) {
    const fs=require('node:fs'),path=require('node:path');
    const keyboard=new Set();
    async function keys(wanted) {
        for(const key of [...keyboard])if(!wanted.includes(key)){await page.keyboard.up(key);keyboard.delete(key);}
        for(const key of wanted)if(!keyboard.has(key)){await page.keyboard.down(key);keyboard.add(key);}
    }
    let walking=false;
    async function stop(){
        if(touch&&walking){await send('touchEnd');walking=false;}
        if(!touch)await keys([]);
    }
    async function travel(dx,dz){
        const length=Math.hypot(dx,dz)||1;
        dx/=length;dz/=length;
        if(touch){
            if(!walking){await send('touchStart',[finger(1,.195,.735)]);walking=true;}
            await send('touchMove',[finger(1,.195+dx*.084,.735+dz*.173)]);
        }else{
            const wanted=['ShiftLeft'];
            if(Math.abs(dx)>.25)wanted.push(dx>0?'KeyD':'KeyA');
            if(Math.abs(dz)>.25)wanted.push(dz>0?'KeyS':'KeyW');
            await keys(wanted);
        }
    }
    const marks=new Set(), readings=new Set();
    const until=Date.now()+110000;
    let lastListen=0,lastMark=-1,prevPos,stuckAt=0,bypassUntil=0;
    let s;
    while(Date.now()<until){
        s=await state();
        if(s.phase==='watch')break;
        if(s.phase==='approach'||s.phase==='read'){
            await stop();if(s.phase==='read')readings.add(s.mark);
            await page.waitForTimeout(96);continue;
        }
        if(s.phase!=='track'){await page.waitForTimeout(80);continue;}
        marks.add(s.mark);
        const [x,,z]=s.hero, [gx,gz]=s.goal;
        let dx=gx-x,dz=gz-z;
        const dist=Math.hypot(dx,dz);
        if(lastMark!==s.mark){lastMark=s.mark;prevPos=[x,z];stuckAt=Date.now();bypassUntil=0;}
        if(s.mark===1||s.mark===2){
            if(dist<.81&&Date.now()-lastListen>610){
                await stop();
                if(touch)await click('Listen');else await page.keyboard.press('KeyE');
                lastListen=Date.now();await page.waitForTimeout(130);continue;
            }
        }
        if(Math.hypot(x-prevPos[0],z-prevPos[1])>.19){prevPos=[x,z];stuckAt=Date.now();}
        if(Date.now()-stuckAt>780&&dist>1.2){bypassUntil=Date.now()+490;stuckAt=Date.now();}
        if(Date.now()<bypassUntil)dx+=Math.sign(dx||1)*.85*dist;
        const angle=s.yaw||0;
        await travel(dx*Math.cos(angle)-dz*Math.sin(angle),dx*Math.sin(angle)+dz*Math.cos(angle));
        await page.waitForTimeout(100);
    }
    await stop();
    s=await wait(v=>v.phase==='watch','Reach the fork through real movement',5000);
    confirm(readings.has(1)&&readings.has(2)&&marks.size===4,'Rama follows all four signs and physically examines the two sets of prints.');
    await click('Pause');await click('Return to title');
    await page.waitForTimeout(1100);
    await page.reload({waitUntil:'domcontentloaded'});
    await click('Continue journey');
    s=await wait(v=>v.stage==='hunt'&&v.phase==='watch','Persistent fork checkpoint',18000);
    confirm(s.mark===3,'After closing and reloading the page, Continue restores the fork before the shot.');
    let cursor={x:box.x+box.width*.55,y:box.y+box.height*.43};
    async function beginDraw(openSurface=false){
        s=await wait(v=>v.phase==='watch'&&Object.keys(v.buttons).some(k=>k.startsWith('Draw')),'Draw control');
        const button=s.buttons[Object.keys(s.buttons).find(k=>k.startsWith('Draw'))];
        const b=openSurface&&touch?[.64,.60]:button;
        if(touch){
            cursor={x:box.x+b[0]*box.width,y:box.y+b[1]*box.height};
            await send('touchStart',[finger(2,...b)]);
        }else{
            await page.mouse.move(cursor.x,cursor.y);
            await page.keyboard.down('Space');
        }
        await wait(v=>v.phase==='draw','Draw started');
    }
    async function moveAim(dx,dy){
        cursor.x=Math.max(box.x+8,Math.min(box.x+box.width-8,cursor.x+dx));
        cursor.y=Math.max(box.y+8,Math.min(box.y+box.height-8,cursor.y+dy));
        if(touch)await send('touchMove',[finger(2,(cursor.x-box.x)/box.width,(cursor.y-box.y)/box.height)]);
        else await page.mouse.move(cursor.x,cursor.y);
        await page.waitForTimeout(115);
    }
    async function loose(){if(touch)await send('touchEnd');else await page.keyboard.up('Space');}
    await beginDraw();
    await wait(v=>v.draw>.70,'Unsettled bow');
    await loose();
    await wait(v=>v.phase==='watch'&&v.misses>=1,'Underdraw recovered');
    confirm(true,'An early release lowers the bow and leaves the encounter playable.');
    await beginDraw();await moveAim(-box.width*.14,0);
    s=await wait(v=>v.draw>=1.60&&v.clear&&!v.sight,'Aimed away during the clear crossing',14000);
    if(touch)confirm(s.aim_finger===s.action_finger&&s.action_finger>=0,'The thumb holding the draw also drags the sight.');
    await loose();
    await wait(v=>v.phase==='watch'&&v.misses>=2,'A real off-target shot misses');
    confirm(true,'A full draw aimed away from the deer misses even when it stands still.');
    await beginDraw(true);
    const pathToTarget=[];
    const aimUntil=Date.now()+18000;
    while(Date.now()<aimUntil){
        s=await state();
        pathToTarget.push({phase:s.phase,offset:s.offset,cursor:[cursor.x,cursor.y],sight:s.sight,clear:s.clear});
        if(s.draw>=1.60&&s.clear&&s.sight)break;
        if(Math.hypot(...s.offset)<.07){await page.waitForTimeout(85);continue;}
        const scale=box.width/s.logical[0]/.0085;
        const clamp=d=>Math.max(-40,Math.min(40,d));
        await moveAim(clamp(-s.offset[0]*scale*.67),clamp(s.offset[1]*scale*.67));
    }
    fs.writeFileSync(path.join(output,'aim-input.json'),JSON.stringify(pathToTarget));
    if(!(s.draw>=1.60&&s.clear&&s.sight))throw new Error('Sight did not settle '+JSON.stringify(s));
    await loose();
    await wait(v=>v.scene==='cry'&&v.mode==='story','Return to the hermitage');
    confirm(true,'A deliberate on-target release crosses into the false cry and resumes the story.');
    fs.writeFileSync(path.join(output,'hunt-input.json'),JSON.stringify({marks:[...marks],readings:[...readings],touch,release:s.offset},null,2));
};