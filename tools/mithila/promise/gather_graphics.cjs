// Record Godot's WebGL source pairs in an isolated browser profile.
// The server accepts only files named in the local release manifest.
const fs = require('node:fs');
const path = require('node:path');
const http = require('node:http');
const {gzipSync} = require('node:zlib');
const {chromium} = require('../../qa/node_modules/playwright');

function observe() {
  const results = [];
  const feedback = new WeakSet(), names = new WeakMap();
  const gl = WebGL2RenderingContext.prototype;
  function wrap(name, handler) {
    const original = gl[name];
    gl[name] = function(...args) {
      return handler(this, args, () => original.apply(this,args));
    };
  }
  // These use state beyond the two source strings. Always leave them
  // to the regular engine path.
  for (const key of ['transformFeedbackVaryings','bindAttribLocation']) {
    wrap(key, (_ctx,[program],run) => {feedback.add(program);return run()});
  }
  wrap('linkProgram', (ctx,[program],run) => {
    if (!feedback.has(program) && ctx.canvas.id === 'canvas') {
      const pair = ctx.getAttachedShaders(program);
      if (pair?.length === 2) {
        const src = [];
        for (const shader of pair) {
          const vertex = ctx.getShaderParameter(shader,ctx.SHADER_TYPE) === ctx.VERTEX_SHADER;
          src[vertex?0:1] = ctx.getShaderSource(shader);
        }
        if (src[0]?.startsWith('#version 300 es') && src[1]?.startsWith('#version 300 es')) {
          const row = [0,...src];
          results.push(row);
          names.set(program,row);
        }
      }
    }
    return run();
  });
  wrap('getProgramParameter', (ctx,[program,what],run) => {
    const t = performance.now(), value = run();
    if (what === ctx.LINK_STATUS && value && names.has(program)) {
      names.get(program)[0] += Math.round(performance.now()-t);
    }
    return value;
  });
  window.graphicsTrace = results;
}

// Enter through the same restore path as a player. Install test checkpoints
// only on this loopback server in a new, isolated browser context.
const visits = {
  menu:['menu'], tataka:['mithila'], ayodhya:['kosala'], atri:['dandaka'],
  wheel:['kosala', 'ayodhya', 'ayodhya_v1', {
    leg:10, choices:{watch:{wave:2,stage:'wheel',lift:'timber',road:0,broken:[]}}
  }],
  drumsbelow:['resume','drumsbelow','books_v1',{book:'night'}],
};
for(const id of ['road','ford','city','janaka','wedding']){
  visits[id]=['mithila',id,'mithila_v2',{}];
}
function save(id, field, {book,...props}){
  const row={area:id,leg:0,...props};
  return ['[journey]', 'scene="'+(book?'road':id)+'"', 'recent="'+id+'"',
          field+'='+JSON.stringify(book?{[book]:row}:row)].join('\n');
}
async function capture(browser, origin, key, directory) {
  const [name,entry=key,field,data]=visits[key];
  const page = await browser.newPage({viewport:{width:1280,height:720}});
  const errors = [];
  const record=message=>{
    errors.push(message);
    if(errors.length===1)page.evaluate(()=>{window.graphicsCaptureFault=true}).catch(()=>{});
  };
  page.on('pageerror', e => record(e.message));
  page.on('console', m => {
    if (m.type()==='error' && /SCRIPT ERROR|ERROR:|Shader compilation failed/.test(m.text())) record(m.text());
  });
  await page.addInitScript(observe);
  try {
    if(field){
      await page.addInitScript(value=>{
        localStorage.setItem('org.bowandbough.ramayana/mithila.cfg',value);
      },save(entry,field,data));
    }
    await page.goto(origin,{waitUntil:'domcontentloaded'});
    await page.locator('#play-'+name).click();
    if (entry==='menu') {
      await page.locator('#arrival').waitFor({state:'detached',timeout:120000});
      await page.waitForTimeout(1500);
    } else {
      await page.waitForFunction(id=>performance.getEntriesByName('ramayana:presented:'+id).length>0||
        document.querySelector('#retry')?.hidden===false||window.graphicsCaptureFault,entry,{timeout:420000});
      if(!(await page.evaluate(id=>performance.getEntriesByName('ramayana:presented:'+id).length>0,entry))){
        const diagnostic=await page.evaluate(()=>document.getElementById('arrival')?.innerText);
        throw Error([entry,...errors.slice(0,8),diagnostic].filter(Boolean).join('\n'));
      }
      // Include the first reverse angle. Some introductions cut to a
      // different character a few seconds after their establishing shot.
      await page.waitForTimeout(5500);
    }
    if (errors.length)throw Error([entry,...errors.slice(0,8)].join('\n'));
    const result = await page.evaluate(()=>window.graphicsTrace);
    if (!result.length)throw Error('No WebGL programs recorded for '+entry);
    fs.writeFileSync(path.join(directory,key+'.json.gz'),gzipSync(JSON.stringify(result),{level:1}));
    console.log(key,result.length,'programs');
  } finally {
    await page.close();
  }
}

async function main(){
  const [release, ledger, output, ...selected] = process.argv.slice(2);
  const allowed = new Set(JSON.parse(fs.readFileSync(ledger,'utf8')));
  const mime = {'.html':'text/html; charset=utf-8','.js':'text/javascript','.png':'image/png','.webp':'image/webp'};
  const server = http.createServer((req,res)=>{
    const url = new URL(req.url,'http://localhost/');
    const rel = url.pathname.slice(1)||'index.html';
    if (!allowed.has(rel)||!/^([a-zA-Z0-9_.-]+\/)?[a-zA-Z0-9_.-]+$/.test(rel))
      return res.writeHead(404).end();
    const src = path.join(release,rel);
    res.setHeader('Content-Type',mime[path.extname(rel)]||'application/octet-stream');
    if (rel==='index.html') {
      // A previous recipe must not participate in discovery.
      return res.end(fs.readFileSync(src,'utf8').replace('function graphics(id){','function graphics(id){return [];'));
    }
    const stream = fs.createReadStream(src);
    stream.on('error',()=>res.destroy());
    res.on('close',()=>stream.destroy());
    stream.pipe(res);
  });
  await new Promise(resolve=>server.listen(0,'127.0.0.1',resolve));
  let browser;
  try {
    browser = await chromium.launch({headless:true,args:['--mute-audio','--enable-gpu','--enable-webgl']});
    const origin = 'http://127.0.0.1:'+server.address().port+'/';
    fs.mkdirSync(output,{recursive:true});
    for (const key of selected.length?selected:Object.keys(visits)) await capture(browser,origin,key,output);
  } finally {
    if (browser)await browser.close();
    server.close();
  }
}
main().catch(e=>{console.error(e);process.exitCode=1});
