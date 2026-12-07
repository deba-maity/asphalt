// Playwright and CDP deliver input only to the dedicated project's headless WebGL canvas.
module.exports=async function inputJourney(page,touch,output,full=false,huntOnly=false,mithilaOnly=false,mithilaShowcase=false,roadConfig=null) {
    const path=require('node:path');
    const fs=require('node:fs');
    const checks=[];
    const state=()=>page.evaluate(()=>window.ramayanaInputState);
    const wait=async (predicate,label,limit=30000)=>{
        const until=Date.now()+limit;
        let last;
        while(Date.now()<until){
            last=await state();
            if(last&&predicate(last))return last;
            await page.waitForTimeout(55);
        }
        throw new Error(label+' '+JSON.stringify(last));
    };
    const confirm=(condition,text)=>{if(!condition)throw new Error(text);checks.push(text);};
    await wait(s=>s.mode==='menu','Title',roadConfig ? 100000 : 30000);
    const cdp=await page.context().newCDPSession(page);
    const box=await page.locator('#canvas').boundingBox();
    const xy=(p)=>({x:box.x+p[0]*box.width,y:box.y+p[1]*box.height});
    const finger=(id,x,y)=>({id,...xy([x,y]),radiusX:5,radiusY:5,force:.75});
    const send=(type,points=[])=>cdp.send('Input.dispatchTouchEvent',{type,touchPoints:points});
    const click=async name=>{
        const s=await wait(s=>Object.keys(s.buttons).some(k=>k.startsWith(name)),'Button '+name);
        const p=xy(s.buttons[Object.keys(s.buttons).find(k=>k.startsWith(name))]);
        if(touch)await page.touchscreen.tap(p.x,p.y);else await page.mouse.click(p.x,p.y);
        await page.waitForTimeout(160);
    };
    const begin=Date.now();
    if(roadConfig)return require('./mithila/river/review_road.cjs').play({page,wait,click,state,output},roadConfig);
    if(mithilaShowcase)return require('./mithila_showcase.cjs')({page,wait,click});
    if(mithilaOnly)return require('./input_mithila.cjs')({page,touch,output,box,state,wait,confirm,checks,click,send,finger});
    await click('Display and sound');
    await click('HD');
    await click('60 FPS');
    confirm((await wait(s=>s.quality===1&&s.cap===60,'HD and 60 FPS')).mode==='settings','HD and 60 FPS can be selected independently.');
    await click('Smooth');await click('30 FPS');await click('Back');
    await click('Begin in Mithila');
    await wait(s=>s.scene==='road'&&s.mode==='story','Opening road');
    await click('Skip scene');await wait(s=>s.scene==='janaka'&&s.mode==='story','Court');
    await click('Skip scene');await wait(s=>s.scene==='lift'&&s.mode==='stage'&&s.buttons.Lift!==undefined||s.scene==='lift'&&s.mode==='stage'&&Object.keys(s.buttons).some(k=>k.startsWith('Lift')),'Lift');
    const holdAction=async (label,until)=>{
        const s=await wait(s=>Object.keys(s.buttons).some(k=>k.startsWith(label)),'Action '+label);
        const b=s.buttons[Object.keys(s.buttons).find(k=>k.startsWith(label))];
        if(touch)await send('touchStart',[finger(1,...b)]);else await page.keyboard.down('Space');
        await wait(until,label+' held',12000);
        if(touch)await send('touchEnd');else await page.keyboard.up('Space');
        await page.waitForTimeout(170);
    };
    await holdAction('Lift',s=>s.part===1);
    await holdAction('Draw',s=>s.part===2||s.scene==='thunder');
    await wait(s=>s.scene==='thunder'&&s.mode==='story','Bow report');
    confirm(true,'A real hold, release and second hold break the bow and reach the court reaction.');
    await click('Pause');await click('Return to title');
    if(full){
        await page.waitForTimeout(1000);await page.reload({waitUntil:'domcontentloaded'});
        await click('Continue journey');await wait(s=>s.scene==='thunder'&&s.mode==='story','Saved court reaction');
        confirm(true,'Continue restores the bow report after reloading the running game.');
        for(const chapter of ['thunder','wedding','boons','departure','sandals','regent','seasons','janasthana','counsel']){
            if(chapter==='boons')await click('Continue to Ayodhya');
            await wait(s=>s.scene===chapter&&s.mode==='story','Campaign handoff '+chapter);
            await click('Skip scene');
        }
    }else await click('Play the golden deer');
    await wait(s=>s.scene==='glint'&&s.mode==='story','Sita sees gold');await click('Skip scene');
    let s=await wait(s=>s.stage==='hunt'&&s.phase==='track','Grove');
    const start=s.hero.slice();
    if(touch){
        const button=s.buttons.Listen;
        const left=finger(1,.15,.78),forward=finger(1,.15,.62),right=finger(2,...button);
        await send('touchStart',[left]);await send('touchMove',[forward]);
        await wait(s=>s.move_finger>=0&&s.move[1]<-.5,'Left thumb');
        await send('touchStart',[forward,right]);
        s=await wait(s=>s.move_finger>=0&&s.action_finger>=0&&s.held&&s.listen>2.,'Two fingers');
        confirm(s.move[1]<-.5&&s.action_finger!==s.move_finger,'The left thumb moves Rama while the other thumb triggers a directional listening call.');
        await send('touchMove',[forward,finger(2,.75,.54)]);
        await send('touchEnd');
        await wait(s=>!s.held&&s.move_finger<0&&s.action_finger<0,'Both fingers released');
    } else {
        await page.keyboard.down('KeyW');await page.waitForTimeout(650);
        await page.keyboard.press('KeyE');
        await page.keyboard.up('KeyW');
        await wait(s=>s.listen>1.6,'Keyboard listening');
    }
    s=await state();confirm(s.hero[2]<start[2]-.07,'Movement changes Rama’s position in the grove.');
    await click('Pause');await click('Retry checkpoint');await wait(s=>s.stage==='hunt'&&s.phase==='track','Hunt retry');
    if(full)await require('./input_ramayana_hunt.cjs')({page,touch,state,wait,confirm,click,send,finger,box,output});
    if(huntOnly&&full){
        for(const scene of ['cry','stranger','sky']){
            await wait(v=>v.mode==='story'&&v.scene===scene,'Chapter three handoff '+scene);
            await click('Skip scene');
        }
        await wait(v=>v.mode==='story'&&v.scene==='witness','Jatayu at the river');
        confirm(true,'The first three chapters reach the witness on the riverbank using player input.');
    }
    if(!huntOnly){
        await click('Pause');await click('Return to title');await click('Lanka rooftop trial');
        s=await wait(s=>s.stage==='roof'&&s.phase==='travel','Trial');
        if(touch){
            const forward=finger(1,.14,.61);
            await send('touchStart',[finger(1,.14,.80)]);await send('touchMove',[forward]);
            s=await wait(s=>s.lip<.58&&s.buttons.Leap,'Rooftop edge');
            await send('touchStart',[forward,finger(2,...s.buttons.Leap)]);
            await wait(s=>s.phase==='gather'&&s.gather>.34,'Rooftop gather');
            await send('touchEnd');
        }else{
            await page.keyboard.down('KeyW');await wait(s=>s.lip<.54,'Rooftop edge');await page.keyboard.up('KeyW');
            await page.keyboard.down('Space');await wait(s=>s.gather>.33,'Rooftop gather');await page.keyboard.up('Space');
        }
        await wait(s=>s.roof===1&&s.phase==='travel','Landing');
        confirm(true,'Hanuman reaches the second terrace through the ordinary movement and release controls.');
        await page.screenshot({path:path.join(output,'landscape-controls.png')});
        if(full){
            const landing=await state();
            for(const [quality,cap] of [[2,60],[1,30],[0,30]]){
                await click('Pause');await click('Display and sound');
                await click(['Smooth','HD','Ultra HD'][quality]);await click(cap+' FPS');
                await wait(v=>v.quality===quality&&v.cap===cap&&v.batched===(quality===0),'Live roof material switch');
                await click('Back');await click('Resume');
                s=await wait(v=>v.mode==='stage'&&v.active_cap===cap,'Resume the selected frame cap',60000);
                await page.waitForTimeout(750);
            }
            confirm(s.roof===landing.roof&&Math.hypot(s.hero[0]-landing.hero[0],s.hero[2]-landing.hero[2])<.4,
                'Changing roof graphics while paused preserves Hanuman, the stage and his landing.');
        }
    }
    await click('Pause');await click('Return to title');
    const result={touch,full,huntOnly,viewport:box,checks,seconds:(Date.now()-begin)/1000};
    fs.writeFileSync(path.join(output,'input.json'),JSON.stringify(result,null,2));
    return 'RAMAYANA_RESULT '+JSON.stringify({ok:true,source:'external input',checks:checks.length});
};