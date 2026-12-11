"""Render the original 116 BPM street-meet score and its finish-line mix."""
from pathlib import Path
import subprocess
import json
import imageio_ffmpeg
import numpy as np

rate = 32000
beat = 60 / 116
rng = np.random.default_rng(4832)
out = Path(__file__).resolve().parents[1] / "src/cinematic"
def time(seconds):
    return np.arange(round(seconds * rate)) / rate

def render(kind, length):
    t = time(length)
    mix = np.zeros((len(t), 2))
    def place(at, sound, gain, pan=0):
        start = round(at * rate)
        skip = max(-start, 0)
        start = max(start, 0)
        count = min(len(sound)-skip, len(t)-start)
        if count > 0:
            mix[start:start+count] += sound[skip:skip+count,None] * gain * np.sqrt([(1-pan)/2, (1+pan)/2])
    def tone(note, duration, harmonics=(1,.25,.12)):
        a=time(duration)
        freq=440 * 2**((note-69)/12)
        env=np.minimum(1,a/.012)*np.exp(-a/max(.12,duration*.47))*np.clip((duration-a)/.08,0,1)
        return env * sum(level*np.sin(2*np.pi*freq*(i+1)*a) for i,level in enumerate(harmonics))
    def clap(at, gain, pan):
        a=time(.20)
        for echo in (0,.011,.024):
            n=rng.normal(0, .45, len(a))
            noise=np.r_[0,np.diff(n)]*.68+n*.32
            place(at+echo,noise*np.exp(-a*38)*np.minimum(1,a/.002),gain,pan)
    def shoes(at, pan, level=.14):
        a=time(.115); n=rng.normal(0,.4,len(a))
        place(at,(np.sin(2*np.pi*(93*a-110*a*a))*np.exp(-a*42)+n*np.exp(-a*80)),level,pan)
    music_end=-4*beat if kind in ("grid","room") else length if kind=="party" else 14
    chords=[(50,57,60,64),(46,53,57,60),(48,55,58,62),(45,52,55,59)]
    for bar in range(int(music_end/(4*beat))+1):
        chord=chords[bar%4];base=bar*4*beat
        for k in range(4):
            at=base+k*beat
            a=time(.28);kick=np.sin(2*np.pi*(45*a+3.3*(1-np.exp(-a*33))))*np.exp(-a*14)
            place(at,kick,.69)
            if k%2:clap(at,.16,-.12)
            a=time(.10)
            for shift,pan,gain in ((.5,.25,.090),(.79,-.24,.045)):
                n=rng.normal(0,1,len(a));hat=np.r_[0,np.diff(n)]*np.exp(-a*52)
                place(at+beat*shift,hat,gain,pan)
        for step,span,note in [(0,.65,chord[0]-12),(1.43,.39,chord[0]-12),(2.0,.60,chord[0]-5),(3.28,.43,chord[0]-12)]:
            place(base+step*beat,tone(note,span*beat,(1,.29,.22,.09)),.32)
        for step in [.51,1.52,2.75,3.52]:
            for j,note in enumerate(chord):
                hit=tone(note+12,.32,(1,.20,.06));place(base+beat*step+.009*j,hit,.09,(j-1.5)*.21)
                place(base+beat*(step+.50)+.008*j,hit,.023,-(j-1.5)*.24)
    def nearby(stem,at,gain,pan):
        source=out.parents[1]/"artifacts"/"party-voices"/("ambient-"+stem+".mp3")
        raw=subprocess.check_output([imageio_ffmpeg.get_ffmpeg_exe(),"-loglevel","error","-i",str(source),
            "-af","highpass=f=165,lowpass=f=3800","-ar",str(rate),"-ac","1","-f","f32le","pipe:1"])
        clip=np.frombuffer(raw,"<f4");place(at,clip,gain,pan);place(at+.086,clip,gain*.13,-pan)
    if kind=="room":
        # A separate stereo bar bed can follow the listener under the awning.
        # Keep speech sparse enough to leave space for the guest in front.
        nearby("round",3.60,.49,-.42);nearby("thanks",5.16,.37,.16)
        nearby("seat",17.81,.38,.69);nearby("sure",19.32,.32,.35)
        for at,p in [(1.24,-.31),(2.91,.55),(7.30,.15),(11.62,-.58),(14.03,.46),(22.66,.63),(25.61,-.12)]:
            for j,f in enumerate([1371,2077,2963]):
                a=time(.47)
                place(at+.013*j,np.sin(2*np.pi*f*a)*np.exp(-a*(10+j*5)),.080/(1+j),p)
        for at,p in [(7.68,.15),(13.71,.40),(20.51,-.38)]:
            a=time(.35)
            scrape=np.convolve(rng.normal(0,.6,len(a)),np.ones(7)/7,"same")
            place(at,scrape*np.sin(np.pi*a/.35)**2,.24,p)
        air=time(length)
        low=np.convolve(rng.normal(0,.46,len(air)),np.ones(51)/51,"same")
        place(0,low*(.82+.15*np.sin(.53*air)),.24,-.44)
        place(0,np.roll(low,709),.14,.54)
    elif kind=="grid":
        for person in range(24):
            interval=rng.uniform(.31,.55);onset=rng.uniform(.12,2.45);pan=rng.uniform(-.96,.96)
            for at in np.arange(onset,length,interval):
                clap(at+rng.uniform(-.045,.045),rng.uniform(.024,.077),pan)
        nearby("hey",.23,.42,-.73);nearby("yeah",2.68,.67,.68);nearby("run",3.62,.48,-.56)
        mix*=np.clip((length-t)/1.90,0,1)[:,None]
    elif kind=="finish":
        # The DJ and the crowd stay on the curb as the two people enter the quieter street.
        mix *= np.clip((14-t)/3,0,1)[:,None]
        nearby("yeah",4.7,.54,-.76);nearby("run",6.33,.8,.54);nearby("look",8.87,.29,-.45)
        for _ in range(113):
            clap(rng.uniform(5.15,10.75),rng.uniform(.019,.080),rng.uniform(-.95,.95))
        # One close hand contact with a short reflection from the railway arch.
        clap(7.65,.47,-.22);clap(7.72,.081,.37)
        for at in [3.35,3.73,5.94,6.52]:
            a=time(.16);place(at,np.sin(2*np.pi*83*a)*np.exp(-a*53)+rng.normal(0,.22,len(a))*np.exp(-a*35),.26)
        # Live shoe contacts follow the carrier. Fabric tightens at the
        # pickup, then the room beyond the doors changes the sound of the street.
        for at,span,gain,pan in [(16.49,.38,.12,-.31),(16.96,.42,.24,.18),(17.52,.19,.12,.23)]:
            a=time(span)
            weave=np.convolve(rng.normal(0,1,len(a)),np.ones(9)/9,"same")
            place(at,weave*np.sin(np.pi*a/span)**2,gain,pan)
        room=time(6.04)
        air=np.convolve(rng.normal(0,1,len(room)),np.ones(65)/65,"same")
        air*=np.clip(room/2.4,0,1)*np.clip((6.04-room)/1.3,0,1)
        place(18.86,air,.17,.09)
        for at,pan in [(21.32,-.37),(21.51,.38)]:
            a=time(.58)
            hinge=np.sin(2*np.pi*(189*a+72*a*a))*.035+np.convolve(rng.normal(0,.14,len(a)),np.ones(8)/8,"same")
            place(at,hinge*np.sin(np.pi*a/.58)**2,.46,pan)
        for note,at,level in [(57,21.73,.068),(64,22.49,.059),(71,22.96,.052),(69,23.56,.043)]:
            key=tone(note,1.57,(1,.24,.095));place(at,key,level,.37);place(at+.109,key,level*.21,-.51)
    else:
        # Close glass, the DJ and the crowd occupy different positions in stereo.
        nearby("hey",.31,.44,-.48);nearby("yeah",3.79,.42,.57)
        nearby("cheers",5.20,.64,.46);nearby("look",8.80,.50,-.54)
        for note,at in [(96,5.34),(103,5.39)]:place(at,tone(note,.51,(1,.22,.08)),.27,.31)
        for i in range(13):
            clap(3.55+i*.243,.048+(i%4)*.008,(-1)**i*.55)
        for at,pan in [(11.8,-.56),(12.23,.42),(14.3,-.25)]:shoes(at,pan)
    mix*=np.minimum(t/.13,1)[:,None]*np.clip((length-t)/.25,0,1)[:,None]
    raw=(np.tanh(mix*1.28)*27000).astype("<i2").tobytes()
    subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(),"-loglevel","error","-y","-f","s16le","-ar",str(rate),"-ac","2","-i","pipe:0","-b:a","56k" if kind=="room" else "112k",str(out/("street-"+kind+"-mix.mp3"))],input=raw,check=True)

def buckle():
    a=time(.35)
    grain=np.random.default_rng(2031).normal(0,.36,len(a))
    web=np.convolve(grain,np.ones(11)/11,"same")*np.sin(np.pi*np.clip(a/.24,0,1))**2
    sample=web*.25
    for at,hz,level in [(.24,2040,.52),(.249,3310,.30),(.263,724,.46)]:
        age=a-at
        sample+=level*np.sin(2*np.pi*hz*age)*np.exp(-95*np.maximum(0,age))*(age>=0)
    subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(),"-loglevel","error","-y","-f","s16le","-ar",str(rate),"-ac","1","-i","pipe:0","-b:a","64k",str(out/"cabin-buckle.mp3")],input=(np.tanh(sample)*29000).astype("<i2").tobytes(),check=True)

def voice_timing():
    tracks={}
    names=["patrol-busted","hotel-driver","partner-bag","party-call","driver-question","driver-invite","lookout-exit"]
    names.extend(p.stem for p in sorted((out/"voices").glob("*-yard-*.mp3")))
    names.extend(p.stem for p in sorted((out/"voices").glob("*-hotel.mp3")))
    names.extend(json.loads((out/"pub-lines.json").read_text("utf8")))
    for name in names:
        raw=subprocess.check_output([imageio_ffmpeg.get_ffmpeg_exe(),"-loglevel","error","-i",str(out/"voices"/(name+".mp3")),"-ar","8000","-ac","1","-f","f32le","pipe:1"])
        pcm=np.frombuffer(raw,"<f4")
        values=np.array([np.sqrt(np.mean(pcm[i:i+400]**2)) for i in range(0,len(pcm),400)])
        levels=np.clip((values-.008)/(np.percentile(values,91)+.001),0,1)
        tracks[name]="".join(str(round(n*9)) for n in levels)
    (out/"street-phrasing.json").write_text(json.dumps(tracks,indent=2)+"\n",encoding="utf8")

if __name__ == "__main__":
    import sys
    scene=sys.argv[1] if len(sys.argv)>1 else "all"
    if scene in ("all","buckle"):buckle()
    if scene in ("all","voices"):voice_timing()
    if scene in ("all","party"):render("party",32*beat)
    if scene in ("all","room"):render("room",27.31)
    if scene in ("all","grid"):render("grid",6.15)
    if scene in ("all","finish"):render("finish",24.9)
