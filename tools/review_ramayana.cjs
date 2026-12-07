// Offscreen QA uses Chromium's dedicated headless shell. The server binds to loopback.
const fs = require('node:fs');
const path = require('node:path');
const http = require('node:http');
const { chromium } = require('./qa/node_modules/playwright');
const root = path.resolve(__dirname, '..');
const opts = process.argv.slice(2);
const original = opts.includes('--original');
const originalLow = original && opts.includes('--lower-power');
const titleOnly=opts.includes('--title-only');
const observeExit=opts.includes('--observe-exit');
const roadReview = opts.includes('--road-rama') ? require('./mithila/river/review_road.cjs') : null;
const timed = opts.includes('--timed') || original || titleOnly || Boolean(roadReview);
const inputTest=opts.includes('--external-input') || Boolean(roadReview);
const touchTest=inputTest&&opts.includes('--touch');
const sizeArg=opts.find(value=>value.startsWith('--viewport='));
const size=sizeArg?.match(/^--viewport=(\d{2,4})x(\d{2,4})$/);
if(sizeArg&&(!size||+size[1]<240||+size[2]<180||+size[1]>4096||+size[2]>2160))throw new Error('Invalid review viewport');
const viewport=size?{width:+size[1],height:+size[2]}:(touchTest?{width:915,height:412}:{width:1280,height:720});
const motionStudy=opts.includes('--study-motion');
const seconds = Number(opts.find(v=>v.startsWith('--seconds='))?.split('=')[1] || 60);
const roadConfig = roadReview ? roadReview.options(opts,seconds) : null;
const thermalCeiling=Number(opts.find(v=>v.startsWith('--thermal-ceiling='))?.split('=')[1]||0);
const webBuild = opts.find(arg => arg.startsWith('--web-build='))?.slice('--web-build='.length) || 'ramayana-web';
if (!/^[a-z0-9-]+$/i.test(webBuild)) throw new Error('Invalid Web build directory');
const dir = original ? path.join(root,'exports','ramayana-evidence','original-web') : path.join(root, 'exports', webBuild);
const label = opts.find(v => v.startsWith('--label='))?.split('=')[1] || 'review';
if (!/^[a-z0-9-]+$/i.test(label)) throw new Error('Invalid review label');
const output = path.join(root, 'exports', 'ramayana-evidence', label);
fs.mkdirSync(output, { recursive: true });
const cache = path.join(process.env.LOCALAPPDATA, 'ms-playwright');
const shells = fs.readdirSync(cache).filter(k => k.startsWith('chromium_headless_shell-')).sort().reverse();
const shell = shells.map(k => path.join(cache, k, 'chrome-headless-shell-win64', 'chrome-headless-shell.exe')).find(fs.existsSync);
if (!shell) throw new Error('Dedicated chromium headless shell missing');
const args = titleOnly?['--','--measure-title']:originalLow ? ['--','--lower-power','--benchmark'] :
    original ? ['--','--test-endurance','--benchmark','--endurance-seconds='+seconds] :
    ['--', inputTest?'--external-input':(timed?'--soak':'--verify'), ...(timed||inputTest||motionStudy?[]:['--capture']), '--label='+label, ...opts.filter(k=>!k.startsWith('--label='))];
const mime = {'.js':'text/javascript','.pck':'application/octet-stream','.wasm':'application/wasm','.html':'text/html','.png':'image/png'};
const crypto=require('node:crypto');
const packDigest=crypto.createHash('sha256').update(fs.readFileSync(path.join(dir,'index.pck'))).digest('hex');
const server = http.createServer((req,res) => {
    const pathname = new URL(req.url, 'http://localhost').pathname;
    const file = path.join(dir,path.basename(pathname) || 'index.html');
    if (!fs.existsSync(file)) { res.writeHead(404).end(); return; }
    res.setHeader('Content-Type',mime[path.extname(file)] || 'application/octet-stream');
    res.setHeader('Cross-Origin-Opener-Policy','same-origin');
    res.setHeader('Cross-Origin-Embedder-Policy','require-corp');
    if (file.endsWith('.html')) {
        let html = fs.readFileSync(file,'utf8').replace('"args":[]','"args":'+JSON.stringify(args));
        if (observeExit) {
            const constructor = 'new Engine(GODOT_CONFIG)';
            if (!html.includes(constructor)) {
                res.writeHead(500);
                res.end('The export did not expose its engine configuration.');
                return;
            }
            html = html.replace(constructor,
                "new Engine({...GODOT_CONFIG, onExit: code => console.log('MITHILA_ENGINE_EXIT ' + code)})");
        }
        res.end(html);
    } else fs.createReadStream(file).pipe(res);
});
(async()=>{
    await new Promise(resolve => server.listen(0,'127.0.0.1',resolve));
    let browser, sampler, interval, stopCpu;
    const logs=[], errors=[], legacyInputWarnings=[], pending = new Set(), samples=[], diagnostic=[];
    let gameReport, titleAfterLaunch=null, firstPresented=null, launch = performance.now();
    try {
        const shellArgs=['--mute-audio','--autoplay-policy=no-user-gesture-required','--enable-webgl','--use-angle=d3d11','--enable-gpu','--disable-software-rasterizer'];
        // A single compiler worker limits cold WebAssembly startup contention on a shared laptop.
        // Tier-up stays enabled and the game still runs on the physical graphics adapter.
        if(opts.includes('--single-compiler'))shellArgs.push('--js-flags=--wasm-num-compilation-tasks=1');
        browser=await chromium.launch({executablePath:shell,headless:true,args:shellArgs});
        const page=await browser.newPage({viewport,deviceScaleFactor:1,hasTouch:touchTest,isMobile:touchTest});
        if (roadReview) await roadReview.observe(page);
        if(motionStudy)await require('./record_ramayana_motion.cjs')(page,output);
        if(opts.includes('--trace-cpu')||opts.includes('--trace-gpu'))await page.addInitScript(()=>{
            let phase='boot';
            const marks=[[performance.now(),phase]];
            Object.defineProperty(window,'ramaFrameContext',{
                configurable:true,get:()=>phase,
                set(value){
                    if(value!==phase&&marks.length<8192)marks.push([+performance.now().toFixed(1),value]);
                    phase=value;
                }
            });
            window.chapterCpuMarks=marks;
        });
        if(opts.includes('--trace-cpu'))stopCpu=await require('./profile_chapter_cpu.cjs')(page);
        if(opts.includes('--trace-gpu'))await require('./trace_ramayana_web.cjs')(page);
        if(opts.includes('--diagnose')) await page.addInitScript(()=>{
            const counts={};
            const watch=(proto,key,step,bucket=key)=>{
                const impl=proto?.[key];
                if(typeof impl!=='function')return;
                counts[bucket]=0;
                proto[key]=function(...args){ counts[bucket]+=step(args);return impl.apply(this,args); };
            };
            for(const object of ['Texture','Buffer','Framebuffer','VertexArray','Program','Shader','Renderbuffer']){
                for(const action of ['create','delete'])watch(WebGL2RenderingContext.prototype,action+object,()=>1);
            }
            watch(BaseAudioContext.prototype,'createBuffer',args=>args[0]*args[1]*4,'audio_pcm_bytes');
            window.ramayanaDriverCounters=counts;
        });
        if(timed) {
            const session=await browser.newBrowserCDPSession();
            const spawn=require('node:child_process').spawn;
            sampler=spawn('python',['-u',path.join(root,'tools/sample_ramayana_browser.py')],{windowsHide:true,stdio:['pipe','pipe','ignore']});
            let hotSamples=0;
            require('node:readline').createInterface({input:sampler.stdout}).on('line',line=>{
                try {
                    const record={seconds:(performance.now()-launch)/1000,...JSON.parse(line)};
                    samples.push(record);
                    hotSamples=thermalCeiling && record.platform?.zone_celsius>=thermalCeiling ? hotSamples+1 : 0;
                    if(hotSamples===4){
                        errors.push('Thermal stop at '+record.platform.zone_celsius+' C after four consecutive samples at or above '+thermalCeiling+' C');
                        finish('RAMAYANA_RESULT {"ok":false,"thermal_stop":true}');
                    }
                } catch {}
            });
            interval=setInterval(async()=>{
                try {
                    const data=await session.send('SystemInfo.getProcessInfo');
                    sampler.stdin.write(JSON.stringify(data.processInfo.map(p=>({id:p.id,type:p.type})))+'\n');
                    if(opts.includes('--diagnose') && samples.length%5===0){
                        const event=await page.evaluate(()=>({objects:{...window.ramayanaDriverCounters},js_heap:performance.memory?.usedJSHeapSize}));
                        diagnostic.push({seconds:(performance.now()-launch)/1000,...event});
                    }
                } catch {}
            },1000);
        }
        let finish, reportExit;
        let engineExitCode = null;
        const engineExited = new Promise(resolve => { reportExit = resolve; });
        const result=new Promise(resolve=>finish=resolve);
        if(titleOnly||original){
            await page.exposeFunction('ramayanaObservedPresentation',()=>{firstPresented??=(performance.now()-launch)/1000;});
            await page.addInitScript(()=>{
                for(const name of ['ashen-vow-ready','ramayana-presented'])
                    window.addEventListener(name,()=>requestAnimationFrame(()=>window.ramayanaObservedPresentation()),{once:true});
            });
        }
        page.on('pageerror', err=>{
            if(original && err.message.includes('user gesture is required to request Pointer Lock')) legacyInputWarnings.push(err.message);
            else errors.push(err.message);
        });
        page.on('console', msg=>{
            const s=msg.text();
            logs.push(s);
            if (observeExit && s.startsWith('MITHILA_ENGINE_EXIT ')) {
                engineExitCode = Number(s.slice('MITHILA_ENGINE_EXIT '.length));
                reportExit();
            }
            if (titleAfterLaunch===null && s.includes('RAMAYANA_TITLE_READY')) titleAfterLaunch=(performance.now()-launch)/1000;
            if (s.includes('SCRIPT ERROR') || /ERROR: /.test(s)) errors.push(s);
            if (s.includes('RAMAYANA_RESULT')) finish(s);
        });
        await page.exposeFunction('ramayanaReport',report=>{
            gameReport=report;
            if(original){
                const active=report.samples?.filter(s=>s.ui==='play'&&s.active_enemies>0).length||0;
                const correctPreset=!originalLow||(report.settings?.fps_cap===30&&report.settings?.render_height===540&&report.settings?.shadows===false&&active>=10);
                finish('RAMAYANA_RESULT '+JSON.stringify({ok:report.frame_intervals?.samples>0&&correctPreset,seconds:report.wall_seconds,active_combat_samples:active}));
            }
        });
        await page.exposeFunction('ramayanaCapture', id=>{
            if (!/^[a-z0-9-]+$/i.test(id)) return;
            const job=(async()=>{
                await page.evaluate(()=>new Promise(resolve=>requestAnimationFrame(()=>requestAnimationFrame(resolve))));
                await page.screenshot({path:path.join(output,id+'.png'),timeout:15000});
                await page.evaluate(key=>{ (window.ramayanaCaptured ||= {})[key]=true; },id);
            })().catch(e=>errors.push('Screenshot '+id+': '+e.message)).finally(()=>pending.delete(job));
            pending.add(job);
        });
        await page.goto('http://127.0.0.1:'+server.address().port+'/index.html',{waitUntil:'domcontentloaded'});
        if(titleOnly){
            (async()=>{
                await page.waitForTimeout(seconds*1000);
                await page.screenshot({path:path.join(output,'cold-title.png')});
                finish('RAMAYANA_RESULT '+JSON.stringify({ok:firstPresented!==null,source:'idle title'}));
            })().catch(err=>{errors.push(err.message);finish('RAMAYANA_RESULT {"ok":false}');});
        }
        if(originalLow&&!titleOnly){
            // The old test fixture bypasses saved/display presets, so enter the duel from its normal menu.
            (async()=>{
                const boot=performance.now();
                while(firstPresented===null&&performance.now()-boot<90000)await page.waitForTimeout(100);
                if(firstPresented===null)throw new Error('Original title did not present');
                await page.keyboard.press('ArrowDown');
                await page.keyboard.press('Enter');
                await page.waitForTimeout(1200);
                await page.keyboard.press('q');
                const until=performance.now()+seconds*1000;
                let step=0;
                while(performance.now()<until){
                    const side=step%2?'a':'d';
                    await page.keyboard.down('w');
                    await page.keyboard.down(side);
                    await page.waitForTimeout(420);
                    await page.keyboard.up(side);
                    await page.keyboard.up('w');
                    await page.mouse.click(630,352);
                    await page.waitForTimeout(450);
                    await page.mouse.click(630,352);
                    await page.keyboard.down('Control');
                    await page.waitForTimeout(690);
                    await page.keyboard.up('Control');
                    if(++step%4===0)await page.keyboard.press('Enter');
                    await page.waitForTimeout(240);
                }
                await page.keyboard.press('F8');
            })().catch(err=>{errors.push(err.message);finish('RAMAYANA_RESULT {"ok":false}');});
        }
        if(inputTest)require('./input_ramayana.cjs')(page,touchTest,output,opts.includes('--full-input'),opts.includes('--hunt-input'),opts.includes('--mithila-input'),opts.includes('--mithila-showcase'),roadConfig ? {...roadConfig,platform:samples,launch} : null).then(finish).catch(async err=>{
            errors.push(err.message);
            await page.screenshot({path:path.join(output,'failed-input.png')}).catch(()=>{});
            finish('RAMAYANA_RESULT '+JSON.stringify({ok:false,source:'external input'}));
        });
        let timeout;
        // A timed run finishes its current journey, including the final spoken line.
        const finishAllowance=opts.includes('--real-story')?480:160;
        const timer = new Promise(resolve=>{ timeout=setTimeout(()=>resolve('timeout'),Math.max(240000,(seconds+finishAllowance)*1000)); });
        const finished = await Promise.race([result,timer]);
        clearTimeout(timeout);
        if (observeExit && finished !== 'timeout') {
            let exitTimeout;
            await Promise.race([engineExited, new Promise(resolve => { exitTimeout = setTimeout(resolve, 10000); })]);
            clearTimeout(exitTimeout);
            if (engineExitCode !== 0) errors.push('Engine exit code: '+engineExitCode);
        }
        if(motionStudy)await page.evaluate(()=>window.finishRamayanaMotion());
        await Promise.allSettled([...pending]);
        if (finished==='timeout') {
            await page.screenshot({path:path.join(output,'last-frame.png')});
            errors.push('Timed out before campaign result');
        }
        const adapter=await page.evaluate(()=>{
            const canvas=document.createElement('canvas');
            const gl=canvas.getContext('webgl2');
            const info=gl?.getExtension('WEBGL_debug_renderer_info');
            return info?gl.getParameter(info.UNMASKED_RENDERER_WEBGL):null;
        });
        const summary={headless_shell:shell,adapter,pack_sha256:packDigest,launch_to_title_seconds:titleAfterLaunch,launch_to_first_presented_seconds:firstPresented,result:finished,errors,legacyInputWarnings,
            wasm_compiler_threads:opts.includes('--single-compiler')?1:'browser default',
            peak_browser_working_set_mib:samples.length?Math.max(...samples.map(s=>s.working_set_bytes))/1048576:null,
            elapsed_seconds:(performance.now()-launch)/1000};
        if (observeExit) summary.engine_exit_code = engineExitCode;
        if(opts.includes('--trace-gpu')){
            const gpuTrace=await page.evaluate(()=>({...window.ramayanaGpuTrace,transitions:window.chapterCpuMarks}));
            fs.writeFileSync(path.join(output,'gpu-trace.json'),JSON.stringify(gpuTrace));
        }
        if(stopCpu)fs.writeFileSync(path.join(output,'cpu-profile.json'),JSON.stringify(await stopCpu()));
        if(gameReport) fs.writeFileSync(path.join(output,'game.json'),JSON.stringify(gameReport,null,2));
        if(diagnostic.length) fs.writeFileSync(path.join(output,'driver.json'),JSON.stringify(diagnostic));
        if(samples.length) fs.writeFileSync(path.join(output,'processes.json'),JSON.stringify(samples));
        fs.writeFileSync(path.join(output,'browser.json'),JSON.stringify(summary,null,2));
        console.log(JSON.stringify(summary));
        if (errors.length || !finished.includes('"ok":true')) process.exitCode=1;
    } finally {
        if(interval) clearInterval(interval);
        if(sampler) sampler.stdin.end();
        fs.writeFileSync(path.join(output,'browser.log'),logs.join('\n'));
        if (browser) await browser.close();
        await new Promise(resolve=>server.close(resolve));
    }
})().catch(e=>{console.error(e);process.exitCode=1;server.close();});
