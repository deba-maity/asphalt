import assert from "node:assert/strict";
import {chromium} from "playwright";
import {createServer} from "vite";

const server=await createServer({logLevel:"error",server:{host:"127.0.0.1",port:0,hmr:false,watch:null}});
let browser;
try {
  await server.listen();
  browser=await chromium.launch({headless:true,args:["--mute-audio"]});
  const page=await browser.newPage();
  page.setDefaultTimeout(90000);
  const errors=[], fetched=new Set();
  page.on("request",request=>{
    const path=new URL(request.url()).pathname;
    if (request.resourceType()==="fetch" && path.includes("/engines/") && path.endsWith(".mp3")) fetched.add(path);
  });
  page.on("pageerror",error=>errors.push(error.message));
  await page.goto(server.resolvedUrls.local[0]);
  await page.waitForFunction(()=>window.__nightshift);
  await page.evaluate(()=>{
    const game=window.__nightshift.game;
    game.frame=()=>{};game.applyQuality("battery");game.reducedMotion=true;
  });
  for (const [action,id] of [["modes"],["choose-mode","time"],["choose-map","coast"],["start"]]) {
    await page.locator('[data-action="'+action+'"]'+(id?'[data-id="'+id+'"]':'')).first().click();
  }
  await page.waitForFunction(()=>window.__nightshift.game.audio.sources.length===3);
  const result=await page.evaluate(async()=>{
    const game=window.__nightshift.game,audio=game.audio;
    const {vehicles}=await import("/src/data.js");
    const {powertrain}=await import("/src/powertrain.js");
    const wait=ms=>new Promise(resolve=>setTimeout(resolve,ms));
    async function until(check,label) {
      const end=performance.now()+8000;
      while (!check() && performance.now()<end) await wait(25);
      if (!check()) throw Error(label);
    }
    if (!audio.active || audio.context.state!=="running") throw Error("Normal race entry did not unlock sound");
    const analyser=audio.context.createAnalyser();
    analyser.fftSize=2048;analyser.smoothingTimeConstant=0;
    audio.master.connect(analyser);
    const pcm=new Float32Array(analyser.fftSize), bands=new Float32Array(analyser.frequencyBinCount);
    async function capture(revs,load,speed,gravel=false) {
      audio.update(speed,false,{fraction:revs,load,rpm:revs*6700,pulses:3,gear:1},false,gravel);
      await wait(230);
      let rms=0, peak=0, center=0, power=0;
      const octaves=new Float64Array(10), slices=9;
      for(let n=0;n<slices;n++){
        analyser.getFloatTimeDomainData(pcm);analyser.getFloatFrequencyData(bands);
        for(const v of pcm){rms+=v*v;peak=Math.max(peak,Math.abs(v));}
        for(let i=1;i<bands.length;i++){
          const energy=10**(bands[i]/10), hz=i*audio.context.sampleRate/analyser.fftSize;
          power+=energy;center+=hz*energy;
          octaves[Math.min(9,Math.floor(Math.log2(i)))]+=energy;
        }
        await wait(43);
      }
      return {rms:Math.sqrt(rms/(pcm.length*slices)),peak,hz:Math.round(center/Math.max(power,1e-12)),spectrum:octaves.map(v=>v/Math.max(power,1e-12))};
    }
    const byBank=new Map();
    for (const spec of vehicles) {
      const voice=powertrain(spec);
      if (!byBank.has(voice.bank)) byBank.set(voice.bank,spec);
    }
    const recordings={};
    for (const [bank,spec] of byBank) {
      audio.start(spec);
      {
        await until(()=>audio.sources.length===3,"Missing three engine bands for "+bank);
        const duration=audio.sources[0].source.buffer.duration;
        if(duration<4.44 || duration>4.7 || audio.sources.some(({source})=>source.loopEnd<=source.loopStart)) throw Error(bank+" loop bounds");
      }
      const idle=await capture(.17,.05,0), full=await capture(.88,1,36);
      if (full.rms<.003 || full.peak>=1 || !Number.isFinite(full.hz)) throw Error("Silent or clipped "+bank);
      const change=idle.spectrum.reduce((sum,v,i)=>sum+Math.abs(v-full.spectrum[i]),0);
      if (!audio.voice.electric && (idle.rms<.002 || change<.07)) throw Error("No audible rev response for "+bank+JSON.stringify({idle:idle.rms,full:full.rms,change}));
      recordings[bank]={idleHz:idle.hz,fullHz:full.hz,fullRMS:+full.rms.toFixed(3),peak:+full.peak.toFixed(3)};
    }
    if (audio.recordings.size>2 || byBank.size!==10) throw Error("Incorrect audio cache or fleet coverage");
    audio.start(vehicles[0],true);
    await until(()=>audio.boostBuffer && audio.sources.length===3,"Nitro pressure and sports engine decoded");
    const gauge={fraction:.78,load:1,rpm:5960,top:254,pulses:4,gear:3};
    audio.update(31,true,gauge,false);
    const valve=audio.boostVoice.source;
    if(!valve.loop || valve.loopStart!==.55 || valve.loopEnd!==2.05 || valve.buffer.numberOfChannels!==2)
      throw Error("Nitro missing its stereo pressure sustain");
    for(let n=0;n<10;n++)audio.update(31,true,gauge,false);
    if(audio.boostVoice.source!==valve)throw Error("Holding boost restarted its attack");
    audio.update(31,false,gauge,false);
    const release=audio.boostVoice.source;
    if(release===valve || release.loop)throw Error("Releasing boost did not open the blow-off valve");
    await until(()=>audio.boostVoice===null,"Nitro release did not end");
    audio.update(31,false,{...gauge,gear:2},false);
    if(!audio.transients.size)throw Error("No recorded rev-matching on a downshift");
    const bank=valve.buffer,left=bank.getChannelData(0),right=bank.getChannelData(1);
    let width=0,energy=0;
    for(let i=Math.ceil(bank.sampleRate*.7);i<bank.sampleRate*1.7;i+=8){
      width+=(left[i]-right[i])**2;energy+=left[i]**2;
    }
    if(energy<1 || width/energy<.04)throw Error("Boost pressure bed is silent or mono");
    audio.rotorLevel(1);
    audio.loopLevel("siren",.4,.98,.6);
    await until(()=>audio.loops.get("rotor")?.source && audio.loops.get("siren")?.source,"Missing decoded pursuit audio");
    await wait(160);
    if(audio.loops.get("rotor").gain.gain.value<.15)throw Error("The chase rotor stayed silent");
    for(const surface of ["skid","gravel"]) {
      audio.update(26,false,{fraction:.57,load:.55,rpm:3400,pulses:2,gear:3},true,surface==="gravel",.26);
      await until(()=>audio.loops.get(surface)?.source,"No tyre contact recording for "+surface);
    }
    audio.tunnelLevel(1);await wait(220);
    if(audio.tunnelSend.gain.value<.15)throw Error("Enclosed concrete produced no return");
    audio.tunnelLevel(0);await wait(450);
    if(audio.tunnelSend.gain.value>.008)throw Error("Tunnel echo survived the exit");
    game.togglePause();
    await until(()=>audio.context.state==="suspended","Pause left audio running");
    game.togglePause();
    await until(()=>audio.context.state==="running","Resume left audio stopped");
    game.stop();await until(()=>audio.context.state==="suspended","Garage left audio running");
    if(audio.sources.length || audio.loops.size || audio.active) throw Error("A previous powertrain survived exit");
    return {vehicles:vehicles.length,recordings};
  });
  assert.equal(fetched.size,10);
  assert.deepEqual(errors,[]);
  console.log("SOUND CONTRACTS PASS",JSON.stringify(result));
} finally {await browser?.close();await server.close();}
