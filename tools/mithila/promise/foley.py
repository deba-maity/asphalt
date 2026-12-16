"""Near and distant calls, a spark catching, and current through an open sluice."""
from score import *
for kind in ['drum','reed']:
    mix=np.zeros(round(1.84*SR))
    for j,n in enumerate([0,7,4]):
        tone=drum(j!=1) if kind=='drum' else flute(440.*2**(n/12.),.55)
        start=round(SR*(.0,.335,.79)[j])
        mix[start:start+len(tone)]+=tone*(.71 if j==0 else .65)
        echo=start+round(SR*.136)
        mix[echo:echo+len(tone)]+=tone*.137
    save('promise-'+kind,mix)
for kind in ['stream','kindle']:
    dur=3.8 if kind=='stream' else 1.34
    t=np.arange(round(SR*dur))/SR
    noise=rng.normal(size=len(t))
    brown=.98*np.convolve(noise,np.ones(23)/23,'same')
    if kind=='stream':
        wave=np.sin(TAU*t*(184.+.73*np.sin(t*2.42)))
        flow=.12*wave+.82*brown+.088*noise
        for i in range(103):
            f=rng.uniform(380,1240)
            a=round(SR*rng.uniform(.06,dur-.16))
            length=round(.14*SR)
            flow[a:a+length]+=np.sin(TAU*f*t[:length]*(1.+t[:length]*1.52))*np.exp(-23.*t[:length])*.22
    else:
        flow=(brown*1.83+.056*noise+.3*np.sin(667*t))*np.exp(-t*4.8)
        flow+=bell(880,dur)*.13
    save('promise-'+kind,flow*np.clip(t*18,0,1)*np.clip((dur-t)*1.1,0,1))
