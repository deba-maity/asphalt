// Inverse of company/scene_codec.py. All additions below wrap at the
// original word length, including float bit patterns. No interpolation.
function placeBytes(dest,part,bytes,start){
  if(!part.spans){dest.set(bytes,start);return}
  let from=0;
  for(let i=0;i<part.spans.length;i+=2){
    const at=part.spans[i],end=from+part.spans[i+1];
    if(end>bytes.length||end<=from)throw Error('Incomplete character block.');
    dest.set(bytes.subarray(from,end),at);
    from=end;
  }
  if(from!==bytes.length)throw Error('Incomplete character block.');
}
async function restoreScene(dest,size,signal){
  const view=new DataView(dest.buffer,dest.byteOffset,dest.byteLength);
  if(size<4||size>dest.length||(dest.length-size)%20||view.getUint32(0)!==0x52535243)
    throw Error('Invalid character file.');
  let last=performance.now();
  let scratch=new Uint8Array(0);
  // Expression deltas are stored byte-plane first for compression. Bring
  // the planes of each expression together with an in-place block
  // transpose. The scratch buffer holds one expression, never the full
  // array (up to 68 MB for a single head). Preserve every original bit.
  function transpose(at,rows,stride,planes){
    if(rows===1)return;
    const width=stride/planes;
    const moved=new Uint8Array(planes*rows);
    for(let first=0;first<moved.length;++first){
      if(moved[first])continue;
      let i=first,from=(i%planes)*rows+Math.floor(i/planes);
      if(from===first)continue;
      const pos=at+first*width;
      const block=scratch.subarray(0,width);
      block.set(dest.subarray(pos,pos+width));
      while(from!==first){
        const src=at+from*width;
        dest.copyWithin(at+i*width,src,src+width);
        moved[i]=1;
        i=from;
        from=(i%planes)*rows+Math.floor(i/planes);
      }
      dest.set(block,at+i*width);
      moved[i]=1;
    }
  }
  // Restore a strided set of 32-bit channels from low-to-high byte
  // planes. References are either the rest mesh or the previous point.
  // The first point in a non-expression set is absolute.
  function channels(offset,out,points,components,reference){
    const step=4*components;
    for(let c=0;c<components;++c){
      const plane=offset+c*4*points;
      let value=0;
      for(let p=0,at=out+c*4;p<points;++p,at+=step){
        const src=plane+p;
        const delta=scratch[src]|(scratch[src+points]<<8)|(scratch[src+2*points]<<16)|(scratch[src+3*points]<<24);
        if(reference>=0)value=view.getUint32(reference+at-out,true);
        value=(value+delta)>>>0;
        view.setUint32(at,value,true);
      }
    }
  }
  for(let record=dest.length-20;record>=size;record-=20){
    if(signal?.aborted)throw signal.reason;
    const mode=view.getUint32(record,true),at=view.getUint32(record+4,true);
    const length=view.getUint32(record+8,true),base=view.getUint32(record+12,true);
    const stride=view.getUint32(record+16,true),end=at+length;
    const width=mode===3?2:4,count=length/width;
    const morph=mode===1||mode===8;
    if(mode<1||mode>8||!length||end>size||length%width||
       (morph&&(!stride||stride%4||length%stride||base+stride>at))||
       (mode===8&&stride%20)||((mode===2||mode===7)&&length%20)||(mode===5&&length%16))
      throw Error('Invalid character data.');
    const space=morph?stride:length;
    if(scratch.length<space)scratch=new Uint8Array(space);
    const lanes=scratch;
    if(morph||mode===7){
      transpose(at,length/space,space,mode===1?4:20);
      for(let start=at;start<end;start+=space){
        lanes.set(dest.subarray(start,start+space));
        if(mode===1){
          channels(0,start,space/4,1,base);
        }else{
          const points=space/20,split=points*12;
          channels(0,start,points,3,morph?base:-1);
          channels(split,start+split,points,2,morph?base+split:-1);
        }
        if(signal&&performance.now()-last>8){
          await new Promise(resolve=>setTimeout(resolve,0));
          if(signal.aborted)throw signal.reason;
          last=performance.now();
        }
      }
      continue;
    }
    lanes.set(dest.subarray(at,end));
    if(mode===5){
      for(let i=0;i<16;i++){
        const offset=i*(length/16);
        for(let j=0,pos=at+i;pos<end;++j,pos+=16)dest[pos]=lanes[offset+j];
      }
    }else if(mode===6){
      channels(0,at,count,1,-1);
    }else if(mode===3){
      let prev=0;
      for(let i=0;i<count;++i){
        prev=(prev+lanes[i]+(lanes[i+count]<<8))&65535;
        view.setUint16(at+2*i,prev,true);
      }
    }else{
      const split=at+length*3/5;
      for(let i=0,pos=at;i<count;++i,pos+=4){
        let value=lanes[i]|(lanes[i+count]<<8)|(lanes[i+count*2]<<16)|(lanes[i+count*3]<<24);
        if(mode===2){
          if(pos<split){if(pos>=at+12)value+=view.getUint32(pos-12,true)}
          else if(pos>=split+8)value+=view.getUint32(pos-8,true);
        }
        view.setUint32(pos,value,true);
      }
    }
    if(signal&&performance.now()-last>8){
      await new Promise(resolve=>setTimeout(resolve,0));
      last=performance.now();
    }
  }
  return dest.subarray(0,size);
}

// Give a large scene's buffer to a dedicated worker. Sending the underlying
// ArrayBuffer as a transferable avoids a second full copy in either direction.
// Smaller props can use the same decoder inline. Browsers without workers
// (including restrictive CSP) take that path for all scenes.
let workerAllowed=typeof Worker==='function'&&typeof Blob==='function';
async function assembleScene(bytes,size,signal){
  if(signal.aborted)throw signal.reason;
  if(!workerAllowed||bytes.length<8000000)return restoreScene(bytes,size,signal);
  let worker,url,abort,timer;
  try{
    const source=restoreScene.toString()+
      '\nonmessage=async({data})=>{try{const scene=await restoreScene(data.bytes,data.size);'+
      'postMessage({scene},[scene.buffer])}catch(e){postMessage({error:e.message})}};postMessage({ready:true})';
    url=URL.createObjectURL(new Blob([source],{type:'text/javascript'}));
    worker=new Worker(url);
    const result=await new Promise((resolve,reject)=>{
      abort=()=>reject(signal.reason);
      signal.addEventListener('abort',abort,{once:true});
      timer=setTimeout(()=>reject(Error('Scene worker unavailable')),5000);
      worker.onerror=e=>{e.preventDefault();reject(Error('Scene worker failed'))};
      worker.onmessageerror=()=>reject(Error('Could not receive the scene'));
      worker.onmessage=({data})=>{
        if(!data.ready)return resolve(data);
        clearTimeout(timer);
        timer=setTimeout(()=>reject(Error('Scene worker timed out')),90000);
        try{worker.postMessage({bytes,size},[bytes.buffer])}
        catch(e){reject(e)}
      };
    });
    if(result.error)throw Object.assign(Error(result.error),{badScene:true});
    if(result.scene?.length!==size)throw Error('Incomplete scene from worker');
    return result.scene;
  }catch(error){
    if(signal.aborted||error.badScene)throw error;
    workerAllowed=false;
    if(bytes.byteLength)return restoreScene(bytes,size,signal);
    // The worker owned the only copy. Assemble the same verified chunks
    // again on the main thread, usually from the device's local cache.
    throw Object.assign(Error('Retrying scene on the main thread'),{retryScene:true});
  }finally{
    clearTimeout(timer);
    if(abort)signal.removeEventListener('abort',abort);
    worker?.terminate();
    if(url)URL.revokeObjectURL(url);
  }
}

// One manifest per page load. The cache holds the compressed, verified bytes.
// A failed storage operation must never block a player with working internet.
function createRamayanaStream(assets, routes, copyToFS, report) {
  const storeName='org.bowandbough.ramayana.chunks.v1';
  const keyBase=new URL('./packs/by-digest/',location.href).href;
  const valid=new Set(Object.values(assets).flatMap(pack=>
    [...pack.chunks,...(pack.saver?.chunks||[])].map(p=>p.hash)));
  const packs=new Map();
  const queue=[];
  const priming=new Map();
  let primingController;
  let shared=new Map();
  const connection=navigator.connection;
  // WebKit can terminate the tab during repeated native gzip streams.
  // The same verified blocks and expected lengths apply to both decoders.
  const portable=globalThis.fflate?.gunzipSync&&
    (navigator.vendor==='Apple Computer, Inc.'||typeof DecompressionStream!=='function');
  let storePromise, inFlight=0, current=[], next=[], timer=0, scene='';
  let dataSaver=!!connection?.saveData, keepDownloads=true;
  const loose=s=>s.pack.sceneSize||s.pack.voice||s.pack.costumes;
  let compressed=0, expansion=0, peak=0;
  // Track logical buffer sizes, not a claim about total process memory.
  // PCKs and voice files stay in MEMFS. After a model is loaded Godot
  // keeps the resource, deletes the file and owns its memory separately.
  function footprint(){
    let decoded=0,files=0;
    for(const s of packs.values()){
      if(s.status==='fetching'||s.status==='ready')decoded+=s.pack.length;
      if(s.status==='staged'||(s.status==='mounted'&&!s.pack.sceneSize))files+=s.pack.length;
      if(s.status==='released'&&s.name==='title')files+=s.pack.length;
    }
    let transient=0;
    for(const part of shared.values())transient+=part.bytes?.length||0;
    peak=Math.max(peak,compressed+expansion+decoded+transient);
    return {compressed,expansion,decoded,files,transient,peak};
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
  // A costume and its neighbours can use identical compressed blocks.
  // When storage is off, full or unavailable, keep only the most repeated
  // ones in RAM for this request. Never retain a decoded actor here.
  function repeats(names){
    const counts=new Map(),result=new Map();
    for(const name of names){
      if(!assets[name].sceneSize)continue;
      for(const {hash,length} of assets[name].chunks){
        const entry=counts.get(hash)||{remaining:0,length};
        entry.remaining++;
        counts.set(hash,entry);
      }
    }
    let room=8000000;
    for(const [hash,entry] of [...counts].sort((a,b)=>b[1].remaining-a[1].remaining)){
      if(entry.remaining<2)break;
      if(entry.length>room)continue;
      room-=entry.length;
      result.set(hash,entry);
    }
    return result;
  }
  // The chooser only needs the cache index. No reads of large responses
  // and no pack selection until Play. Actual loads still verify each part.
  function estimate(names,compact,local){
    let bytes=0;
    const counted=new Set();
    const reuse=keepDownloads?null:repeats(names);
    for(const name of names){
      const pack=(compact&&assets[name].saver)||assets[name];
      for(const part of pack.chunks){
        if(keepDownloads?(!local.has(part.hash)&&!counted.has(part.hash)):
            (!reuse.has(part.hash)||!counted.has(part.hash)))bytes+=part.length;
        counted.add(part.hash);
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
    // A foreground mount can catch up with a compressed block that was
    // already requested during graphics startup. Never fetch it twice.
    const pending=priming.get(part.hash);
    if(pending)await pending.catch(()=>{});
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
    if(!store)return false;
    try{await store.put(keyBase+part.hash,new Response(data));return true}
    catch{return false}
  }
  async function fetchPart(part,signal,advance,attempts=3){
    const url=new URL(part.file+'?v='+part.hash,location.href);
    for(let attempt=0;attempt<attempts;attempt++){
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
        if(attempt+1===attempts||signal.aborted)throw e;
        await new Promise(resolve=>setTimeout(resolve,350*2**attempt));
      }finally{
        signal.removeEventListener('abort',abort);
        clearTimeout(timeout);
      }
    }
  }
  // While the opening shader programs link, fill spare network slots with
  // required blocks for this save. Only compressed bytes enter CacheStorage.
  // No extra scene is decoded, mounted or kept alive while the engine starts.
  async function cacheOpening(names,signal){
    const store=await cacheStore();
    if(!store||signal.aborted)return;
    const seen=new Set(),jobs=[];
    for(const name of names){
      const s=section(name);
      for(const part of s.pack.chunks){
        if(!seen.has(part.hash)&&s.status==='idle'&&part.length<=4194304)jobs.push([s,part]);
        seen.add(part.hash);
      }
    }
    let cursor=0;
    async function fill(){
      while(!signal.aborted&&cursor<jobs.length){
        const [s,part]=jobs[cursor++];
        if(s.status!=='idle')continue;
        const saved=await transfer(signal,false,async()=>{
          if(s.status!=='idle')return true;
          const task=(async()=>{
            if(await store.match(keyBase+part.hash))return true;
            if(signal.aborted)return false;
            compressed+=part.length;
            footprint();
            try{
              const bytes=await fetchPart(part,signal,()=>{},1);
              return !signal.aborted&&await persist(part,bytes);
            }finally{compressed-=part.length}
          })();
          priming.set(part.hash,task);
          try{return await task}
          finally{if(priming.get(part.hash)===task)priming.delete(part.hash)}
        });
        if(!saved)break;
      }
    }
    await Promise.all([fill(),fill()]);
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
        const entry=pack.sceneSize&&shared.get(part.hash);
        let bytes=entry?.bytes||await stored(part);
        if(signal.aborted)throw signal.reason;
        if(bytes){
          s.cache.add(ordinal);
          advance(part.length);
        }else{
          bytes=await fetchPart(part,signal,advance);
          const saved=await persist(part,bytes);
          if(!saved&&entry)entry.bytes=bytes;
        }
        if(signal.aborted)throw signal.reason;
        if(entry&&--entry.remaining===0)entry.bytes=null;
        if(part.type==='gzip'&&portable){
          bytes=globalThis.fflate.gunzipSync(bytes,{out:new Uint8Array(part.out)});
        }else if(part.type==='gzip'){
          const stream=new Response(bytes).body.pipeThrough(new DecompressionStream('gzip'));
          bytes=new Uint8Array(await new Response(stream).arrayBuffer());
        }
        if(bytes.length!==part.out)throw Error('A game file is incomplete.');
        placeBytes(dest,part,bytes,start);
      };
      return transfer(signal,s.name==='engine'||s.name==='title'||!!pack.programs,async()=>{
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
    return pack.sceneSize?assembleScene(dest,pack.sceneSize,signal):dest;
  }
  function ensure(name){
    const s=section(name);
    if(s.status==='fetching'||s.status==='ready')return s.promise;
    const owner=new AbortController();
    s.controller=owner;
    s.status='fetching';
    s.cache.clear();
    s.counts.fill(0);
    s.promise=build(s,owner.signal).catch(error=>{
      if(!error.retryScene||owner.signal.aborted)throw error;
      s.counts.fill(0);
      s.cache.clear();
      return build(s,owner.signal);
    }).then(bytes=>{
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
  function cancelExcept(keep,sameOpening=false){
    clearTimeout(timer);
    if(!sameOpening){
      primingController?.abort();
      primingController=null;
    }
    shared.clear();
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
  function required(id,history=[],includeMounted=false){
    const areas=id==='figtree'?routes.trail:id==='potters'?routes.opening:routes.scenes[id];
    if(!areas)throw Error('The selected area is unavailable in this version.');
    const location=id==='potters'?'ayodhya':id;
    const voices=routes.history[routes.book[location]];
    const names=new Set(areas);
    // Replay only needs voices in the actual saved history, including choices.
    if(voices)for(const key of history)if(Object.hasOwn(voices,key))names.add(voices[key]);
    // Keep both performances available for instant language changes.
    // English journal entries bring their Hindi companion clips along.
    for(const group of [...names]){
      const companion='speech-'+group;
      if(assets[companion]?.voice)names.add(companion);
    }
    const chapter=routes.chapters?.[location];
    if(chapter&&assets['speech-'+chapter.toLowerCase()]?.voice)names.add('speech-'+chapter.toLowerCase());
    if(id==='potters'&&assets['speech-kosala-ayodhya']?.voice)names.add('speech-kosala-ayodhya');
    // Calculating a size on the chapter chooser must not lock the player
    // into a detail setting before they press Play.
    return [...names].filter(name=>includeMounted||packs.get(name)?.status!=='mounted');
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
      if(count&&(s.pack.sceneSize||bytes+s.pack.length>8000000))break;
      if(s.status==='idle')ensure(name);
      bytes+=s.pack.length;
      if(++count===2||s.status==='failed')break;
    }
  }
  function prefetch(id){
    if(dataSaver||connection?.saveData||connection?.type==='cellular'||/2g/.test(connection?.effectiveType||''))return;
    const following=routes.next[id];
    if(!following||!routes.scenes[following])return;
    // Never mount a complete second area during play. A single small
    // shared bundle is the entire look-ahead budget, even on broadband.
    if(routes.book[id]!==routes.book[following]||routes.chapters?.[id]!==routes.chapters?.[following])return;
    next=required(following).filter(name=>!loose(section(name))&&assets[name].length<=4000000).slice(0,1);
    timer=setTimeout(()=>warmFirst(next),2200);
  }
  function request(id,history,opening=false){
    const names=required(id,history);
    const retained=scene===id?new Map(shared):null;
    // The initial choice can arrive while WebAssembly is still downloading.
    cancelExcept([...names,'engine','title',...[...packs.values()].filter(s=>s.pack.programs).map(s=>s.name)],
      scene===id&&current.every(name=>names.includes(name)||section(name).status==='mounted'));
    scene=id;
    current=names;
    shared=repeats(current);
    if(retained)for(const [hash,entry] of shared)entry.bytes=retained.get(hash)?.bytes;
    for(const name of current)if(section(name).status==='failed')section(name).status='idle';
    if(current.length){
      warmCurrent();
      if(opening&&!primingController&&keepDownloads&&!dataSaver&&!connection?.saveData&&
         connection?.type!=='cellular'&&!/2g/.test(connection?.effectiveType||'')){
        primingController=new AbortController();
        // Any failure falls back to the ordinary verified foreground load.
        cacheOpening(current,primingController.signal).catch(()=>{});
      }
    }else prefetch(id);
    return current.join(',');
  }
  function stage(name){
    const s=section(name);
    if(s.status==='failed')return -1;
    if(s.status==='mounted'||s.status==='staged')return s.pack.costumes?2:1;
    if(s.status!=='ready')return 0;
    try{
      if(s.pack.costumes){
        // These are ordinary unmodified .res files within the verified
        // pack. Don't register paths that must later be unloaded with Godot.
        for(const [file,offset,count] of s.pack.costumes){
          if(!/^[-a-z0-9_]+\.res$/.test(file)||offset<112||count<1||offset+count>s.bytes.length)
            throw Error('Invalid costume directory.');
          s.unpacked=true;
          copyToFS('/tmp/mithila-costume-'+file,s.bytes.subarray(offset,offset+count));
        }
      }else{
        const extension=s.pack.sceneSize?'.scn':s.pack.voice?'.voice':'.pck';
        copyToFS('/tmp/mithila-'+name+extension,s.bytes);
      }
      s.status='staged';
      s.bytes=null;
      s.promise=null;
      return s.pack.costumes?2:1;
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
      if(current.every(n=>section(n).status==='mounted')){
        shared.clear();
        prefetch(scene);
      }
      else warmCurrent();
    }else warmFirst(next);
  }
  function ahead(){
    if(dataSaver)return '';
    return next.find(name=>section(name).status==='ready')||'';
  }
  function discard(id,history){
    const keep=new Set(id?required(id,history,true):[]);
    const obsolete=[];
    for(const s of packs.values()){
      if(loose(s)&&(s.status==='mounted'||s.unpacked)&&!keep.has(s.name)){
        if(s.pack.costumes){
          for(const [file] of s.pack.costumes)obsolete.push('costume-'+file);
        }else obsolete.push(s.name);
        packs.delete(s.name);
      }
    }
    return obsolete.join(',');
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
  function graphics(id){
    if(assets['graphics-campaign']?.programs)return ['graphics-campaign'];
    const entry={figtree:'tataka',potters:'ayodhya'}[id]||id||'menu';
    const key='graphics-'+entry;
    if(assets[key]?.programs)return [key];
    if(id&&assets['graphics-field']?.programs)return ['graphics-field'];
    return assets['graphics-menu']?.programs?['graphics-menu']:[];
  }
  async function programs(name){
    const s=section(name);
    await ensure(name);
    if(s.status!=='ready')throw s.error||Error('No graphics recipe');
    const bytes=s.bytes;
    s.bytes=s.promise=null;
    s.status='released';
    return bytes;
  }
  return {purgeObsolete,estimate,engineFile,graphics,programs,request,stage,mounted,ahead,required,discard,progress,footprint,
    isMounted:name=>packs.get(name)?.status==='mounted',
    changed:name=>packs.get(name)?.status==='failed'&&packs.get(name).error?.changed===true,
    cancel:()=>cancelExcept([]),
    keep:enabled=>{keepDownloads=!!enabled},
    saver:enabled=>{dataSaver=enabled},
    error:name=>section(name).error?.message||'Download interrupted. Please retry.'};
}
