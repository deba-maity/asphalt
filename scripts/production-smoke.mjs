import assert from 'node:assert/strict';
import {spawn} from 'node:child_process';
import {setTimeout as delay} from 'node:timers/promises';
import {chromium} from 'playwright';
import {verifyControllerMenu} from './controller-menu.mjs';
const url = new URL(process.env.TEST_BASE_URL || 'http://127.0.0.1:5185/');
const server=process.env.TEST_BASE_URL ? null : spawn(process.execPath,['node_modules/vite/bin/vite.js','preview','--host','127.0.0.1','--port','5185','--strictPort'],{stdio:'ignore',windowsHide:true});
let browser;
try{
  let ready=false;
  for(let i=0;i<150;i++){try{if((await fetch(url)).ok){ready=true;break;}}catch{}await delay(100);}
  assert(ready,'Production preview starts');
  browser=await chromium.launch({headless:true,args:['--use-angle=swiftshader','--enable-unsafe-swiftshader']});
  const page=await browser.newPage({viewport:{width:1280,height:800}}),errors=[],failed=[];
  page.setDefaultTimeout(90000);
  page.on('pageerror',e=>errors.push(e.message));
  page.on('console',m=>{if(m.type()==='error')errors.push(m.text()+' ('+(m.location().url || page.url())+')');});
  page.on('response',r=>{if(r.status()>=400)failed.push(r.url());});
  await page.goto(url.href);
  await page.getByRole('button',{name:'HIT THE STREETS'}).waitFor();
  assert.equal(await page.evaluate(()=>typeof window.__nightshift),'undefined','Development control hooks are absent from production');
  await page.getByRole('button',{name:/settings/i}).click();
  await page.locator('[data-action="difficulty"][data-id="easy"]').click();
  await page.reload();
  await page.getByRole('button',{name:/settings/i}).click();
  assert.equal(await page.locator('[data-action="difficulty"].active').getAttribute('data-id'),'easy');
  await page.locator('[data-action="difficulty"][data-id="medium"]').click();
  await page.reload();
  await page.getByRole('button',{name:'HIT THE STREETS'}).click();
  await page.locator('[data-action="choose-mode"][data-id="sprint"]').click();
  await page.locator('[data-action="choose-map"]').first().click();
  await page.waitForFunction(()=>{
    const host=document.querySelector("#vehicle-preview"),canvas=host?.querySelector("canvas");
    if(!canvas)return false;
    const a=host.getBoundingClientRect(),b=canvas.getBoundingClientRect();
    return a.height>150 && Math.abs(a.height-b.height)<2 && Math.abs(a.width-b.width)<2;
  });
  const engineSample=page.getByRole("button",{name:"Hear on track"});
  await engineSample.click();
  await page.getByRole("button",{name:"Stop sound",pressed:true}).click();
  await engineSample.waitFor();
  await page.locator("#co-driver").selectOption("vega");
  await page.locator('[data-action="start"]').click();
  await page.locator('.street-film[data-chapter="party"][data-shot="drinks"]').waitFor();
  assert.equal(await page.locator(".street-film button").count(),1,"Only the optional skip is shown");
  await page.locator('.street-vehicle-insert.on-camera').waitFor();
  const phone=await page.locator('.street-vehicle-insert.on-camera').evaluate(host=>{
    const box=host.getBoundingClientRect();
    return {fraction:box.width/host.parentElement.clientWidth,height:box.height,canvas:!!host.querySelector('canvas')};
  });
  assert(phone.canvas && phone.fraction>.25 && phone.fraction<.46 && phone.height>110,'Vehicle occupies the spectator’s display');
  await page.locator('.grid-intro[data-chapter="flag"]').waitFor();
  // Record every HUD value across the media-to-race cut, including a short-lived erroneous 3.
  await page.evaluate(()=>{
    window.gridSignals=[];
    const countdown=document.querySelector('#countdown');
    new MutationObserver(()=>window.gridSignals.push(countdown.textContent)).observe(countdown,{childList:true,characterData:true,subtree:true});
  });
  await page.locator("#hud").waitFor();
  await page.waitForFunction(()=>document.querySelector('#countdown')?.textContent==='');
  assert(!(await page.evaluate(()=>window.gridSignals)).some(value=>/^[123]$/.test(value)),'The played flag releases the race without a second count-in');
  await page.keyboard.down('ArrowUp');
  await page.waitForFunction(() => Number(document.querySelector('#speed').textContent) >= 95);
  await page.keyboard.down('ShiftLeft');
  await page.waitForFunction(()=>document.querySelector('#nitro-label')?.textContent==='BOOSTING');
  await page.keyboard.up('ShiftLeft');
  await page.keyboard.down('Space');await page.keyboard.down('ArrowLeft');
  await page.waitForFunction(()=>document.querySelector('#driving-feedback')?.textContent?.startsWith('DRIFT '));
  await page.keyboard.up('ArrowLeft');await page.keyboard.up('Space');
  await page.keyboard.up('ArrowUp');
  if (process.env.RACE_SCREENSHOT) await page.screenshot({path: process.env.RACE_SCREENSHOT});
  await page.getByRole('button',{name:'Pause race'}).click();
  const checkpoint = await page.locator('#checkpoint').innerText();
  await page.getByRole('button',{name:'RETURN TO LAST GATE'}).click();
  await page.waitForFunction(() => Number(document.querySelector('#speed').textContent) < 3);
  assert.equal(await page.locator('#checkpoint').innerText(), checkpoint);
  await page.getByRole('button',{name:'Pause race'}).click();
  await page.getByRole('button',{name:'QUIT TO MENU'}).click();
  await page.getByRole('button',{name:'HIT THE STREETS'}).waitFor();
  await page.getByRole('button',{name:/settings/i}).click();
  const credit=await page.locator('a[href="credits.html"]').getAttribute('href');assert.equal(credit,'credits.html');
  await page.goto(new URL(credit,url).href);
  const license = await page.locator('a[href$="assets/touring/LICENSE.txt"]').evaluate(link => link.href);
  assert((await page.request.get(license)).ok(), 'Touring attribution opens from the published credits page');
  for(const [id,filename] of [['touring-showroom','touring.glb.gz'],['touring-street','touring-low.glb.gz']]) {
    const link=page.locator('#'+id);
    assert.equal(await link.getAttribute('download'),filename);
    const asset=new URL(await link.getAttribute('href'),page.url());
    assert.equal(asset.origin,url.origin,'Model downloads travel with the self-hosted game');
    const response=await page.request.head(asset.href);
    assert(response.ok(),'Missing credited model '+filename);
  }
  assert.deepEqual(failed,[]);assert.deepEqual(errors,[]);await page.close();
  await verifyControllerMenu(browser, url.href);
  const invited = await browser.newPage({viewport:{width:844,height:390},hasTouch:true,isMobile:true});
  invited.setDefaultTimeout(90000);
  const inviteAddress = new URL(url);
  inviteAddress.hash = 'lap=coast.bike0.10238.r3';
  await invited.goto(inviteAddress.href);
  await invited.getByRole('heading', {name:'Beat 01:42.38'}).waitFor();
  assert.match(await invited.locator('.lap-invite').innerText(), /Volt Arrow/);
  await invited.locator('[data-action="take-challenge"]').tap();
  await invited.waitForFunction(()=>document.querySelector('#pace-note')?.textContent==='TARGET 01:42.38');
  await invited.getByRole('button', {name:'Pause race'}).tap();
  await invited.getByRole('button', {name:'QUIT TO MENU'}).tap();
  await invited.locator('[data-action="modes"]').waitFor();
  assert.equal(new URL(invited.url()).hash, '');
  inviteAddress.hash = 'lap=coast.bike0.10238';
  await invited.goto(inviteAddress.href);
  await invited.getByRole('heading', {name:'Race the revised circuit'}).waitFor();
  inviteAddress.hash = 'lap=unknown.car0.700';
  await invited.goto(inviteAddress.href);
  await invited.locator('[data-action="modes"]').waitFor();
  await invited.close();
  const blocked=await browser.newPage({viewport:{width:960,height:600}});
  blocked.setDefaultTimeout(90000);
  await blocked.addInitScript(()=>Object.defineProperty(window,'localStorage',{get(){throw new DOMException('Storage is disabled','SecurityError');}}));
  await blocked.addInitScript(()=>Object.defineProperty(navigator,'getGamepads',{value(){throw new DOMException('Disabled','SecurityError');}}));
  await blocked.goto(url.href);
  await blocked.getByRole('button',{name:'HIT THE STREETS'}).waitFor({timeout:90000});
  await blocked.getByRole('button',{name:/settings/i}).click();
  await blocked.locator('#quality-mode').selectOption('balanced');
  assert.equal(await blocked.locator('#quality-mode').inputValue(),'balanced');
  await blocked.close();
  const noGraphics = await browser.newPage();
  noGraphics.setDefaultTimeout(90000);
  await noGraphics.addInitScript(() => {
    const getContext = HTMLCanvasElement.prototype.getContext;
    HTMLCanvasElement.prototype.getContext = function (type, ...args) {
      if (type === 'webgl2') return null;
      return getContext.call(this, type, ...args);
    };
  });
  await noGraphics.goto(url.href);
  const failure = noGraphics.getByRole('alert');
  await failure.waitFor();
  assert.match(await failure.innerText(), /WebGL 2 and hardware acceleration/i);
  await Promise.all([
    noGraphics.waitForEvent('domcontentloaded'),
    failure.getByRole('button', {name: 'RETRY'}).click()
  ]);
  await failure.waitFor();
  console.log('PRODUCTION PASS: bundled assets, menu/race/pause/return, credits, controller menu and pause, fleet filters, shared lap launch and return, private debug hooks, blocked browser APIs and unavailable WebGL');
}finally{await browser?.close();server?.kill();}
