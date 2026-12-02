"""Score and encode the bank and airborne escape films after capture-getaway.mjs."""
from pathlib import Path
import sys
import subprocess
import tempfile
import wave
import numpy as np
from PIL import Image

ffmpeg = sys.argv[1] if len(sys.argv)>1 else "ffmpeg"
root = Path(__file__).resolve().parents[1]
cinema = root / "src/cinematic"
masters = root / "artifacts/getaway"
rate = 32000
rng = np.random.default_rng(414)

def read(path):
    out = subprocess.check_output([ffmpeg,"-loglevel","error","-threads","1","-i",str(path),"-vn","-ac","1","-ar",str(rate),"-f","f32le","pipe:1"])
    return np.frombuffer(out, dtype="<f4")

def play(mix, source, start, volume, pan=0, length=None, offset=0, loop=False, fade=.06):
    count = min(round(rate*(length if length is not None else len(source)/rate)), len(mix)-round(rate*start))
    if count<=0:return
    ix=np.arange(count)+int(offset*rate)
    if loop: s=source[ix % len(source)]
    else: s=np.pad(source,(0,max(0,ix[-1]+1-len(source))))[ix]
    age=np.arange(count)/rate
    ramp=np.clip(np.minimum(age,(count-1)/rate-age)/fade,0,1)
    gains=np.sqrt(np.asarray([1-pan,1+pan])*.5)
    mix[round(rate*start):round(rate*start)+count]+=s[:,None]*ramp[:,None]*volume*gains

def sound(name, seconds):
    n=round(rate*seconds);t=np.arange(n)/rate;mix=np.zeros((n,2))
    bed=.026*np.sin(2*np.pi*55*t)+.018*np.sin(2*np.pi*(82.41*t+.04*np.sin(t)))
    bed*=.6+.4*np.sin(np.pi*np.clip(t/seconds,0,1))
    play(mix,bed,0,1,fade=.44)
    foot=read(cinema/"paddock-step.mp3")
    latch=read(cinema/"boarding-latch.mp3")
    if name=="bank":
        for beat in [.31,.74,1.26,1.80,2.34,2.88,3.42,4.02,4.57,5.13,5.69,6.25,6.82]:
            tick=np.arange(round(rate*.17))/rate
            alarm=.17*np.sin(2*np.pi*655*tick)+.026*np.sin(2*np.pi*1310*tick)
            play(mix,alarm,beat,.42,-.62,fade=.045)
        for at in [1.04,1.37,1.76]:
            rustle=rng.normal(0,.14,round(rate*.14))
            play(mix,np.diff(rustle,prepend=0),at,.30,.22,fade=.047)
        play(mix,latch,2.10,.36)
        play(mix,read(cinema/"voices/partner-bag.mp3"),2.35,1.10,.02)
        for ix,at in enumerate(np.arange(3.78,7.00,.31)):
            play(mix,foot,at,.68-(ix%2)*.17,-.14)
            play(mix,foot,at+.135,.48,.32)
        play(mix,read(cinema/"patrol-siren.mp3"),6.65,.65,-.2,3.85,loop=True,fade=.6)
        play(mix,read(root/"src/engines/eight.mp3"),7.02,.78,.23,3.48,offset=2.4,fade=.33)
    else:
        play(mix,read(cinema/"patrol-rotor.mp3"),0,1.0,-.16,seconds,loop=True,fade=.37)
        for ix,at in enumerate(np.arange(.08,3.39,.34)):
            play(mix,foot,at,.47-(ix%2)*.12,.22)
            play(mix,foot,at+.16,.33,-.18)
        play(mix,read(cinema/"voices/partner-lift.mp3"),3.12,1.30,.10)
        play(mix,latch,5.79,.85,-.17)
        play(mix,read(cinema/"voices/pilot-clear.mp3"),6.16,1.10,-.09)
    mix=np.tanh(mix*1.17)
    peak=np.abs(mix).max()
    return np.int16(mix*(.87/max(.63,peak))*32767)

with tempfile.TemporaryDirectory() as tmp:
    for name,seconds in (("bank",10.5),("pickup",9.0)):
        if len(sys.argv)>2 and name!=sys.argv[2]:
            continue
        for index in (0,2,4):
            with Image.open(masters/f"{name}-{index}.jpg") as still:
                still.thumbnail((800,450))
                still.save(cinema/f"getaway-{name}-still-{index}.webp",quality=81)
        wav=Path(tmp)/(name+".wav")
        with wave.open(str(wav),"wb") as stream:
            stream.setparams((2,2,rate,0,"NONE",""));stream.writeframes(sound(name,seconds).astype("<i2").tobytes())
        for compact in (False,True):
            size=["-vf","scale=640:360"] if compact else []
            stem="getaway-"+name+("-mobile" if compact else "")
            for ext in ("mp4","webm"):
                codecs=["-c:v","libx264","-preset","fast","-crf","22","-c:a","aac","-movflags","+faststart"] if ext=="mp4" else ["-c:v","libvpx-vp9","-cpu-used","5","-crf","33","-b:v","0","-c:a","libopus"]
                subprocess.run([ffmpeg,"-loglevel","error","-y","-threads","1","-i",str(masters/(name+".mp4")),"-i",str(wav),"-map","0:v","-map","1:a","-filter_threads","1",*size,*codecs,"-threads","1","-pix_fmt","yuv420p","-b:a","72k","-t",str(seconds),str(cinema/(stem+"."+ext))],check=True)
                print(stem+"."+ext,flush=True)
