// One manifest per page load. The cache holds the compressed, verified bytes.
// A failed storage operation must never block a player with working internet.
function createRamayanaStream(assets, routes, copyToFS, report) {
  const storeName='org.bowandbough.ramayana.chunks.v1';
  const keyBase=new URL('./packs/by-digest/',location.href).href;
  const valid=new Set(Object.values(assets).flatMap(pack=>
    [...pack.chunks,...(pack.saver?.chunks||[])].map(p=>p.hash)));
  const packs=new Map();
  const queue=[];
  const connection=navigator.connection;
  let storePromise, inFlight=0, current=[], next=[], timer=0, scene='';
  let dataSaver=!!connection?.saveData, keepDownloads=true;
  let compressed=0, expansion=0, peak=0;
  // Track logical buffer sizes, not a claim about total process memory.
  // A mounted pack must remain in Godot's filesystem for later reads.
  function footprint(){
    let decoded=0,files=0;
    for(const s of packs.values()){
      if(s.status==='fetching'||s.status==='ready')decoded+=s.pack.length;
      if(s.status==='staged'||s.status==='mounted')files+=s.pack.length;
    }
    peak=Math.max(peak,compressed+expansion+decoded);
    return {compressed,expansion,decoded,files,peak};
  }
  function cacheStore(){
    if(!keepDownloads)return null;
    if(!storePromise)storePromise=(async()=>{
      try{return await globalThis.caches?.open(storeName)}
      catch{return null}
    })();
    return storePromise;
  }
  async function purgeObsolete(){
    const local=new Set();
    const store=await cacheStore();
    if(!store)return local;
    try {
      for(const request of await store.keys()){
        if(!request.url.startsWith(keyBase))continue;
        const digest=request.url.slice(keyBase.length);
        if(valid.has(digest))local.add(digest);
        else if(/^[a-f0-9]{64}$/.test(digest))await store.delete(request);
      }
    }catch{/* Private windows can revoke storage between two operations. */}
    return local;
  }
  // The chooser only needs the cache index. No reads of large responses
  // and no pack selection until Play. Actual loads still verify each part.
  function estimate(names,compact,local){
    let bytes=0;
    for(const name of names){
      const pack=(compact&&assets[name].saver)||assets[name];
      for(const part of pack.chunks){
        if(!keepDownloads||!local.has(part.hash))bytes+=part.length;
      }
    }
    return bytes;
  }
  function section(name){
    if(!packs.has(name)){
      const pack=(dataSaver&&assets[name].saver)||assets[name];
      packs.set(name,{name,pack,bytes:null,status:'idle',cache:new Set(),counts:pack.chunks.map(()=>0)});
    }
    return packs.get(name);
  }
  function schedule(){
    const limit=dataSaver||connection?.saveData?2:4;
    while(inFlight<limit&&queue.length){
      const task=queue.shift();
      if(task.signal.aborted){task.reject(task.signal.reason);continue}
      inFlight++;
      task.run().then(task.resolve,task.reject).finally(()=>{inFlight--;schedule()});
    }
  }
  function transfer(signal,critical,run){
    return new Promise((resolve,reject)=>{
      const task={signal,run,resolve,reject};
      if(critical)queue.unshift(task);
      else queue.push(task);
      schedule();
    });
  }
  function progress(names=current){
    let total=0,done=0,cached=0;
    for(const name of names){
      const s=section(name);
      total+=s.pack.transfer;
      done+=s.counts.reduce((sum,n)=>sum+n,0);
      for(const i of s.cache)cached+=s.pack.chunks[i].length;
    }
    return {total,done,cached};
  }
  async function verify(part,data){
    if(data.length!==part.length)return false;
    const digest=new Uint8Array(await crypto.subtle.digest('SHA-256',data));
    return Array.from(digest,n=>n.toString(16).padStart(2,'0')).join('')===part.hash;
  }
  function changedFile(message){
    return Object.assign(Error(message),{changed:true});
  }
  async function stored(part){
    const store=await cacheStore();
    if(!store)return null;
    const key=keyBase+part.hash;
    try{
      const hit=await store.match(key);
      if(hit){
        const data=new Uint8Array(await hit.arrayBuffer());
        if(await verify(part,data))return data;
        await store.delete(key);
      }
    }catch{/* An evicted or unreadable response is a cache miss. */}
    return null;
  }
  async function persist(part,data){
    const store=await cacheStore();
    if(!store)return;
    try{await store.put(keyBase+part.hash,new Response(data))}
    catch{/* A full cache still leaves this verified copy in memory. */}
  }
  async function fetchPart(part,signal,advance){
    const url=new URL(part.file+'?v='+part.hash,location.href);
    for(let attempt=0;attempt<3;attempt++){
      if(signal.aborted)throw signal.reason;
      const request=new AbortController();
      const abort=()=>request.abort();
      signal.addEventListener('abort',abort,{once:true});
      let timeout;
      const watch=()=>{clearTimeout(timeout);timeout=setTimeout(abort,40000)};
      try{
        advance(0);
        watch();
        const cache=keepDownloads?(attempt?'reload':'default'):'no-store';
        const response=await fetch(url,{cache,signal:request.signal});
        if(response.status===404||response.status===410)throw changedFile('A file is no longer available. Reload to check for updates.');
        if(!response.ok||!response.body)throw Error('The download was interrupted.');
        const reader=response.body.getReader();
        const bytes=new Uint8Array(part.length);
        let n=0;
        for(;;){
          const item=await reader.read();
          if(item.done)break;
          if(n+item.value.byteLength>bytes.length){
            await reader.cancel();
            throw changedFile('The game has changed. Reload to use the latest version.');
          }
          bytes.set(item.value,n);
          n+=item.value.byteLength;
          advance(n);
          watch();
        }
        if(n!==part.length||!(await verify(part,bytes)))throw changedFile('The game files could not be verified. Reload if the game was updated.');
        return bytes;
      }catch(e){
        if(attempt===2||signal.aborted)throw e;
        await new Promise(resolve=>setTimeout(resolve,350*2**attempt));
      }finally{
        signal.removeEventListener('abort',abort);
        clearTimeout(timeout);
      }
    }
  }
  async function build(s,signal){
    const pack=s.pack;
    const dest=new Uint8Array(pack.length);
    let offset=0;
    const jobs=pack.chunks.map((part,ordinal)=>{
      const start=offset;
      offset+=part.out;
      const run=async()=>{
        const advance=amount=>{
          if(signal.aborted)return;
          s.counts[ordinal]=amount;
          if(s.name==='engine'||s.name==='title')report(progress(['engine','title']));
        };
        let bytes=await stored(part);
        if(signal.aborted)throw signal.reason;
        if(bytes){
          s.cache.add(ordinal);
          advance(part.length);
        }else{
          bytes=await fetchPart(part,signal,advance);
          await persist(part,bytes);
        }
        if(signal.aborted)throw signal.reason;
        if(part.type==='gzip'){
          const stream=new Response(bytes).body.pipeThrough(new DecompressionStream('gzip'));
          bytes=new Uint8Array(await new Response(stream).arrayBuffer());
        }
        if(bytes.length!==part.out)throw Error('A game file is incomplete.');
        dest.set(bytes,start);
      };
      return transfer(signal,s.name==='engine'||s.name==='title',async()=>{
        const scratch=part.type==='gzip'?part.out:0;
        compressed+=part.length;
        expansion+=scratch;
        footprint();
        try{return await run()}
        finally{compressed-=part.length;expansion-=scratch}
      });
    });
    await Promise.all(jobs);
    if(offset!==dest.length)throw Error('The game manifest is incomplete.');
    return dest;
  }
  function ensure(name){
    const s=section(name);
    if(s.status==='fetching'||s.status==='ready')return s.promise;
    const owner=new AbortController();
    s.controller=owner;
    s.status='fetching';
    s.cache.clear();
    s.counts.fill(0);
    s.promise=build(s,owner.signal).then(bytes=>{
      if(owner.signal.aborted)throw owner.signal.reason;
      s.status='ready';
      s.bytes=bytes;
    }).catch(error=>{
      if(s.controller===owner&&!owner.signal.aborted){
        owner.abort();
        s.status='failed';
        s.error=error;
        console.warn('An area will need another download.',error);
      }
    });
    return s.promise;
  }
  // Discard temporary buffers only. A mounted pack lives in Godot's filesystem.
  function cancelExcept(keep){
    clearTimeout(timer);
    for(const s of packs.values()){
      if(keep.includes(s.name)||s.status==='mounted'||s.status==='released')continue;
      s.controller?.abort();
      s.bytes=null;
      s.promise=null;
      s.status='idle';
      s.cache.clear();
      s.counts.fill(0);
    }
    next=[];
    current=[];
  }
  function required(id,history=[]){
    const areas=id==='figtree'?routes.trail:id==='potters'?routes.opening:routes.scenes[id];
    if(!areas)throw Error('The selected area is unavailable in this version.');
    const voices=routes.history[routes.book[id]];
    const names=new Set(areas);
    // Replay only needs voices in the actual saved history, including choices.
    if(voices)for(const key of history)if(Object.hasOwn(voices,key))names.add(voices[key]);
    // Calculating a size on the chapter chooser must not lock the player
    // into a detail setting before they press Play.
    return [...names].filter(name=>packs.get(name)?.status!=='mounted');
  }
  function warmFirst(list){
    const name=list.find(n=>section(n).status!=='mounted');
    if(name&&section(name).status==='idle')ensure(name);
  }
  function warmCurrent(){
    // Keep the next small, *required* file moving during the main
    // thread's mount. Large files still get the whole queue. The same
    // two-transfer limit applies to both files together on Data Saver.
    let count=0, bytes=0;
    for(const name of current){
      const s=section(name);
      if(s.status==='mounted')continue;
      if(count&&bytes+s.pack.length>8000000)break;
      if(s.status==='idle')ensure(name);
      bytes+=s.pack.length;
      if(++count===2||s.status==='failed')break;
    }
  }
  function prefetch(id){
    if(dataSaver||connection?.saveData||connection?.type==='cellular'||/2g/.test(connection?.effectiveType||''))return;
    const following=routes.next[id];
    if(!following||!routes.scenes[following])return;
    // At most one unpacked bundle is pending at a time. Mount it during a
    // quiet moment in the current area before asking for the next one.
    next=required(following);
    timer=setTimeout(()=>warmFirst(next),2200);
  }
  function request(id,history){
    const names=required(id,history);
    // The initial choice can arrive while WebAssembly is still downloading.
    cancelExcept([...names,'engine','title']);
    scene=id;
    current=names;
    for(const name of current)if(section(name).status==='failed')section(name).status='idle';
    if(current.length)warmCurrent();
    else prefetch(id);
    return current.join(',');
  }
  function stage(name){
    const s=section(name);
    if(s.status==='failed')return -1;
    if(s.status==='mounted'||s.status==='staged')return 1;
    if(s.status!=='ready')return 0;
    try{
      copyToFS('/tmp/mithila-'+name+'.pck',s.bytes);
      s.status='staged';
      s.bytes=null;
      s.promise=null;
      return 1;
    }catch(error){
      s.status='failed';
      s.error=error;
      return -1;
    }
  }
  function mounted(name,success){
    const s=section(name);
    s.status=success?'mounted':'failed';
    if(!success){
      s.error=Error('This area did not open. Try again or return to the title.');
      return;
    }
    if(current.includes(name)){
      if(current.every(n=>section(n).status==='mounted'))prefetch(scene);
      else warmCurrent();
    }else warmFirst(next);
  }
  function ahead(){
    if(dataSaver)return '';
    return next.find(name=>section(name).status==='ready')||'';
  }
  async function engineFile(file){
    const name=file==='index.pck'?'title':file==='index.wasm'?'engine':null;
    if(!name)return fetch(file);
    const s=section(name);
    await ensure(name);
    if(s.status!=='ready')throw s.error||Error('The title could not be loaded.');
    const response=new Response(s.bytes,{headers:{'Content-Type':name==='engine'?'application/wasm':'application/octet-stream'}});
    s.bytes=null;
    s.promise=null;
    s.status='released';
    return response;
  }
  return {purgeObsolete,estimate,engineFile,request,stage,mounted,ahead,required,progress,footprint,
    isMounted:name=>packs.get(name)?.status==='mounted',
    changed:name=>packs.get(name)?.status==='failed'&&packs.get(name).error?.changed===true,
    cancel:()=>cancelExcept([]),
    keep:enabled=>{keepDownloads=!!enabled},
    saver:enabled=>{dataSaver=enabled},
    error:name=>section(name).error?.message||'Download interrupted. Please retry.'};
}
