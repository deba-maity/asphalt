"""Original short effects and stereo river bed for The Empty Throne.

All sources are generated here. A bank of damped modes provides the wood,
the impact of a hoof and the air bubbles under each passing oar. Unvoiced
components use filtered, seeded excitation with separate envelopes.
"""
from pathlib import Path
import numpy as np
from scipy import signal as dsp
import soundfile as sf

ROOT=Path(__file__).resolve().parents[3]
DEST=ROOT/'ramayana/audio'
FS=24000
rng=np.random.default_rng(173906)
tau=np.pi*2
pick=rng.uniform


def time(duration):
    return np.arange(round(duration*FS))/FS


def filtered(t,lo,hi,width=2):
    sos=dsp.butter(width,[lo,hi],btype='bandpass',output='sos',fs=FS)
    y=dsp.sosfilt(sos,rng.normal(0.,1.,len(t)))
    return y/max(y.std(),1e-6)


def burst(t,fall,rise=.001):
    return (1.-np.exp(-t/rise))*np.exp(-t/fall)


def add(audio,source,delay):
    start=round(FS*delay)
    count=min(len(audio)-start,len(source))
    if count>0:
        audio[start:start+count]+=source[:count]


def modes(t,frequencies,decay,excite=.001):
    y=np.zeros_like(t)
    for i,f in enumerate(frequencies):
        sustain=decay*pick(.66,1.42)/(1.+i*.26)
        phase=f*pick(.985,1.015)*tau*t+pick(0.,tau)
        y+=np.sin(phase)*burst(t,sustain,excite)/(1+i*.73)
    return y


def gravel(y,count,spread,weight):
    t=time(.062)
    for i in range(count):
        when=pick(.0,1.)**2
        scrape=filtered(t,pick(960.,2400.),pick(4170.,8430.))*burst(t,pick(.002,.011))
        add(y,scrape*weight*pick(.24,.86)*(1.-when*.64),.019+spread*when)


def hoof(n):
    t=time(.313)
    body=filtered(t,72.,329.)*burst(t,.039,.003)
    y=.46*body+.11*filtered(t,726.,2680.)*burst(t,.024)
    add(y,.78*modes(t,[93.,155.,173.,307.,539.,891.],.043),.003)
    for dt,g in [(0.,.87),(pick(.011,.021),.64)]:
        soil=filtered(t,164.,713.)*burst(t,.015,.0012)
        note=modes(t,[288.,593.,833.,1319.,1637.,2517.],.018,.0003)
        add(y,g*(soil*.56+note*.42),dt)
    gravel(y,23,.14,.081)
    write('hoof-'+n,y,.84)


def wood():
    t=time(.563)
    y=.225*filtered(t,164.,833.)*burst(t,.067,.008)
    for k in range(9):
        offset=k*.031+pick(.0,.042)
        stick=modes(t,[219.,351.,512.,661.,916.,1382.],.023)
        snap=filtered(t,600.,3600.)*burst(t,.011)
        add(y,(.64*stick+.16*snap)*pick(.19,.63),offset)
    gravel(y,33,.293,.057)
    write('axle',y,.61)
    t=time(.513)
    y=.68*modes(t,[128.,313.,542.,1139.,1567.],.041)
    y+=filtered(t,143.,901.)*burst(t,.023)*.52
    y+=filtered(t,923.,3614.)*burst(t,.052)*.16
    add(y,modes(t,[183.,361.,534.,683.,891.],.032)*.23,.11)
    gravel(y,43,.252,.084)
    write('timber',y,.77)
    t=time(.978)
    y=.3*filtered(t,391.,2130.)*burst(t,.197,.042)
    for k in range(147):
        start=pick(.0,.683)
        a=time(.157)
        leaf=filtered(a,pick(430.,1682.),pick(2410.,8147.))*burst(a,pick(.008,.059),.004)
        add(y,leaf*pick(.056,.24)*np.exp(-start*1.73),start)
    write('leaves',y,.47)


def bubbles(y,density,start,iters,weight):
    for _ in range(iters):
        u=pick(0.,1.)
        f=np.exp(pick(np.log(352.),np.log(4970.)))
        sec=pick(4.3,10.8)/f
        t=time(min(.121,sec*6.3))
        phase=f*t*tau*(1.+pick(.049,.129)*(1.-np.exp(-t/sec)))
        amp=weight*pick(.061,.721)*(1.-u*.34)*(1600./max(f,1000.))**.43
        s=np.sin(phase)*amp*burst(t,sec,.0006)
        add(y,s,start+density*(u**1.536))


def ripple_sound(length,light):
    t=time(length)
    y=np.zeros_like(t)
    active=.184 if light else .117
    for freq,volume in [((74.,367.),.32),((327.,1471.),.25),((971.,5476.),.128)]:
        y+=filtered(t,*freq)*volume*burst(t,active*(pick(.61,1.21)),.043 if light else .013)
    for n in range(14):
        cut=pick(0.,.36)
        octave=pick(456.,1141.)
        plash=filtered(t,octave,octave*2.3)*burst(t,pick(.014,.079),.006)
        add(y,plash*pick(.058,.194)*(1.-cut),cut)
    bubbles(y,.442,.007,237,.243)
    return y


def current():
    # Multiple independent ripples under a broad, slow surge.
    length=17.
    t=time(length+1.)
    low=filtered(t,55.,372.,3)*.191
    channels=[]
    for j in range(2):
        y=low+filtered(t,191.,1297.)*.137+filtered(t,943.,5318.)*.091
        envelope=.846+.059*np.sin(t*1.412)+.028*np.sin(.873*t+j)
        y*=envelope
        bubbles(y,length+1.,0.,10182,.153)
        for i in range(57):
            start=pick(.0,length+.67)
            close=time(.874)
            source=filtered(close,264.,3293.)*burst(close,pick(.052,.189),pick(.052,.141))
            bubbles(source,.392,.015,39,.427)
            add(y,source*pick(.221,.53),start)
        y*=.67+.098*np.sin(t*1.084)+.066*np.sin(t*2.43+j*1.073)
        # Crossfade the last second over the first second with equal power.
        ramp=np.linspace(0,np.pi/2,FS)
        y[:FS]=y[-FS:]*np.cos(ramp)+y[:FS]*np.sin(ramp)
        channels.append(y[:-FS])
    write('river',np.stack(channels,axis=-1),.59,loop=True)


def write(name,y,peak,loop=False):
    if not loop:
        y=y-y.mean()
        y[:24]*=np.linspace(.0,1.,24)
        y[-720:]*=np.linspace(1.,.0,720)
    y=y*peak/max(abs(y).max(),1.e-5)
    filename=DEST/('kosala-'+name+'.ogg')
    sf.write(filename,y,FS,format='OGG',subtype='VORBIS',compression_level=.59)
    z,rate=sf.read(filename)
    assert len(y)==len(z) and rate==FS and np.max(abs(z))<1.
    print(name,round(len(z)/FS,3),filename.stat().st_size,
          'RMS',round(10*np.log10(np.mean(z*z)),1),'peak',round(np.max(abs(z)),3))


def bracelet():
    t=time(.892)
    y=np.zeros_like(t)
    for at,level in [(.0,.81),(.19,.49),(.281,.28),(.328,.19),(.355,.103)]:
        s=np.maximum(t-at,.0)
        for freq,fall,weight in [(792.,.119,.59),(1821.,.163,.457),(2953.,.078,.866),
                                 (4321.,.034,.334),(5773.,.021,.207),(8010.,.008,.235)]:
            y+=np.sin(tau*freq*s)*burst(s,fall,.00032)*level*weight
    write('bangle',y,.658)


if __name__=='__main__':
    bracelet()
    for key in ('oak','sand','road','earth'):
        hoof(key)
    wood()
    write('wade',ripple_sound(.681,False),.741)
    write('oar',ripple_sound(1.29,True),.674)
    write('eddy',ripple_sound(1.337,True),.641)
    current()
