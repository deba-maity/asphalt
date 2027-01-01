"""Bank at the two flower readings beneath the moving carriage.

Leave room for the widest assisted throw and the five flower offsets.
A continuous patch under both settings keeps stems at ground height.
The root buttresses and low fans turn away from that patch.
"""
from math import cos, hypot, sin
from random import Random

from mesh import Part, add
from palace_garden import limb, smooth
from rivers import stone, tuft
from woodland import ginger, fern

SAL = (9.31,0.,14.66)
ROOT = (6.276,17.23)
PATH = (2.3,22.1)
LOAM = (1.,1.,1.,.5)
WOOD = ('806046',3)
TWIG = ('6d422d',3)


def fade(t):
    s = max(.0,min(1.,t))
    return s*s*(3.-2*s)


def distance(x,z):
    return min(hypot(x-u,z-v) for u,v in (ROOT,PATH))


def level(x,z):
    edge = min(x+2.,11.-x,z-12.,28.-z)
    centre = x-2.3+.282*(z-22.1)
    side = fade((abs(centre)-.817)*.847)
    grow = fade((distance(x,z)-2.13)*1.78)
    shelf = .073+.037*cos(2.377*x+z)+.027*sin(z*3.931)
    y = .021+grow*(shelf*side-.011+.013*cos(2.631*z))
    return -.074+fade(edge*1.127)*(y+.074)


def floor():
    m = Part()
    last = []
    for i in range(41):
        x = -2.+13.*i/40
        strip = []
        for j in range(48):
            z = 12.+16.*j/47
            y = level(x,z)
            shade = .871+.177*max(-.4,min(.4,cos(1.741*x+2.043*z)))
            strip.append(((x,y,z),shade))
        for k in range(47 if last else 0):
            xyz,tone = zip(last[k],last[k+1],strip[k+1],strip[k])
            m.face(LOAM,xyz,shade=tone)
        last=strip
    return m


def runner(m,q,bend,r,paint):
    # End just above the soil, before the nearest possible flower.
    a = SAL
    x,z = q
    y = level(x,z)
    path = [(a[0],.377,a[2],r),(.672*a[0]+.328*x+bend,.167,.672*a[2]+.328*z,.63*r),
            (.31*a[0]+.69*x-.107,.089,.31*a[2]+.69*z,.417*r),(x,y-.027,z,.056)]
    limb(m,smooth(path,4),paint,8,flatten=True)


def roots():
    m = Part()
    rng = Random(723)
    for j,q in enumerate([(8.791,17.624),(7.123,14.843),(8.661,18.611),
                          (10.734,15.876),(6.351,14.813),(9.041,12.411)]):
        runner(m,q,.293*cos(j*1.37),.243+.061*sin(j*1.211),TWIG if j%2 else WOOD)
    for k in range(7):
        dx = .761*cos(k*1.284)
        dz = .421*sin(k*.461)
        p = (9.391,.179,14.651)
        q = add(p,(.539+1.343*dx,-.217,2.516*dz))
        m.branch(TWIG,p,q,.071,.023,6)
    for j in range(88):
        z = 12.914+rng.random()*13.574
        x = 2.3-.282*(z-22.1)
        side = 1. if j%2 else -1.
        x += side*rng.uniform(.739,2.773)
        if not -1.97<x<10.98 or distance(x,z)<2.317:continue
        p = (x,level(x,z)-.033,z)
        r = rng.uniform(.049,.171)
        stone(m,rng,p,(1.114*r,.763*r,1.113*r),6)
        if j%2==0:tuft(m,rng,p,r*1.34+.197,6)
    for j,(x,z) in enumerate([(4.621,14.171),(8.731,19.37),(9.712,16.77),
                             (5.117,22.431),(-.214,21.514),(1.167,18.126),(-.881,24.516)]):
        p = (x,level(x,z)-.032,z)
        if j in (0,3,6):fern(m,p,.931,j*.781,False)
        else:ginger(m,p,.849,.719*j,False)
    return m
