"""Find the first posed hand on the selected skin at each attack.
Test the player clock and the deformed mesh. Device audio latency
is outside the scope of this offline pose test.
"""
from scan import *
import sys

def measure(take):
    raw=np.load(CACHE/(take+'-drum.npz'))
    m=Motion(take)
    rate=m.rates
    tempo=np.array([round(x[8],3) for x in m.samples])
    time=m.times
    steps=raw['clip']=='score/Pulse'
    for dance in [False,True]:
        strikes=[]
        for fps in np.unique(rate):
            for speed in ([1.] if dance else np.unique(tempo[~steps])):
                group=(steps==dance)&(rate==fps)&(tempo==speed)
                beats=np.arange(8)*.55 if dance else np.array([.0,.335,.79])/speed
                for j,t in enumerate(beats):
                    window=group&(time>=t-1e-6)&(time<=t+1./fps+1e-6)
                    hit=raw['l' if j%3==1 else 'r'][window]
                    chosen=hit.argmin()
                    offset=time[window][chosen]-t
                    strikes.append((fps,speed,j,hit[chosen],offset))
        print('score' if dance else 'call',len(strikes),'worst gap %.3f mm'%max(x[3] for x in strikes),'late by at most %.1f ms'%(1000.*max(x[4] for x in strikes)))
        for row in sorted(strikes,key=lambda x:-x[3])[:3]:print('   ',np.array(row).round(4))
if __name__=='__main__':
    measure(sys.argv[1])