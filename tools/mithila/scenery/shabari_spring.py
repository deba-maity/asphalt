"""Seven carved spouts feeding Shabari's tilting reed and two bowls."""
from math import sin, cos, pi, tau
from random import Random

from mesh import Part, add, mul, unit, sub, cross
from pampa import MOSS, SLATE, WARM, DARK, vines
from woodland import fern, ginger, ledge
from rivers import tuft
from coast import spur
from palace import FRIEZE, GOLD, BRONZE

LIME = ('eac37e',0)
SLIP = ('bb482a',5)
CLAY = ('e37a43',5)
TEAL = ('44775e',5)
REED = ('9d773c',3)
SEAM = ('574028',3)
HEMP = ('c89954',0)
MOUTH = ('332b21',0)
TILE = ('8b7058',7)


def socket(i):
    return .448*(i-3),1.073+.059*cos(1.27*i)+.053*(abs(i-3)/3),-1.273


def spout(m,i):
    """A scalloped disk and projecting bronze tube. The dark centre
    of the mouth coincides with the start of the falling stream.
    """
    x,y,z = socket(i)
    for j in range(9):
        a = j*tau/9
        v = (sin(a),cos(a),0.)
        u = (cos(a),-sin(a),0.)
        p = (x,y,z-.181)
        tip = add(p,mul(v,.171))
        side = add(p,mul(v,.087))
        peak = add(side,(.0,.0,.049))
        for sign in [-1.,1.]:
            q = add(side,mul(u,sign*.032))
            m.face(BRONZE,(p,q,peak),reverse=sign<0.)
            m.face(GOLD,(peak,q,tip),reverse=sign<0.)
    m.branch(BRONZE,(x,y,z-.211),(x,y,z),.083,.058,10,caps=True)
    m.branch(GOLD,(x,y,z-.041),(x,y,z+.006),.063,.071,10,caps=True)
    m.branch(MOUTH,(x,y,z+.006),(x,y,z+.011),.051,.046,10,caps=True)


def stones():
    m = Part()
    rng = Random(78315)
    # Individual treads turn up into the bank on each side of the water.
    for side in (-1,1):
        for i in range(8):
            p = side*(2.176+.186*i),.183*i,-.763-.391*i
            m.box(SLATE,add(p,(.0,-.409,.0)),(1.534,.867,.483),bevel=.049)
            m.box(WARM,p,(1.568,.137,.494),bevel=.041)
            m.box(MOSS,add(p,(.0,.021,.223)),(1.519,.043,.061))
        for j in range(5):
            x = side*(3.312+j*.336)
            z = -1.436-.689*j
            h = 1.73+j*.43+.64*sin(j*1.873)
            spur(m,rng,(x,-.287,z),(1.136,1.612),h,WARM if j%2 else SLATE,top=MOSS,count=7)
            if j%2:fern(m,(x,.171,z+1.637),1.339,.713*j,True)
        ledge(m,rng,(1.767*side,-.121,-2.916),(.873,2.411,1.069),SLATE,8)
        ginger(m,(1.711*side,.311,-1.533),1.047,1.219,True)
        fern(m,(1.341*side,.413,-1.39),.827,-.472,True)
    for i,(x,z) in enumerate([(-2.353,-4.464),(.137,-4.146),(2.073,-4.663)]):
        h = 3.074+.641*sin(1.147+i*2.714)
        ledge(m,rng,(x,-.114,z),(1.563,h,1.533),WARM if i==2 else SLATE,8,lean=-.127)
    m.box(DARK,(.0,.64,-1.993),(3.733,1.611,.977),bevel=.133)
    m.box(SLATE,(.0,.49,-1.83),(3.621,.744,.851),bevel=.087)
    m.box(FRIEZE,(.0,.748,-1.382),(3.167,.151,.117),repeat=12)
    m.box(WARM,(.0,1.391,-1.944),(3.863,.138,1.123),bevel=.061)
    for i in range(7):
        x,y,z = socket(i)
        m.box(TILE,(x,1.052,-1.667),(.443,.521,.421),bevel=.059)
        spout(m,i)
        tuft(m,rng,(x,1.396,-1.717),.474+.177*sin(3.117*i),7)
    for x in (-1.851,-1.596,-1.453,1.484,1.621,1.718):
        vines(m,rng,(x,1.477,-1.432),rng.uniform(.341,.918),pi)
    for side in [-1.,1.]:
        # Low sill behind the bowls. No stone spans the moving trough.
        m.box(SLATE,(.983*side,.091,-1.214),(1.152,.353,.397),bevel=.04)
        m.box(WARM,(1.294*side,.184,-1.281),(.461,.436,.486),bevel=.07)
        m.box(SLATE,(1.373*side,.039,-.726),(.399,.159,.724),bevel=.033)
        for j in range(4):
            tuft(m,rng,(1.37*side,.147,-.64-.071*j),.217+.146*sin(j),8)
    for j in range(9):
        x = (j-4)*.286
        m.box(TILE,(x,-.033,-.703),(.282,.088,.719),bevel=.041)
    # The reed swivels around this pin at its unchanged hand height.
    m.profile(SLATE,.0,-1.118,[(.0,.218),(.093,.231),(.161,.147),
              (.357,.116),(.491,.181),(.573,.117)],8,caps=True)
    m.branch(BRONZE,(.0,.516,-1.451),(.0,.516,-.839),.082,.063,10,caps=True)
    m.branch(GOLD,(.0,.516,-.969),(.0,.516,-.937),.088,.087,9,caps=True)
    return m


def reed():
    """The reed clips onto the two hand sockets, each displaced 16.8 cm
    from centre and 28 cm towards the gardener. The wet lip is at y=.087.
    """
    m = Part()
    def p(x,t,r):
        return x,.095-r*sin(t),r*cos(t)
    for j in range(14):
        a,b = pi*j/14,pi*(j+1)/14
        for r,colour,flip in [(.143,REED,False),(.126,HEMP,True)]:
            m.face(colour,[p(-.736,a,r),p(.736,a,r),p(.736,b,r),p(-.736,b,r)],reverse=not flip)
        for side in (-1,1):
            x = .736*side
            m.face(LIME,[p(x,a,.143),p(x,b,.143),p(x,b,.126),p(x,a,.126)],reverse=side>0.)
            # The water spills through a low notch in either cap.
            r = p(x,b,.126)
            q = p(x,a,.126)
            m.face(REED,[(x,.068,.0),q,r],reverse=side>0.)
    for side in (-1,1):
        z = side*.136
        m.branch(SEAM,(-.743,.094,z),(.743,.094,z),.018,.018,6,caps=True)
        for i in range(3):
            x = side*(.537+i*.027)
            for j in range(9):
                a,b = pi*j/9,pi*(j+1)/9
                m.branch(HEMP,p(x,a,.146),p(x,b,.146),.012,sides=4)
        x = side*.168
        m.branch(SEAM,(x,.021,.084),(x,.018,.28),.039,.037,7)
        m.branch(GOLD,(side*.297,.018,.28),(side*.336,.018,.28),.057,.059,8,caps=True)
    m.branch(REED,(-.349,.018,.28),(.349,.018,.28),.042,.042,9,caps=True)
    return m


def bowl():
    """Rolled terracotta edge, ochre slip and a hollow interior. Scaled
    from the same 1.53 units as the previous two placement targets.
    """
    m = Part()
    shape = [(-.006,.091),(.011,.112),(.053,.164),(.091,.19),(.119,.209),
             (.135,.218),(.148,.211),(.149,.192),(.134,.185),(.09,.152),
             (.058,.111),(.049,.069),(.044,.003)]
    m.profile(CLAY,.0,.0,shape,24)
    for h,r,colour in [(.018,.124,SLIP),(.062,.178,TEAL),(.101,.201,LIME),(.125,.216,GOLD)]:
        m.profile(colour,.0,.0,[(h,r),(h+.006,r+.004)],24)
    for j in range(18):
        a = tau*j/18
        with m.place(yaw=a):
            m.face(LIME,[(.0,.086,.193),(-.012,.077,.189),(.0,.069,.186),(.012,.077,.189)])
    return m


def wet_reed():
    m = Part()
    for j in range(32):
        x0 = -.731+1.462*j/32
        x1 = -.731+1.462*(j+1)/32
        for k in range(4):
            z0 = -.124+.062*k
            z1 = z0+.062
            def p(x,z):
                return x,.084+.0017*cos(17.*x+18.*z),z
            m.face((.377,.0,.0,1.),[p(x0,z0),p(x0,z1),p(x1,z1),p(x1,z0)],
                   uv=[(j/32,k/4),(j/32,(k+1)/4),((j+1)/32,(k+1)/4),((j+1)/32,k/4)])
    return m


def fill():
    m = Part()
    mid = (.0,.0,.0)
    for j in range(24):
        a,b = tau*j/24,tau*(j+1)/24
        m.face((.883,.0,.0,1.),(mid,(sin(a),.0,cos(a)),(sin(b),.0,cos(b))),
               uv=[(.0,.0),(sin(a),cos(a)),(sin(b),cos(b))])
    return m


def stream(m,start,end,radius,code):
    vec = sub(end,start)
    side = unit(cross(vec,(.0,1.,.0)))
    row = []
    for i in range(13):
        t = i/12
        other = unit(cross((vec[0],2*t*vec[1],vec[2]),side))
        centre = add(start,(t*vec[0],t*t*vec[1],t*vec[2]))
        prev,row = row,[]
        for j in range(7):
            a = tau*j/7
            r = radius*(1.-.192*t+.083*sin(17.17*t+3.26*j))
            n = add(mul(side,sin(a)),mul(other,cos(a)))
            row.append((add(centre,mul(n,r)),n))
        if prev:
            for j in range(7):
                points,normal = zip(prev[j-1],prev[j],row[j],row[j-1])
                m.face(code,points,normals=normal,
                       uv=[(j/7,t-1/12),((j+1)/7,t-1/12),((j+1)/7,t),(j/7,t)])


def jets():
    m = Part()
    for i in range(7):
        stream(m,socket(i),((i-3)*.197,.591,-.734),.026,(.121,(i+.5)/7,.0,1.))
    return m


def outlet():
    m = Part()
    stream(m,(.725,.603,-.734),(.701,.218,-.738),.034,(.626,.0,.0,1.))
    return m


def parts():
    return {"SpringSteps":stones(),"TiltReed":reed(),"CatchBowl":bowl(),
            "SevenStreams":jets(),"WetReed":wet_reed(),"BowlSurface":fill(),
            "ReedSpill":outlet()}
