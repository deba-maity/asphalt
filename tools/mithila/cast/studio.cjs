const fs = require('node:fs'), path = require('node:path'), http = require('node:http');
const {chromium} = require('../../qa/node_modules/playwright');
const work = path.resolve(__dirname,'../../cache/mithila-portraits');
const [label,role,scene,views] = process.argv.slice(2);
if(![label,role,scene,views].every(v=>/^[a-zA-Z0-9_,-]+$/.test(v))) throw Error('Unexpected capture path');
const output = path.join(work,label);
fs.mkdirSync(output,{recursive:true});
const cache = path.join(process.env.LOCALAPPDATA,'ms-playwright');
const shell = fs.readdirSync(cache).filter(k=>k.startsWith('chromium_headless_shell-')).sort().reverse()
  .map(k=>path.join(cache,k,'chrome-headless-shell-win64','chrome-headless-shell.exe')).find(fs.existsSync);
if(!shell) throw Error('Requires the Chromium headless shell');
const server = http.createServer((req,res)=>{
  const file=path.join(work,'web',path.basename(new URL(req.url,'http://localhost').pathname)||'index.html');
  if(!fs.existsSync(file))return res.writeHead(404).end();
  res.setHeader('Content-Type',({'.js':'text/javascript','.wasm':'application/wasm','.html':'text/html','.png':'image/png'})[path.extname(file)]||'application/octet-stream');
  fs.createReadStream(file).pipe(res);
});
(async()=>{
 await new Promise(r=>server.listen(0,'127.0.0.1',r));
 const browser=await chromium.launch({headless:true,executablePath:shell,args:['--enable-webgl','--use-angle=d3d11','--disable-software-rasterizer','--enable-gpu','--mute-audio','--js-flags=--wasm-num-compilation-tasks=1']});
 try {
  const viewport=role==='probes'?{width:768,height:768}:role==='cast'?(scene==='large'?{width:1920,height:1200}:{width:1120,height:700}):{width:1024,height:944};
  const page=await browser.newPage({viewport,deviceScaleFactor:1});
  const errors=[];
  page.on('pageerror',e=>errors.push(String(e)));
  page.on('console',m=>{
    const line=m.text();
    fs.appendFileSync(path.join(output,'log.txt'),line+'\n');
    if(/ERROR|error|failed|SCRIPT/.test(line)){if(errors.length<7)console.log(line); errors.push(line);}
  });
  await page.addInitScript(cfg=>window.studioConfig=cfg,{role,scene,views});
  await page.goto('http://127.0.0.1:'+server.address().port+'/');
  const limit=role==='cast' && views.startsWith('reel_')?601:64;
  for(let i=0; i<limit;i++){
    await page.waitForFunction(i=>window.pose?.i===i,i,{timeout:role==='cast'?90000:i?12000:60000});
    const view=await page.evaluate(()=>window.pose.name);
    if(view==='end')break;
    await page.evaluate(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))));
    await page.screenshot({path:path.join(output,view+'.png')});
    await page.evaluate(i=>window.studioRead=i,i);
  }
  if(errors.length)throw Error(errors[0]);
  console.log('Captured '+role+' in '+output);
 }finally{await browser.close();server.close();}
})().catch(e=>{server.close();console.error(e);process.exitCode=1;});
