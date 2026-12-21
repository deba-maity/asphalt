"""The bow given at Agastya's hermitage. Full ornaments follow the two
real flexing limbs. Knot positions coincide with bow.gd's moving string.
"""
import numpy as np
from math import pi, sin, cos
from sculpt import X,Y,Z,O,TAU,V,Mesh,rgb,unit,write

WOOD="692f1c"
GOLD="f2bd57"
BRASS="bc6f34"
AMBER="f2b955"
LAPIS="276695"
JASPER="e23f31"
LEAF="2a9b95"
METAL=(1.,.0)
WRAP=(2.,.0)
BARK=(3.,.0)
STONE=(6.,.0)


def bow(side):
    half=Mesh("Upper" if side>0 else "Lower",morph="Loaded")

    def point(t):
        u=max(.0,min(1.,(t-.83)/.17))
        arc=-.205*(t*t+.25*sin(t*pi))+.066*u*u*(3.-2.*u)
        return V(.014*sin(pi*t),side*.73*t,arc)

    def width(t):
        return (.031-.026*t+.014*sin(pi*t)+.016*np.exp(-((t-.855)/.074)**2)+
                .011*np.exp(-((t-.178)/.031)**2))

    samples=np.linspace(0.,1.,46)
    half.pipe([(*point(t),width(t),width(t)*.546) for t in samples],WOOD,
              steps=1,segments=14,hint=Z,uv=BARK)
    for a,b,ink in [(.085,.149,LEAF),(.156,.212,BRASS),(.221,.246,GOLD),(.426,.449,GOLD),
                    (.631,.679,LEAF),(.705,.739,GOLD),(.801,.894,BRASS),(.936,.991,GOLD)]:
        half.pipe([(*point(t),width(t)*1.071,width(t)*.624) for t in np.linspace(a,b,6)],
                  ink,steps=1,segments=12,hint=Z,uv=METAL)
    for s in (-1,1):
        half.pipe([(*(point(t)+X*s*width(t)),.0028) for t in samples],GOLD,
                  steps=1,segments=6,hint=Z,uv=METAL)
        # Twin lotus petals sit over the enamel at each end.
        center=point(.86)+X*s*.024
        half.oval(center,V(.013,.041,.018),GOLD,7,uv=METAL)
        half.oval(center+X*s*.012,V(.008,.025,.014),LAPIS,7,uv=STONE)
        for j in range(4):
            n=Y*sin(pi*j*.5)+Z*cos(pi*j*.5)
            half.oval(center+n*.024+X*s*.009,V(.009,.007,.013),AMBER,5,n,hint=X,uv=METAL)
        half.pipe([(*(point(t)+Z*width(t)*.523+X*s*width(t)*.52*sin(18.*pi*t)),.0019)
                   for t in np.linspace(.24,.761,67)],AMBER,steps=1,segments=5,hint=X,uv=METAL)
    for j in range(8):
        t=.265+.064*j
        half.oval(point(t)+Z*width(t)*.611,V(.005,.009,.004),GOLD,4,uv=METAL)
    half.oval(point(.17)+Z*.027,V(.021,.023,.006),GOLD,8,uv=METAL)
    half.oval(point(.17)+Z*.032,V(.013,.015,.008),JASPER,7,uv=STONE)
    half.oval(point(.989),V(.013,.016,.017),BRASS,7,uv=METAL)
    points=np.array(half.verts)
    t=np.abs(points[:,1])/.73
    half.alternative=points-np.column_stack((np.zeros(len(t)),side*.73*.12*t*t,.17*t**1.7))
    return half


def complete(limbs):
    model=Mesh("Vishnu")
    for part in limbs:
        model.indices.extend(np.array(part.indices)+len(model.verts))
        model.verts.extend(part.verts)
        model.colors.extend(part.colors)
        model.uv.extend(part.uv)
    model.pipe([(0.,-.73,-.139,.0026),(0.,.73,-.139,.0026)],"f4e5ba",steps=1,segments=5,hint=X)
    for i in range(13):
        p=-.078+i*.012
        model.pipe([(.0,p,-.018,.031),(.0,p+.011,-.018,.031)],"255060" if i%3 else BRASS,
                   steps=1,segments=8,hint=X,uv=WRAP)
    return model


if __name__=="__main__":
    limbs=[bow(1),bow(-1)]
    write("dandaka-heirloom",limbs+[complete(limbs)])
