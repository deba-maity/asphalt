"""Last frame of the reed house, after the flood tore off its roof.

The downstream roof fragment remains in torrent.py. The spacing and
pitch of the stranded joists repeat here at their original full length.
The glistening water surface shares a coordinate system with the posts
so the simple reed and rafter reflections work from either approach.
"""
from math import cos, sin, tau
from random import Random

from ashram import jar
from mesh import Part, add, mul, tint
from rainhut import BEAM, HEART, CANES, BINDING, RUSH, MOSS, ENAMEL
from rivers import binding, rush, stone, tuft
from woodland import ginger

SOIL = ('695335',7)
PEAT = ('514830',7)
BANK = ('82603a',14)
SEDGE = ('5a622d',8)
DEEP = ('382f23',3)


def ring(m,water,rng,at,radius,wash,angle=0.,count=72):
    """Raise wet silt along one irregular rim from below the water.
    Fragments of grass mark the crest of each index of the wash."""
    rx,rz = radius
    with m.place(at,angle),water.place(at,angle):
        prev = []
        wet = None
        for j in range(count+1):
            a = tau*(j%count)/count
            u,v = sin(a),cos(a)
            w = .937+.097*sin(3.*a)+.067*cos(7.*a)+.041*sin(11.*a)+.024*sin(19.*a)
            x,z = rx*w*u,rz*w*v
            end = (x,.021,z)
            if wet:
                water.face(SOIL,[(.0,.021,.0),wet,end],
                           uv=[(.0,.0),(wet[0]/rx,wet[2]/rz),(x/rx,z/rz)])
            wet = end
            strength = .871+.183*sin(7.*a)+.252*cos(5.*a)
            width = wash*strength
            row = []
            for r,h in [(-.171,-.041),(-.04,.029),(.073,.041),(.411,.116),(.571,.128),(.944,.052),(1.101,-.068)]:
                level = h*width+.03 if .0<r<1. else h
                d = r*width*(1.+.179*cos(8.*r+43.*a))
                row.append((x+d*u,level,z+d*v))
            if prev:
                for k,pigment in enumerate([PEAT,SOIL,SOIL,BANK,SEDGE,SOIL]):
                    mat = tint(pigment,.964+.117*cos(3.493*j+1.716*k))
                    m.face(mat,[prev[k],prev[k+1],row[k+1],row[k]],
                           shade=(.696,1.,1.,.786))
            prev = row
            if not j or wash<.417:continue
            if j%2:
                p = (x+u*width*.617,.084*width,z+v*width*.617)
                r = rng.uniform(.051,.239)*wash
                stone(m,rng,p,(r,.83*r,.793*r),6)
            if j%3==1:
                tuft(m,rng,(x,.0,z),rng.uniform(.171,.409)*wash,7)
                if j%4==1:rush(m,(x,.0,z),.877*wash,a,True)


def splinters(m,rng,p,axis,r):
    for i in range(8):
        a = i*tau/8.
        origin = add(p,(-r*.76*cos(a),-.081,r*.763*sin(a)))
        end = add(origin,mul(axis,rng.uniform(.091,.28)))
        m.branch(RUSH if i%2 else CANES,origin,end,.036,.004,4)


def snag_mat(m,rng):
    """Wattle at the back. One end rests on a snapped door post."""
    for side in (-1.,1.):
        for i in range(26):
            t = i/25.
            x = 2.192*side
            z = -1.491+t*2.351
            h = 1.666-1.122*t+.117*cos(5.667*i)
            start = (x,.0,z)
            end = (x+side*(.029+.511*t*t),h,z+.079*sin(4.237*i))
            m.branch(CANES if i%2 else BEAM,start,end,.057,.041,6,caps=True)
        for i in range(6):
            p = (x,.169+i*.234,-1.594)
            q = (x+side*(.079+i*.021),.139+i*.123,.534)
            m.branch(BINDING,p,q,.024,.016,5)
    for i in range(42):
        x = -2.13+i*.104
        z = -1.367+rng.uniform(-.023,.023)
        h = 1.671+.123*sin(4.127*i)-.689*(i/42.)**2
        m.branch(tint(CANES,.872+.148*sin(i*.814)),(x,.013,z),(x+.069,h,z-.096),.057,.04,6,caps=True)
    for i in range(8):
        a,b = (-2.136,.14+.194*i,-1.268),(2.264,.12+.113*i,-1.31)
        m.branch(HEART if i%2 else BINDING,a,b,.036,.031,6)
    # Net droops into the water between a post and a broken beam.
    for i in range(15):
        t = i/14.
        p = (2.19+1.784*t,.91-.664*t-.139*sin(3.14159*t),1.372+.871*t)
        q = add(p,(-.041,.011-p[1],.387))
        m.branch(RUSH,p,q,.009,.009,4)
        if i:
            for s in [.0,.176,.407,.651,.869]:
                a = add(mul(prev[0],1.-s),mul(prev[1],s))
                b = add(mul(p,1.-s),mul(q,s))
                m.branch(RUSH,a,b,.014 if not s else .008,.008,4)
        prev = p,q


def house():
    m = Part()
    rng = Random(5931)
    for side in [-1.,1.]:
        x = side*2.183
        for z in [-1.431,1.367]:
            high = (2.341 if z<.0 else (2.411 if side<.0 else 1.031))
            p = (x,-.108,z)
            q = (x+.061*side,high,z-.047)
            m.branch(HEART,p,q,.146,.117,11,caps=True)
            m.branch(DEEP,p,add(p,(.0,.637,.0)),.153,.141,10,caps=True)
            binding(m,x,z,.507,.162,3)
            binding(m,x+.056*side,z-.036,high-.294,.144,4)
            splinters(m,rng,q,(.067,1.,-.079),.127)
        # Side rail and overhanging ends of the severed eaves.
        y = 2.143 if side<.0 else .139
        end = (x,y,1.783 if side<.0 else 3.046)
        m.branch(BEAM,(x,2.171,-1.69),end,.113,.084,9,caps=True)
        for j in range(5):
            point = add(end,(rng.uniform(-.067,.073),.031*sin(3.27*j),-.021))
            m.branch(CANES,point,add(point,(.036,-.088,rng.uniform(.11,.314))),.024,.006,4)
        m.branch(HEART,(x,.031,-1.571),(x,.654,1.588),.112,.071,8)
        m.branch(CANES,(x,.899,-1.424),(x+.062*side,2.153 if side<.0 else 1.514,-.191),.083,.063,7)
    for j in range(5):
        x = -.213+j*.212
        m.branch(BEAM,(x,.012,-1.433),(x+.11,3.353-.528*abs(x-.093),-1.464),.061,.051,8,caps=True)
    m.branch(BEAM,(-2.443,2.193,-1.432),(2.646,2.11,-1.417),.119,.097,9,caps=True)
    m.branch(CANES,(-2.417,2.197,-1.452),(.236,3.397,-1.449),.087,.098,8,caps=True)
    m.branch(CANES,(.19,3.376,-1.457),(2.43,2.166,-1.431),.091,.071,8,caps=True)
    m.branch(HEART,(-2.461,2.194,1.312),(2.474,.811,1.288),.107,.101,9,caps=True)
    m.branch(BEAM,(-2.122,.466,1.343),(.53,.047,3.41),.097,.061,7)
    m.branch(BEAM,(-4.779,.024,-.196),(-2.234,1.341,-1.4),.096,.137,8,caps=True)
    m.branch(HEART,(3.923,-.114,2.387),(3.974,.378,2.169),.083,.061,7,caps=True)
    snag_mat(m,rng)
    for i in range(48):
        p = rng.choice([(.14,.028,.571),(.637,.024,2.021),(-1.62,.027,-.157)])
        p = add(p,(rng.uniform(-1.074,1.119),.0,rng.uniform(-.671,.661)))
        q = add(p,(rng.uniform(.084,.773),rng.uniform(-.024,.009),rng.uniform(.21,.46)))
        m.branch(CANES if i%2 else MOSS,p,q,.018,.011,4)
    for x,z,h in [(2.916,-.115,1.621),(-1.381,.751,1.31),(.691,.377,.914)]:
        jar(m,(x,-.041,z),h,ENAMEL)
    # Torn strands of the thatch pulled through a broken beam.
    for i in range(35):
        p = (-2.224+rng.uniform(-.117,.183),2.17,-.847+i*.067)
        q = add(p,(-.183,-rng.uniform(.19,.781),.0))
        m.branch(tint(RUSH,rng.uniform(.664,.871)),p,q,.029,.009,4)
    return m


def swale():
    m,wet = Part(),Part()
    rng = Random(143)
    ring(m,wet,rng,(.0,.0,.0),(6.41,5.723),1.076)
    for x,z,yaw in [(-4.843,-.611,-.57),(4.41,1.973,-.341),(4.816,-.361,1.17),
                    (-.61,-3.341,.484),(-4.774,1.016,.184)]:
        with m.place((x,.0,z),yaw=yaw):
            stone(m,rng,(.0,.0,.0),(.481,.327,.367))
            stone(m,rng,(.233,.0,-.391),(.347,.217,.264))
            rush(m,(.427,.0,.0),.78,yaw,False)
            rush(m,(-.337,.0,.0),1.091,yaw+.427,True)
            ginger(m,(.17,.221,.064),.641,yaw,False)
    for i in range(28):
        x = rng.uniform(-2.,4.)
        z = rng.uniform(-4.168,-1.79)
        p = x,.028,z
        q = x+.41,.027,z-.361
        m.branch(CANES,p,q,.027,.019,4)
    return m,wet


def parts():
    bank,pool = swale()
    return {'DrownedFrame':house(),'RillVerge':bank,'RillWater':pool}
