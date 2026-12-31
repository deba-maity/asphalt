// Run against an existing local streamed release. Each location starts with
// a fresh browser context and a synthetic save, never the player's profile.
// node test_arrivals.cjs http://127.0.0.1:30631/asphalt/ramayana/ delivery31/arrivals [road ford ...]
const fs=require('node:fs'), path=require('node:path');
const {chromium,webkit}=require('../../qa/node_modules/playwright');
const {createHash}=require('node:crypto');
const {gzipSync}=require('node:zlib');
const [url,folder,...args]=process.argv.slice(2);
const origin=new URL(url);
if(origin.protocol!=='http:'||origin.hostname!=='127.0.0.1'||origin.search||origin.hash)
  throw Error('Use the local release on the loopback server');
if(!folder||!/^[-_a-zA-Z0-9]+(?:\/[-_a-zA-Z0-9]+)*$/.test(folder))throw Error('Specify an output directory in tools/cache');
const output=path.resolve(__dirname,'../../cache',folder);
const mobile=args.includes('--touch'),safari=args.includes('--webkit');
const slow=args.includes('--throttle');
const viewport=mobile?{width:844,height:390}:{width:1366,height:768};
const scale=mobile?2:1;
const record=args.includes('--record');
const profile=record||args.includes('--profile');
const assetsRoot=path.join(__dirname,'../../../ramayana/mithila/space');
const contents=fs.readFileSync(path.join(assetsRoot,'borrowed/contents.gd'),'utf8');
const books=JSON.parse(contents.match(/^const BOOKS:=(.+)$/m)[1]);
const subs=Object.fromEntries(books.map(b=>[b.numeral,b.key]));
const prefix='org.bowandbough.ramayana/';
function seed(id,routes){
  const chapter=routes.book[id]||'mithila';
  const key=chapter==='borrowed'?subs[routes.chapters[id]]:null;
  const role={area:id,leg:0};
  const field={mithila:'mithila_v2',kosala:'ayodhya_v1',dandaka:'dandaka_v1',borrowed:'books_v1'}[chapter];
  if(!field||(chapter==='borrowed'&&!key))throw Error('Unknown chapter for '+id);
  const cfg=['[journey]', 'scene="'+(chapter==='mithila'?id:'road')+'"', 'recent="'+id+'"',
    field+'='+JSON.stringify(key?{[key]:role}:role)].join('\n');
  return {cfg,button:chapter==='borrowed'?'resume':chapter};
}
function track({prefix,cfg}){
  localStorage.setItem(prefix+'mithila.cfg',cfg);
  localStorage.setItem(prefix+'keep-downloads','off');
  localStorage.setItem(prefix+'data-saver','on');
  performance.setResourceTimingBufferSize(5000);
  window.longest=[];
  if(PerformanceObserver.supportedEntryTypes?.includes('longtask')){
    new PerformanceObserver(list=>{
      for(const r of list.getEntries())longest.push([Math.round(r.startTime),Math.round(r.duration)]);
    }).observe({type:'longtask',buffered:true});
  }
}
// Test-only profiling. --record includes every use of a material program
// (including programs already prepared). Only unseen pairs need to cross
// the browser debugging connection. Never capture transform feedback.
function links(known){
  const gl=WebGL2RenderingContext.prototype;
  const query=gl.getProgramParameter;
  const seen=new Set(known),programs=new WeakSet(),pending=[];
  window.lateLinks=[];
  window.readLinks=async()=>{await Promise.all(pending);return lateLinks.length};
  gl.getProgramParameter=function(program,property){
    if(property!==this.LINK_STATUS||!program?.name||program.ramayanaFeedback||
       this.canvas.id!=='canvas'||programs.has(program))return query.apply(this,arguments);
    const start=performance.now();
    const result=query.apply(this,arguments),duration=performance.now()-start;
    if(result&&(known||duration>=30)){
      programs.add(program);
      const pair=this.getAttachedShaders(program);
      if(pair?.length===2){
        const sources=[];
        for(const shader of pair){
          const vertex=this.getShaderParameter(shader,this.SHADER_TYPE)===this.VERTEX_SHADER;
          sources[vertex?0:1]=this.getShaderSource(shader);
        }
        if(sources[0]&&sources[1]){
          const row=[Math.round(start),Math.round(duration),...sources];
          lateLinks.push(row);
          if(known){
            const data=new TextEncoder().encode(sources.join('\0'));
            pending.push(crypto.subtle.digest('SHA-256',data).then(digest=>{
              const id=Array.from(new Uint8Array(digest),b=>b.toString(16).padStart(2,'0')).join('');
              if(seen.has(id))row.splice(2,2,id);
            }));
          }
        }
      }
    }
    return result;
  };
}
const folderLinks=path.join(output,'links');
const knownLinks=new Set(fs.existsSync(folderLinks)?fs.readdirSync(folderLinks)
  .filter(name=>/^[a-f0-9]{64}\.json\.gz$/.test(name)).map(name=>name.slice(0,64)):[]);
function recordLinks(rows){
  fs.mkdirSync(folderLinks,{recursive:true});
  return rows.map(([start,duration,v,f])=>{
    if(!f&&knownLinks.has(v))return {start,duration,key:v};
    const key=createHash('sha256').update(v+'\0'+f).digest('hex');
    const filename=path.join(folderLinks,key+'.json.gz');
    if(!fs.existsSync(filename))fs.writeFileSync(filename,gzipSync(JSON.stringify([v,f])));
    knownLinks.add(key);
    return {start,duration,key};
  });
}
async function visit(browser,id,routes,stamp){
  const {button,cfg}=seed(id,routes);
  const context=await browser.newContext({viewport,deviceScaleFactor:scale,hasTouch:mobile,isMobile:mobile});
  const report={id,stamp,screen:viewport,deviceScaleFactor:scale,mobile,safari,slow,profile,record,errors:[],warnings:[]};
  const page=await context.newPage();
  const fail=message=>{
    if(report.errors.length>=15)return;
    report.errors.push(message.slice(0,400));
    if(report.errors.length===1)page.evaluate(()=>{window.arrivalFault=true}).catch(()=>{});
  };
  page.on('pageerror',e=>fail(e.message));
  page.on('crash',()=>fail('Tab crashed'));
  page.on('console',m=>{
    if(m.type()==='error')fail(m.text());
    if(m.type()==='warning'&&report.warnings.length<4)report.warnings.push(m.text().slice(0,180));
  });
  try{
    await page.addInitScript(track,{prefix,cfg});
    if(profile)await page.addInitScript(links,record?[...knownLinks]:null);
    if(!safari){
      const cdp=await context.newCDPSession(page);
      await cdp.send('Network.enable');
      await cdp.send('Network.setCacheDisabled',{cacheDisabled:true});
      if(slow){
        await cdp.send('Emulation.setHardwareConcurrencyOverride',{hardwareConcurrency:4});
        await cdp.send('Emulation.setCPUThrottlingRate',{rate:2});
      }
    }
    const res=await page.goto(origin.href,{waitUntil:'domcontentloaded'});
    if(createHash('sha256').update(await res.body()).digest('hex')!==stamp)throw Error('The served release changed');
    const action=page.locator('#play-'+button);
    await action.waitFor({timeout:12000});
    if(await page.evaluate(()=>window.ramayanaInputState||performance.getEntriesByType('resource').some(r=>r.name.includes('/packs/'))))
      throw Error('Expected an ordinary release without preloaded game files');
    report.label=await action.innerText();
    await action.evaluate(b=>b.addEventListener('click',()=>performance.mark('chosen'),{once:true}));
    if(mobile)await action.tap();else await action.click();
    await page.waitForFunction(()=>window.arrivalFault||document.getElementById('retry')?.hidden===false||
      performance.getEntriesByType('mark').some(m=>m.name.startsWith('ramayana:presented:')),null,{timeout:360000});
    await page.waitForTimeout(record?6500:profile?4200:1400);
    Object.assign(report,await page.evaluate(()=>{
      const entry=performance.getEntriesByType('mark').find(m=>m.name.startsWith('ramayana:presented:'));
      const start=performance.getEntriesByName('chosen')[0]?.startTime;
      const packs=performance.getEntriesByType('resource').filter(r=>r.name.includes('/packs/'));
      return {
        arrived:entry?.name.split(':').pop(),milliseconds:entry?Math.round(entry.startTime-start):null,
        firstFrame:Math.round(entry?.startTime||0),elapsed:Math.round(performance.now()),
        bytes:packs.reduce((n,r)=>n+r.encodedBodySize,0),parts:packs.length,
        buffers:window.mithilaFootprint?.(),focused:document.activeElement?.id,
        heap:performance.memory?.usedJSHeapSize,
        stall:longest.sort((a,b)=>b[1]-a[1]).slice(0,6),
        after:longest.filter(r=>r[0]>=entry?.startTime).slice(0,4),
        diagnostic:document.getElementById('arrival')?.innerText?.slice(-140)
      };
    }));
    if(profile){
      const count=await page.evaluate(()=>window.readLinks());
      report.links=[];
      for(let i=0;i<count;i+=24){
        const rows=await page.evaluate(i=>window.lateLinks.slice(i,i+24),i);
        report.links.push(...recordLinks(rows.slice(0,count-i)));
      }
      if(record&&report.links.length<10)fail('Incomplete WebGL recording');
    }
    if(report.arrived!==id)fail('Expected '+id+', got '+report.arrived);
    if(!report.errors.length&&args.includes('--captures'))
      await page.screenshot({path:path.join(output,id+'.jpg'),type:'jpeg',quality:85,timeout:20000});
  }catch(e){fail(e.message)}
  finally{
    await context.close().catch(()=>{});
    fs.writeFileSync(path.join(output,id+'.json'),JSON.stringify(report,null,2));
  }
  return report;
}
async function main(){
  const response=await fetch(origin);
  if(!response.ok)throw Error('HTTP '+response.status);
  const html=await response.text();
  const stamp=createHash('sha256').update(html).digest('hex');
  const routes=JSON.parse(html.match(/const routes = (.+);/)[1]);
  const requested=args.filter(s=>!s.startsWith('--'));
  const locations=requested.length?requested:Object.keys(routes.scenes).filter(id=>id!=='end');
  for(const id of locations)if(!/^[a-z0-9_]+$/.test(id)||!Object.hasOwn(routes.scenes,id))throw Error('Unknown entry '+id);
  fs.mkdirSync(output,{recursive:true});
  let browser,failed=0,count=0;
  try{
    for(const id of locations){
      if(fs.existsSync(path.join(output,'stop')))break;
      const result=path.join(output,id+'.json');
      if(args.includes('--resume')&&fs.existsSync(result)){
        const old=JSON.parse(fs.readFileSync(result,'utf8'));
        if(old.stamp===stamp&&old.mobile===mobile&&old.safari===safari&&old.slow===slow&&old.profile===profile&&
           !!old.record===record&&!old.errors.length&&(!record||old.links.every(row=>knownLinks.has(row.key))))continue;
      }
      if(!browser?.isConnected()||count%10===0){
        if(browser)await browser.close().catch(()=>{});
        browser=await (safari?webkit:chromium).launch(safari?{headless:true}:{headless:true,args:['--mute-audio','--enable-gpu','--enable-webgl','--enable-precise-memory-info']});
      }
      console.log(new Date().toISOString(),'Starting',id);
      const report=await visit(browser,id,routes,stamp);
      count++;
      if(report.errors.length)failed++;
      console.log(report.errors.length?'FAIL':'PASS',id,report.milliseconds,'ms',report.bytes,'bytes',report.stall?.[0]?.[1],report.errors[0]||'');
      if(report.errors.includes('The served release changed'))break;
    }
    console.log(count,'direct starts,',failed,'failed');
    if(failed)process.exitCode=1;
  }finally{await browser?.close()}
}
main().catch(e=>{console.error(e);process.exitCode=1});
