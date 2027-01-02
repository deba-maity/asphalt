// Local checks for the optional warm-up. No device or browser access.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const path = require('node:path');
const {graphicsSources, prepareGraphics} = vm.runInNewContext(
  fs.readFileSync(path.join(__dirname,'graphics.js'),'utf8')+
    '\n({graphicsSources,prepareGraphics})',
  {performance, TextDecoder, setTimeout, navigator:{hardwareConcurrency:4}}
);

function device(parallel) {
  const programs=[], shaders=[];
  const ext={COMPLETION_STATUS_KHR:20};
  const gl={
    VERTEX_SHADER:1, FRAGMENT_SHADER:2, LINK_STATUS:3,
    getExtension:name=>name==='KHR_parallel_shader_compile' && parallel ? ext : null,
    isContextLost:()=>false,
    createShader:type=>{const shader={type}; shaders.push(shader); return shader},
    shaderSource:(shader,source)=>{shader.source=source},
    compileShader:shader=>{shader.compiled=true},
    createProgram:()=>{const p={pair:[]}; programs.push(p); return p},
    attachShader:(p,s)=>{p.pair.push(s)},
    getAttachedShaders:p=>p.pair,
    linkProgram:p=>{p.valid=p.pair.every(s=>s.compiled&&!s.source.includes('invalid'))},
    getProgramParameter(p,n){
      if(n===ext.COMPLETION_STATUS_KHR){if(p.busy)return true; p.busy=true;return false}
      assert.equal(n,this.LINK_STATUS);
      return p.valid;
    },
    deleteShader:s=>{assert(!s.deleted);s.deleted=true},
    deleteProgram:p=>{assert(!p.deleted);p.deleted=true}
  };
  return {gl,programs,shaders,canvas:{getContext:()=>gl}};
}

async function test(parallel){
  const {gl,canvas,programs,shaders}=device(parallel);
  const used=new Set();
  const sources=graphicsSources(Buffer.from(JSON.stringify([
    ['V\n','F\n','other\n','invalid\n'],
    [[[0,1],[1,1],'a'],[[0,1,2,1],[1,2],'b'],[[3,1],[2,1],'c']],
    {field:[1],opening:[1,0]}
  ])));
  assert.equal(sources.forPlace('opening').length,2);
  assert.equal(sources.forPlace('opening')[0].id,'b');
  assert.equal(sources.forPlace('other')[0],sources[1]);
  const pool=prepareGraphics(canvas,used);
  const counts=[];
  await pool.warm(sources,(n,total)=>{assert(n<=total);counts.push(n)});
  assert.equal(counts.at(-1),3);
  assert(programs[2].deleted);
  assert(!pool.take(gl,1,'invalid\n'));
  assert(!pool.take(gl,1,'V'));
  assert(!pool.take({},1,'V\n'));
  assert(!pool.take(gl,2,'V\n'));
  const v=pool.take(gl,1,'V\n'), f=pool.take(gl,2,'F\n');
  assert(!pool.take(gl,2,'F\n'));
  assert(pool.isCompiled(v)&&pool.isCompiled(f));
  assert(!pool.getProgram(gl,{pair:[v,shaders[3]]}));
  assert(!pool.getProgram(gl,{pair:[v,f],ramayanaFeedback:true}));
  assert(!pool.getProgram({},{pair:[v,f]}));
  assert.equal(pool.getProgram(gl,{pair:[f,v]}),programs[0]);
  assert(!pool.getProgram(gl,{pair:[v,f]}));
  assert.equal(pool.release(),1);
  assert(!programs[0].deleted&&!v.deleted&&!f.deleted);
  assert(programs[1].deleted&&shaders[2].deleted&&shaders[3].deleted);
  assert.deepEqual([...used],['a']);
  const later=prepareGraphics(canvas,used);
  await later.warm(sources,()=>{});
  assert.equal(programs.length,5);
  assert(!later.take(gl,1,'V\n'));
  assert(later.take(gl,1,'V\nother\n'));
  later.release();
}
// The engine keeps reporting graphics progress after the web menu fades.
// Simulate a late progress callback with a fully detached loading panel.
function detachedProgress() {
  const page=fs.readFileSync(path.join(__dirname,'pages.html'),'utf8');
  const start=page.indexOf('function report(');
  const end=page.indexOf('const stream=',start);
  assert(start>0&&end>start);
  const cached={},line={},panel={isConnected:true},retry={hidden:true};
  const report=vm.runInNewContext(page.slice(start,end)+';report',{
    downloads:null,graphicsProgress:{count:4,limit:5},value:{},fill:{style:{}},
    bar:{setAttribute(){}},line,panel,retry,
    element:id=>id==='cached'&&panel.isConnected?cached:null
  });
  report({done:4,total:4,cached:0});
  assert.equal(cached.textContent,'4 of 5 programs ready');
  panel.isConnected=false;
  report({done:4,total:4,cached:0});
  report({done:3,total:4,cached:0});
  panel.isConnected=true;
  retry.hidden=false;
  line.textContent='Connection lost';
  report({done:4,total:4,cached:0});
  assert.equal(line.textContent,'Connection lost');
}
(async()=>{
  detachedProgress();
  await test(false);
  await test(true);
  console.log('PASS exact pairs, context, fallback, transform feedback, release, detached loading screen and later scenes');
})().catch(e=>{console.error(e);process.exitCode=1});
