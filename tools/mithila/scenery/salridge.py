"""Aerial silhouettes of the five figs and groves along the Godavari.

The flying viewpoint needs readable crowns from above. The five older
trees are branched individually, with curtain roots, while the sal and
flowering shrubs are repeated in compact clusters around them.
"""
from math import cos, sin, tau
from random import Random

from forestpass import joint, sprout
from mesh import Part, add
from palace_garden import limb, smooth, spray
from rivers import tuft

HEART = ('784e33',2)
ASH = ('796244',2)
FIBRE = ('724732',2)
DARK = ('624a41',14)
OXIDE = ('965e47',14)
SILT = ('928168',14)
LATE = ('77563f',14)


def crown(m,rng,p,size,kind,count):
    for i in range(count):
        angle = i*2.398+.41*p[1]+rng.uniform(-.183,.183)
        reach = size*rng.uniform(.693,1.217)
        lift = rng.uniform(-.46,.27)*reach
        tone = .678+.166*min(1.,p[1]/6.)+.107*sin(angle*1.483)
        spray(m,p,angle,lift,reach,reach*rng.uniform(.56,.77),kind,tone)


def figs():
    m,leaves = Part(),Part()
    rng = Random(3385)
    trunk = [(-.073,-.177,.0,1.211),(.114,.714,.072,.924),
             (-.152,2.553,.16,.773),(.121,4.101,-.08,.549),
             (.579,6.31,-.337,.301),(.291,8.134,.147,.062)]
    limb(m,smooth(trunk,3),ASH,11,ridges=.191)
    crown(leaves,rng,trunk[-1][:3],2.417,2,11)
    for j in range(7):
        a = tau*j/7
        x,z = sin(a),cos(a)
        limb(m,[(.0,1.9,.0,.46),(.738*x,.731,.664*z,.398),
                (1.336*x,.143,1.387*z,.316),(2.224*x,-.151,2.617*z,.186)],
             HEART,6,ridges=.119)
        start = trunk[2+j%3]
        h = 6.385+.967*sin(1.39*a+.337)+.581*cos(3.41*a)
        span = 3.397+.833*cos(a*1.77)
        mid = (.541*span*x,h*.872,.582*span*z)
        tip = (span*x,h,span*z)
        path = [(*start[:3],.491*start[3]),(1.066*x,start[1]+1.186,1.153*z,.226),
                (*mid,.146),(*tip,.038)]
        limb(m,smooth(path,2),ASH,7,ridges=.137)
        crown(leaves,rng,tip,2.146,j%3,7)
        shoulder = add(mid,(1.29*z,.631,-1.29*x))
        limb(m,[(*mid,.103),(*shoulder,.071)],HEART,6)
        crown(leaves,rng,shoulder,1.951,1 if j%2 else 2,6)
        if j not in (1,3,4):continue
        for k in range(3):
            base = add(mid,(-.116*z*k,.0,.116*x*k))
            y = -.021 if k==0 else 1.13+k*.817
            limb(m,[(*base,.061),(.97*base[0],.461*base[1]+.539*y,base[2],.037),
                    (base[0]-.113,y,base[2]+.047,.033)],FIBRE,4)
    return m,leaves


def grove():
    m,leaves = Part(),Part()
    rng = Random(2135)
    for j,(x,z,h) in enumerate([(-1.817,-.643,5.247),(1.147,-1.176,6.71),(.341,1.337,3.773)]):
        with m.place((x,0,z),j*1.748,h/6.),leaves.place((x,0,z),j*1.748,h/6.):
            trunk = [(.0,-.241,.0,.449),(.217,1.244,-.071,.273),
                     (-.16,3.24,-.113,.213),(.393,4.836,.034,.139),(.147,6.,.278,.031)]
            limb(m,trunk,ASH,7,ridges=.187)
            crown(leaves,rng,trunk[-1][:3],2.149,j%3,8)
            for k in range(4):
                a = 1.619*k
                x0,z0 = 1.544*sin(a),1.763*cos(a)
                y0 = 4.941+.783*sin(2.712*k+.871)
                base = trunk[2] if k%2==0 else trunk[3]
                tip = (x0,y0,z0)
                limb(m,[(*base[:3],.114),(.693*x0,y0-.624,.79*z0,.081),(*tip,.027)],HEART,5)
                species = 5 if j==2 and k%2 else (j+k)%3
                crown(leaves,rng,tip,1.967,species,6)
    return m,leaves


def rim():
    # The highest ledge, including the slope under the turf, stays
    # below the moving chariot and the full downward dodge.
    m = Part()
    rng = Random(4199)
    for j in range(11):
        x = 1.242*(j-5)
        z = .441*cos(2.437*j)+.616*sin(1.248*j)
        scale = .831-.472*cos(.527*j)
        step = .311+.271*sin(2.71*j)
        joint(m,rng,(x,-.421,z-1.41),2.21,scale*3.642+.44,2.42,.311*j,
              SILT if j%2 else LATE,True)
        joint(m,rng,(x,-.313,z+.991),1.94,scale*2.471+step,1.626,.462*j,
              OXIDE if j%3 else DARK,True,small=True)
        joint(m,rng,(x,-.217,z+2.317),1.421,1.11*scale+step,1.344,.313*j,LATE,small=True)
        if not j%2:
            tuft(m,rng,(x,.327,z+3.119),.839,7)
            sprout(m,rng,(x+.111,.0,z+3.511),.849,7)
    return m
