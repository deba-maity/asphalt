"""An uprooted sala for Khara. Firmer root stock, splintered cambium and
a separate leafy crown let the two hits cut and scatter different loads.
"""
from random import Random
from math import cos, sin

import numpy as np
from sculpt import Mesh, TAU, V, X, Y, Z, O, rgb, frame, unit, write


rng = Random(1719)
BARK = "73513b"
SAPWOOD = "d4a568"
TWIG = "594230"


def limb(part, points, color, segments=9):
    part.pipe([(*point,r) for point,r in points],color,steps=3,segments=segments,
              hint=frame(points[-1][0]-points[0][0])[0],uv=(2.,0.))


def stem(part, base, tip, width, color):
    limb(part,[(base,width),(tip,.004)],color,segments=5)


def leaf(part, start, axis, side, size):
    d=unit(axis)
    normal=unit(np.cross(d,side))
    width=size*rng.uniform(.166,.251)
    u=np.array([-1.,.0,1.])[None,:,None]
    t=np.array([.0,.29,.63,1.])[:,None,None]
    spread=np.array([.07,.918,1.,.029])[:,None,None]
    position=start+t*d*size+u*spread*side*width
    position+=normal*(.04*t*t-.014*np.abs(u)*spread)
    position-=Y*.057*t*t
    uv=np.stack(np.meshgrid([.0,.5,1.],[.0,.29,.63,1.]),axis=-1)
    ink=rng.choice(["64703b","8d9142","657742","4e6433","91a44c"])
    part.sheet(position,rgb(ink)*(.73+.34*t),uv)


def flush(part, base, tip):
    stem(part,base,tip,.021,TWIG)
    d=unit(tip-base)
    u,v=frame(d)
    for i in range(7):
        t=(i+.75)/8
        phi=i*2.378
        start=base+t*(tip-base)
        n=u*sin(phi)+v*cos(phi)
        leaf(part,start,n+d*.53,unit(np.cross(n,d)),rng.uniform(.241,.468))


def branches():
    part=Mesh("Forks")
    leaves=Mesh("Crown")
    limb(part,[(V(.027,.02,.026),.19),(V(-.062,.424,.03),.173),
               (V(.052,1.12,.022),.121),(V(.231,1.916,-.11),.089),(V(.34,2.7,-.1),.023)],BARK,15)
    for j in range(8):
        t=j/8
        a=j*2.38
        n=X*sin(a)+Z*cos(a)
        base=V(t*.16,.667+t*1.186,.0)
        edge=base+n*(.91+.46*rng.random())
        tip=edge+n*.203+Y*rng.uniform(.75,1.13)
        limb(part,[(base,.082),(base*.54+edge*.46+Y*.117,.056),(edge+Y*.39,.042),(tip,.013)],BARK,7)
        for i in range(4):
            twig=(edge+Y*.28)*(1.-i/4)+tip*(i/4)
            ray=n*.48+Y*rng.uniform(.02,.67)+np.cross(n,Y)*rng.uniform(-.57,.57)
            flush(leaves,twig,twig+ray)
            flush(leaves,twig+ray*.613,twig+ray*1.23+np.cross(n,Y)*rng.uniform(-.48,.48))
    for j in range(14):
        n=X*sin(TAU*j/14)+Z*cos(TAU*j/14)
        stem(part,n*.12+Y*.117,n*.17-Y*rng.uniform(.11,.43),.051,SAPWOOD)
    return part,leaves


def shaft():
    part=Mesh("Trunk")
    limb(part,[(V(-.11,-1.596,.021),.267),(V(-.053,-1.18,-.011),.223),
               (V(.036,-.61,.009),.196),(V(.027,.048,.026),.191)],BARK,15)
    for i in range(15):
        n=X*sin(i*TAU/15)+Z*cos(i*TAU/15)
        stem(part,n*.126-Y*.231,n*.156+Y*rng.uniform(.141,.31),.053,SAPWOOD)
    return part


def roots():
    part=Mesh("Roots")
    base=V(-.11,-1.53,.016)
    for i in range(12):
        phi=i*TAU/12
        n=X*sin(phi)+Z*cos(phi)
        across=np.cross(Y,n)
        a=base+n*.153
        b=base+n*.526-Y*.22
        c=base+n*rng.uniform(.86,1.29)-Y*rng.uniform(.352,.68)+across*.17
        d=c+n*.136-Y*.193
        limb(part,[(a,.131),(b,.073),(c,.038),(d,.016)],BARK,7)
        for j in range(4):
            start=b+(c-b)*(j+.27)*.23
            tip=start+n*.257+across*rng.uniform(-.417,.263)-Y*rng.uniform(.26,.55)
            stem(part,start,tip,.034,TWIG)
    return part


if __name__=="__main__":
    write("dandaka-sala",[roots(),shaft(),*branches()])
