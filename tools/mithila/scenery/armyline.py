"""Outside the playable lanes of the Lanka battlefields.

The last three spans of the causeway carry the same five-wide grid as
Nala's crossing: stone blocks, sal logs and reed mats. The screen of
stakes and the open-sided observation posts look toward the city.
"""
from math import cos, pi, sin, tau
from random import Random

from contact import contact, trunk
from fortress import AGATE, BASALT, BLOOD, CANVAS, CLAY, COILED, CORD, FLAME, HEM, PLATE, SLATE
from mesh import Part, add, tint
from palace import BRONZE, GOLD, WOOD, urn
from rivers import line, tuft
from suvela import chipped

LANE=2.042
SPAN=2.729
LEVEL=1.248
RUSH=('827143',14)
OLIVE=('707748',3)
PICKET=('886244',3)
ORE=('695748',14)
DUST=('b6916b',7)
BED=('987451',14)
WATER=('447c80',0)


def edge(x,side):
    return 2.693+.347*sin(.71*x+side*2.448)+.381*cos(1.351*x*side)+.166*sin(x*2.719)


def cove():
    """A shallow inlet tucked under the approach and both lips of sand."""
    m=Part()
    for i in range(24):
        for j in range(9):
            x=(i-12)*1.781
            z=(j-4.5)*1.117
            m.face(WATER,[(x,.0,z),(x,.0,z+1.117),(x+1.781,.0,z+1.117),(x+1.781,.0,z)],
                   [(x,z),(x,z+1.117),(x+1.781,z+1.117),(x+1.781,z)])
    return m


def sand():
    m=Part()
    rng=Random(64651)
    for side in (-1,1):
        prev=[]
        n=68
        for i in range(n+1):
            x=side*(i-n*.5)*.673
            margin=edge(x,side)
            closing=max(.0,min(1.,(abs(x)-18.35)/1.97))
            height=.177*sin(.536*x)+.063*cos(1.372*x)
            toe=6.14+.43*sin(x*1.626+side)+.24*cos(x*1.332)
            if side<0 and abs(abs(x)-7.541)<1.71:toe=5.389
            points=[(.0,-.127),(margin-.607,.047),(margin,.243),
                    (margin+.416,.386+height*.319),(margin+1.317,.621+height),
                    (5.121,.426+height*.373),(toe,-.079)]
            row=[]
            for j,(z,y) in enumerate(points):
                if j<5:y+=closing*.496
                if abs(x)>22.058:y-=.694
                p=x,y,side*z
                row.append(p)
            if prev:
                for k in range(len(row)-1):
                    points=[prev[k],prev[k+1],row[k+1],row[k]]
                    paint=DUST if k<4 else BED
                    m.face(paint,points,[(.183*u,.193*v) for u,_,v in points])
            prev=row
    for j in range(28):
        s=(-1)**j
        x=(1 if j%4<2 else -1)*rng.uniform(6.32,19.977)
        depth=edge(x,s)+rng.uniform(-.17,.289)
        y=.195
        chipped(m,rng,(x,y,s*depth),.441+.271*cos(j),.647,.511,ORE)
        for k in range(2):
            tuft(m,rng,(x+.116*k,y+.061,s*(depth+.217)),rng.uniform(.426,.791),5)
    # Break the lip where the packed earth meets the channel, between
    # the posts and approach steps. Leave the abutment free of rushes.
    for i in range(47):
        side=(-1)**i
        x=(1 if i%4<2 else -1)*rng.uniform(5.761,21.138)
        if side<0 and abs(abs(x)-7.541)<1.43:continue
        depth=side*rng.uniform(5.253,6.347)
        if i%4==1:
            chipped(m,rng,(x,.054,depth),.736,.326,.484,BED)
        tuft(m,rng,(x,.072,depth),rng.uniform(.48,.917),6)
    return m


def stepping_stone(m):
    # Softly bevel the corners while retaining the broad upper tread.
    hw,hz=LANE*.5-.013,SPAN*.5-.018
    m.box(BASALT,(0,-.831,0),(hw*1.956,1.473,hz*1.937),bevel=.194)
    m.box(AGATE,(0,-.128,0),(hw*2,.256,hz*2),bevel=.183)
    for j in range(3):
        for side in (-1,1):
            x=side*hw*.946
            z=(j-1)*.674
            m.branch(SLATE,(x*.941,-1.477,z),(x,-.183,z),.336,.214,6)


def beam_row(m,reed):
    for side in (-1,1):
        p=(0,-.373,side*.861)
        m.branch(PICKET,add(p,(-1.066,0,0)),add(p,(1.066,0,0)),.163,.177,7)
        for s in (-1,1):
            x=side*.824
            m.branch(WOOD,(x,-1.531,.938*s),(x,-.284,.861*s),.187,.121,6)
    count=9 if reed else 6
    r=.489*LANE/count
    for i in range(count):
        x=(2*i+1-count)*r
        colour=tint(OLIVE if reed else WOOD,.887+.079*(i%4))
        m.branch(colour,(x,-r,-1.339),(x,-r,1.339),r,r*.964,6,caps=True)
    for s in (-1,1):
        m.branch(CORD,(-.992,.0,s*.971),(.992,.0,s*.971),.048,.047,5)


def bridge():
    m=Part()
    for i,row in enumerate(("RRTRR","TBRBT","RRTBR")):
        for j,material in enumerate(row):
            with m.place(((j-2)*LANE,LEVEL,(i-1)*SPAN)):
                if material=='R':stepping_stone(m)
                else:beam_row(m,material=='B')
    for side in (-1,1):
        for j in range(4):
            x=5.011*side
            z=(j-1.5)*SPAN
            m.branch(PICKET,(x,-.271,z),(x,2.44,z),.164,.113,7,caps=True)
            m.profile(CORD,x,z,[(1.773,.153),(1.889,.144),(1.922,.162),(1.984,.146)],7)
            if j:
                line(m,(x,1.938,z-SPAN),(x,1.938,z),.368,.044,CORD)
            if j in (0,3):
                urn(m,x,2.371,z,.617,True)
        # Stagger the abutment stones and alternate the timber nosings.
        for j in range(7):
            h=LEVEL-(j+.64)*.157
            split=.461*side*(-1)**j
            edges=[-5.094,-2.611+split,.0+split,2.611+split,5.094]
            for k,(a,b) in enumerate(zip(edges,edges[1:])):
                paint=tint(AGATE,.99+.167*sin(3.784*j+4.152*k))
                m.box(paint,((a+b)*.5,h-.623,(4.297+.37*j)*side),
                      (b-a-.009,1.246,.389),bevel=.052)
            if j%2==0:
                m.branch(WOOD,(-5.079,h-.041,(4.478+.37*j)*side),
                         (5.079,h-.041,(4.478+.37*j)*side),.071,.069,6,caps=True)
            for s in (-1,1):
                m.box(BASALT,(5.131*s,h-.461,(4.283+.37*j)*side),(.452,1.31,.427),bevel=.076)
                m.box(SLATE,(5.131*s,h+.22,(4.283+.37*j)*side),(.583,.089,.424),bevel=.062)
    return m


def pole(m,x,z,h):
    m.branch(PICKET,(x,-.269,z),(x,h,z),.186,.114,7,caps=True)
    for y in (.294,1.772,3.693,h-.127):
        m.profile(CORD,x,z,[(y-.116,.189),(y,.182),(y+.013,.201),(y+.086,.189)],7)


def pennant(m,p):
    with m.place(p):
        m.branch(BRONZE,(0,0,0),(1.476,0,.0),.067,.047,6)
        for j in range(6):
            u,v=j/6,(j+1)/6
            def point(x,t):
                return x*1.337,-1.793*t+.49*t*x,.073*sin(7*x)+t*.121*cos(8*x)
            m.face(BLOOD,[point(u,1),point(v,1),point(v,0),point(u,0)],
                   [(u,1),(v,1),(v,0),(u,0)])


def lookout():
    m=Part()
    w,d=1.439,1.576
    for s in (-1,1):
        for t in (-1,1):pole(m,s*w,t*d,6.812)
        for h in (.15,3.689,4.312):
            m.branch(WOOD,(w,h,s*d),(-w,h,s*d),.127,.134,6,caps=True)
            m.branch(WOOD,(s*w,h,d),(s*w,h,-d),.127,.134,6,caps=True)
        for k in (-1,1):
            m.branch(PICKET,(s*w,.628,k*d),(s*w,3.718,-k*d),.089,.076,6)
            m.branch(PICKET,(k*w,.628,s*d),(-k*w,3.718,s*d),.094,.081,6)
    # Woven screens protect the watchers, leaving a deep open strip.
    m.box(WOOD,(0,3.877,0),(3.713,.223,3.971))
    for n in range(4):
        with m.place(yaw=n*pi*.5):
            z=d if n%2==0 else w
            h=w if n%2==0 else d
            m.box(CANVAS,(0,4.426,z),(2*h,.867,.107))
            m.branch(WOOD,(-h-.281,4.906,z),(h+.281,4.906,z),.097,.116,7)
            m.branch(WOOD,(-h-.463,6.846,z),(h+.463,6.846,z),.107,.123,7)
            for j in range(9):
                x=(j-4)*h*.234
                m.branch(PICKET,(x,4.031,z+.083),(x,4.883,z+.071),.043,.046,5)
            m.face(RUSH,[(-2.189,6.807,2.189),(2.189,6.807,2.189),
                         (.721,8.334,.721),(-.721,8.334,.721)])
            m.branch(WOOD,(-2.211,6.781,2.219),(-.581,8.432,.581),.117,.063,7)
            for j in range(12):
                x=j/11-.5
                p=(4.317*x,6.771+.056*sin(2.44*j),2.222)
                q=(1.384*x,8.319,.772)
                m.branch(tint(RUSH,.791+.18*sin(j)),p,q,.078,.049,5)
            m.face(HEM,[(-2.197,6.38,2.187),(2.197,6.38,2.187),(2.197,6.82,2.187),(-2.197,6.82,2.187)])
    for side in (-1,1):
        m.branch(WOOD,(.44*side,-.12,-2.183),(.44*side,4.636,-1.597),.083,.073,6)
    for j in range(10):
        y=.337+j*.389
        z=-2.131+.124*y
        m.branch(PICKET,(-.54,y,z),(.54,y,z),.061,.067,5,caps=True)
    m.box(PICKET,(0,8.334,0),(1.537,.172,1.484))
    m.branch(PICKET,(0,8.14,0),(0,11.336,0),.119,.073,7)
    m.profile(BRONZE,0,0,[(8.374,.711),(8.932,.23),(9.044,.146)],8)
    urn(m,0,11.283,0,.693,True)
    pennant(m,(.0,11.164,.0))
    return m


def look_shadow():
    m=Part()
    contact(m,(0.,.0,.0),(2.851,3.034),.69,solid=.467)
    contact(m,(0.,6.799,.0),(3.337,3.174),.517,solid=.531)
    for x in (-1.439,1.439):
        for z in (-1.576,1.576):
            trunk(m,(x,.0,z),(x,6.812,z),.231,.43)
    return m


def collecting():
    """Soldiers' stakes and a low parapet broken by small drain paths."""
    m=Part()
    rng=Random(826)
    for j in range(8):
        x=(j-3.5)*1.34
        r=rng.uniform(.614,1.149)
        chipped(m,rng,(x,.096,0),1.267,r,.933,ORE)
        if j!=2:
            p=(x,-.211,.0)
            q=(x+.197,.794+r,-.574)
            m.branch(WOOD,p,q,.123,.107,7)
            m.branch(PLATE,q,add(q,(.04,.537,-.127)),.137,.016,6)
            for k in (0,1):
                h=.894+.046*k
                m.branch(CORD,(x+.121,h,-.284),(x+.131,h+.043,-.291),.139,.141,6)
        for k in range(3):
            tuft(m,rng,(x+k*.197,.084,.862),rng.uniform(.317,.816),6)
    m.branch(PICKET,(-5.334,.979,-.291),(5.227,1.077,-.411),.126,.108,7,caps=True)
    return m


def station():
    """Stores of sal wood, spare lashings and wicker for a broken span."""
    m=Part()
    for x in (-2.881,.0,2.881):
        for s in (-1,1):
            p=(x,-.174,s*1.51)
            q=(x,2.813+.377*s,s*1.51)
            m.branch(WOOD,p,q,.121,.087,7)
            m.branch(CORD,add(q,(0,-.17,0)),q,.106,.113,6)
            m.branch(PICKET,add(q,(0,-.617,0)),add(q,(0,-.147,-.761*s)),.069,.081,6)
        m.branch(WOOD,(x,2.331,-1.934),(x,3.271,1.907),.131,.107,7)
    for s in (-1,1):
        h=2.721+.398*s
        m.branch(WOOD,(-3.321,h,1.567*s),(3.321,h,1.567*s),.117,.104,7)
    for j in range(20):
        def point(u,v):
            return ((u-.5)*6.746,3.371-v+.067*cos(u*tau*10)-.186*sin(pi*v),1.929-v*3.921)
        u,v=j/20,(j+1)/20
        for i in range(5):
            a,b=i*.2,(i+1)*.2
            m.face(CANVAS,[point(u,a),point(v,a),point(v,b),point(u,b)],
                   [(u,a),(v,a),(v,b),(u,b)])
        def hem(t):
            return add(point(t,0),(.0,-.363+.076*cos(t*tau*10),.027))
        m.face(HEM,[hem(u),hem(v),point(v,0),point(u,0)],[(u,1),(v,1),(v,0),(u,0)])
    for k in range(4):
        for i in range(5-k):
            p=(-1.713+.22*k+i*.39,.177+k*.317,.94)
            m.branch(tint(WOOD,.941+.097*i),p,add(p,(0,.073,-2.184)),.193,.167,8,caps=True)
            m.branch(CORD,p,add(p,(0,.0,.039)),.138,.126,8,caps=True)
    for j in range(3):
        x,z=1.446+.74*(j%2),.317-1.138*(j//2)
        h=1.214+.097*j
        m.profile(CLAY,x,z,[(.0,.228),(.117,.317),(h*.816,.436),(h,.287)],9,caps=True)
        for y in (h*.71,h*.761,h*.947):
            r=.346 if y>h*.8 else .443
            m.profile(COILED,x,z,[(y,r),(y+.038,r)],9)
    return m


def shade():
    m=Part()
    contact(m,(0.,.0,0.),(4.163,2.774),.61,solid=.447)
    contact(m,(0.,2.672,0.),(4.371,2.863),.51,solid=.418)
    return m


def braziers():
    m=Part()
    m.box(SLATE,(0,.117,0),(.817,.343,.774),bevel=.114)
    m.profile(BRONZE,0,0,[(.221,.347),(.4,.226),(.921,.139),(1.049,.341),(1.211,.533)],9)
    m.profile(GOLD,0,0,[(1.063,.41),(1.113,.486),(1.217,.587)],9)
    for j in range(8):
        a=tau*j/8
        p=(.26*sin(a),1.179,.26*cos(a))
        q=(.119*sin(a),1.439,.131*cos(a))
        r=(.216*sin(a),1.926+.211*sin(4.93*j),.219*cos(a))
        m.branch(FLAME,p,q,.183,.153,5)
        m.branch(FLAME,q,r,.153,.011,5)
    return m


def parts():
    return {"ArmyCauseway":bridge(),"ArmyInlet":cove(),"ArmyMouth":sand(),
            "ArmyLookout":lookout(),"ArmyWatchShade":look_shadow(),"ArmyFence":collecting(),
            "ArmyStore":station(),"ArmyStoreShade":shade(),"ArmyBrazier":braziers()}
