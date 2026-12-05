// Time calls made by this game's own offscreen WebGL context during cold scene preparation.
module.exports=async function traceGpu(page){
    await page.addInitScript(()=>{
        const bucket={},slow=[],frames=[],viewports={},gpuTimes=[];
        const presentationGaps=[],longAnimations=[];
        let previousRefresh=0,previousPhase='boot';
        if(PerformanceObserver.supportedEntryTypes.includes('long-animation-frame')){
            const observer=new PerformanceObserver(list=>{
                for(const entry of list.getEntries()){
                    if(longAnimations.length>=512)return;
                    longAnimations.push({start:entry.startTime,duration:entry.duration,render:entry.renderStart,
                        scripts:entry.scripts.map(s=>[s.invoker,s.duration,s.executionStart])});
                }
            });
            observer.observe({type:'long-animation-frame',buffered:true});
        }
        let mainGl,ext,pending,lastQuery=0;
        const getContext=HTMLCanvasElement.prototype.getContext;
        HTMLCanvasElement.prototype.getContext=function(type,...args){
            const gl=getContext.call(this,type,...args);
            if(type==='webgl2'&&gl&&this.id==='canvas'){
                mainGl=gl;ext=gl.getExtension('EXT_disjoint_timer_query_webgl2');
            }
            return gl;
        };
        const gpu=WebGL2RenderingContext.prototype;
        const sources=new WeakMap(),shaders=new WeakMap();
        const source=gpu.shaderSource,attach=gpu.attachShader;
        gpu.shaderSource=function(shader,text){
            const flags=(text.match(/^#define [A-Z][A-Z0-9_]*(?:[ \t]+[0-9]+u?)?[ \t]*$/gm)||[]).map(flag=>flag.trim()).sort();
            const family=text.includes('SceneData')?'scene':(text.includes('CanvasData')?'canvas':'other');
            const match=text.match(/(?:base_light|contact_strength|center_uv|octant|pigment|silk|riverbed|leaf_light|courtyard_map|upper_sky|albedo_tex|valley|oxygen)/g);
            sources.set(shader,{family,bytes:text.length,flags,shader_terms:[...new Set(match||[])]});
            return source.call(this,shader,text);
        };
        gpu.attachShader=function(program,shader){
            if(!shaders.has(program))shaders.set(program,[]);
            shaders.get(program).push(shader);
            return attach.call(this,program,shader);
        };
        const programs=[];
        for(const key of ['compileShader','linkProgram','getProgramParameter','getShaderParameter','getUniformLocation','useProgram',
            'texImage2D','texSubImage2D','compressedTexImage2D','compressedTexSubImage2D','generateMipmap','bufferData','bufferSubData',
            'drawElements','drawArrays','drawElementsInstanced','drawArraysInstanced','clear','finish','flush','readPixels','clientWaitSync']){
            const fn=gpu[key];if(typeof fn!=='function')continue;
            const rec={calls:0,ms:0,max:0};bucket[key]=rec;
            gpu[key]=function(...args){
                const start=performance.now();
                try{return fn.apply(this,args);}
                finally{
                    const dt=performance.now()-start;
                    rec.calls++;rec.ms+=dt;rec.max=Math.max(rec.max,dt);
                    if(dt>=18&&slow.length<350){
                        const row=[+start.toFixed(1),key,+dt.toFixed(2),window.ramaFrameContext||'boot'];
                        if(key==='getProgramParameter'){
                            row.push(programs.length);
                            programs.push((shaders.get(args[0])||[]).map(s=>sources.get(s)));
                        }
                        slow.push(row);
                    }
                }
            };
        }
        const viewport=gpu.viewport;
        gpu.viewport=function(x,y,w,h){
            const key=(window.ramaFrameContext||'boot')+' · '+w+'x'+h;
            viewports[key]=(viewports[key]||0)+1;
            return viewport.call(this,x,y,w,h);
        };
        const raf=window.requestAnimationFrame.bind(window);
        window.requestAnimationFrame=function(cb){
            return raf(now=>{
                const begin=performance.now();
                const entering=window.ramaFrameContext||'boot';
                if(now!==previousRefresh){
                    if(previousRefresh&&now-previousRefresh>70&&presentationGaps.length<512)
                        presentationGaps.push([+now.toFixed(1),+(now-previousRefresh).toFixed(1),previousPhase,entering]);
                    previousRefresh=now;
                    previousPhase=entering;
                }
                if(pending&&mainGl.getQueryParameter(pending.query,mainGl.QUERY_RESULT_AVAILABLE)){
                    if(!mainGl.getParameter(ext.GPU_DISJOINT_EXT))
                        gpuTimes.push([pending.time,pending.phase,+((mainGl.getQueryParameter(pending.query,mainGl.QUERY_RESULT))/1e6).toFixed(3)]);
                    mainGl.deleteQuery(pending.query);pending=null;
                }
                let measuring=false;
                if(ext&&!pending&&now-lastQuery>1200&&!mainGl.getQuery(ext.TIME_ELAPSED_EXT,mainGl.CURRENT_QUERY)){
                    const query=mainGl.createQuery();
                    pending={query,time:+now.toFixed(1),phase:window.ramaFrameContext||'boot'};
                    mainGl.beginQuery(ext.TIME_ELAPSED_EXT,query);lastQuery=now;measuring=true;
                }
                try{cb(now);}finally{
                    if(measuring)mainGl.endQuery(ext.TIME_ELAPSED_EXT);
                    const elapsed=performance.now()-begin;
                    if(elapsed>42&&frames.length<350)frames.push([+begin.toFixed(1),+elapsed.toFixed(1),window.ramaFrameContext||'boot',entering]);
                }
            });
        };
        window.ramayanaGpuTrace={bucket,slow,frames,viewports,gpuTimes,programs,presentationGaps,longAnimations};
    });
};
