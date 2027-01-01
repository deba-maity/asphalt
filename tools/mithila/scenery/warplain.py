"""Two spurs of the fortified ridge outside Lanka's command ground.

Each arch is a through opening with a stone vault. The eastern walk is
continuous. On the west the last two arches end at an old rockfall. Stone
abuts the palisade below, then falls back to a low ridge above the beach.
"""
from math import cos, pi, sin, tau
from random import Random

from citadel import eaves, slit
from coast import cluster
from dawnwater import fig
from flight_earth import band
from fortress import (AGATE, BASALT, BLOOD, BRONZE, FRIEZE, GOLD, INDIGO,
                      RED, ROOF, SLATE, WOOD, arch_band, sconce, urn)
from mesh import Part, add, tint
from rivers import tuft
from suvela import chipped, slabs

SHALE = ('716859', 14)
RUST = ('995f49', 14)
SALT = ('998364', 7)
SHADOW = ('574c41', 14)
THORN = ('758738', 8)


def arcade():
    """One 6.48 m section of the lifted approach to the battlement."""
    m = Part()
    for side in [-1,1]:
        x = side*2.777
        m.box(BASALT,(x,3.111,0),(.926,7.2,2.794),lower=.389,upper=.884)
        m.box(SLATE,(x,.771,0),(.997,1.947,3.507),bevel=.118)
        m.box(AGATE,(x,2.961,0),(.949,.294,3.186))
        for y,width,height,depth,paint in [(1.72,1.009,.186,3.714,AGATE),
            (1.891,.994,.133,3.429,BRONZE),(3.119,.959,.141,3.197,SLATE)]:
            m.box(paint,(x,y,0),(width,height,depth))
        for j in range(3):
            m.box(AGATE,(x,4.391+.764*j,1.422),(.32,.531,.167),bevel=.028)
    # Continuous vaulted soffit, with the shadow deepening towards the
    # centre of the passage. The projecting outer ribs catch the sunlight.
    prev = []
    for j in range(17):
        a = j*pi/16
        y = 3.134+2.517*(.871*sin(a)+.129*(1.-abs(cos(a))))
        x = 2.314*cos(a)
        line = [(x,y,z) for z in (-1.394,-1.153,-.171,1.083,1.394)]
        if prev:
            light = (.71,.51,.351,.53,.816)
            for i,(u,v,r,s) in enumerate(zip(prev,prev[1:],line[1:],line)):
                m.face(AGATE,(u,v,r,s),shade=(light[i],light[i+1],light[i+1],light[i]))
            for side in (0,-1):
                u,v = prev[side],line[side]
                top = (u[0],6.687,u[2]), (v[0],6.687,v[2])
                m.face(BASALT,[u,top[0],top[1],v],reverse=side==0)
        prev = line
    arch_band(m,0,3.134,1.579,2.638,2.819,.297,AGATE,count=16,moulding=.217)
    arch_band(m,0,3.134,1.608,2.409,2.582,.079,BRONZE,count=16,moulding=.051)
    for i in range(-3,4):
        t = i*.332
        m.box(BRONZE,(2.46*sin(t),3.19+2.535*cos(t),1.617),(.12,.167,.118))
    for h,y,d,paint in [(.214,6.193,3.01,FRIEZE),(.393,6.522,3.328,SLATE),
                        (.131,6.777,3.51,BRONZE),(.114,6.897,3.38,AGATE)]:
        m.box(paint,(0,y,0),(6.48,h,d),repeat=13)
    for i in range(-2,3):
        x = i*1.282
        m.box(BASALT,(x,7.296,1.329),(.811,.726,.637),bevel=.076)
        m.box(AGATE,(x,7.687,1.329),(.883,.096,.761))
    return m


def watch():
    """Flag court under a small domed copper lantern and four water pots."""
    m = Part()
    m.profile(SLATE,0,0,[(-.391,3.671),(.631,3.738),(2.73,3.113),(7.736,2.981)],12)
    m.profile(AGATE,0,0,[(7.67,3.421),(7.997,3.451)],12,caps=True)
    for y,r,paint in [(2.167,3.311,BASALT),(2.436,3.352,BRONZE),
                      (5.914,3.111,AGATE),(6.439,3.187,FRIEZE),(7.173,3.25,AGATE)]:
        m.profile(paint,0,0,[(y-.191,r-.083),(y,r+.096),(y+.121,r-.041)],12,repeat=21)
    for i in range(12):
        with m.place(yaw=(i+.5)*tau/12):
            with m.place((0,3.244,3.011)):
                slit(m,0,0,.347,1.646,i%4==2)
            m.box(RED,(0,8.327,3.094),(.99,.747,.497),bevel=.077)
            m.box(BRONZE,(0,8.729,3.094),(1.123,.074,.591))
    for i in range(8):
        a = i*pi/4
        x,z = 1.593*sin(a),1.593*cos(a)
        m.profile(RED,x,z,[(7.927,.273),(8.287,.219),(8.348,.153),
                           (10.296,.121),(10.441,.217),(10.619,.284)],6)
        m.profile(BRONZE,x,z,[(10.19,.161),(10.316,.173)],7)
        if i%2:
            urn(m,1.264*x,7.973,1.264*z,.98,True)
    m.profile(SLATE,0,0,[(10.612,1.957),(10.921,2.63),(11.018,2.831)],16,caps=True)
    m.profile(BRONZE,0,0,[(10.913,2.786),(11.047,2.921)],16)
    m.profile(INDIGO,0,0,[(11.033,2.883),(11.563,2.147),(11.896,1.581),
                          (12.387,1.431),(12.824,1.082),(13.172,.637),
                          (13.317,.221)],16,flutes=.061)
    m.profile(BRONZE,0,0,[(11.754,1.742),(11.889,1.686)],16)
    urn(m,0.,13.137,0.,1.482,True)
    return m


def relay():
    """An open lintel on corbels with a watch lamp and a raised ensign."""
    m = Part()
    m.box(SLATE,(0.,3.657,0.),(3.432,7.894,3.769),bevel=.296,lower=.44)
    m.box(FRIEZE,(0.,6.436,0.),(3.675,.41,4.043),repeat=11)
    for i in [-1,1]:
        x = i*1.271
        m.box(AGATE,(x,6.973,2.196),(.624,.59,1.114),bevel=.088)
        m.box(BRONZE,(x,7.214,2.294),(.72,.163,1.29))
        for j in [-1,1]:
            m.profile(RED,x,j*1.65,[(7.381,.317),(7.873,.181),(9.478,.156),(9.711,.31)],7)
    m.box(BASALT,(0.,7.487,.0),(4.761,.473,4.764),bevel=.276)
    m.box(BRONZE,(0.,7.763,.0),(4.883,.13,4.89))
    m.box(BASALT,(0.,9.873,.0),(4.019,.416,4.079),bevel=.214)
    eaves(m,10.081,2.781,1.312,ROOF,False)
    eaves(m,11.37,1.552,.918,INDIGO,False)
    m.profile(RED,0,0,[(12.207,1.341),(12.418,.817),(12.749,.419)],4)
    m.branch(BRONZE,(0,12.607,0),(0,15.967,0),.093,.046,7,caps=True)
    for j in range(6):
        def edge(t,v):
            return (t*2.083,15.679-.321*t+v*(.718+.317*cos(4.4*t)),
                    .221*sin(7.421*t+v*.51))
        a,b = j/6,(j+1)/6
        m.face(BLOOD,[edge(a,-1),edge(b,-1),edge(b,0),edge(a,0)],
               [(a,1.),(b,1.),(b,0.),(a,0.)])
    for x in [-1.17,.0,1.17]:
        with m.place((0.,3.61,1.902)):slit(m,x,0.,.426,1.761,x==.0)
    sconce(m,0.,8.392,.0,1.21)
    return m


def cut():
    """The shattered end of the western gallery, seen in three-quarter."""
    m=Part()
    rng=Random(7336)
    m.box(BASALT,(-1.52,2.37,.0),(3.34,5.411,3.284),bevel=.147,lower=.413)
    for i in range(5):
        x=-2.706+1.21*i
        for j in range(4-i):
            h=4.941-.711*i+.595*j
            width=rng.uniform(1.37,1.89)
            with m.place((x,h,.13*i),rng.uniform(-.28,.31)):
                m.box(BASALT if j<2 else AGATE,(0.,0.,0.),(width,.693,3.187),bevel=.071)
    for i in range(26):
        x=rng.uniform(-2.517,2.319)
        y=max(.0,1.63-.614*x)
        z=rng.uniform(.03,2.531)
        r=rng.uniform(.41,1.249)
        chipped(m,rng,(x,y,z),r,1.317*r,1.128*r,RUST if i%2==0 else SHALE)
    m.branch(WOOD,(-2.39,6.04,1.23),(2.986,1.76,2.414),.26,.179,7)
    m.branch(WOOD,(-1.28,5.41,-.731),(1.492,.97,3.761),.17,.211,6)
    return m


def shelf(seed):
    """Follow the local +X axis along the colonnade. Roots, scrub and
    the chipped toe stones all rest on vertices from this same surface."""
    rng=Random(seed)
    ground, plants, leaves=Part(),Part(),Part()
    prev=[]
    for j in range(83):
        x=(j-41)*.617
        # The verge ends behind the existing pickets. The far slope
        # tucks into the Vatsa trees, well beyond the playable area.
        toe=7.771+.279*sin(x*.689+seed)+.307*cos(x*1.532-seed)
        ridge=4.973+.563*sin(.463*x-seed)+1.149*cos(.327*x+seed)+.583*sin(.81*x)
        gap=band(x,-11.,-3.)*band(x,8.,1.)
        ring=[]
        edge=band(abs(x),24.99,21.341)
        for k,(z,lift,pigment,light) in enumerate([
                (9.416,-.68,SHADOW,.44),(toe,.02,SHADOW,.61),(6.34,.18,RUST,.971),
                (5.57,.37,SHALE,.84),(5.413,.39,SHADOW,.627),(5.48,.46,SHALE,.796),
                (4.79,.549,SHALE,.923),(4.214,.573,RUST,.77),(3.27,.417,RUST,.691),
                (1.871,.29,SHADOW,.612),(.0,.274,SHADOW,.59),(-1.877,.342,SHADOW,.577),
                (-3.741,.673,SHALE,.769),(-4.26,.756,SHALE,.741),(-4.794,1.047,RUST,.974),
                (-5.831,1.171,SHALE,.931),(-7.317,1.193,RUST,1.),(-9.147,.86,RUST,.991),
                (-11.24,.491,SHALE,.821),(-13.143,-.447,SHADOW,.461)]):
            wav=sin(.767*x+.623*z)+.367*cos(2.953*x+.436*z)+.738*sin(.442*x+.114*z+seed)
            dx=x+.079*sin(1.74*z+seed)+.094*cos(1.268*x-.337*z)
            dz=z+.41*wav+.182*sin(1.39*x+1.277*z)
            y=lift*ridge+.157*wav+.071*sin(x*2.176+z)
            if z>1.9:y+=gap*(.63+.527*sin(x))*band(z,7.,3.84)
            if z<-.1:
                y+=band(-z,.47,4.15)*(.729*sin(1.329*x-.561*z)+.617*cos(2.76*x+.924*z)+.174*wav)
            p=dx,edge*(y+.71)-.71,dz
            ring.append((p,pigment,light))
        if prev:
            for a,b,c,d in zip(prev,ring,ring[1:],prev[1:]):
                ink=tint(d[1],.923+.077*cos(x*.45)+.086*sin(x*3.68))
                ground.face(ink,[a[0],b[0],c[0],d[0]],shade=(a[2],b[2],c[2],d[2]))
        prev=ring
        if edge<.41:continue
        if j%3==0:
            p=ring[3][0]
            r=.814+.658*cos(j*2.683)
            slabs(ground,rng,add(p,(0.,-.771,.0)),1.067,1.047+r*.47,1.021,.311*sin(j),SHALE)
        if j%4==1:
            p=ring[12][0]
            slabs(ground,rng,add(p,(.0,-1.71,.0)),2.681,rng.uniform(2.381,5.71),1.73,.41*sin(x),SHALE)
        if j%4 in (0,1) and rng.random()>.231:
            p=ring[1][0]
            chipped(ground,rng,p,.811,rng.uniform(.263,.686),.641,SALT if j%3 else RUST)
        if j%3:
            p=ring[2][0]
            tuft(plants,rng,add(p,(.0,-.071,.0)),.719+.217*cos(x),7)
        if j%5 in (1,3):
            p=ring[7 if j%2 else 6][0]
            for t in range(4):
                cluster(plants,p,1.42*t+x,.836+.211*sin(x*.717+t),THORN)
        if (j+seed)%6==3:
            p=ring[15 if j%5 in (1,2) else 16][0]
            fig(plants,leaves,p,rng.uniform(1.479,3.071),seed+j*3)
    return ground,plants,leaves


def parts():
    east,thicket,sprays=shelf(3442)
    west,clumps,leaves=shelf(149)
    return {"PlainWalk":arcade(),"PlainLight":watch(),"PlainRelay":relay(),
            "PlainBreak":cut(),"PlainSpur":east,"PlainBrush":thicket,"PlainSprays":sprays,
            "PlainRise":west,"PlainTrees":clumps,"PlainLeaves":leaves}
