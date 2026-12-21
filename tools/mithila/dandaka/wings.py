"""Air rushing through Jatayu's spread feathers and his call over the water."""
from orchestra import band, clock, mix, pan, render, sine
import numpy as np

t = clock(.74)
breath = np.exp(-((t-.276)/.17)**2)
feathers = band(t,134,71)+.32*band(t,395,193)
feathers += .07*band(t,1302,371)*(.4+.6*np.sin(t*127.3)**4)
pressure = .56*sine(93.-53.*t)+.12*sine(127.+13.*np.sin(t*12))
left = (feathers+pressure)*breath*1.14
right = np.roll(left,110)+.41*band(t,116,59)*breath
render("wings", np.column_stack((left,right)), .74, .49)

t = clock(2.934)
call = np.zeros((len(t),2))
for j in range(2):
    tick = clock(1.617 if j==0 else .96)
    u = tick/tick[-1]
    tone = 594+134*np.sin(1.34*np.pi*pow(u,.74))-103*u
    tone += 21*np.sin(tick*46.1)*u**1.73+36*np.sin(tick*13.4)
    if j:
        tone *= .817
    a = sine(tone)+.31*sine(tone*2.006)+.088*sine(tone*3.042)
    a += .092*band(tick,889,173)+.036*band(tick,3761,934)
    a *= np.sqrt(np.minimum(1.,tick*13.))*np.clip(1-u,0,1)**1.35
    mix(call, .017 if j==0 else 1.284, a*(.336 if j else .912), -.21 if j==0 else .479)
render("call",call,.647,.816)

t=clock(6.721)
air=band(t,168,89)+.19*band(t,682,349)+.13*band(t,1733,611)
swell=.72-.153*np.sin(t*2.96)-.088*np.cos(t*7.26)
tunnel=pan(air*swell,.44*np.cos(t*1.895))
tunnel[:,0] += .353*band(t,92,37)
tunnel[:,1] += .353*band(t,116,57)
render("thermal",tunnel,.63,.21)
