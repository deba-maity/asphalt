// Exercise the browser's actual decoder against the unfiltered scene digests.
// node tools/mithila/company/check_browser.cjs [path-to-streamed-cache] [--worker] [--webkit]
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const {createHash} = require('node:crypto');
const {gunzipSync} = require('node:zlib');
const source = fs.readFileSync(path.join(__dirname,'../promise/stream.js'),'utf8');
const {placeBytes,restoreScene} = Function(source + '\nreturn {placeBytes,restoreScene};')();
const args=process.argv.slice(2);
const cache = path.resolve(args.find(s=>!s.startsWith('--')) || path.join(__dirname,'../../cache/campaign-cast/streamed'));
const {assets,inputs} = JSON.parse(fs.readFileSync(path.join(cache,'index.json')));
const hash = bytes => createHash('sha256').update(bytes).digest('hex');

// Run the complete fetch, integrity check, inflation and scene transfer path
// on loopback. Only pass the final digest back to Node. Make sure that a
// silent fallback cannot pass as a successful worker test.
async function checkWorkers(){
  const http=require('node:http');
  const {chromium,webkit}=require('../../qa/node_modules/playwright');
  const files=new Map();
  for(const pack of Object.values(assets))for(const part of pack.chunks)
    files.set('/'+part.file,path.join(cache,path.basename(part.file)));
  const server=http.createServer((req,res)=>{
    const name=req.url.split('?')[0];
    res.setHeader('Cache-Control','no-store');
    if(name==='/'){
      res.setHeader('Content-Type','text/html');
      res.end('<!doctype html><title>Character verification</title>');
    }else if(files.has(name)){
      const file=files.get(name);
      res.setHeader('Content-Length',fs.statSync(file).size);
      fs.createReadStream(file).on('error',()=>res.destroy()).pipe(res);
    }else res.writeHead(404).end();
  });
  let browser;
  try{
    await new Promise((resolve,reject)=>server.once('error',reject).listen(0,'127.0.0.1',resolve));
    const engine=args.includes('--webkit')?webkit:chromium;
    browser=await engine.launch({headless:true});
    const page=await browser.newPage();
    let active;
    page.on('crash',()=>console.error('Browser tab crashed while checking',active));
    if(args.includes('--trace'))page.on('console',message=>console.log('  ',message.text()));
    await page.goto('http://127.0.0.1:'+server.address().port+'/');
    const inline=args.includes('--inline');
    if(inline)await page.evaluate(()=>{window.Worker=undefined});
    await page.addScriptTag({path:path.join(__dirname,'../../qa/node_modules/fflate/umd/index.js')});
    await page.evaluate(()=>{
      window.portableInflations=0;
      const unpack=fflate.gunzipSync;
      fflate.gunzipSync=(...args)=>{window.portableInflations++;return unpack(...args)};
    });
    await page.addScriptTag({content:source});
    if(!inline)await page.evaluate(()=>{
      window.transfers=0;
      const send=Worker.prototype.postMessage;
      Worker.prototype.postMessage=function(message,...rest){
        const result=send.call(this,message,...rest);
        if(message.bytes?.byteLength===0)window.transfers++;
        return result;
      };
    });
    let count=0,workers=0,decoded=0;
    for(const [key,pack] of Object.entries(assets)){
      active=key;
      if(args.includes('--trace'))console.log(new Date().toISOString(),count,key,pack.sceneSize);
      const result=await page.evaluate(async ({pack,trace,saver})=>{
        const stream=createRamayanaStream({test:pack},{},null,()=>{});
        stream.keep(false);
        stream.saver(saver);
        const old=window.transfers||0;
        if(trace)console.log('fetching',pack.chunks.length,'blocks');
        const bytes=await stream.programs('test');
        if(trace)console.log('checking',bytes.length,'bytes');
        const digest=new Uint8Array(await crypto.subtle.digest('SHA-256',bytes));
        return {hash:Array.from(digest,x=>x.toString(16).padStart(2,'0')).join(''),
          worker:(window.transfers||0)-old,length:bytes.length};
      },{pack,trace:args.includes('--trace'),saver:args.includes('--saver')});
      assert.equal(result.hash,pack.decoded,key);
      assert.equal(result.length,pack.sceneSize,key);
      assert.equal(result.worker,Number(!inline&&pack.length>=8000000),key);
      decoded+=result.length;
      workers+=result.worker;
      if(++count%40===0)console.log(count,'browser scenes verified');
    }
    assert.equal(count,Object.keys(inputs).length,'Incomplete browser cast');
    const portable=await page.evaluate(()=>window.portableInflations);
    if(engine===webkit)assert(portable>=count,'WebKit did not use the fallback');
    console.log({engine:engine.name(),count,workers,decoded,portable});
  }finally{
    if(browser)await browser.close();
    server.close();
  }
}

(async()=>{
  if(args.includes('--worker'))return checkWorkers();
  const unique = new Set();
  let bytes=0,original=0,decoded=0,count=0;
  for(const [key,pack] of Object.entries(assets)){
    const out=new Uint8Array(pack.length);
    let total=0;
    for(const chunk of pack.chunks){
      const data=fs.readFileSync(path.join(cache,path.basename(chunk.file)));
      assert.equal(data.length,chunk.length,key);
      assert.equal(hash(data),chunk.hash,key);
      if(!unique.has(chunk.hash))bytes+=data.length;
      unique.add(chunk.hash);
      const plain=gunzipSync(data);
      assert.equal(plain.length,chunk.out,key);
      placeBytes(out,chunk,plain);
      total+=plain.length;
    }
    assert.equal(total,pack.length,key);
    const scene=await restoreScene(out,pack.sceneSize,new AbortController().signal);
    assert.equal(hash(scene),pack.decoded,key);
    original+=inputs[key][0];
    decoded+=scene.length;
    count++;
  }
  console.log({count,original,bytes,decoded,files:unique.size});
  assert.equal(count,Object.keys(inputs).length,'Incomplete browser cast');
})().catch(error=>{console.error(error);process.exitCode=1;});
