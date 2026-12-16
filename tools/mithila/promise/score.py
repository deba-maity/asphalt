"""Plant an audible four-note phrase in the processional score and playable calls."""
from pathlib import Path
import sys
import numpy as np
sys.path.insert(0,str(Path(__file__).resolve().parents[2]))
from author_ramayana_audio import pluck,flute,scatter,save,SR,TAU
rng=np.random.default_rng(2814)

def drum(bass):
    t=np.arange(int(SR*.55))/SR
    freq=(106 if bass else 214)
    phase=TAU*freq*(t-.014*np.exp(-t*52.))
    skin=np.sin(phase)+.42*np.sin(1.47*phase)+.25*np.cos(2.3*phase)
    return skin*np.exp(-t*(9.8 if bass else 19.))*(1.-np.exp(-t*600))+.14*rng.normal(size=len(t))*np.exp(-t*99.)

def bell(hz,sec):
    t=np.arange(int(SR*sec))/SR
    wave=sum(1./j*np.sin(TAU*hz*j*t)*np.exp(-t*j*1.68) for j in (1.,1.008,2.01,2.81,4.18,6.53))
    return wave*(1.-np.exp(-t*500))*np.clip((sec-t)*9.,0.,1.)

def notes():
    for i,hz in enumerate([293.66,329.63,369.99,440.]):
        sample=.23*bell(hz,1.2)+.52*pluck(hz,1.2)+.13*flute(hz,1.2)
        save("promise-note"+str(i),sample)
    out=np.zeros((int(SR*2.8),2))
    for i,n in enumerate([0,7,14,19]):
        scatter(out,bell(293.66*2**(n/12.),1.9),i*.156,.105,-.6+.32*i)
    save("promise-arrival",out)

def bed(kind,base,tick,phrases,percussion):
    duration=tick*16*8
    out=np.zeros((int(SR*duration),2))
    bass,treble=drum(True),drum(False)
    for section in range(8):
        at=section*tick*16
        for i in range(8):
            f=base*[1,1.5,2,1.505,1,2,1.5,1.004][i]
            scatter(out,pluck(f,2.73),at+i*2*tick,.093,(-1)**i*.34)
        if percussion and section not in [1,5]:
            for i in [0,1.5,2,4,6,7.5,8,10,12,13,14.5,15]:
                scatter(out,bass if i%4==0 else treble,at+i*tick,.134 if i%4==0 else .089,.18)
        phrase=phrases[section%len(phrases)]
        for i,(pos,note,span) in enumerate(phrase):
            freq=base*2**(note/12.)
            f=flute(freq,tick*span)
            start=at+pos*tick
            scatter(out,f,start,.091,-.26)
            scatter(out,f,start+.26,.022,.58)
            if i%2==0: scatter(out,pluck(freq/2.,1.83),start+.058,.12,.19)
        if section in [2,4,7]:
            scatter(out,bell(base*4,2.18),at,.044,-.34)
    t=np.arange(len(out))/SR
    env=np.minimum(1.,np.minimum(t/1.28,(duration-t)/2.73))
    if kind=="water":
        swell=np.sin(t*.38)**2
        for i in range(2):
            noise=rng.normal(0,.17,len(t))
            out[:,i]+=np.convolve(noise,np.ones(11)/11,"same")*(.24+.21*swell)
        for i in range(97):
            start=rng.uniform(0,duration)
            scatter(out,bell(rng.uniform(708,1720),.24),start,rng.uniform(.004,.013),rng.uniform(-1,1))
    save("promise-"+kind,out*env[:,None])

def fireside():
    duration=32
    t=np.arange(SR*duration)/SR
    out=np.zeros((len(t),2))
    for i in range(2):
        out[:,i]=np.convolve(rng.normal(0,.11,len(t)),np.ones(20)/20,"same")*(.48+.18*np.cos(1.1*t+.46*i))
    for k in range(246):
        age=t[:round(SR*.16)]
        crack=rng.normal(0,1.,len(age))*np.exp(-age*rng.uniform(38.,187.))
        scatter(out,crack,rng.uniform(0,31.7),rng.uniform(.014,.078),rng.uniform(-.72,.72))
    save("promise-fire",out)
if __name__=="__main__":
    notes()
    fireside()
    call=[(2,12,1.),(4,16,1.),(6,14,1.8),(9,19,3.)]
    reply=[(0,19,2.25),(3.5,14,1.15),(6,12,1.6),(8,16,1.49),(11,12,3.5)]
    bed("water",146.83,.54,[call,[],reply,[(4,7,2),(8,14,3)]],False)
    bed("bells",146.83,.38,[call,reply,[(1,24,2),(3,21,3),(8,19,1),(10,14,3)],[]],True)
    bed("garden",130.81,.54,[[(0,24,4),(5,19,1.1),(8,17,2),(10,19,3)],[],reply,[]],False)
    bed("lights",146.83,.462,[reply,[(3,16,2),(5,14,1.9),(8,19,3)],call,[]],True)
