"""Original instrumental beds, wildlife and contact sounds, generated offline at 24 kHz."""
from pathlib import Path
import numpy as np
import soundfile as sf
from compile_performance_assets import ROOT

OUT=ROOT/"ramayana/audio"
SR=24000
TAU=2*np.pi
rng=np.random.default_rng(3471)

def save(name,y):
    signal=np.asarray(y)
    peak=np.max(np.abs(signal))
    if peak>.94: signal=signal*(.94/peak)
    with sf.SoundFile(OUT/(name+".ogg"), "w", SR, 1 if signal.ndim == 1 else signal.shape[1], format="OGG", subtype="VORBIS") as stream:
        for start in range(0,len(signal),4096):
            stream.write(signal[start:start+4096])

def pluck(freq,length=2.4):
    t=np.arange(int(length*SR))/SR
    env=(1-np.exp(-t*145))*np.exp(-t*(1.7+freq*.0007))
    wave=sum(np.sin(TAU*freq*(i+.00022*i*i)*t)*np.exp(-t*.37*i)/i**1.18 for i in range(1,11))
    return env*wave+np.exp(-t*75)*rng.normal(0,.07,len(t))

def flute(freq,length):
    t=np.arange(int(length*SR))/SR
    env=np.minimum(t/.12,1)*np.minimum((length-t)/.22,1)
    bend=1-.020*np.exp(-t*13)+.0037*np.sin(TAU*4.4*t)
    phase=TAU*np.cumsum(bend)*freq/SR
    return env*(np.sin(phase)+.23*np.sin(2*phase)+.065*np.sin(3*phase)+rng.normal(0,.028,len(t)))

def scatter(out,sound,start,amp=.5,pan=0):
    y=int(start*SR)
    if y>=len(out):return
    n=min(len(out)-y,len(sound))
    left=np.sqrt((1-pan)*.5);right=np.sqrt((1+pan)*.5)
    out[y:y+n]+=np.column_stack((sound[:n]*left,sound[:n]*right))*amp

def score(name,root,melody,pace,pulse):
    dur=32.
    out=np.zeros((int(dur*SR),2))
    drone=np.arange(len(out))/SR
    # Plucked fifth and tonic, with unison strings slightly apart in pitch.
    for k in range(16):
        f=root*[1,1.5,2,1.005][k%4]
        scatter(out,pluck(f,3.),k*2,.105,(-1)**k*.38)
    for pos,note,length in melody:
        at=pos*pace
        f=root*2**(note/12)
        line=flute(f,length*pace)
        scatter(out,line,at,.14,-.14);scatter(out,line,at+.21,.034,.46)
        scatter(out,pluck(f*.5,2.1),at+.57,.055,.35)
    if pulse:
        for k in range(1,30,2):
            scatter(out,pluck(root*.505,.72),k+.27,.13,0)
    env=np.minimum(np.minimum(drone/.65,(dur-drone)/1.6),1)
    save(name,out*env[:,None])

def water_foley():
    random=np.random.default_rng(6204)
    t=np.arange(round(.51*SR))/SR
    white=random.normal(0,1,len(t))
    splash=np.convolve(white,np.ones(7)/7,mode="same")
    ripple=np.sin(TAU*(79*t+.50*(1-np.exp(-21*t))))
    sound=(.36*ripple*np.exp(-t*29)+.40*splash*np.exp(-t*20))*(1-np.exp(-t*270))
    for delay in random.uniform(.030,.19,19):
        age=np.maximum(t-delay,0.)
        hz=random.uniform(380,1760)
        bead=np.sin(TAU*hz*(age+.003*(1-np.exp(-35*age))))
        sound+=random.uniform(.026,.072)*bead*np.exp(-age*random.uniform(40,78))*(1-np.exp(-age*410))
    save("water-step",sound)

def foley():
    water_foley()
    t=np.arange(4*SR)/SR
    noise=rng.normal(0,1,len(t))
    crack=(np.sin(TAU*(71*t+2*np.log1p(90*t)))*np.exp(-t*2.6)*.60+
           noise*np.exp(-t*31)*.5+np.sin(TAU*41*t)*np.exp(-1.8*t)*.30)
    for delay,vol in ((.105,.21),(.24,.12),(.49,.075)):
        crack[int(SR*delay):]+=vol*crack[:-int(SR*delay)]
    save("bow-thunder",crack)
    t=np.arange(int(.63*SR))/SR
    save("loose",(.52*np.sin(TAU*(120*t+1.7*(1-np.exp(-9*t))))+.24*np.sin(TAU*312*t))*np.exp(-t*15)+rng.normal(0,.22,len(t))*np.exp(-t*43))
    for name,hz in (("leaf-step",106),("hoof",161),("stone-step",73)):
        t=np.arange(int(.26*SR))/SR
        hiss=np.convolve(rng.normal(0,.52,len(t)),np.ones(5)/5,mode="same")
        save(name,(.41*np.sin(TAU*hz*t)*np.exp(-t*34)+hiss*np.exp(-t*22))*(1-np.exp(-t*400)))
    out=np.zeros((int(2.0*SR),2))
    for at,f,dur in [(0,1190,.22),(.31,1430,.16),(.67,1090,.38)]:
        call=flute(f,dur)
        scatter(out,call,at,.34,.0);scatter(out,call,at+.17,.057,.41)
    save("three-calls",out)
    t=np.arange(10*SR)/SR
    wind=np.convolve(rng.normal(0,1,len(t)),np.ones(95)/95,mode="same")
    insects=(np.sin(TAU*3980*t+1.4*np.sin(TAU*63*t))*.012*(np.sin(TAU*.72*t)**8))
    env=np.minimum(np.minimum(t/.5,(10-t)/.8),1)
    save("understory",env*(wind*(.30+.12*np.sin(TAU*t/6))+insects))
    save("bow-creak",pluck(73,.87)*.23+pluck(90,.87)*.19)

if __name__=="__main__":
    OUT.mkdir(parents=True,exist_ok=True)
    score("river-road",110,[(2,12,1.2),(4,14,1),(5.6,19,1.8),(9,17,1.1),(11,14,2.4),(17,12,1.4),(19.2,7,2),(23,14,1.2),(25,12,2.8)],1,False)
    score("empty-throne",98,[(1,15,1.9),(4,14,1.7),(8,7,2.7),(14,12,1.3),(17,15,2.0),(22,10,1.5),(25.5,7,3.1)],1,False)
    score("gold-between-trees",110,[(2,19,.9),(3.5,24,1.6),(7,21,1.5),(11,19,1),(14,14,2.2),(20,17,1.7),(25,19,2)],1,False)
    score("borrowed-voice",92.5,[(2,13,2.2),(8,7,1.9),(14,13,2.4),(21,12,1.6),(25,7,1.1)],1,True)
    foley()
