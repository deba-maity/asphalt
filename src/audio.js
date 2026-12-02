import { storage } from "./storage.js";
import { powertrain, revMix } from "./powertrain.js";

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
    this.motor.type = "triangle";
    this.motorGain = gain(ctx, 0, this.master);
    this.motor.connect(this.motorGain);
    this.motor.start();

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

  start(spec, pursuit = false) {
    this.stopVoice();
    this.pursuit = pursuit;
    this.voice = powertrain(spec);
    this.active = true;
    this.lastGear = 1;
    this.lastLoad = 0;
    this.setMuted(false);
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

  update(speed, boost, gauge, drifting, gravel = false, slip = 0, tunnel = 0) {
    if (!this.context || !this.active || !this.enabled || this.muted || !this.voice) return;
    const now = this.context.currentTime;
    const revs = gauge.fraction, load = gauge.load;
    const {electric,pitch,brightness} = this.voice;
    this.tunnelLevel(tunnel);
    const road = clamp(Math.abs(speed)/47,0,1);
    this.intake.frequency.setTargetAtTime((1350+2100*revs+4200*load)*brightness,now,.055);
    const recordedLevel = electric ? road*(.26+.20*load) : .24+.22*load+.16*revs;
    this.exhaust.gain.setTargetAtTime(recordedLevel,now,.035);
    revMix(revs,load,this.levels);
    for (let i=0; i<this.sources.length; i++) {
      const {source,volume} = this.sources[i];
      source.playbackRate.setTargetAtTime(pitch*clamp(Math.pow(revs/anchors[i],.81),.56,2.05), now,.032);
      volume.gain.setTargetAtTime(this.levels[i],now,.046);
    }
    const motorFrequency = electric ? 62+road*820+load*45 : clamp(gauge.rpm/60*gauge.pulses,38,950);
    this.motor.frequency.setTargetAtTime(motorFrequency,now,.028);
    this.motorGain.gain.setTargetAtTime(electric ? road*(this.sources.length ? .026+.021*load : .053+.053*load) :
      (this.sources.length ? .010+.016*load : .031+.055*load),now,.055);
    this.air.frequency.setTargetAtTime(boost ? 2400 : gravel ? 1380 : drifting ? 1880 : 550+road*800,now,.055);
    this.air.Q.setTargetAtTime(drifting && !gravel ? 3.7 : .64,now,.06);
    this.loopLevel("gravel",gravel ? road*(.16+.24*road) : 0,.72+road*.62);
    this.loopLevel("skid",drifting && !gravel ? (.09+.25*road)*clamp(Math.abs(slip)*4,.22,1) : 0,.83+.39*road);
    const tyre = road*road*(gravel ? .10 : .055);
    this.airGain.gain.setTargetAtTime(tyre+(boost ? .17 : drifting ? .09 : 0),now,.055);
    if (!electric && gauge.gear > this.lastGear && this.lastLoad > .33) {
      this.burst(this.voice.bank==="boxer" ? 1550 : 570,.115,.14);
    }
    this.lastGear = gauge.gear;
    this.lastLoad = load;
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
