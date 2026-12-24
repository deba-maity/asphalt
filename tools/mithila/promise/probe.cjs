// Copy only timestamps and shader family identifiers. The renderer itself
// runs unmodified. Observe resource preparation as well as active frames.
module.exports=async page=>{
 await page.addInitScript(()=>{
  const marks=[],intervals=[],hitches=[],links=[],hardware=[],milestones=[];
  const now=()=>Math.round(performance.now()*100)/100;
  const state=()=>window.ramayanaInputState||{};
  const key=()=>{
    const s=state();
    return [s.scene||s.mode||'boot',s.part??s.mode,s.leg,s.field,s.line].join('|');
  };
  let lastInput=0,lastState=null,waiting=false;
  for(const event of ['keydown','pointerdown','pointerup']){
    addEventListener(event,e=>{
      if(e.repeat||milestones.length>=4096)return;
      lastInput=now();
      waiting=true;
      milestones.push([lastInput,'input',key(),event]);
    },{capture:true,passive:true});
  }
  function observe(s,tick,phase){
    if(!s.presentation||milestones.length>=4096||s===lastState)return;
    const p=s.presentation,prior=lastState?.presentation;
    const newScene=p.serial!==prior?.serial;
    if(newScene)milestones.push([tick,'entry',phase,p.serial]);
    if(p.first_draw_us&&(newScene||!prior?.first_draw_us)){
      milestones.push([tick-(p.now_us-p.first_draw_us)/1000,'first_draw',phase,p.serial]);
    }
    if(p.playing&&(!prior?.playing||p.voice!==prior.voice)){
      milestones.push([tick,'voice_playing',phase,p.voice,p.seconds]);
    }
    // Observe a response in the actual state, not just a dispatched key.
    // The windowless input observer normally samples every 62 ms.
    if(waiting&&lastState&&(
       s.mode!==lastState.mode||s.line!==lastState.line||s.part!==lastState.part||
       s.shots!==lastState.shots||s.rolling!==lastState.rolling||
       (s.pull>0&&!lastState.pull)||(s.walk_speed>.08&&!(lastState.walk_speed>.08)))){
      milestones.push([tick,'state_change',phase,lastInput,tick-lastInput]);
      waiting=false;
    }
    lastState=s;
  }
  const gl=WebGL2RenderingContext.prototype;
  const names=new WeakMap(),sources=new WeakMap();
  const find=/(?:contact_strength|center_uv|octant|pigment|silk|riverbed|leaf_light|courtyard_map|upper_sky|albedo_tex|light_direction|hearth|at_dusk|fire_response|house_clock|daylight_color|base_light|silhouette_map|flutter|standards|halo|evening|mandala|lamplight|roughness|stroke|sky_radiance|crown|dusk|outer_glow|vignette|shimmer|twilight|instance_custom|facade|sunset|lichen|aniso|thread|riverbed|flame|glow_strength|hills)/gi;
  const src=gl.shaderSource,attach=gl.attachShader;
  gl.shaderSource=function(shader,source){
   const tags=[...new Set(source.match(find)||[])].slice(0,25);
   const flags=source.match(/^#define (?:USE_|MODE_|MATERIAL_|RENDER_|FLAG_|ENABLE_)[A-Z_0-9]+/gm)||[];
   const signature=[source.length,tags,flags.map(f=>f.slice(8))];
   sources.set(shader,signature);
   return src.call(this,shader,source);
  };
  gl.attachShader=function(program,shader){
   if(!names.has(program))names.set(program,[]);
   names.get(program).push(sources.get(shader));
   return attach.call(this,program,shader);
  };
  const counted=['linkProgram','getProgramParameter','getShaderParameter','createFramebuffer','createProgram','getUniformLocation','texImage2D','texSubImage2D','generateMipmap','readPixels','bufferData','finish'];
  const objects={};
  for(const name of counted){
    const fn=gl[name];if(!fn)continue;
    objects[name]=0;
    gl[name]=function(...args){
      const begin=performance.now();
      objects[name]++;
      try{return fn.apply(this,args);}
      finally{
        const spent=performance.now()-begin;
        if(name==='linkProgram')links.push([now(),key(),names.get(args[0])]);
        if(spent>18&&hitches.length<800)hitches.push([now(),key(),name,Math.round(spent*100)/100,names.get(args[0])]);
      }
    };
  }
  let previous='',lastStamp=0,lastFrame=0,nextHardware=0;
  const samples={};
  let lastView='',start=0,tail=0;
  function seeFrame(s,phase) {
    const timing=s.surface?.timing;
    if(!timing){lastView='';return;}
    const [t,cursor,span]=timing;
    if(t===start)return;
    const view=s.scene;
    const n=lastView===view?(cursor-tail+span)%span:Math.min(cursor,10);
    lastView=view;tail=cursor;start=t;
    if(!n||timing.length<=3)return;
    (samples[phase]??=[]).push(...timing.slice(Math.max(3,timing.length-n)));
  }
  const raf=requestAnimationFrame.bind(window);
  const audit=[],stack=[],preparation=[];
  const observed=new URL(location.href).searchParams.has('audit')||window.mithilaAudit;
  if(observed&&PerformanceObserver.supportedEntryTypes.includes('long-animation-frame')){
    const observer=new PerformanceObserver(list=>{
      for(const f of list.getEntries())if(stack.length<1000)stack.push([f.startTime,f.duration,f.renderStart,f.scripts.map(s=>[s.duration,s.invoker])]);
    });
    observer.observe({type:'long-animation-frame',buffered:true});
  }
  function event(stamp){
    const tick=now(),phase=key(),s=state();
    observe(s,tick,phase);
    if(observed&&phase.startsWith('lift')&&audit.length<20000)audit.push([tick,stamp,window.ramayanaChapterClock?.frames,s.surface?.timing?.[0],phase,s.active_cap]);
    seeFrame(s,phase);
    if(s.preparation&&preparation.length<4096)preparation.push([tick,s.scene,...s.preparation]);
    if(phase!==previous){
       previous=phase;
       marks.push([tick,phase,s.hero,s.surface?.pixels]);
    }
    if(tick>nextHardware){
       nextHardware=tick+5000;
       hardware.push([tick,phase,s.surface?.pixels,s.stats,links.length,performance.memory?.usedJSHeapSize,window.ramayanaAllocations?.(),window.mithilaFootprint?.()]);
    }
    const delta=tick-lastStamp;
    if(delta>96&&lastStamp&&intervals.length<600)intervals.push([tick,phase,delta,s.hero,s.surface?.pixels,links.length]);
    lastStamp=tick;
    raf(event);
  }
  raf(event);
  window.ramayanaProbe=()=>({marks,intervals,hitches,links,hardware,objects,samples,audit,stack,preparation,milestones});
 });
};
