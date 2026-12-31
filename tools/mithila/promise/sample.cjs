// Run the release Web export only in Chromium's dedicated, windowless shell.
const fs=require('node:fs'),path=require('node:path'),http=require('node:http');
const {chromium}=require('../../qa/node_modules/playwright');
const root=path.resolve(__dirname,'../../..');
const opt=(key,def='')=>process.argv.find(a=>a.startsWith('--'+key+'='))?.slice(key.length+3)||def;
const label=opt('label','promise-lab');
if(!/^[a-zA-Z0-9-]+$/.test(label))throw Error('Invalid output label');
const campaign=process.argv.includes('--campaign');
const output=path.join(root,campaign?'tools/cache/dec24':'exports/ramayana-evidence',label);
fs.mkdirSync(output,{recursive:true});
const pages=process.argv.includes('--pages');
const normal=process.argv.includes('--normal');
const bookmark=process.argv.includes('--bookmark');
const quota=process.argv.includes('--quota');
if(quota&&(!campaign||!normal||!process.argv.includes('--compact')||opt('url')||opt('start')||bookmark)){
 throw Error('--quota needs a local --normal --campaign --compact build');
}
if(bookmark&&(!campaign||!normal||!process.argv.includes('--compact')||opt('url')||opt('start'))){
 throw Error('--bookmark needs a local --normal --campaign --compact build');
}
const transferFiles=opt('transfers');
if(transferFiles&&(!campaign||normal||!process.argv.includes('--compact')||opt('url')||opt('start')||!/^[-a-z0-9]+$/i.test(transferFiles))){
 throw Error('--transfers requires a local compact campaign and a test folder under tools/cache/dec24');
}
const recovery=opt('recovery');
if(recovery&&(!['offline','changed','resume'].includes(recovery)||normal||opt('url')||!process.argv.includes('--touch')||!process.argv.includes('--compact'))){
 throw Error('--recovery=offline, changed or resume requires a local --compact --touch run');
}
if(opt('start')&&(!normal||!['mithila','kosala','dandaka'].includes(opt('start'))||opt('url'))){
 throw Error('--start requires a local --normal stream and a chapter id');
}
if(opt('revisits')&&(normal||!process.argv.includes('--inspect-promise')||!process.argv.includes('--memory')||opt('url'))){
 throw Error('--revisits requires --inspect-promise and --memory on a local stream');
}
const before=process.argv.includes('--before');
const movie=process.argv.includes('--movie');
const snapshot=process.argv.includes('--figure-baseline');
const frozen=path.join(root,'tools/cache/figure17/base');
if(snapshot&&(!process.argv.includes('--compact')||opt('url')||
  fs.readFileSync(path.join(frozen,'source.txt'),'utf8').trim()!=='30e6ee3202028bd18cb41da0ec0be7f753ffd32f')){
  throw Error('The Chapter I comparison requires the local release snapshot');
}
const staged=process.argv.includes('--staged-pages');
if(staged&&(snapshot||opt('url')||!process.argv.includes('--compact'))){
  throw Error('Use the local Pages worktree with --compact');
}
const review=opt('review-dir');
if(review&&!/^[a-z0-9-]+$/.test(review))throw Error('Use a simple review label');
const dir=campaign?path.join(root,'exports/Dec24/Campaign/Stream'):review?path.join(root,'tools/cache/kosala',review):staged?path.join(root,'tools/cache/mithila-pages/ramayana'):snapshot?path.join(frozen,'ramayana-pages-compact'):process.argv.includes('--pre-handoff')?path.join(root,'tools/cache/cast16/pre-handoff/ramayana-pages-compact'):process.argv.includes('--cast-start')?path.join(root,'tools/cache/cast16/original/ramayana-web-mithila'):path.join(root,'exports',before?'ramayana-evidence/chapter-1-before-1215/ramayana-web-mithila':process.argv.includes('--compact')?'ramayana-pages-compact':pages?'ramayana-pages':'ramayana-web-mithila');
const cache=path.join(process.env.LOCALAPPDATA,'ms-playwright');
const shell=fs.readdirSync(cache).filter(k=>k.startsWith('chromium_headless_shell-')).sort().reverse().map(k=>path.join(cache,k,'chrome-headless-shell-win64','chrome-headless-shell.exe')).find(fs.existsSync);
if(!shell) throw Error('A headless shell is required');
const mime={'.js':'text/javascript','.pck':'application/octet-stream','.wasm':'application/wasm','.html':'text/html','.png':'image/png'};
const args=['--','--external-input','--mithila-preview','--label='+label,...process.argv.slice(2).filter(s=>!s.startsWith('--label='))];
const prior=opt('upgrade-from');
if(prior&&(!normal||!args.includes('--kosala')||opt('url')||!/^[a-z0-9-]+$/.test(prior))){
 throw Error('Use a local release snapshot with --normal --kosala for save upgrades');
}
const local=opt('local-stage');
if(local&&(!campaign||prior||opt('url')||!local.split('/').every(s=>/^[-_a-zA-Z0-9]+$/.test(s)))){
 throw Error('Use a local campaign stage under tools/cache');
}
let served=local?path.join(root,'tools/cache',local,'stream'):prior?path.join(root,'tools/cache/kosala',prior):dir;
const upgrade=prior?()=>{served=dir;}:null;
const server=http.createServer((req,res)=>{
 const pathname=new URL(req.url,'http://localhost').pathname;
 const file=path.join(served,pathname.startsWith('/packs/')?'packs':'',path.basename(pathname)||'index.html');
 if(!fs.existsSync(file))return res.writeHead(404).end();
 res.setHeader('Content-Type',mime[path.extname(file)]||'application/octet-stream');
 if(args.includes('--network'))res.setHeader('Cache-Control','public, max-age=600');
 if(file.endsWith('html'))res.end(fs.readFileSync(file,'utf8').replace('"args":[]','"args":'+JSON.stringify(normal?[]:args)));
 else fs.createReadStream(file).pipe(res);
});
(async()=>{
 await new Promise(resolve=>server.listen(0,'127.0.0.1',resolve));
 const browser=await chromium.launch({headless:true,executablePath:shell,args:['--mute-audio','--autoplay-policy=no-user-gesture-required','--enable-webgl','--use-angle=d3d11','--enable-gpu','--disable-software-rasterizer','--js-flags=--wasm-num-compilation-tasks=1']});
 const touch=args.includes('--touch');
 const [width,height]=opt('size',recovery?'667x375':touch?'915x412':'1280x720').split('x').map(Number);
 const page=await browser.newPage({viewport:{width,height},deviceScaleFactor:1,hasTouch:touch,isMobile:touch});
 const errors=[];
 let failedPackWarnings=0;
 const log=msg=>fs.appendFileSync(path.join(output,'sample.log'),msg+'\n');
 const pause=ms=>page.waitForTimeout(ms);
 const state=()=>page.evaluate(()=>window.ramayanaInputState);
 const shot=async name=>{if(args.includes('--no-shots'))return;await page.screenshot({path:path.join(output,name+'.jpg'),type:'jpeg',quality:94});};
 const button=async key=>{
  const s=await state(),p=s.buttons[key];
  if(!p)throw Error(key+' missing in '+JSON.stringify(s.buttons));
  if(touch)await page.touchscreen.tap(p[0]*width,p[1]*height);
  else await page.mouse.click(p[0]*width,p[1]*height);
 };
 try{
  page.on('console',m=>{
    const msg=m.text();log(msg);
    // Only the fault-injection test deliberately exhausts a pack's retries.
    if(recovery&&m.type()==='warning'&&msg.startsWith('An area will need another download.')){
       failedPackWarnings++;
       return;
    }
    if(args.includes('--lost-chapter')&&m.type()==='warning'&&
       msg.startsWith('An area will need another download. TypeError: Failed to fetch')){
       failedPackWarnings++;
       return;
    }
    if(/SCRIPT ERROR|ERROR:|Uncaught|Shader compilation failed/i.test(msg)){
       if(errors.length<10)console.log(msg);
       errors.push(msg);
    }
  });
  page.on('pageerror',e=>{errors.push(String(e));log(String(e))});
  const wait=async(fn,ms=60000)=>await page.waitForFunction(fn,null,{timeout:ms});
  if(args.includes('--public-play')){
   // The published export is unchanged. Only the isolated test tab requests
   // the read-only input observer. Never allow navigation or fixture commands.
   const url=opt('url');
   if(!url.startsWith('https://')||normal||args.includes('--inspect-promise')||!args.includes('--walkthrough'))throw Error('Invalid public play session');
   await page.route(url,async route=>{
     const res=await route.fetch();
     const local=fs.readFileSync(path.join(dir,'index.html'),'utf8');
     const actual=await res.text();
     if(!res.ok()||actual!==local){await route.abort();return;}
     const switches=['--','--external-input','--mithila-preview','--label='+label];
     if(args.includes('--east'))switches.push('--east');
     await route.fulfill({response:res,body:actual.replace('"args":[]','"args":'+JSON.stringify(switches))});
   });
  }
  if(args.includes('--network')){
   const net=await page.context().newCDPSession(page);
   const speed=Number(opt('mbps','20'))*125000;
   if(!Number.isFinite(speed)||speed<=0)throw Error('Supply a positive connection speed');
   await net.send('Network.enable');
   await net.send('Network.emulateNetworkConditions',{offline:false,latency:80,downloadThroughput:speed,uploadThroughput:speed/2,connectionType:'wifi'});
  }
  if(args.includes('--interrupt-download')){
   let requests=0;
   await page.route('**/packs/road-1.bin*',r=>{
    requests++;
    if(requests<=2) return r.abort();
    return r.continue();
   });
  }
  if(args.includes('--audit'))await page.addInitScript(()=>window.mithilaAudit=true);
  if(args.includes('--draws'))await require('../cast/draws.cjs')(page);
  if(args.includes('--memory'))await require('./memory.cjs')(page);
  if(args.includes('--probe')||args.includes('--memory'))await require('./probe.cjs')(page);
  if(movie&&!args.includes('--observe'))await require('../../record_ramayana_motion.cjs')(page,output);
  // Legacy launch checks exercise the engine menu, including after a reload.
  // Earlier snapshots used six tiers. Translate only in the test tab.
  await page.addInitScript(()=>{
    const labels=['title','road','festival','assembly','kosala','dandaka'];
    window.qaMounted=label=>typeof stream!=='undefined'&&stream.isMounted
      ?stream.isMounted(label):typeof chapters!=='undefined'&&!!chapters[labels.indexOf(label)]?.mounted;
    window.qaPackList=()=>labels.map(window.qaMounted);
  });
  if(!opt('start')&&!opt('revisits')&&!recovery&&!bookmark&&!quota)page.on('domcontentloaded',async()=>{
    const menu=page.locator('#play-menu');
    if(await menu.count())await menu.click();
  });
  await page.goto(opt('url','http://127.0.0.1:'+server.address().port+'/'));
  log('Page type '+await page.evaluate(()=>typeof window.mithilaPack));
  if(transferFiles){
   const folder=path.join(root,'tools/cache/dec24',transferFiles);
   await require('./transfers.cjs')({page,pause,state,button,folder});
   return;
  }
  if(quota){
   await require('./first_play.cjs').quota({page});
   return;
  }
  if(bookmark){
   await require('./first_play.cjs').bookmark({page,touch});
   return;
  }
  if(recovery){
   await require('./recovery.cjs')({page,pause,shot,state,wait,kind:recovery});
   return;
  }
  if(opt('start')){
   await require('./first_play.cjs')({page,pause,shot,output,touch,opt});
   return;
  }
  if(opt('revisits')){
   const downloads=[];
   page.on('response',r=>{if(r.url().includes('/packs/'))downloads.push(r.url())});
   const issue=async request=>page.evaluate(x=>window.mithilaInspection=x,request);
   const save=(name,value)=>fs.writeFileSync(path.join(output,name+'.json'),JSON.stringify(value,null,2));
   await page.locator('#saver').setChecked(true);
   await page.locator('#quality').selectOption(opt('quality','0'));
   await page.locator('#play-dandaka').click();
   await require('./revisits.cjs')({page,wait,pause,issue,save,shot,downloads,opt});
   return;
  }
  if(normal){
   const launch=args.includes('--dandaka')?'../dandaka/launch.cjs':args.includes('--kosala')?'../kosala/launch.cjs':'./launch.cjs';
   await require(launch)({page,wait,pause,shot,output,width,height,touch,opt,log,upgrade});
   return;
  }
  if(args.includes('--loading')){
   await require('./loading.cjs')({page,wait,pause,button,state,output,shot});
   return;
  }
  await wait(()=>window.ramayanaInputState?.mode==='menu');
  await pause(570);
  await shot('title');
  if(args.includes('--tataka')){
    await require('../tataka/play.cjs')({page,wait,pause,shot,state,button,opt,output,errors,log,width,height,touch,connected:args.includes('--through-wedding')});
    return;
  }
  if(args.includes('--kosala')){
    await require('../kosala/play.cjs')({page,wait,pause,shot,state,button,width,height,output,touch,opt,log,args});
    return;
  }
  if(args.includes('--range-check')){
    await require('./range.cjs')({page,wait,pause,shot,state,button,width,height,output,touch,opt,log});
    return;
  }
  if(opt('road-trial')){
    await require('../cast/road.cjs')({page,wait,pause,shot,button,state,width,height,output,opt});
    return;
  }
  if(args.includes('--music-check')){
    await require('../cast/compass.cjs')({page,wait,pause,shot,state,button,width,height,output,touch});
    return;
  }
  if(args.includes('--trial-handoff')){
    await require('../cast/handoff.cjs')({page,wait,pause,button,state,output,opt,shot});
    return;
  }
  if(args.includes('--repeat-stage')){
    await require('./repeat.cjs')({page,wait,pause,button,state,output,shot,opt});
    return;
  }
  if(args.includes('--rotate')){
    await require('./rotate.cjs')({page,wait,pause,button,state,output,shot,width,height});
    return;
  }
  if(movie&&args.includes('--performances')){
   await require('../cast/performances.cjs')({page,wait,pause,shot,state,output,button,opt});
   return;
  }
  if(movie){
   await require('./movie.cjs')({page,wait,pause,shot,state,output,button,opt,before});
   return;
  }
  if(args.includes('--inspect-promise')&&!args.includes('--walkthrough')){
   await require('./coverage.cjs')({page,wait,pause,shot,state,output,button,opt});
   return;
  }
  if(args.includes('--walkthrough')){
   await require('./play.cjs')({page,wait,pause,shot,state,output,button,opt,width,height,touch,log});
   return;
  }
  await button('Begin in Mithila');
  await wait(()=>window.ramayanaInputState?.film_ready);
  await pause(500);
  await shot('opening');
  await button('Skip scene');
  await wait(()=>window.ramayanaInputState.scene==='ford'&&window.ramayanaInputState.ready,95000);
  await pause(900);
  await shot('ford');
  await page.keyboard.down('w');
  await pause(5200);
  await page.keyboard.up('w');
  await pause(800);
  await shot('ford-close');
  await page.keyboard.press('m');
  await pause(300);
  await shot('map');
  await page.keyboard.press('m');
  await page.keyboard.press('e');
  await pause(1800);
  await shot('exchange');
  await pause(3200);
  await shot('reverse');
  console.log(JSON.stringify(await state()).slice(0,1200));
 }catch(e){console.log(e.message);log(JSON.stringify(await state())||'no snapshot');await shot('failure');process.exitCode=1}
 finally{
  // Finish timing before the browser serializes the much larger WebGL draw report.
  if(args.includes('--probe')||args.includes('--memory')){
    const trace=await page.evaluate(()=>window.ramayanaProbe?.()).catch(()=>null);
    if(trace)fs.writeFileSync(path.join(output,'trace.json'),JSON.stringify(trace));
  }
  if(args.includes('--draws')){
    const audit=await page.evaluate(()=>window.mithilaDrawReport?.()).catch(()=>null);
    if(audit)fs.writeFileSync(path.join(output,'draws.json'),JSON.stringify(audit));
  }
  if((args.includes('--lost-chapter')||recovery)&&failedPackWarnings!==1)errors.push('Expected one recovery warning, got '+failedPackWarnings);
  fs.writeFileSync(path.join(output,'errors.json'),JSON.stringify(errors.slice(0,30),null,2));
  console.log('errors',errors.length);
  if(errors.length)process.exitCode=1;
  await browser.close();
  server.close();
 }
})().catch(e=>{console.error(e);server.close();process.exitCode=1;});
