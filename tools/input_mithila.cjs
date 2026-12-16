// Exercise the Chapter I preview solely through its ordinary buttons, keyboard or touch events.
const fs=require('node:fs');
const path=require('node:path');

module.exports=async function mithila({page,touch,output,box,state,wait,confirm,checks,click,send,finger}) {
    const start=Date.now();
    // The original preview below remains testable from the archived export.
    // In the expanded chapter, keep driving real inputs across all four districts.
    if(typeof (await state()).play==='number'){
        const opt=(key,value)=>process.argv.find(k=>k.startsWith('--'+key+'='))?.split('=')[1]||value;
        const shot=name=>page.screenshot({path:path.join(output,name+'.jpg'),type:'jpeg',quality:94});
        const log=msg=>fs.appendFileSync(path.join(output,'controls.log'),msg+'\n');
        await require('./mithila/promise/play.cjs')({page,state,output,touch,shot,button:click,opt,log,
            pause:ms=>page.waitForTimeout(ms),width:box.width,height:box.height,
            wait:(fn,timeout=60000)=>page.waitForFunction(fn,null,{timeout})});
        const end=await state();
        const run=JSON.parse(fs.readFileSync(path.join(output,'play.json'),'utf8'));
        confirm(end.mode==='chapter_end'&&end.checkpoint==='end','Chapter I reached its own ending.');
        confirm(run.objectives===42&&run.puzzles>=26&&run.actions>100,'The complete route was played.');
        await click('Watch the wedding');
        await wait(s=>s.scene==='wedding'&&s.film_ready,'Replay the wedding');
        await click('Skip scene');
        await wait(s=>s.mode==='chapter_end'&&s.checkpoint==='end','The wedding replay preserved completion.');
        await click('Replay Mithila');
        await wait(s=>s.scene==='road'&&s.film_ready&&s.checkpoint==='road','Replay a fresh chapter');
        confirm(true,'Wedding and chapter replay both work.');
        fs.writeFileSync(path.join(output,'input.json'),JSON.stringify({touch,viewport:box,checks,run,seconds:(Date.now()-start)/1000},null,2));
        return 'RAMAYANA_RESULT '+JSON.stringify({ok:true,source:'Mithila external input',checks:checks.length});
    }
    const observations=[];
    const capture=async(name)=>{
        observations.push({name,seconds:(Date.now()-start)/1000,state:await state()});
        await page.screenshot({path:path.join(output,name+'.png')});
    };
    const movie=async(name,start)=>page.evaluate(([id,on])=>window.ramayanaMotion?.(id,on),[name,start]);
    const buttonPoint=async name=>{
        const s=await wait(v=>Object.keys(v.buttons).some(k=>k.startsWith(name)),'Control '+name);
        return s.buttons[Object.keys(s.buttons).find(k=>k.startsWith(name))];
    };
    const move=async (direction,pressed)=>{
        if(!touch) {
            const key=direction>0?'KeyW':'KeyS';
            return pressed?page.keyboard.down(key):page.keyboard.up(key);
        }
        if(!pressed)return send('touchEnd');
        const point=await buttonPoint(direction>0?'Forward':'Back');
        return send('touchStart',[finger(3,...point)]);
    };
    const hold=async (name,pressed)=>{
        if(!touch)return pressed?page.keyboard.down('Space'):page.keyboard.up('Space');
        if(!pressed)return send('touchEnd');
        const point=await buttonPoint(name);
        return send('touchStart',[finger(4,...point)]);
    };
    const story=id=>wait(s=>s.mode==='story'&&s.scene===id&&s.film_ready,'3D '+id,id==='road'?75000:45000);
    const settings=async(tier,cap)=>{
        await click('Display and sound');
        await click(['Smooth','HD','Ultra HD'][tier]);
        await click(cap+' FPS');
        await wait(s=>s.quality===tier&&s.cap===cap,'Graphics and frame rate');
        await click('Back');
    };

    let s=await state();
    confirm(s.quality===0&&s.cap===30,'A fresh installation starts at Smooth and 30 FPS.');
    await settings(2,60);
    await settings(1,30);
    await click('Begin in Mithila');
    s=await story('road');
    confirm(s.surface.quality===1&&s.surface.environment_meshes>=6&&s.surface.extent.every(v=>v>0),'The HD road has a visible drawable surface.');
    const initial=s.hero[2];
    await movie('road-performance',true);
    await move(1,true);
    s=await wait(v=>v.hero[2]<initial-1.65,'Walk toward the gate');
    await move(1,false);
    s=await wait(v=>Math.abs(v.walk_speed)<.025,'Come to a stop');
    const stopped=s.hero[2];
    await page.waitForTimeout(350);
    confirm(Math.abs((await state()).hero[2]-stopped)<.01,'Releasing movement plants Rama in place.');
    await move(-1,true);
    s=await wait(v=>v.hero[2]>stopped+.67,'Turn and walk back');
    await capture('road-turn');
    await move(-1,false);
    await move(1,true);
    s=await wait(v=>v.hero[2]<initial-2.90,'Face forward again');
    await capture('road-stride');
    await move(1,false);
    await movie('road-performance',false);
    await click('Pause');
    s=await state();
    const pausedX=s.hero[2];
    await settings(0,30);
    await click('Resume');
    s=await story('road');
    if(Math.abs(s.hero[2]-pausedX)>=.12||s.surface.quality!==0)throw new Error('Paused road '+JSON.stringify({pausedX,walkZ:s.hero[2],surface:s.surface}));
    confirm(true,'Changing the graphics preset resumes the same position on the road.');
    await move(1,true);
    s=await wait(v=>v.gate,'Reach the court gate',20000);
    await move(1,false);
    confirm(s.companion[2]<initial-4&&s.hero[2]<-6.85,'Lakshmana follows Rama to the gate.');
    while((await state()).scene==='road')await click('Next');
    await story('janaka');
    await movie('court-performance',true);
    await page.waitForTimeout(3500);
    await capture('court-reception');
    await page.waitForTimeout(1900);
    await movie('court-performance',false);
    await click('Skip scene');
    s=await wait(v=>v.mode==='stage'&&v.stage==='lift'&&v.surface?.presented,'Enter the bow trial');
    confirm(s.surface.extent.every(v=>v>0),'The bow trial renders at the player viewport size.');
    const courtyardStart=s.hero.slice();
    if(touch) {
        await send('touchStart',[finger(2,.24,.55)]);
        await send('touchMove',[finger(2,.36,.55)]);
    } else await page.keyboard.down('KeyD');
    await wait(v=>v.hero[0]>courtyardStart[0]+.60,'Walk sideways in three dimensions');
    if(touch)await send('touchEnd');else await page.keyboard.up('KeyD');
    s=await wait(v=>v.walk_speed<.025,'Stop in the courtyard');
    const planted=s.hero.slice();
    const startEye=s.camera.eye.slice();
    const startYaw=s.camera.yaw;
    if(touch) {
        await send('touchStart',[finger(5,.81,.53)]);
        await send('touchMove',[finger(5,.59,.55)]);
        await send('touchEnd');
    } else {
        await page.mouse.move(box.x+box.width*.78,box.y+box.height*.51);
        await page.mouse.down({button:'right'});
        await page.mouse.move(box.x+box.width*.57,box.y+box.height*.53,{steps:10});
        await page.mouse.up({button:'right'});
    }
    s=await wait(v=>v.camera.manual&&Math.abs(v.camera.yaw-startYaw)>.5&&Math.hypot(...v.camera.eye.map((a,i)=>a-startEye[i]))>1.1,'Orbit the standing performer');
    confirm(Math.hypot(...s.hero.map((a,i)=>a-planted[i]))<.012,'The camera orbits an independently stationary 3D character.');
    await capture('courtyard-orbit');
    if(!touch) {
        let rotation=0,last=s.camera.yaw;
        await page.keyboard.down('KeyL');
        await wait(v=>{
            const delta=v.camera.yaw-last;
            rotation+=Math.atan2(Math.sin(delta),Math.cos(delta));
            last=v.camera.yaw;
            return Math.abs(rotation)>=2*Math.PI-.095;
        },'A full revolution of the courtyard',14000);
        await page.keyboard.up('KeyL');
        confirm(true,'The player camera passes through a complete 360-degree orbit.');
        await page.keyboard.press('KeyV');
        await wait(v=>!v.camera.manual,'Recenter behind Rama');
    }
    await movie('bow-performance',true);
    await hold('Lift',true);
    s=await wait(v=>v.braced&&v.clock>.40,'Approach and take the weight');
    await capture('reach');
    await hold('Lift',false);
    s=await wait(v=>v.clock<.045&&v.part===0,'Ease an interrupted lift back to the stand');
    await hold('Lift',true);
    await wait(v=>v.clock>1.20,'Lift off the stand');
    await capture('rise');
    await wait(v=>v.part===1,'Latch upright');
    await page.waitForTimeout(430);
    s=await state();
    confirm(s.part===1&&Math.abs(s.clock-1.92)<.015,'A single continuous hold stops at the lift latch.');
    await hold('Lift',false);
    await wait(v=>v.ready,'Release between lift and draw');
    await hold('Draw',true);
    const drawn=await wait(v=>v.clock>2.65,'Partial draw');
    confirm(drawn.grip_error<.01&&drawn.string_error<.01,'Both hands stay registered to the bow at partial draw.');
    await hold('Draw',false);
    await capture('partial-draw');
    await wait(v=>v.clock<1.96,'Ease the string back to the latch');
    await movie('bow-performance',false);
    await click('Pause');
    await settings(2,60);
    await click('Resume');
    s=await wait(v=>v.mode==='stage'&&v.part===1&&v.active_cap===60&&v.surface.quality===2,'Resume the braced stance');
    confirm(s.braced&&s.clock>=1.919&&s.clock<1.97,'Switching to Ultra HD and 60 FPS retains the bow latch.');
    await movie('bow-release',true);
    await hold('Draw',true);
    await wait(v=>v.clock>2.94,'Full draw');
    await capture('full-draw');
    await wait(v=>v.part===2,'Fracture');
    await hold('Draw',false);
    await capture('fracture');
    await story('thunder');
    await page.waitForTimeout(1900);
    await movie('bow-release',false);
    await click('Pause');
    await click('Return to title');
    await page.reload({waitUntil:'domcontentloaded'});
    s=await wait(v=>v.mode==='menu','Reloaded title');
    confirm(s.cap===60&&s.quality===2&&s.checkpoint==='thunder','The saved chapter and graphics settings survive a reload.');
    await click('Continue journey');
    await story('thunder');
    await click('Skip scene');
    await story('wedding');
    await movie('wedding-performance',true);
    await page.waitForTimeout(3150);
    await capture('wedding-wide');
    await click('Next');
    await page.waitForTimeout(2400);
    while((await state()).line<3)await click('Next');
    s=await wait(v=>v.scene==='wedding'&&v.line===3&&v.hand_distance<.078,'Vow and hand contact',10000);
    await capture('wedding-vow');
    await page.waitForTimeout(1200);
    await movie('wedding-performance',false);
    await click('Skip scene');
    s=await wait(v=>v.mode==='chapter_end','Mithila ending');
    confirm(s.scene==='wedding'&&s.buttons['Continue to Ayodhya']===undefined&&s.checkpoint==='end','The Chapter I preview ends in Mithila.');
    await capture('chapter-complete');
    await click('Replay Mithila');
    s=await story('road');
    confirm(Math.abs(s.hero[2]-initial)<.08,'Replay starts a fresh walk to Mithila.');
    require('node:child_process').execFileSync('python',[path.join(__dirname,'verify_mithila_frames.py'),output],{windowsHide:true});
    fs.writeFileSync(path.join(output,'input.json'),JSON.stringify({touch,viewport:box,checks,observations,seconds:(Date.now()-start)/1000},null,2));
    return 'RAMAYANA_RESULT '+JSON.stringify({ok:true,source:'Mithila external input',checks:checks.length});
};
