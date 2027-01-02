"""Reusable 8 m sections for Matali's chariot.

The centre and both verges have identical end profiles. A slight shear in
the live transforms joins successive lengths along the campaign curves.
The gate and hazard silhouettes retain their original lane coordinates.
"""
from math import cos, pi, sin, tau
from random import Random

from fortress import AGATE, BASALT, BLOOD, PLATE, ROOF, SLATE, sconce
from mesh import Part, add, cross, tint, unit
from palace import BRONZE, FRIEZE, GOLD, SHADE, WOOD, urn
from rivers import stone

# Slots 0..10 in the road material. Fortress pieces use their usual paints.
EARTH = ('ac855f', 0)
VERGE = ('a58256', 1)
SAND = ('a78360', 2)
OAK = ('905533', 3)
BAND = ('db8e48', 4)
METAL = ('584646', 5)
ALARM = ('d23023', 6)
ARROW = ('ffc05e', 8)
PEARL = ('fff1ae', 9)
FIRE = ('fff6b6', 10)
SILL = ('947453', 12)
SPACING = 4.218


def strip(m, paint, coordinates, rows, height):
    """Use common vertex normals along each end, even over a wheel rut."""
    def sample(j,k):
        x=coordinates[j]
        z=-4.+8.*k/rows
        before=coordinates[max(0,j-1)]
        after=coordinates[min(len(coordinates)-1,j+1)]
        slope=(after-before,height(after,z)-height(before,z),0)
        run=(0,height(x,z+.02)-height(x,z-.02),.04)
        return (x,height(x,z),z),(x,z),unit(cross(run,slope))
    prev=[sample(j,0) for j in range(len(coordinates))]
    for k in range(rows):
        row=[sample(j,k+1) for j in range(len(coordinates))]
        for j in range(len(row)-1):
            m.face(paint,*zip(prev[j],row[j],row[j+1],prev[j+1]))
        prev=row


def bed():
    m=Part()
    ruts=[lane*SPACING+side*.871 for lane in (-1,0,1) for side in (-1,1)]
    xs={s*u for s in (-1,1) for u in (0,2.04,6.35,6.706,7.06,8.761,10.295,11.22,11.697,11.917)}
    for x in ruts:
        xs.update(x+dx for dx in (-.291,-.151,0,.151,.291))
    def surface(x,z):
        d=min(abs(x-r) for r in ruts)
        groove=min(1.,d/.22)**1.34
        ripple=.006*cos(x*2.71+z*pi*.75)
        crest=max(0.,abs(x)-10.29)
        return .019+.037*groove+ripple+.056*crest*crest
    strip(m,EARTH,sorted(xs),8,surface)
    rng=Random(245)
    # Small shards along the road catch glancing light near the wheel.
    for j in range(19):
        x=rng.uniform(-10.1,10.1)
        z=rng.uniform(-3.744,3.744)
        size=rng.uniform(.047,.131)
        stone(m,rng,(x,surface(x,z)-.007,z),(size,.029+.11*size,size*1.49),count=4)
    return m


def berm():
    m=Part()
    rng=Random(2438)
    profile=[(10.68,.028),(11.43,.21),(12.138,.268),(13.32,.323),
             (14.62,.489),(15.935,.311),(17.53,.146),(19.7,.101),(22.721,-.159)]
    cross_section=dict(profile)
    def surface(x,z):
        rise=min(1.,max(0.,(x-11.)*.551))
        return cross_section[x]+rise*(.137*sin(x*.739+z*pi*.25)+.061*sin(x*2.318-z*pi*.5))
    strip(m,VERGE,list(cross_section),8,surface)
    for i in range(13):
        x=rng.uniform(11.73,17.63)
        z=rng.uniform(-3.317,3.316)
        size=rng.uniform(.169,.536)
        stone(m,rng,(x,.203+.102*sin(x),z),(size*1.16,size*.819,size),count=6)
    return m


def surf():
    m=Part()
    # Denser on the carved edge. Beyond the first breakers the travelling
    # surface broadens out quickly towards the established sea horizon.
    xs=[-64.,-53.,-43.,-38.,-34.,-30.,-27.,-24.,-22.,-20.,-18.,-16.4,
        -15.1,-14.2,-13.32,-12.723,-12.27,-11.911,-11.637,-11.41,-11.1,-10.83,-10.58]
    strip(m,SAND,xs,12,lambda x,z:.241)
    return m


def reef():
    m=Part()
    rng=Random(831)
    for j in range(17):
        t=j/16.
        z=6.161*(t-.5)+rng.uniform(-.276,.248)
        size=.436+.461*cos((t-.5)*pi)+rng.uniform(-.231,.224)
        stone(m,rng,(-12.734-.952*sin(pi*t)+rng.uniform(-.995,.918),rng.uniform(-.06,.312),z),
              (size*rng.uniform(.783,1.416),size*rng.uniform(.627,1.116),size*1.019),count=6)
    for z in (-2.361,-1.791,1.848):
        m.branch(OAK,(-14.56,-.18,z),(-14.17,.897+.158*cos(z),z+.141),.174,.137,7,caps=True)
    return m


def sill():
    # A stone apron extends beneath the fixed gate and the last moving
    # length. Its very low lip stays below the broken surface of the road.
    m=Part()
    m.box(SILL,(0,-.322,-81.97),(83.,.662,26.),repeat=61)
    for j in range(3):
        level=.041+j*.069
        m.box(SILL,(0,level,-85.233),(15.82-.314*j,.119,6.441-j*.833),repeat=15)
    return m


def quay():
    """Stone river stairs, a roofed lamp and a lashed ferry outside the wall."""
    m=Part()
    m.box(BASALT,(0,.912,0),(4.886,2.94,7.877),bevel=.22)
    m.box(FRIEZE,(0,2.289,0),(4.994,.219,8.044),repeat=10)
    m.box(SLATE,(0,2.437,0),(5.02,.126,8.046))
    for j in range(10):
        m.box(BASALT,(2.76+.34*j,.957-.111*j,0),(.373,2.649-.205*j,4.717))
    for s in (-1,1):
        m.box(SLATE,(2.51,.966,2.843*s),(1.226,2.948,1.037),bevel=.14)
        m.profile(AGATE,3.163,2.84*s,[(.14,.473),(1.827,.328),(2.189,.621),(2.546,.424)],8)
        m.profile(BRONZE,3.163,2.84*s,[(2.414,.472),(2.564,.621)],8)
        sconce(m,3.163,2.571,2.84*s,1.17)
        for t in (-1,1):
            x,z=1.393*s,1.83*t
            m.profile(AGATE,x,z,[(2.419,.32),(2.786,.24),(5.662,.128),(5.871,.271)],7)
            m.profile(GOLD,x,z,[(5.329,.147),(5.451,.226)],7)
    m.box(SHADE,(0,5.972,0),(3.81,.263,4.571))
    m.box(BRONZE,(0,6.136,0),(4.118,.093,4.811))
    apex=(0,7.81,0)
    corners=[(2.16*s,6.22,2.456*t) for s,t in ((1,1),(1,-1),(-1,-1),(-1,1))]
    for j,p in enumerate(corners):
        q=corners[(j+1)%4]
        m.face(ROOF,[p,q,apex],[(0,1),(2,1),(1,0)])
        m.branch(BRONZE,p,apex,.079,.056,6)
        m.branch(GOLD,p,q,.069,.061,6)
    urn(m,0,7.763,0,1.,True)

    # Broad oar blades lie at rest beside the middle bench. Each keel
    # continues below the lowest wave, so it never floats above the river.
    def hull(t,side,rise):
        tip=abs(t)**2.87
        breadth=(1.-tip)*.987+.007
        return (6.983+side*breadth*rise,-.184+rise*1.003+tip*.541,3.914*t)
    for side in (-1,1):
        for j in range(16):
            t,u=j/8-1,(j+1)/8-1
            for v,w in ((.0,.611),(.611,1.)):
                m.face(tint(WOOD,.642+.329*w),
                       [hull(t,side,v),hull(u,side,v),hull(u,side,w),hull(t,side,w)])
            m.branch(PLATE,hull(t,side,1.),hull(u,side,1.),.05,.05,5)
        m.branch(BRONZE,hull(side,1,1.),(6.983,1.741,4.133*side),.097,.046,6)
        m.branch(WOOD,(5.713,.369,2.117*side),(5.891,1.733,2.143*side),.106,.074,6)
        m.branch(PLATE,(5.872,1.49,2.131*side),hull(.84*side,-1,1.),.028,.036,5)
    for j in range(-2,3):
        z=j*.913
        m.box(WOOD,(6.983,.728,z),(1.756-.436*abs(j/2)**2.6,.111,.274))
    for s in (-1,1):
        p=(6.24,.927,s*.311)
        q=(8.659,.411,s*1.216)
        m.branch(WOOD,p,q,.052,.073,6)
        m.branch(BRONZE,q,add(q,(.691,-.127,s*.241)),.079,.147,6)
    return m


def danger(m):
    # Keep the old red cross across each blocked lane, out in front of
    # the most projecting wheel and shield. Brass nails catch the sun.
    for direction in (-1,1):
        z=.976+.067*direction
        p=(1.013*direction,.271,z)
        q=(-1.013*direction,1.735,z)
        m.branch(ALARM,p,q,.093,.093,7,caps=True)
        for a in (p,q):
            m.branch(BAND,a,add(a,(0,0,.13)),.057,.037,6,caps=True)


def obstruction():
    m=Part()
    rng=Random(416)
    stone(m,rng,(.311,.36,-.186),(1.122,.927,.878),9)
    stone(m,rng,(-.723,.224,-.179),(.812,.629,.791),9)
    for i in range(4):
        stone(m,rng,(-1.031+.618*i,.173,.421),(.337,.248,.368),6)
    danger(m)
    return m


def axle():
    m=Part()
    m.branch(OAK,(-1.311,.163,-.22),(1.321,.274,.34),.149,.196,8,caps=True)
    with m.place((.087,.866,.073),yaw=-.263):
        def point(j,r):
            a=tau*j/20
            return (r*sin(a),r*cos(a),0)
        for j in range(20):
            if j not in (4,5):
                m.branch(OAK,point(j,.841),point(j+1,.841),.101,.103,7)
                m.branch(METAL,point(j,.929),point(j+1,.929),.036,.036,5)
            if j%2==0:
                m.branch(BAND,(0,0,0),point(j,.827),.049,.039,6)
                if j!=4:
                    v=point(j,.837)
                    m.branch(BAND,v,add(v,(0,0,.129)),.067,.037,6)
        m.branch(OAK,(0,0,-.321),(0,0,.217),.207,.179,10,caps=True)
        m.branch(BAND,(0,0,.188),(0,0,.294),.184,.129,10,caps=True)
    danger(m)
    return m


def barricade():
    m=Part()
    for i in range(5):
        p=((i-2)*.47,-.082,.118*cos(i))
        q=add(p,(.114,1.402+.211*sin(1.231*i),.37))
        m.branch(OAK,p,q,.081,.064,8)
        m.branch(BAND,add(q,(0,-.107,0)),q,.087,.079,7)
        m.branch(BAND,q,add(q,(0,.31,0)),.111,.011,6)
        for h in range(3):
            a=.488+h*.051
            m.branch(BAND,(p[0]+.049,a,p[2]+.158),(p[0]+.049,a+.033,p[2]+.164),.094,sides=6)
        if i%2==0:
            m.branch(OAK,(p[0]+.049,.76,p[2]+.158),add(p,(.115,.0,-.662)),.061,.078,7)
    m.branch(OAK,(-1.167,.593,.159),(1.139,.689,.161),.116,.123,8,caps=True)
    danger(m)
    return m


def posts():
    m=Part()
    for side in (-1,1):
        x=1.839*side
        m.profile(OAK,x,0,[(-.051,.123),(.153,.11),(.262,.069),(1.427,.051)],7)
        for y in (.248,.932,1.067):
            m.profile(BAND,x,0,[(y,.083),(y+.057,.079)],7)
        m.profile(PEARL,x,0,[(1.157,.076),(1.191,.097),(1.373,.084),(1.429,.066)],8)
    return m


def lamps():
    m=Part()
    for side in (-1,1):
        x=1.839*side
        m.profile(BAND,x,0,[(1.386,.071),(1.459,.182),(1.511,.214)],9)
        m.profile(FIRE,x,0,[(1.502,.114),(1.611,.148),(1.716,.126),(1.934,.007)],8)
    return m


def mark():
    m=Part()
    for side in (-1,1):
        m.branch(ARROW,(.781*side,.098,.787),(0,.099,-.237),.113,.108,6,caps=True)
    return m


def lance():
    m=Part()
    m.branch(OAK,(0,1.214,0),(0,0,0),.023,.021,6,caps=True)
    m.profile(ALARM,0,0,[(.761,.047),(.929,.059),(1.161,.049)],6)
    m.profile(BAND,0,0,[(.674,.038),(.788,.067)],7)
    m.profile(PEARL,0,0,[(-.184,.009),(.071,.047),(.116,.039)],7)
    return m


def dust():
    m=Part()
    m.face(SAND,[(-.43,-.314,0),(.43,-.314,0),(.43,.314,0),(-.43,.314,0)],
           [(0,1),(1,1),(1,0),(0,0)])
    return m


def shade():
    m=Part()
    m.face(SAND,[(-1,0,-1),(1,0,-1),(1,0,1),(-1,0,1)],[(0,1),(1,1),(1,0),(0,0)])
    return m


def watchpost():
    """A little ruined lookout guarding the old approaches to the city."""
    m=Part()
    m.box(BASALT,(0,.523,0),(3.349,1.363,3.673),bevel=.228)
    m.box(FRIEZE,(0,1.251,0),(3.429,.251,3.713),repeat=6)
    m.box(SLATE,(0,1.483,0),(3.51,.219,3.836))
    for s in (-1,1):
        for t in (-1,1):
            x,z=1.264*s,1.313*t
            m.profile(AGATE,x,z,[(1.422,.231),(1.841,.157),(3.761,.09),(3.986,.183)],7)
            m.profile(GOLD,x,z,[(3.666,.11),(3.741,.139)],7)
    m.box(SHADE,(0,4.076,0),(3.137,.276,3.28))
    m.box(BRONZE,(0,4.177,0),(3.423,.091,3.484))
    for k in range(4):
        with m.place(yaw=pi*.5*k):
            m.face(ROOF,[(-1.786,4.251,1.786),(1.786,4.251,1.786),
                         (.723,5.311,.723),(-.723,5.311,.723)])
            m.branch(BRONZE,(1.798,4.251,1.798),(.707,5.303,.707),.071,.048,6)
            m.branch(PLATE,(-1.883,4.223,1.811),(1.883,4.223,1.811),.073,sides=5)
            urn(m,1.803,4.17,1.808,.488,True)
    m.box(AGATE,(0,5.349,0),(1.521,.172,1.523))
    m.profile(ROOF,0,0,[(5.422,.784),(5.837,.466),(6.071,.141)],7)
    urn(m,0,6.042,0,.649,True)
    sconce(m,0,2.493,0,1.371)
    m.profile(BRONZE,0,0,[(1.521,.308),(1.883,.181),(2.227,.136)],8)
    return m


def spent():
    """Overturned war cart, blades in the ground, broken wheel and axle."""
    m=Part()
    m.box(SLATE,(0,.243,0),(1.672,.761,2.881),bevel=.23)
    for j in range(7):
        a=(-.996,.452,-1.311+j*.423)
        b=add(a,(2.104,.539,.177))
        m.branch(WOOD,a,b,.18,.161,6)
    m.branch(BRONZE,(.97,-.216,-1.78),(.63,1.473,1.617),.093,.118,7)
    with m.place((-.681,1.211,-.113),yaw=-.976):
        def point(j):
            a=tau*j/18
            return 1.121*cos(a),1.121*sin(a),0
        for j in range(18):
            if j not in (5,6,7):m.branch(WOOD,point(j),point(j+1),.104,sides=5)
            if j%2==0:m.branch(BRONZE,(0,0,0),point(j),.066,.049,6)
        m.branch(PLATE,(0,0,-.683),(0,0,.247),.156,sides=8,caps=True)
    for j in range(4):
        p=(-.431+.893*sin(j*1.413),-.373,2.041+.121*sin(j))
        q=add(p,(.41*sin(j*2.113),2.24+.44*cos(j*3.12),.277))
        m.branch(WOOD,p,q,.043,.031,6)
        m.branch(PLATE,q,add(q,(0,.178,0)),.083,.007,6)
    return m


def standard():
    """Match the four west and two east tallies of the original standards."""
    m=Part()
    m.profile(BASALT,0,0,[(-.33,.498),(.283,.467),(.474,.337),(.654,.279)],8)
    m.profile(WOOD,0,0,[(.463,.157),(1.133,.091),(4.293,.071)],8)
    for y in (.696,1.49,3.977):
        m.profile(BRONZE,0,0,[(y,.114),(y+.117,.11)],7)
    urn(m,0,4.268,0,.607,True)
    # Keep the repeated tints and cardinal marks attached to one pole.
    for yaw in (0,pi):
        with m.place(yaw=yaw):
            m.branch(BRONZE,(-.101,4.132,0),(1.419,4.132,0),.051,sides=6)
            for j in range(8):
                def top(u):
                    return (1.362*u,4.131,.043*sin(tau*u))
                def bottom(u):
                    return (1.362*u,2.141+.477*u+.079*sin(11*u),.121*sin(tau*u))
                u,v=j/8,(j+1)/8
                m.face(BLOOD,[bottom(u),bottom(v),top(v),top(u)],[(u,1),(v,1),(v,0),(u,0)])
            # The shader places the tallies in cloth coordinates so they
            # continue to follow the flag when the free edge blows back.
    return m


def crossing(breached=False):
    """Processional torana across the avenue. The storm leaves one pier in ruins."""
    m = Part()
    for side in (-1, 1):
        x = 11.82*side
        broken = breached and side == 1
        m.box(BASALT,(x,.61,0),(3.42,1.78,3.78),bevel=.38)
        m.box(FRIEZE,(x,1.54,0),(3.51,.32,3.87),repeat=5)
        m.box(SLATE,(x,1.83,0),(3.21,.26,3.4))
        top = 3.61 if broken else 7.34
        for d in (-1, 1):
            z = 1.11*d
            m.profile(AGATE,x,z,[(1.91,.83),(2.22,.81),(2.44,.63),(top,.53)],8)
            for y in (2.12,top-.34):
                m.profile(BRONZE,x,z,[(y,.82),(y+.122,.819)],8)
            m.profile(PLATE,x,z,[(top-.25,.551),(top+.07,.811),(top+.28,.948)],8)
            sconce(m, x-.258*side, 2.632, 1.95*d, 1.071)
        m.box(SLATE,(x,top+.43,0),(3.45,.336,4.04),bevel=.26)
        if broken:
            for i in range(5):
                p = (x+.382*(i-2),4.18,.87*sin(i*1.671))
                m.branch(WOOD,p,add(p,(.58*cos(i),.56+.269*i,.526*sin(i))),.23,.063,5)
            sconce(m,x-.644,4.637,.768,1.63)
            continue
        m.box(AGATE,(x-.6*side,8.14,0),(4.813,.407,4.137),bevel=.2)
        for i in range(3):
            m.box(FRIEZE,(x-(1.+.617*i)*side,8.5+.313*i,0),
                  (5.2+1.68*i,.339,3.83-.354*i),repeat=8)
        m.box(ROOF,(x,9.79,0),(3.96,.86,3.78),bevel=.448)
        m.box(BRONZE,(x,10.29,0),(4.21,.16,3.92))
        m.profile(ROOF,x,0,[(10.37,1.87),(10.763,1.227),(11.86,.431)],8)
        urn(m,x,11.87,0,1.46,True)
        for d in (-1, 1):
            sconce(m,x-3.27*side,9.587,d*1.154,1.569)
            if breached:
                p = (6.746*side,9.263,d*.91)
                m.branch(WOOD,p,add(p,(3.23,-.46+d,.21)),.247,.083,6)
                m.branch(PLATE,p,add(p,(1.92,-2.318,.51)),.124,.042,5)
    if not breached:
        m.box(SHADE,(0,9.59,0),(19.87,.62,2.48))
        m.box(FRIEZE,(0,9.984,0),(19.82,.38,2.651),repeat=26)
        m.box(ROOF,(0,10.36,0),(20.16,.39,2.88))
        for j in range(-4,5):
            urn(m,1.968*j,10.561,0,.79 if j else 1.741,True)
        for d in (-1, 1):
            z = 1.282*d
            for j in range(-3,4):
                x = j*1.94
                y = 8.643+.278*cos(j*3.14)
                m.branch(BRONZE,(x,9.62,z),(x,y,z),.047,sides=5)
                m.profile(GOLD,x,z,[(y-.389,.308),(y-.31,.301),(y-.154,.187),(y,.062)],8)
                m.branch(BRONZE,(x,y-.269,z),(x,y-.495,z),.056,sides=5)
    return m


def hoisted_sail():
    """A lateen rig for the boat tied up against RunQuay."""
    m = Part()
    foot = (6.98,.781,0)
    mast = (6.98,8.36,.16)
    low = (6.99,2.611,-3.713)
    high = (6.95,10.28,2.784)
    clew = (6.968,2.931,3.463)
    m.branch(WOOD,foot,mast,.147,.078,8)
    m.branch(WOOD,low,high,.081,.063,6)
    for z in (-3.79,3.79):
        m.branch(BRONZE,(7.018,1.437,z),mast,.024,.023,4)
    m.branch(PLATE,clew,(7.012,1.266,3.99),.041,.032,4)

    def sheet(u, v):
        return (7.034+.871*sin(pi*u)*sin(pi*v)*(1-v),
                (1-v)*(low[1]+u*(clew[1]-low[1]))+v*high[1],
                (1-v)*(low[2]+u*(clew[2]-low[2]))+v*high[2])

    for j in range(9):
        for i in range(6):
            points = [sheet(i/6,j/9),sheet(i/6,(j+1)/9)]
            if j<8:
                points.append(sheet((i+1)/6,(j+1)/9))
            points.append(sheet((i+1)/6,j/9))
            paint = BLOOD if j in (1,6) else ('f1cea0',6)
            for reverse in (False,True):
                m.face(paint,points,reverse=reverse)
    return m


def parts():
    return {"RunEarth":bed(), "RunVerge":berm(), "RunSurf":surf(), "RunReef":reef(),
            "RunSill":sill(), "RunQuay":quay(), "RunSail":hoisted_sail(),
            "RunTorana":crossing(), "RunBreach":crossing(True),
            "RunStone":obstruction(), "RunWheel":axle(), "RunFence":barricade(),
            "RunPosts":posts(), "RunLamps":lamps(), "RunArrow":mark(),
            "RunWatch":watchpost(), "RunCart":spent(), "RunStandard":standard(),
            "RunLance":lance(), "RunDust":dust(), "RunShade":shade()}
