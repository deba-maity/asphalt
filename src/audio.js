import { storage } from "./storage.js";
import { powertrain, revMix } from "./powertrain.js";
import {Tachometer} from "./tachometer.js";

const clamp = (value, low, high) => Math.max(low, Math.min(high, value));
const bankURLs = import.meta.glob("./engines/*.mp3", {eager:true,query:"?url",import:"default"});
const loopURLs = {
  rotor:new URL("./cinematic/patrol-rotor.mp3",import.meta.url).href,
  siren:new URL("./cinematic/patrol-siren.mp3",import.meta.url).href,
  gravel:new URL("./cinematic/loose-stones.mp3",import.meta.url).href,
  skid:new URL("./cinematic/tarmac-slide.mp3",import.meta.url).href,
};
const bandSeconds = 1.5;
const anchors = [.17,.49,.84];
const boostURL = new URL("./cinematic/nitro-pressure.mp3", import.meta.url).href;

function gain(context, value, output) {
  const node = context.createGain();
  node.gain.value = value;
  node.connect(output);
  return node;
}

export class AudioEngine {
  constructor() {
    this.enabled = storage.getItem("nightshift-audio") !== "false";
    this.muted = false;
    this.active = false;
    this.context = null;
    this.voice = null;
    this.recordings = new Map();
    this.sources = [];
    this.loops = new Map();
    this.loopBuffers = new Map();
    this.levels = new Float32Array(3);
    this.revision = 0;
  }

  open() {
    if (this.context) return true;
    const Context = window.AudioContext || window.webkitAudioContext;
    if (!Context) return false;
    try { this.context = new Context(); } catch { return false; }
    const ctx = this.context;
    const limiter = ctx.createDynamicsCompressor();
    limiter.threshold.value = -8;
    limiter.knee.value = 10;
    limiter.ratio.value = 5;
    limiter.connect(ctx.destination);
    this.master = gain(ctx, .70, limiter);
    this.intake = ctx.createBiquadFilter();
    this.intake.type = "lowpass";
    this.intake.Q.value = .53;
    this.intake.connect(this.master);
    this.exhaust = gain(ctx, .01, this.intake);

    this.motor = ctx.createOscillator();
    this.motorGain = gain(ctx, 0, this.intake);
    this.motor.connect(this.motorGain);
    this.motor.start();
    this.motorWaves = new Map();

    this.noise = ctx.createBuffer(1, ctx.sampleRate, ctx.sampleRate);
    const pcm = this.noise.getChannelData(0);
    let seed = 7943;
    for (let i=0; i<pcm.length; i++) {
      seed = (seed * 16807) % 2147483647;
      pcm[i] = seed / 1073741823.5 - 1;
    }
    const hiss = ctx.createBufferSource();
    hiss.buffer = this.noise;
    hiss.loop = true;
    this.air = ctx.createBiquadFilter();
    this.air.type = "bandpass";
    this.air.Q.value = .7;
    this.airGain = gain(ctx, 0, this.master);
    hiss.connect(this.air).connect(this.airGain);
    hiss.start();
    return true;
  }

  unlock() {
    // iOS may release the activation before the district or starting film is ready.
    if (!this.enabled || (navigator.userActivation && !navigator.userActivation.isActive) || !this.open())return;
    const ctx=this.context;
    ctx.resume().then(()=>{
      if (!this.active)this.setMuted(this.muted);
    }).catch(()=>{});
  }

  audition(spec,onEnd) {
    if(this.active || !this.enabled || !this.open())return null;
    this.start(spec);
    const revision=this.revision, tach=new Tachometer(spec);
    let frame=0,previous=null,elapsed=0,closed=false;
    const finish=()=>{
      if(closed)return;closed=true;cancelAnimationFrame(frame);
      document.removeEventListener("visibilitychange",visibility);
      if(this.revision===revision)this.stop();
      onEnd();
    };
    const visibility=()=>{if(document.hidden)finish();};
    const tick=stamp=>{
      if(this.revision!==revision || !this.enabled || document.hidden){finish();return;}
      const dt=previous===null?0:Math.max(0,Math.min((stamp-previous)/1000,.12));
      previous=stamp;elapsed+=dt;
      // A short pull through the first three gears followed by a throttle lift.
      const kmh=spec.maxSpeed*(.095+.47*Math.min(1,elapsed/2.1)-.07*Math.max(0,elapsed-2.1));
      const speed=kmh/5.7, gas=elapsed<2.1?1:0;
      tach.update(speed,gas,false,dt);this.update(speed,false,tach,false);
      if(elapsed>=2.85){finish();return;}
      frame=requestAnimationFrame(tick);
    };
    document.addEventListener("visibilitychange",visibility);frame=requestAnimationFrame(tick);return finish;
  }

  start(spec, pursuit = false) {
    this.stopVoice();
    this.pursuit = pursuit;
    this.voice = powertrain(spec);
    this.active = true;
    this.lastGear = 1;
    this.lastLoad = 0;
    this.overrunAt=0;this.cutUntil=0;
    this.setMuted(false);
  }

  tuneMotor() {
    const voice=this.voice;
    if (!voice || this.tunedBank===voice.bank) return;
    const key=voice.bank;
    let wave=this.motorWaves.get(key);
    if (!wave) {
      // The source exhaust supplies texture. These low-order pressure harmonics
      // follow the crank even between the three recorded RPM bands.
      const harmonics = voice.electric ? [1,.17,.32,.03,.05] :
        key==="eight" || key==="diesel" ? [1,.50,.24,.40,.12,.13,.08] :
        key==="exotic" || key==="gt" ? [1,.41,.51,.21,.28,.14,.12,.07] : [1,.31,.34,.21,.17,.10];
      const imag=Float32Array.from([0,...harmonics]);
      wave=this.context.createPeriodicWave(new Float32Array(imag.length),imag);
      this.motorWaves.set(key,wave);
    }
    this.motor.setPeriodicWave(wave);this.tunedBank=key;
  }

  warmBoost() {
    if (this.boostBuffer || this.boostRequest) return;
    this.boostRequest=fetch(boostURL).then(response=>{
      if (!response.ok) throw Error("Boost audio unavailable");
      return response.arrayBuffer();
    }).then(data=>this.context.decodeAudioData(data)).then(buffer=>{
      this.boostBuffer=buffer;
      if(this.boostHeld && this.active && !this.muted && this.enabled)this.playBoost(false);
    }).catch(()=>{}).finally(()=>{this.boostRequest=null;});
  }

  playBoost(release) {
    const ctx=this.context, now=ctx.currentTime;
    if (this.boostVoice) {
      const old=this.boostVoice;
      old.level.gain.cancelScheduledValues(now);
      old.level.gain.setTargetAtTime(0,now,.012);old.source.stop(now+.05);
      this.boostVoice=null;
    }
    if (!this.boostBuffer) return;
    const source=ctx.createBufferSource(), level=gain(ctx,release ? .38 : .52,this.master);
    source.buffer=this.boostBuffer;source.connect(level);
    if(!release){source.loop=true;source.loopStart=.55;source.loopEnd=2.05;}
    const voice={source,level};this.boostVoice=voice;
    source.onended=()=>{
      source.disconnect();level.disconnect();if(this.boostVoice===voice)this.boostVoice=null;
    };
    source.start(now,release?2.05:0);
  }

  async loadVoice() {
    const voice = this.voice;
    if (!voice || this.loading || this.sources.length) return;
    const revision = this.revision, ctx = this.context;
    this.loading = true;
    try {
      let buffer = this.recordings.get(voice.bank);
      if (!buffer) {
        const url = bankURLs["./engines/" + voice.bank + ".mp3"];
        const response = await fetch(url);
        if (!response.ok) throw new Error("Engine audio unavailable");
        buffer = await ctx.decodeAudioData(await response.arrayBuffer());
        if (revision !== this.revision) return;
        if (this.recordings.size >= 2) this.recordings.delete(this.recordings.keys().next().value);
        this.recordings.set(voice.bank,buffer);
      }
      if (revision !== this.revision || !this.active) return;
      for (let i=0; i<3; i++) {
        const source = ctx.createBufferSource();
        const volume = gain(ctx,0,this.exhaust);
        source.buffer = buffer;
        source.loop = true;
        source.loopStart = i*bandSeconds;
        source.loopEnd = Math.min(buffer.duration,(i+1)*bandSeconds);
        source.connect(volume);
        source.start(0,source.loopStart);
        this.sources.push({source,volume});
      }
    } catch {
      // Keep the rev-matched motor and road sound available during a failed fetch.
    } finally {
      if (revision === this.revision) this.loading = false;
    }
  }

  async attachLoop(key, track) {
    const ctx=this.context;
    try {
      if (!this.loopBuffers.has(key)) {
        const request = fetch(loopURLs[key]).then(response => {
          if (!response.ok) throw Error("Unavailable driving sound " + key);
          return response.arrayBuffer();
        }).then(bytes => ctx.decodeAudioData(bytes)).catch(error => {
          this.loopBuffers.delete(key); throw error;
        });
        this.loopBuffers.set(key,request);
      }
      const buffer=await this.loopBuffers.get(key);
      if (this.loops.get(key)!==track) return;
      track.source=ctx.createBufferSource();
      track.source.buffer=buffer;
      track.source.loop=true;
      track.source.playbackRate.value=track.pitch;
      track.gain=ctx.createGain();track.gain.gain.value=0;
      track.source.connect(track.gain);
      if (ctx.createStereoPanner && (key==="siren" || key==="rotor")) {
        track.pan=ctx.createStereoPanner();track.pan.pan.value=track.side;
        track.gain.connect(track.pan).connect(this.master);
      } else track.gain.connect(this.master);
      track.gain.gain.setTargetAtTime(track.level,ctx.currentTime,.07);
      track.source.start();
    } catch {
      // A failed ambience fetch is retried on the next run.
    }
  }

  loopLevel(key, level, pitch=1, side=0) {
    if (!this.active || !this.enabled || this.muted || !this.context) return;
    let track=this.loops.get(key);
    if (!track) {
      if (level<=.005) return;
      track={level,pitch,side};
      this.loops.set(key,track);
      this.attachLoop(key,track);
      return;
    }
    const now=this.context.currentTime;
    if (Math.abs(level-track.level)>.003 || (level===0 && track.level!==0)) {
      track.level=level;
      track.gain?.gain.setTargetAtTime(level,now,.07);
    }
    if (Math.abs(pitch-track.pitch)>.005) {
      track.pitch=pitch;
      track.source?.playbackRate.setTargetAtTime(pitch,now,.07);
    }
    if (Math.abs(side-track.side)>.025) {
      track.side=side;
      track.pan?.pan.setTargetAtTime(side,now,.13);
    }
  }

  rotorLevel(amount, pitch=1, side=0) {
    if (this.pursuit) this.loopLevel("rotor",clamp(amount,0,1)*.58,pitch,side);
  }

  tunnelLevel(depth) {
    const ctx=this.context;
    if(!this.tunnelSend){
      if(depth<=0)return;
      const send=ctx.createGain(),echo=ctx.createDelay(.12),rolloff=ctx.createBiquadFilter();
      send.gain.value=0;echo.delayTime.value=.051;
      rolloff.type="lowpass";rolloff.frequency.value=1850;rolloff.Q.value=.64;
      this.intake.connect(send);this.airGain.connect(send);
      send.connect(echo).connect(rolloff).connect(this.master);
      const reflected=ctx.createGain();reflected.gain.value=.27;
      rolloff.connect(reflected).connect(echo);
      this.tunnelSend=send;
    }
    if(Math.abs(depth-(this.tunnelDepth||0))>.035 || (depth===0 && this.tunnelDepth)) {
      this.tunnelDepth=depth;
      this.tunnelSend.gain.setTargetAtTime(depth*.36,ctx.currentTime,.08);
    }
  }

  update(speed, boost, gauge, drifting, gravel = false, slip = 0, tunnel = 0, nitroPressure = Number(!!boost)) {
    if (!this.context || !this.active || !this.enabled || this.muted || !this.voice) return;
    const now = this.context.currentTime;
    const revs = gauge.fraction, load = gauge.load;
    const {electric,pitch,brightness} = this.voice;
    this.tunnelLevel(tunnel);
    const road = clamp(Math.abs(speed)*5.7/(gauge.top || 285),0,1);
    if(!electric){
      if(gauge.gear>this.lastGear && this.lastLoad>.42){
        this.cutUntil=now+.069;
        this.exhaustTransient(gauge,"shift");
      }else if(gauge.gear<this.lastGear && road>.12){
        this.exhaustTransient(gauge,"blip");
      }else if(load<.12 && this.lastLoad>.63 && revs>.57 && now>=this.overrunAt){
        this.exhaustTransient(gauge,"lift");this.overrunAt=now+.95;
      }
    }
    this.intake.frequency.setTargetAtTime((850+2650*revs+5900*load)*brightness,now,.045);
    const recordedLevel = electric ? road*(.39+.36*load) : (.29+.34*load+.21*revs)*(now<this.cutUntil?.45:1);
    this.exhaust.gain.setTargetAtTime(recordedLevel,now,.035);
    revMix(revs,load,this.levels);
    for (let i=0; i<this.sources.length; i++) {
      const {source,volume} = this.sources[i];
      source.playbackRate.setTargetAtTime(pitch*clamp(Math.pow(revs/anchors[i],.90),.55,2.15), now,.025);
      volume.gain.setTargetAtTime(this.levels[i],now,.046);
    }
    const motorFrequency = electric ? 73+road*910+load*27 : clamp(gauge.rpm/60*this.voice.pulses,26,1100);
    this.motor.frequency.setTargetAtTime(motorFrequency,now,.028);
    this.motorGain.gain.setTargetAtTime(electric ? road*(.023+.055*load) :
      (this.sources.length ? .021+.065*load : .052+.095*load),now,.035);
    this.air.frequency.setTargetAtTime(gravel ? 1380 : drifting ? 1880 : 450+road*650,now,.055);
    this.air.Q.setTargetAtTime(drifting && !gravel ? 3.7 : .64,now,.06);
    this.loopLevel("gravel",gravel ? road*(.16+.24*road) : 0,.72+road*.62);
    this.loopLevel("skid",drifting && !gravel ? (.09+.25*road)*clamp(Math.abs(slip)*4,.22,1) : 0,.83+.39*road);
    const tyre = road*road*(gravel ? .10 : .055);
    this.airGain.gain.setTargetAtTime(tyre+(drifting ? .09 : 0),now,.055);
    if(boost && this.boostVoice && this.boostHeld){
      this.boostVoice.source.playbackRate.setTargetAtTime(.86+.25*nitroPressure,this.context.currentTime,.075);
      this.boostVoice.level.gain.setTargetAtTime(.22+.34*nitroPressure,this.context.currentTime,.08);
    }
    if (!!boost!==!!this.boostHeld) {
      this.boostHeld=!!boost;
      if(!this.boostBuffer && boost)this.warmBoost();
      this.playBoost(!boost);
    }
    this.lastGear = gauge.gear;
    this.lastLoad = load;
  }

  exhaustTransient(gauge,kind) {
    const buffer=this.sources[1]?.source.buffer;
    if(!buffer)return;
    const ctx=this.context,now=ctx.currentTime,blip=kind==="blip",lift=kind==="lift";
    const seconds=blip?.21:lift?.13:.083;
    const source=ctx.createBufferSource(), filter=ctx.createBiquadFilter();
    source.buffer=buffer;filter.type="lowpass";filter.Q.value=.69;
    filter.frequency.setValueAtTime(blip?4250:lift?1300:1800,now);
    filter.frequency.exponentialRampToValueAtTime(blip?1950:520,now+seconds);
    const rate=this.voice.pitch*clamp(gauge.fraction/.55,.65,1.78);
    source.playbackRate.setValueAtTime(rate*(blip?.82:1.08),now);
    source.playbackRate.exponentialRampToValueAtTime(rate*(blip?1.27:.70),now+seconds*.65);
    const level=gain(ctx,.0001,this.master);
    level.gain.exponentialRampToValueAtTime(blip?.36:lift?.15:.30,now+(blip?.035:.009));
    level.gain.exponentialRampToValueAtTime(.0001,now+seconds);
    source.connect(filter).connect(level);
    // A real piece of the loaded exhaust, starting on a different pulse at
    // each shift. No second download or looping gear-change effect.
    source.onended=()=>{source.disconnect();filter.disconnect();level.disconnect();this.transients?.delete(source);};
    this.transients??=new Set();this.transients.add(source);
    source.start(now,bandSeconds+.14+(gauge.gear%4)*.19);source.stop(now+seconds+.005);
  }

  burst(frequency, seconds, level, side=0) {
    if (!this.active || !this.enabled || this.muted || !this.context) return;
    const ctx=this.context, now=ctx.currentTime, sound=ctx.createBufferSource();
    sound.buffer=this.noise;
    const filter=ctx.createBiquadFilter();
    filter.type="bandpass";
    filter.frequency.setValueAtTime(frequency,now);
    filter.frequency.exponentialRampToValueAtTime(frequency*.45,now+seconds);
    const pan=side && ctx.createStereoPanner?ctx.createStereoPanner():null;
    if(pan){pan.pan.value=side;pan.connect(this.master);}
    const volume=gain(ctx,.0001,pan || this.master);
    volume.gain.exponentialRampToValueAtTime(level,now+.008);
    volume.gain.exponentialRampToValueAtTime(.0001,now+seconds);
    sound.connect(filter).connect(volume);
    sound.onended=()=>{sound.disconnect();filter.disconnect();volume.disconnect();pan?.disconnect();};
    sound.start(now);
    sound.stop(now+seconds);
  }

  blip(freq = 150, duration = .08) {
    if (!this.active || !this.enabled || this.muted || !this.context) return;
    const ctx=this.context, now=ctx.currentTime, note=ctx.createOscillator();
    const level=gain(ctx,.045,this.master);
    note.type="triangle";
    note.frequency.setValueAtTime(freq,now);
    note.frequency.exponentialRampToValueAtTime(freq*.73,now+duration);
    level.gain.exponentialRampToValueAtTime(.0001,now+duration);
    note.connect(level);
    note.onended=()=>{note.disconnect();level.disconnect();};
    note.start(now);
    note.stop(now+duration);
  }

  stopVoice() {
    this.boostHeld=false;
    if(this.boostVoice){this.boostVoice.source.stop();this.boostVoice=null;}
    for(const source of this.transients || [])source.stop();
    if(this.tunnelSend){this.tunnelSend.gain.setTargetAtTime(0,this.context.currentTime,.01);this.tunnelDepth=0;}
    this.revision++;
    this.loading = false;
    for (const {source,volume} of this.sources) {
      source.stop();
      source.disconnect();
      volume.disconnect();
    }
    this.sources.length = 0;
    for (const track of this.loops.values()) {
      track.source?.stop();track.source?.disconnect();track.gain?.disconnect();track.pan?.disconnect();
    }
    this.loops.clear();
  }

  setEnabled(enabled) {
    this.enabled = enabled;
    storage.setItem("nightshift-audio", enabled);
    this.setMuted(this.muted);
  }

  setMuted(muted) {
    this.muted = muted;
    const running = this.active && this.enabled && !muted;
    if (running && !this.open()) return;
    const ctx = this.context;
    if (!ctx || ctx.state === "closed") return;
    clearTimeout(this.suspendTimer);
    this.master.gain.setTargetAtTime(running ? .70 : 0,ctx.currentTime,running ? .025 : .008);
    if (running) {
      ctx.resume().catch(()=>{});
      this.tuneMotor();this.warmBoost();
      this.loadVoice();
    } else {
      // Give the master fade two audio quanta before freezing the graph.
      this.suspendTimer=setTimeout(()=>ctx.suspend().catch(()=>{}),40);
    }
  }

  stop() {
    this.active = false;
    this.stopVoice();
    this.setMuted(this.muted);
  }
}
