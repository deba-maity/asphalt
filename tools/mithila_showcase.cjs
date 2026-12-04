// Play and record the same chapter the player launches. All progress comes from keyboard input.
module.exports=async function showcase({page,wait,click}) {
    const ready=id=>wait(s=>s.scene===id&&s.mode==='story'&&s.film_ready,id,65000);
    const key=async(code,milliseconds)=>{
        await page.keyboard.down(code);
        await page.waitForTimeout(milliseconds);
        await page.keyboard.up(code);
    };
    await click('Display and sound');
    await click('HD');
    await click('30 FPS');
    await click('Back');
    // Start the canvas encoder on the title so it is ready for the first spoken line.
    await page.evaluate(()=>window.ramayanaMotion('chapter-one',true));
    await page.waitForTimeout(1250);
    await click('Begin in Mithila');
    await ready('road');
    await page.waitForTimeout(950);
    await key('KeyD',2100);
    await page.waitForTimeout(450);
    await key('KeyA',830);
    await page.waitForTimeout(260);
    await page.keyboard.down('KeyD');
    await wait(s=>s.gate,'Road to the palace');
    await page.keyboard.up('KeyD');
    await ready('janaka');
    await wait(s=>s.mode==='stage'&&s.stage==='lift'&&s.surface?.presented,'Bow trial',65000);
    await key('KeyD',890);
    await page.waitForTimeout(380);
    await page.keyboard.down('Space');
    await wait(s=>s.braced&&s.clock>.83,'Take the weight');
    await page.keyboard.up('Space');
    await page.waitForTimeout(640);
    await page.keyboard.down('Space');
    await wait(s=>s.part===1,'Raise the bow');
    await page.keyboard.up('Space');
    await page.waitForTimeout(750);
    await page.keyboard.down('Space');
    await wait(s=>s.part===2,'Draw and break');
    await page.keyboard.up('Space');
    await ready('thunder');
    await ready('wedding');
    await wait(s=>s.mode==='chapter_end','Chapter ending',65000);
    await page.waitForTimeout(1800);
    await page.evaluate(()=>window.ramayanaMotion('chapter-one',false));
    return 'RAMAYANA_RESULT '+JSON.stringify({ok:true,source:'Recorded Chapter I playthrough'});
};
