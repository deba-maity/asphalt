"""Sugriva's outcrop and the sal uprooted at the last stand on Lanka."""
from math import cos, sin, tau
from random import Random

from coast import cluster, crown
from contact import contact
from faultline import LOAM, shard
from mesh import Part, add, tint
from rivers import tuft
from suvela import BASALT, BARK, CLAY, LEAF, ROOT, SLATE, chipped, edge, slabs, wall
from woodland import fern

INNER=('ca9653',3)
RIND=('503625',3)


def outcrop():
    """Leave the approach open in front of the low shelf.

    The supporting foot lands 0.751 m in front of the centre, exactly
    0.566 m lower than the boulder's pivot. Both heights are in metres.
    """
    m=Part()
    rng=Random(677)
    spine=list(edge(28,361))
    ring=[]
    for k,(y,width,depth,ink,light) in enumerate([
            (-.281,1.89,.583,CLAY,.68),(.239,1.74,.576,SLATE,.824),
            (.428,1.68,.617,BASALT,.741),(.577,1.71,.55,CLAY,.639),
            (.638,1.74,.611,SLATE,.782),(1.04,1.481,.592,SLATE,.881),
            (1.293,1.448,.625,BASALT,.849),(1.537,1.394,.613,CLAY,.799),
            (1.664,1.438,.791,SLATE,.86),(1.879,1.549,1.224,SLATE,.881),
            (1.948,1.487,1.191,BASALT,.919),(1.995,1.422,1.163,LOAM,1.)]):
        row=[]
        for u,v,chip,fall in spine:
            dy=fall*.26 if k<10 else .0
            d=depth if v>.0 else width*.922
            row.append((u*width*(1.+chip),y+dy,v*d*(1.+chip*.59)))
        if ring:wall(m,ring,row,ink,prev,light)
        ring,prev=row,light
    for j in range(len(ring)):
        m.face(LOAM,[(.0,1.995,.0),ring[j],ring[(j+1)%len(ring)]],shade=(1.,.886,.971))
    for side in (-1,1):
        for i in range(5):
            x=side*(1.286+.217*sin(i*2.046))
            z=-1.31+.519*i
            height=1.217+.54*cos(1.171*i)
            peak=slabs(m,rng,(x,.0,z),.614,height,.683,2.418*i,SLATE if i%2 else CLAY)
            if i%2==0:fern(m,peak,.736,i*2.415,True)
        for j in range(11):
            x=side*rng.uniform(1.48,2.18)
            z=rng.uniform(-1.53,.941)
            r=rng.uniform(.123,.457)
            chipped(m,rng,(x,.013,z),r,r*1.11,r*.91,BASALT)
            tuft(m,rng,(x,.211,z),rng.uniform(.31,.863),5)
    return m


def shadow():
    m=Part()
    contact(m,(.0,.0,-.339),(2.688,2.113),.643,solid=.451,count=14)
    contact(m,(.0,1.94,.0),(2.416,1.779),.617,solid=.592,count=14)
    return m


def bole(m):
    """The local origin must stay at the moving grip on the trunk."""
    joints=[(-1.191,.336),(-.84,.308),(-.37,.261),(.426,.229),(1.41,.21),
            (2.017,.183),(2.746,.176),(3.157,.143),(3.688,.133),
            (4.117,.11),(4.438,.114),(5.274,.084),(5.707,.067),(6.124,.042)]
    ring=[]
    for i,(y,width) in enumerate(joints):
        row=[]
        for j in range(16):
            a=tau*j/16
            r=width*(.981+.154*(j%2)+.081*cos(a*7.12+y*.917))
            row.append((r*sin(a)+.017*y*sin(y*1.18),y,r*cos(a)-.012*y*cos(y*1.417)))
        if ring:
            for j in range(16):
                k=(j+1)%16
                paint=tint(BARK,.884+.136*sin(2.871*j))
                m.face(paint,[ring[j],ring[k],row[k],row[j]],shade=(.88,.765,.88,1.))
        ring=row
    # A few ridges run over the thick lower trunk and buttress roots.
    for i in range(8):
        a=i*2.413
        p=(.394*sin(a),-1.111,.387*cos(a))
        q=(.204*sin(a),-.398+.107*cos(i),.204*cos(a))
        m.branch(RIND if i%2 else ROOT,p,q,.119,.023,6)


def uprooted(m,rng):
    shard(m,rng,(.0,-1.088,-.021),(.568,.409,.448),BASALT,11)
    for i in range(12):
        a=i*2.394
        with m.place((.0,-.711,.0),a):
            tip=(.077*sin(a),-.916+.196*sin(i*1.191),.756+.151*cos(a*2.19))
            p=(.0,.106,.119)
            q=(.037,-.359,.371)
            s=(.086,-.594,.617)
            m.branch(BARK,p,q,.154,.105,7)
            m.branch(RIND,q,s,.113,.076,6)
            m.branch(BARK,s,tip,.084,.041,6)
            m.branch(INNER,tip,add(tip,(.036,-.106,.07)),.042,.021,5,caps=True)
            m.branch(ROOT,q,add(s,(.124,-.248,-.165)),.073,.021,5)
            m.branch(ROOT,s,add(tip,(-.173,-.163,.0)),.041,.016,5)
            if i%2==1:
                shard(m,rng,q,(.224,.23,.189),CLAY)
                cluster(m,q,1.267,.247,LEAF)


def sal():
    m=Part()
    rng=Random(6723)
    bole(m)
    uprooted(m,rng)
    for j in range(12):
        a=j*2.416
        r=.61 if j<9 else .39
        extent=r*(1.113+.38*sin(j*2.17))
        y=3.171+j*.237+.104*sin(j)
        p=(.0,y,.0)
        q=add(p,(extent*.447*sin(a),.382,extent*.426*cos(a)))
        head=add(p,(extent*sin(a),.679+.321*cos(j),extent*cos(a)))
        m.branch(BARK,p,q,.123-.005*j,.071,7)
        m.branch(BARK,q,head,.078,.034,6)
        if j%5==3:
            m.branch(INNER,head,add(head,(.067,.091,.016)),.044,.019,5,caps=True)
            continue
        crown(m,rng,head,r)
        for k in range(4):
            b=a+k*2.4
            bud=add(head,(.89*r*sin(b),.298*r*cos(k*1.84),.89*r*cos(b)))
            m.branch(ROOT,head,bud,.034,.018,4)
            cluster(m,bud,b,.47+.151*sin(2*j+k),tint(LEAF,rng.uniform(.81,1.13)))
        # Low hanging shoots bridge the space between leaf clusters.
        end=add(q,(.492*sin(a+.651),.047,.492*cos(a+.651)))
        m.branch(BARK,q,end,.048,.029,5)
        cluster(m,end,a+.58,.49,LEAF)
    return m


def parts():
    return {"SalPerch":outcrop(),"SalPerchShade":shadow(),"SalUprooted":sal()}
