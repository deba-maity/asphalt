// node tools/mithila/promise/test_stream.cjs · no browser or network needed.
const assert=require('node:assert/strict');
const fs=require('node:fs');
const path=require('node:path');
const vm=require('node:vm');
const {createHash,webcrypto}=require('node:crypto');
const {gzipSync}=require('node:zlib');
const wait=ms=>new Promise(resolve=>setTimeout(resolve,ms));
const src=fs.readFileSync(path.join(__dirname,'stream.js'),'utf8');
const base='https://localhost/game/';
const cacheKey=base+'packs/by-digest/';
const routes={
  scenes:{road:['road'],ford:['road','ford'],ayodhya:['road','kosala'],atri:['road','dandaka']},
  opening:['road'],book:{ayodhya:'kosala'},history:{kosala:{flowers:'voices'}},
  next:{road:'ford',potters:'ayodhya'}
};
const assets={},payloads=new Map(),raw={};
for(const name of ['engine','title','road','ford','kosala','dandaka','voices']){
  const chunks=[];
  const pieces=[];
  for(let i=0;i<(name==='road'?6:2);i++){
    const bytes=Buffer.from((name+'-'+i).repeat(40));
    const body=i%2?bytes:gzipSync(bytes);
    const file='packs/'+name+'-'+i+'.bin';
    const hash=createHash('sha256').update(body).digest('hex');
    chunks.push({hash,file,type:i%2?'raw':'gzip',out:bytes.length,length:body.length});
    payloads.set(base+file+'?v='+hash,body);
    pieces.push(bytes);
  }
  raw[name]=Buffer.concat(pieces);
  assets[name]={length:raw[name].length,transfer:chunks.reduce((s,c)=>s+c.length,0),chunks};
}
function simulate({saved=new Map(),blocked=false,full=false,fail=()=>false,delay=3,expected=raw}={}){
  const log=[],written=[],reports=[];
  const stats={active:0,peak:0};
  const store={
    keys:async()=>[...saved.keys()].map(url=>({url})),
    match:async key=>saved.has(key)?new Response(saved.get(key)):null,
    put:async(key,res)=>{
      if(full)throw Error('Quota exceeded');
      saved.set(key,Buffer.from(await res.arrayBuffer()));
    },
    delete:async key=>saved.delete(key.url||key)
  };
  const env={
    location:{href:base},navigator:{},crypto:webcrypto,console:{warn(){}},
    caches:{open:async name=>{
      assert.equal(name,'org.bowandbough.ramayana.chunks.v1');
      if(blocked)throw Error('Private window');
      return store;
    }},
    setTimeout,clearTimeout,AbortController,Response,DecompressionStream,URL,
    fetch:async(url,{signal})=>{
      const key=url.href;
      log.push(key);
      assert(payloads.has(key),'absolute URL with full digest');
      stats.peak=Math.max(++stats.active,stats.peak);
      await wait(delay);
      stats.active--;
      if(signal.aborted)throw signal.reason;
      return new Response(fail(key)?Buffer.from('bad'):payloads.get(key));
    }
  };
  const create=vm.runInNewContext(src+'\ncreateRamayanaStream',env);
  const stream=create(assets,routes,(file,buffer)=>{
    const name=/^\/tmp\/mithila-([a-z]+)\.pck$/.exec(file)?.[1];
    assert.deepEqual(Buffer.from(buffer),expected[name]);
    written.push(name);
  },progress=>reports.push(progress));
  stream.saver(true);
  return {stream,log,written,stats,reports,saved};
}
async function stage(stream,name){
  const limit=Date.now()+6000;
  for(;;){
    const n=stream.stage(name);
    if(n!==0)return n;
    if(Date.now()>limit)throw Error(name+' timed out');
    await wait(4);
  }
}
async function demand(stream,id,history=[]){
  const queue=stream.request(id,history);
  if(!queue)return;
  for(const name of queue.split(',')){
    assert.equal(await stage(stream,name),1);
    stream.mounted(name,true);
  }
}
// Exercise the real page parser. Record the click intent before WebGL
// starts, including the difference between a first visit and a city save.
function checkChoices(){
  const html=fs.readFileSync(path.join(__dirname,'pages.html'),'utf8');
  const graph={...routes,book:{ayodhya:'kosala',bereft:'kosala',atri:'dandaka',viradha:'dandaka'},
    chapters:{drumsbelow:'IX'},scenes:{...routes.scenes,drumsbelow:['dandaka'],tataka:['road'],bereft:['kosala'],viradha:['dandaka'],end:['kosala']}};
  const page=html.split('<script>').at(-1).split('</script>')[0]
    .replace('__ENGINE__','{}').replace('__GRAPH__',JSON.stringify(assets))
    .replace('__ROUTES__',JSON.stringify(graph)).replace('__STREAM__',src);
  const saved=(leg,safe=false)=>'[journey]\nscene="ford"\nayodhya_v1={\n"area": "ayodhya",\n"leg": '+leg+
    ',\n"choices": {"potters_safe": '+safe+'}\n}\ndandaka_v1={"area":"viradha"}';
  for(const [save,last,places] of [
    ['','','tataka potters atri borrowed menu'],
    [saved(20)+'\nrecent="drumsbelow"\nbooks_v1={"9":{"area":"drumsbelow"}}','ford','drumsbelow ford ayodhya viradha borrowed menu'],
    [saved(10),'ayodhya','potters ford viradha borrowed menu'],
    [saved(10,true),'ayodhya','ayodhya ford viradha borrowed menu'],
    [saved(20),'viradha','viradha ford ayodhya borrowed menu'],
    ['[journey]\nscene="end"\nayodhya_v1={"area":"regency"}\ndandaka_v1={"area":"stillness"}','','borrowed menu'],
    ['[journey]\nscene="unknown"\nayodhya_v1={"area":"__proto__"}','','atri borrowed menu']
  ]){
    const node=()=>({children:[],addEventListener(kind,fn){this[kind]=fn},
      append(...list){this.children.push(...list)},appendChild(child){this.children.push(child)}});
    const elements=new Map();
    const byId=id=>{if(!elements.has(id))elements.set(id,node());return elements.get(id)};
    const clicked=[],writes=[];
    const localStorage={
      getItem:key=>key.endsWith('mithila.cfg')?save:key.endsWith('last-area')?last:'',
      setItem:(key,value)=>writes.push([key,value])
    };
    const env={window:{},navigator:{},localStorage,location:{href:base},URL,setTimeout,clearTimeout,
      document:{getElementById:byId,createElement:node}};
    vm.runInNewContext(page,env);
    env.openGame=async(intent,id)=>clicked.push(id||intent);
    for(const button of byId('places').children)button.click();
    assert.equal(clicked.join(' '),places);
    assert.deepEqual(writes,[]);
  }
}
(async()=>{
  checkChoices();
  const earlier=simulate();
  await demand(earlier.stream,'potters');
  assert.deepEqual(earlier.written,['road']);
  const firstDownload=earlier.log.length;
  await demand(earlier.stream,'potters');
  assert.equal(earlier.log.length,firstDownload);
  await demand(earlier.stream,'ayodhya');
  assert.deepEqual(earlier.written,['road','kosala']);
  assert.equal(earlier.log.length-firstDownload,assets.kosala.chunks.length);
  const pipeline=simulate();
  pipeline.stream.request('ayodhya',['flowers']);
  assert.equal(await stage(pipeline.stream,'road'),1);
  assert.equal(await stage(pipeline.stream,'kosala'),1);
  assert(!pipeline.log.some(name=>name.includes('voices-')));
  pipeline.stream.mounted('road',true);
  pipeline.stream.mounted('kosala',true);
  assert.equal(await stage(pipeline.stream,'voices'),1);
  assert.equal(pipeline.stats.peak,2);
  pipeline.stream.mounted('voices',true);
  const boot=simulate();
  const engine=boot.stream.engineFile('index.wasm');
  const title=boot.stream.engineFile('index.pck');
  await Promise.all([demand(boot.stream,'road'),engine,title]);
  const cold=simulate();
  for(const [file,key] of [['index.wasm','engine'],['index.pck','title']]){
    const res=await cold.stream.engineFile(file);
    assert.deepEqual(Buffer.from(await res.arrayBuffer()),raw[key]);
  }
  const {total,done}=cold.reports.at(-1);
  assert.equal(done,total);
  assert.equal(done,assets.engine.transfer+assets.title.transfer);
  await demand(cold.stream,'ayodhya',['flowers','unknown','flowers']);
  assert.deepEqual(cold.written,['road','kosala','voices']);
  assert.equal(cold.stats.peak,2);
  const count=cold.log.length;
  await demand(cold.stream,'ayodhya');
  assert.equal(cold.log.length,count);
  const saved=cold.saved;
  const disposable=simulate();
  disposable.stream.keep(false);
  await demand(disposable.stream,'road');
  assert.equal(disposable.saved.size,0);
  const disabled=simulate({saved});
  disabled.stream.keep(false);
  await demand(disabled.stream,'road');
  assert.equal(disabled.log.length,assets.road.chunks.length);
  assert.equal(disabled.stream.progress().cached,0);
  const warm=simulate({saved});
  const index=await warm.stream.purgeObsolete();
  const names=['engine','title',...warm.stream.required('ayodhya',['flowers'])];
  assert.equal(warm.stream.estimate(names,true,index),0);
  const partial=new Set(index);
  partial.delete(assets.road.chunks[2].hash);
  assert.equal(warm.stream.estimate(names,true,partial),assets.road.chunks[2].length);
  assert.equal(disabled.stream.estimate(['road'],true,index),assets.road.transfer);
  assert.equal(warm.log.length,0);
  await demand(warm.stream,'ayodhya',['flowers']);
  assert.equal(warm.log.length,0);
  assert.equal(warm.stream.progress().cached,warm.stream.progress().total);
  const [part,other]=assets.road.chunks;
  const obsolete=cacheKey+'a'.repeat(64);
  const unrelated='https://localhost/other/path';
  saved.set(obsolete,Buffer.from('obsolete'));
  saved.set(unrelated,Buffer.from('protected'));
  saved.set(cacheKey+part.hash,Buffer.alloc(part.length));
  saved.set(cacheKey+other.hash,Buffer.from('short'));
  const repair=simulate({saved});
  await repair.stream.purgeObsolete();
  assert(!saved.has(obsolete));
  assert(saved.has(unrelated));
  await demand(repair.stream,'road');
  assert.deepEqual(repair.log.sort(),[part,other].map(c=>base+c.file+'?v='+c.hash).sort());
  for(const options of [{full:true},{blocked:true}]){
    const run=simulate(options);
    await demand(run.stream,'ford');
    assert.equal(run.saved.size,0);
    assert.deepEqual(run.written,['road','ford']);
  }
  let down=true;
  const failure=simulate({fail:key=>down&&key.includes('kosala-0')});
  failure.stream.request('ayodhya');
  assert.equal(await stage(failure.stream,'road'),1);
  failure.stream.mounted('road',true);
  assert.equal(await stage(failure.stream,'kosala'),-1);
  assert(failure.stream.changed('kosala'));
  assert(!failure.stream.changed('road'));
  assert.equal(failure.log.filter(x=>x.includes('kosala-0')).length,3);
  down=false;
  failure.stream.cancel();
  assert(failure.stream.isMounted('road'));
  await demand(failure.stream,'ayodhya');
  assert(!failure.stream.changed('kosala'));
  assert.deepEqual(failure.written,['road','kosala']);
  assert.equal(failure.log.filter(x=>x.includes('kosala-1')).length,1);
  const aborted=simulate({delay:40});
  aborted.stream.request('ford');
  await wait(8);
  aborted.stream.cancel();
  assert.equal(aborted.stream.progress().total,0);
  await demand(aborted.stream,'atri');
  assert.deepEqual(aborted.written,['road','dandaka']);
  assert.equal(aborted.log.filter(x=>x.includes('ford-')).length,0);
  const ahead=simulate();
  ahead.stream.saver(false);
  await demand(ahead.stream,'road');
  assert.equal(ahead.stats.peak,4);
  await wait(2320);
  assert.equal(ahead.stream.ahead(),'ford');
  await demand(ahead.stream,'ayodhya');
  assert.equal(ahead.stream.ahead(),'');
  assert.deepEqual(ahead.written,['road','kosala']);
  // The chapter chooser can inspect every route before the player picks
  // Data Saver. Both settings retain their cached chunks on later visits.
  const shared=assets.ford.chunks[0],small=Buffer.from('compact');
  const hash=createHash('sha256').update(small).digest('hex');
  const file='packs/saver-ford-1.bin';
  const lite={hash,file,type:'raw',out:small.length,length:small.length};
  payloads.set(base+file+'?v='+hash,small);
  const expected={...raw,ford:Buffer.concat([raw.ford.subarray(0,shared.out),small])};
  assets.ford.saver={chunks:[shared,lite],length:expected.ford.length,transfer:shared.length+small.length};
  const compact=simulate({expected});
  compact.stream.saver(false);
  compact.stream.required('ford');
  compact.stream.saver(true);
  await demand(compact.stream,'ford');
  assert.equal(compact.stream.progress().done,assets.road.transfer+assets.ford.saver.transfer);
  const full=simulate({saved:compact.saved});
  const inventory=await full.stream.purgeObsolete();
  assert.equal(full.stream.estimate(['ford'],true,inventory),0);
  assert.equal(full.stream.estimate(['ford'],false,inventory),assets.ford.chunks[1].length);
  full.stream.saver(false);
  await demand(full.stream,'ford');
  assert.deepEqual(full.log,[base+assets.ford.chunks[1].file+'?v='+assets.ford.chunks[1].hash]);
  const second=simulate({saved:compact.saved,expected});
  await demand(second.stream,'ford');
  assert.equal(second.log.length,0);
  console.log('PASS · both detail settings, compressed data, full digests, journal history, corrupt cache, quota and private storage, retry, cancellation and prefetch');
})().catch(e=>{console.error(e);process.exitCode=1});
