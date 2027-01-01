"""Two paths to the Godavari and the dew by the last conversation.

+Z is uphill. The path section rides within a centimetre of the flat
walk surface. Beyond the stop line the last treads drop into the river.
"""
from math import cos, exp, sin, tau
from random import Random

from ashram import CLAY, GOURD, jar
from mesh import Part, add, mul, sub, tint
from palace_garden import limb, smooth, spray
from rivers import rush, stone, tuft
from streambed import smooth as fade
from watchwater import slab
from woodland import fern, ginger

HEART = ('7b573d',2)
VEIN = ('a78761',2)
DAMP = ('644125',2)
BASALT = ('837566',7)
SILT = ('d5ab7d',7)
PLUME = ('fff4d9',8)
AWN = ('e1dfae',8)
PITH = ('9e9f62',8)


def tree():
    """Old bank fig. An upper limb supports three aerial roots over
    the open stair and a lateral runner knots the treads together.
    """
    base = Part()
    leaves = Part()
    rng = Random(14082)
    lead = [(-4.72,-.365,3.69,1.131),(-4.604,.187,3.642,.961),
            (-4.735,1.04,3.473,.768),(-4.432,2.43,3.319,.691),
            (-4.419,3.71,3.83,.593),(-4.102,4.884,4.19,.426),
            (-4.232,6.993,3.781,.291),(-3.812,8.536,3.492,.166),
            (-4.11,9.311,3.272,.062)]
    limb(base,smooth(lead,3),HEART,29,ridges=.193,phase=.917)
    for i in range(13):
        yaw = tau*i/13+rng.uniform(-.182,.16)
        span = rng.uniform(2.187,3.48)
        with base.place((-4.61,.0,3.649),yaw=yaw):
            path = [(-.061,2.916,.041,.179),(-.11,2.083,.336,.226),(-.072,1.311,.643,.311),
                    (.151,.412,.872,.391),(.058,.171,span*.579,.287),
                    (.211,.041,span*.746,.191),(.087,-.131,span,.064)]
            limb(base,smooth(path,3),tint(HEART,.89+.013*i),9,flatten=True,phase=yaw)
    path = [(-4.349,1.539,3.41,.261),(-3.544,.47,3.29,.341),
            (-2.36,.227,3.66,.251),(-1.682,.187,3.071,.23),
            (-1.451,.087,2.461,.177),(-1.236,.126,1.69,.171),
            (-1.37,.09,.656,.142),(-1.173,.037,.16,.128),
            (-1.354,-.093,-.768,.086),(-1.116,-.327,-1.28,.047)]
    limb(base,smooth(path,4),HEART,11,flatten=True,ridges=.151)
    # Only woody ridges show through between the thin exposed strata.
    for i in range(6):
        z = 2.481-.541*i
        y = -.131 if i==5 else -.017
        path = [(-1.461,y+.157,z,.13),(-1.021,y+.024,z-.093,.116),
                (-.37,y-.016,z+.059,.077),(.416,y-.02,z-.017,.085),
                (1.096,y+.059,z+.032,.12),(1.56,y+.061,z-.221,.097),
                (1.811,y-.151,z-.473,.039)]
        limb(base,smooth(path,3),DAMP if i>3 else HEART,9,flatten=True,phase=i)
    shoulder = [(-4.471,2.936,3.513,.486),(-3.34,3.541,3.102,.43),
                (-2.19,3.846,2.26,.337),(-.416,4.377,2.472,.279),
                (1.671,4.583,2.04,.217),(2.834,4.239,2.42,.197),
                (3.98,4.886,2.13,.121),(5.639,4.99,2.857,.059)]
    limb(base,smooth(shoulder,4),HEART,16,ridges=.097,phase=.91)
    for i in (2,4,5):
        x,h,z,r = shoulder[i]
        end = .67 if i==4 else -.084
        for j in range(5):
            dx = .068*(j-1)
            dz = .116*sin(1.728*j)
            low = end if j==0 else rng.uniform(.43,3.141)
            path = [(x+dx,h,z+dz,.128 if not j else .041),
                    (x+dx+.087,h-.649,z+dz-.04,.107 if not j else .033),
                    (x+dx-.043,low+.396,z+dz+.017,.078 if not j else .021),
                    (x+dx+.091,low,z+dz,.193 if not j and low<0 else .007)]
            limb(base,smooth(path,2),HEART,8 if j==0 else 5,phase=i+j)
    for i in range(18):
        if i<5:
            origin = shoulder[i+3]
            angle = i*2.417
            span = rng.uniform(.967,2.077)
        else:
            origin = lead[4+(i-5)//4]
            angle = i*2.3999
            span = rng.uniform(2.81,4.713)*(1.-.03*(i-5))
        with base.place(origin[:3],angle),leaves.place(origin[:3],angle):
            dy = rng.uniform(1.169,2.077)
            r = min(.313,origin[3]*.666)
            fork = [(0,0,0,r),(.276,.61*dy,.278*span,.817*r),
                    (.032,.872*dy,.574*span,.579*r),(.23,1.12*dy,.881*span,.371*r),
                    (.111,dy,span,.024)]
            limb(base,smooth(fork,2),HEART,8)
            for k in (-1,0,1):
                tip = (k*rng.uniform(.926,1.354),dy+rng.uniform(-.432,.79),span+.706)
                stem = fork[2 if k else 3]
                limb(base,[(*stem[:3],.051),(.57*tip[0],dy+.278,span,.048),
                           (*tip,.017)],VEIN,5)
                for j in range(7):
                    a = 2.397*j+rng.uniform(-.4,.4)
                    spray(leaves,tip,a,rng.uniform(-1.083,1.039),rng.uniform(1.34,2.241),
                          rng.uniform(.893,1.61),rng.choice([0,1,2]),.731+.397*i/18)
    return base,leaves


def paving(m,rng,x,z,dx,dz,top,paint,angle):
    """Low weathered edges. Keep the supporting surface level."""
    with m.place((x,top,z),angle):
        last = []
        plan = [(-.423,.481),(.264,.52),(.488,.31),(.466,-.267),
                (.291,-.51),(-.274,-.481),(-.511,-.31),(-.533,.212)]
        shape = [(dx*(u+rng.uniform(-.041,.043)),dz*(v+rng.uniform(-.032,.062))) for u,v in plan]
        for y,r,bright in ((-.419,1.026,.513),(-.054,1.,.777),(.0,.918,1.091)):
            ring = [(a*r,y,b*r) for a,b in shape]
            if last:
                for j,q in enumerate(ring):
                    m.face(paint,[last[j-1],last[j],q,ring[j-1]],shade=(dark,dark,bright,bright))
            last,dark = ring,bright
        for j,q in enumerate(ring):
            m.face(paint,[ring[j-1],q,(0,0,0)],shade=(1.012,1.042,1.156))


def stair():
    m = Part()
    rng = Random(6031)
    for j in range(9):
        z = 3.303-.54*j
        h = .004+.003*cos(j*2.623) if j<7 else [-.076,-.133][j-7]
        paving(m,rng,.07*sin(j),z,2.47+rng.uniform(-.27,.313),.576,h,
               tint(BASALT,rng.uniform(.781,1.173)),.064*cos(2.662*j))
    for side in [-1.,1.]:
        for i in range(17):
            z = -.78+.394*i
            x = side*rng.uniform(1.605,2.077)
            r = rng.uniform(.113,.459)
            y = -.279 if i<=1 else -.057
            stone(m,rng,(x,y,z),(1.3*r,.813*r,r),7)
            if i<3:
                rush(m,(x+.361*side,-.369,z),rng.uniform(.742,1.341),i*2.41,True)
            elif i%4==1:
                fern(m,(x+.24*side,-.037,z),.937,1.067,True)
            else:
                tuft(m,rng,(x-r*.237,-.037,z),r*2.224,8)
    for i in range(3):
        ginger(m,(-3.181+.33*i,-.026,4.513+.367*i),.84,2.32*i,True)
    return m


def stones():
    """Pale flat shelf split along a dark seam on the east landing."""
    rng = Random(3701)
    m = Part()
    for j in range(11):
        z = 6.486-j*.766
        seam = .384*sin(.614*j)+.183*cos(j*1.69)
        for side in [-1.,1.]:
            w = rng.uniform(1.069,2.036)-side*seam
            x = .17*sin(2.137*j)+seam+side*(.512*w+.033)
            y = rng.uniform(.002,.013) if j<9 else -.081-(j-9)*.063
            paving(m,rng,x,z,w,.77,y,tint(SILT,rng.uniform(.756,1.136)),
                   .083*cos(j*3.91))
    for sign in [-1.,1.]:
        for i in range(19):
            z = -.776+.366*i
            r = rng.uniform(.276,.684)
            x = sign*rng.uniform(2.11,2.793)
            paving(m,rng,x,z,1.29*r,1.188*r,r*.371-(.211 if i<3 else .013),
                   tint(SILT,rng.uniform(.53,.946)),.372*sin(i))
            if i%3 or i<2:
                tuft(m,rng,(x+sign*r*.571,-.093,z),.37+r*.49,8)
            else:
                r *= .343
                stone(m,rng,(x-sign*.456,-.078,z),(1.19*r,r,.734*r),7)
    # The jars share a single level ledge, just outside the path.
    paving(m,rng,1.991,3.941,1.563,1.219,.263,tint(SILT,.874),.071)
    for x,z,size in [(2.178,3.739,1.36),(1.753,3.827,1.129),(2.052,4.136,.893)]:
        with m.place((x,.263,z),scale=size):
            jar(m,(0,0,0),1.,CLAY if size>1. else GOURD)
            m.profile(('539689',7),0,0,[(.296,.064),(.34,.061)],12,caps=True)
    for i in range(29):
        side = 1. if i%2==0 else -1.
        z = rng.uniform(-.5,6.471)
        if side>0 and 3.336<z<4.831:continue
        r = rng.uniform(.046,.137)
        x = side*rng.uniform(1.686,2.161)
        stone(m,rng,(x,-.013,z),(1.21*r,.79*r,r),6)
    return m


def winter():
    """A tuft of kans grass with fine, frost-white seed heads."""
    m = Part()
    rng = Random(2881)
    for i in range(7):
        a = 2.4*i
        root = (.296*sin(a),-.047,.173*cos(a))
        size = rng.uniform(.431,.737)
        for j in range(12):
            b = j*2.397+1.38*a
            v = (sin(b),0,cos(b))
            spread = rng.uniform(.15,.594)
            h = size*(1.-.78*spread)*rng.uniform(.65,1.13)
            width = (.022*cos(b),0,-.022*sin(b))
            foot = add(root,mul(v,.061))
            knee = add(add(root,mul(v,.272*spread)),(.0,h*.789,.0))
            point = add(add(root,mul(v,spread)),(.0,h-.441*spread*spread,.0))
            ink = rng.choice([('b1c489',8),('97b174',8),('74864e',8)])
            m.face(ink,[sub(foot,width),add(foot,width),add(knee,width),sub(knee,width)],
                   uv=[(0,0),(1,0),(1,.51),(0,.51)],shade=(.41,.39,.769,.837))
            m.face(ink,[sub(knee,width),add(knee,width),point],
                   uv=[(0,.51),(1,.51),(.5,1.)],shade=(.784,.816,1.29))
        tip = (root[0]+.296*sin(a),size*1.19,root[2]+.193*cos(a))
        mid = add(mul(sub(tip,root),.627),root)
        mid = add(mid,(-.116,.072,.01))
        m.branch(PITH,root,mid,.013,.007,4)
        m.branch(PITH,mid,tip,.007,.004,4)
        axis = mul(sub(tip,mid),.914)
        for j in range(11):
            b = 2.4*j
            c = (.043*cos(b),.034,.047*sin(b))
            p = sub(tip,mul(axis,.069*j))
            foot = sub(p,mul(axis,.219))
            top = add(p,add(c,mul(axis,.392)))
            cross = (.016*sin(b),0,-.016*cos(b))
            m.face(PLUME if j<4 else AWN,[foot,add(p,cross),top,sub(p,cross)],
                   uv=[(.5,.04),(0,.4),(.5,1.),(1,.4)],shade=(.756,1.,1.187,.962))
    return m


# Bare stone ribs in the shallow channel divide the reflected tree line.
RIDGE = [
    (-5.161,1.34,.841,.497,.393,-.182),(-3.947,.97,1.223,.716,.681,-.221),
    (-2.833,1.619,.933,.436,.437,-.13),(-2.34,.317,1.768,1.173,1.466,-.43),
    (-1.19,-.531,1.371,.956,1.027,-.218),(-1.673,1.141,.979,.823,.775,-.399),
    (-.34,-1.139,1.12,.927,.719,-.246),(.432,-1.862,1.19,.491,.438,-.285),
    (.391,.411,.738,.437,.491,-.57),(1.193,-.03,.613,.52,.349,-.47),
    (2.435,-.741,.947,.817,.943,-.312),(3.19,-1.072,1.312,.661,.763,-.237),
    (3.962,-1.415,.962,.553,.423,-.217),(4.73,-1.697,.716,.362,.371,-.172),
    (5.13,1.331,.519,.327,.341,-.711),(3.72,1.648,.879,.437,.313,-.416)]


def narrows():
    """Tangent section at the river plane and its downstream lee."""
    m = Part()
    rng = Random(6672)
    for row in RIDGE:
        slab(m,rng,row)
    for i in range(13):
        x = -5.513+i*.861
        z = 1.137-.21*x+.197*sin(x*4.13)
        rush(m,(x,-.361,z),rng.uniform(.853,1.621),i*2.394,True)
        tuft(m,rng,(x,-.113,z+.131),.55,8)
    return m


def ripple():
    m = Part()
    rows = []
    for j in range(25):
        row = []
        z = .371*(j-12)
        for i in range(43):
            x = .414*(i-19)
            lip,lee = 7.,.0
            for cx,cz,w,d,h,a in RIDGE:
                u,v = x-cx,z-cz
                dx = (u*cos(a)-v*sin(a))/w
                dz = (u*sin(a)+v*cos(a))/d
                lip = min(lip,((dx*dx+dz*dz)**.5-.93)*(.653*d+.347*w))
                if u>.0:
                    wake = (v+.194*sin(2.03*u)) / (d+.219*u)
                    lee = max(lee,exp(-.227*u*u/(h+.41)-.921*wake*wake))
            edge = fade(.0,1.26,min(7.86+x,9.522-x,4.452-abs(z)))
            row.append(((x,.017,z),(lip,lee),edge))
        if rows:
            for i in range(42):
                xyz,uv,alpha = zip(rows[-1][i],row[i],row[i+1],rows[-1][i+1])
                m.face((.793,1.,1.,1.),xyz,uv=uv,shade=alpha)
        rows.append(row)
    return m


def parts():
    roots,leaf = tree()
    return {'FloodFig':roots,'FloodLeaves':leaf,'RootTreads':stair(),
            'SunlitSlabs':stones(),'WinterPlumes':winter(),
            'BasaltRun':narrows(),'NarrowsWake':ripple()}
