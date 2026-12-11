"""Score both Escape films. Encode the 3D extraction after capture-getaway.mjs."""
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
    if name in ("door", "saddle"):
        # Both tracks carry the last two strides across the picture cut. The
        # closed cabin muffles the approaching siren and the bag lands on cloth.
        car=name=="door"
        siren=read(cinema/"patrol-siren.mp3")
        for i,at in enumerate([.02,.27,.55,.83,1.04]):
            play(mix,foot,at,.67-i*.041,.33-i*.042,fade=.012)
            play(mix,foot,at+.105,.43-i*.037,-.28,fade=.017)
        play(mix,siren,0,.15,-.70,1.54 if car else seconds,offset=.5,fade=.16)
        if car:
            play(mix,np.convolve(siren,np.ones(27)/27,"same"),1.45,.09,-.40,1.45,offset=1.95,fade=.18)
            for at,gain,pan in [(.90,.52,.31),(1.04,.36,-.45),(2.51,.71,-.47),(2.72,.94,.31)]:
                play(mix,latch,at,gain,pan,fade=.006)
        else:
            peg=latch[:int(rate*.10)]
            for at,pan in [(1.38,-.3),(1.62,.3),(2.22,-.18)]:
                play(mix,peg,at,.32,pan,fade=.010)
        for at,length,weight in [(1.26,.24,.26),(1.74,.35,.53),(2.11,.21,.35)]:
            age=np.arange(round(rate*length))/rate
            fabric=np.convolve(rng.normal(0,1,len(age)),np.ones(12)/12,"same")
            fabric*=np.sin(np.pi*age/length)**2
            play(mix,fabric,at,weight,.31,fade=.015)
    elif name=="bank":
        # Move from a close cash counter to the open road. The last canvas thud
        # belongs to the bag crossing the lens, just before the live door shot.
        # The loose counter pen hits marble twice and rolls to rest under the alarm.
        # A half-written entry trails off. Keep the first room reflection
        # quiet enough to hear the intake of breath and the unamplified pen.
        for at,span in [(0.018,.14),(.185,.092),(.298,.13)]:
            a=np.arange(round(rate*span))/rate
            nib=np.diff(rng.normal(0,.28,len(a)),prepend=0)*np.sin(np.pi*a/span)**2
            play(mix,nib,at,.14,.24,fade=.006)
        tick_time=np.arange(round(rate*.10))/rate
        for at,volume in [(.681,.24),(.756,.095),(2.017,.30),(2.235,.15),(2.324,.06)]:
            tap=(np.sin(2*np.pi*2180*tick_time)+.43*np.sin(2*np.pi*3650*tick_time))*np.exp(-tick_time*78)
            play(mix,tap,at,volume,-.30,fade=.002)
        for ix, at in enumerate([1.67,2.20,2.72,3.24,3.76,4.28,4.80,5.33,5.85]):
            ring=np.arange(round(rate*.28))/rate
            strike=np.exp(-ring*13)*(1-np.exp(-ring*170))
            alarm=strike*(.32*np.sin(2*np.pi*794*ring)+.13*np.sin(2*np.pi*1271*ring))
            play(mix,alarm,at,.45 if ix<6 else .23,-.57,fade=.018)
            play(mix,alarm,at+.062,.15,.45,fade=.022)
        for at,level in [(.98,.41),(1.28,.56),(1.63,.40),(2.06,.49),(2.59,.46),(2.94,.59)]:
            age=np.arange(round(rate*.19))/rate
            noise=rng.normal(0,1,len(age))
            paper=(np.diff(noise,prepend=0)*.18+noise*.07)*np.exp(-15*age)
            play(mix,paper,at,level,.25,fade=.011)
        # A short fabric zip travels across the counter, then the slider meets its stop.
        age=np.arange(round(rate*.49))/rate
        teeth=(.46+.54*np.cos(2*np.pi*(54*age+45*age*age)))**4
        grain=np.diff(rng.normal(0,.45,len(age)),prepend=0)
        play(mix,teeth*grain*np.sin(np.pi*age/.49)**2,2.89,.48,.10,fade=.01)
        play(mix,latch,3.41,.24,.16)
        play(mix,latch,7.46,.42,-.12)
        play(mix,latch,7.53,.12,.42)
        clerk=read(cinema/"voices/clerk-alarm.mp3")
        play(mix,clerk,.86,.93,.14)
        play(mix,clerk,.916,.082,-.38)
        play(mix,read(cinema/"voices/partner-bag.mp3"),3.24,1.04,-.10)
        play(mix,read(cinema/"voices/lookout-exit.mp3"),8.06,.94,.26)
        for i,at in enumerate([3.46,3.79,4.09,4.37,4.68,4.97,5.24,5.51,5.81,6.09,6.38,6.65,6.94,7.25]):
            gain=.36+i*.024
            play(mix,foot,at+1.20,gain,-.25+i*.033,offset=(i%3)*.018,fade=.014)
            second=.19 if 7.6<at+1.32<8.45 else .55
            play(mix,foot,at+1.32,gain*second,.32,offset=.021,fade=.018)
            play(mix,foot,at+1.287,gain*.16,-.45,fade=.031)
        siren=read(cinema/"patrol-siren.mp3")
        play(mix,siren,4.78,.22,-.57,2.67,loop=True,fade=.78)
        play(mix,siren,7.14,.83,.32,3.36,loop=True,fade=.55)
        play(mix,read(root/"src/engines/eight.mp3"),8.73,.35,-.22,1.77,offset=2.64,fade=.23)
        for at,level,pitch in [(8.63,.39,97),(9.77,.66,68),(9.86,.40,104)]:
            age=np.arange(round(rate*.26))/rate
            low=np.sin(2*np.pi*pitch*age)*np.exp(-age*24)
            cloth=np.convolve(rng.normal(0,1,len(age)),np.ones(10)/10,"same")*np.exp(-age*14)
            play(mix,low+cloth,at,level,.16,fade=.012)
    else:
        play(mix,read(cinema/"patrol-rotor.mp3"),0,1.0,-.16,seconds,loop=True,fade=.37)
        for ix,at in enumerate(np.arange(.08,3.39,.34)):
            play(mix,foot,at,.47-(ix%2)*.12,.22)
            play(mix,foot,at+.16,.33,-.18)
        # The outside boot takes the stirrup before the second shoe crosses
        # the cabin sill. Each contact has its own position in the stereo bed.
        for who, start in enumerate([2.46, 3.35]):
            for age,volume in [(.59,.32),(1.16,.26),(1.47,.39),(2.04,.32)]:
                play(mix,foot,start+age,volume,-.25+.42*who,offset=.026,fade=.012)
        play(mix,read(cinema/"voices/partner-lift.mp3"),3.12,1.30,.10)
        play(mix,latch,5.96,.85,-.17)
        play(mix,read(cinema/"voices/pilot-clear.mp3"),6.16,1.10,-.09)
    mix=np.tanh(mix*1.17)
    peak=np.abs(mix).max()
    return np.int16(mix*(.87/max(.63,peak))*32767)

def write_sound(path, name, seconds):
    with wave.open(str(path),"wb") as stream:
        stream.setparams((2,2,rate,0,"NONE",""))
        stream.writeframes(sound(name,seconds).astype("<i2").tobytes())


if "--wav" in sys.argv:
    name = sys.argv[2]
    write_sound(Path(sys.argv[sys.argv.index("--wav")+1]), name, {"bank":10.5,"pickup":9.0,"door":2.9,"saddle":2.9}[name])
    sys.exit(0)

with tempfile.TemporaryDirectory() as tmp:
    if len(sys.argv)<3 or sys.argv[2] in ("bank","all"):
        wav=Path(tmp)/"bank.wav"
        write_sound(wav,"bank",10.5)
        subprocess.run([ffmpeg,"-loglevel","error","-y","-i",str(wav),"-b:a","128k",str(cinema/"bank-run-mix.mp3")],check=True)
    for name in ("door","saddle"):
        if len(sys.argv)>2 and sys.argv[2] not in (name,"all"):
            continue
        wav=Path(tmp)/(name+".wav")
        write_sound(wav,name,2.9)
        subprocess.run([ffmpeg,"-loglevel","error","-y","-i",str(wav),"-b:a","128k",str(cinema/f"getaway-{name}.mp3")],check=True)
    for name,seconds in (("pickup",9.0),):
        if len(sys.argv)>2 and sys.argv[2] not in (name,"all"):
            continue
        for index in (0,2,4):
            with Image.open(masters/f"{name}-{index}.jpg") as still:
                still.thumbnail((800,450))
                still.save(cinema/f"getaway-{name}-still-{index}.webp",quality=81)
        wav=Path(tmp)/(name+".wav")
        write_sound(wav, name, seconds)
        for compact in (False,True):
            stem="getaway-"+name+("-mobile" if compact else "")
            for ext in ("mp4","webm"):
                size=["-vf","scale=640:360"] if compact else []
                if ext=="mp4":
                    codecs=["-c:v","libx264","-preset","fast","-crf","22","-c:a","aac","-movflags","+faststart"]
                else:
                    # Rescale the full-range master for hardware video decoders.
                    # Tag the conversion explicitly and put a seek point every two seconds.
                    dimensions="640:360" if compact else "960:540"
                    size=["-vf",f"scale={dimensions}:in_range=full:out_range=tv:in_color_matrix=bt601:out_color_matrix=bt601"]
                    codecs=["-color_range","tv","-colorspace","smpte170m","-color_primaries","smpte170m","-color_trc","smpte170m",
                            "-c:v","libvpx-vp9","-cpu-used","4","-crf","27","-b:v","0","-g","48","-row-mt","1","-c:a","libopus"]
                subprocess.run([ffmpeg,"-loglevel","error","-y","-threads","1","-i",str(masters/(name+".mp4")),"-i",str(wav),"-map","0:v","-map","1:a","-filter_threads","1",*size,*codecs,"-threads","1","-pix_fmt","yuv420p","-b:a","72k","-t",str(seconds),str(cinema/(stem+"."+ext))],check=True)
                print(stem+"."+ext,flush=True)
