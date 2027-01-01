"""Shringaverapura when Hanuman returns along the Ganga.

The village survives the years of exile. Guha's timber hall follows the
same construction as the smaller stilt homes. Its upswept prow, paired
fish and turned balusters identify the landing from across the old camp.
"""
from math import cos, pi, sin, tau
from random import Random

from flotilla import LAC, RICE, TEAK, VARNISH, bucket, woven_screen
from homegrove import BRASS, GREEN, flowering_rope, leaf
from mesh import Part, add, mul, sub, tint
from rivers import CANE, FIBRE, OAK, ROPE, WOOD, binding, creel, line, pile, stone, tuft
from village import earthenware

BLUE = ('245575', 6)
SEA = ('267874', 6)
WHITE = ('eadbaf', 0)
MARINE = ('195362', 0)
GOLD = ('dc9938', 4)
WATER = ('358e91', 0)
THATCH = ('bb8247', 3)
EMBER = ('473830', 7)
COAL = ('342728', 3)


def feather(m, p, a, b, radius, hue):
    """Small, convex relief with a raised central ridge."""
    points = [p, a, b]
    centre = add(mul(add(add(p, a), b), 1./3.), (0., 0., radius))
    for j in range(3):
        m.face(hue, (points[j-1], points[j], centre), shade=(.753, .842, 1.))


def fish(m, at, scale):
    with m.place(at, scale=scale):
        for sign in (-1., 1.):
            # A mirrored pair facing into the current, bellies towards
            # the water. Tails split around a narrow notch in the frieze.
            def pos(x, y, z):
                return (sign*x, y, z)
            def fan(a, b, c, colour):
                signed = (b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])
                if sign*signed < .0:
                    a, b = b, a
                feather(m, pos(*a), pos(*b), pos(*c), .057, colour)
            fan((.84,.0,.0), (1.327,.214,.0), (1.172,-.037,.0), GOLD)
            fan((.81,.0,.0), (1.169,.019,.0), (1.27,-.209,.0), GOLD)
            fan((.296,.111,.0), (.67,.284,.0), (.82,.086,.0), WATER)
            for i in range(8):
                q = pos(.511+.448*cos(tau*i/8), .024+.189*sin(tau*i/8), .0)
                r = pos(.511+.448*cos(tau*(i+1)/8), .024+.189*sin(tau*(i+1)/8), .0)
                m.face(GOLD if i<4 else RICE, (q,r,pos(.453,.044,.108)),
                       shade=(.791,.848,1.), reverse=sign<0)
            fan((.394,.083,.085), (.699,-.111,.079), (.702,.071,.093), WATER)
            m.branch(TEAK, pos(.263,.041,.044), pos(.263,.041,.118), .052, .044, 9, caps=True)
            m.branch(WHITE, pos(.248,.055,.106), pos(.248,.055,.124), .017, sides=6, caps=True)


def verandah():
    m = Part()
    for j in range(14):
        m.box(tint(OAK,.934+.096*cos(1.573*j)), (.0,.533,-1.704+.262*j),
              (6.122,.173,.254), bevel=.019)
    for side in (-1., 1.):
        z = 1.577*side
        m.branch(TEAK, (-3.163,.389,z), (3.163,.389,z), .138, sides=9, caps=True)
        m.box(VARNISH, (.0,2.943,z), (6.241,.284,.222), bevel=.021)
        m.box(MARINE, (.0,2.841,z+.119*side), (6.089,.111,.031))
        for x in (-2.693,-1.193,1.193,2.693):
            m.profile(TEAK,x,z,[(-.519,.147),(.694,.143),(.771,.176),(.891,.174),
                      (1.062,.116),(2.257,.106),(2.418,.14),(2.631,.153),(3.124,.137)],10)
            for y in (.771, 2.524):
                m.profile(GOLD,x,z,[(y-.041,.165),(y,.193),(y+.081,.189),(y+.124,.159)],11)
            m.profile(MARINE,x,z,[(.92,.172),(1.038,.134),(1.091,.119)],11)
            m.branch(OAK,(x,2.373,z),(x*.712,2.863,z),.096,.064,7)
        x = 2.693*side
        m.branch(WOOD,(x,.393,-1.892),(x,.393,1.926),.111,sides=7,caps=True)
        m.branch(CANE,(x,3.096,-2.106),(x,3.096,2.149),.131,sides=8,caps=True)
        for y in (.836,1.456):
            m.box(VARNISH,(x,y,.0),(.141,.118,3.086),bevel=.032)
            m.box(TEAK,(1.941*side,y,1.59),(1.479,.123,.144),bevel=.019)
        for i in range(8):
            m.profile(OAK,x,-1.286+.369*i,[(.862,.068),(1.181,.039),(1.411,.061)],7)
        for i in range(4):
            a = side*(1.452+.329*i)
            m.profile(OAK,a,1.59,[(.862,.071),(1.04,.063),(1.143,.093),
                      (1.307,.037),(1.419,.077)],8)
        m.branch(TEAK,(x,.461,1.542),(x,-.104,.412),.076,.089,7)
        m.branch(TEAK,(x,-.127,1.542),(x,.461,.351),.079,.068,7)
        m.branch(TEAK,(1.141*side,.56,1.694),(1.141*side,.013,2.652),.067,sides=7)
    for i in range(4):
        m.box(OAK,(.0,.074+.14*i,2.576-.244*i),(2.418,.114,.306),bevel=.036)
        m.box(BRASS,(.0,.081+.14*i,2.733-.244*i),(2.316,.041,.019))
    with m.place((.0,.0,-1.516)):
        woven_screen(m,5.297,.611,2.847)
    with m.place((.0,2.719,1.776)):
        m.box(MARINE,(.0,.0,.0),(2.772,.591,.117),bevel=.041)
        for y in (-.277,.277):
            m.box(BRASS,(.0,y,.059),(2.819,.043,.048))
        fish(m,(.0,.0,.067),.97)
    return m


def shell(t, row, sign):
    x = t*(3.678-row*.371)
    y = 3.013 + .284*t*t + 1.739*row**1.353 + .176*t**6*row
    return (x,y,sign*2.409*(1.-row))


def hallroof():
    m = Part()
    for side in (-1.,1.):
        for i in range(32):
            left = i/16-1.
            right = (i+1)/16-1.
            for j in range(6):
                a, b = j/6, (j+1)/6
                q, r = shell(left,a,side), shell(right,a,side)
                s, t = shell(right,b,side), shell(left,b,side)
                colour = tint(THATCH,.911+.113*cos(4.88*i+.514*j))
                uv = ((i/6,j/4),((i+1)/6,j/4),((i+1)/6,(j+1)/4),(i/6,(j+1)/4))
                m.face(colour,(q,r,s,t),uv=uv,shade=(1.,.997,.813,.838),reverse=side<0)
                m.face(TEAK,(q,r,s,t),uv=uv,reverse=side>0)
                if j>0:
                    m.branch(CANE if j%2 else ROPE,q,r,.027,.024,5)
                if i%3==0:
                    m.branch(TEAK,add(q,(0,-.066,0)),add(t,(0,-.066,0)),.08,.073,6)
                if i in (0,31):
                    m.branch(VARNISH,r if i else q,s if i else t,.132,.133,9)
            q, r = shell(left,.0,side), shell(right,.0,side)
            m.branch(TEAK,q,r,.124,sides=7)
            m.branch(GOLD,add(q,(0,.011,.113*side)),add(r,(0,.011,.113*side)),.037,sides=5)
            if side>0:
                a, b = shell(left,1.,side), shell(right,1.,side)
                m.branch(VARNISH,a,b,.148,sides=10)
            lip = add(mul(add(q,r),.5),(.0,-.177-.068*sin(1.176*i),.033*side))
            for back in (False,True):
                m.face(MARINE if i%2 else LAC,(q,lip,r),reverse=back)
        e = shell(side,1.,side)
        prow = add(e,(.493*side,.274,.0))
        up = add(prow,(.261*side,.406,.0))
        m.branch(VARNISH,e,prow,.148,.106,9)
        m.branch(GOLD,prow,up,.111,.039,9,caps=True)
        x = 2.691*side
        m.branch(TEAK,(x,3.046,0),(x,4.973,0),.114,sides=8)
        for t in (-1.,1.):
            m.branch(OAK,(x,3.119,t*1.631),(x,4.883,.0),.108,.084,7)
    return m


def curtains():
    m = Part()
    # Rolled cotton jalousies stretch along the three spans. Turn the
    # lower ends toward each post and pick out the edge in cream.
    for side in (-1.,1.):
        def point(j, k):
            u, v = j/16, k/12
            width = 1.323-.815*sin(v*pi*.86)**2
            fold = (.051+.036*v)*sin(u*17.128+v*2.987)
            x = side*(1.91+width*(u-.5)+v*.467)
            y = 2.893-2.161*v-.071*sin(u*pi)*sin(v*5.11)
            z = 1.674-.278*v+.037*sin(v*tau)+fold
            return (x,y,z)
        for j in range(16):
            for k in range(12):
                colour = BLUE if j not in (1,14) else SEA
                if j in (0,15) or k==10:
                    colour = RICE
                face = [point(j,k),point(j,k+1),point(j+1,k+1),point(j+1,k)]
                for back in (False,True):
                    m.face(colour,face,reverse=back)
        m.branch(GOLD,(1.889*side,1.666,1.633),(2.514*side,1.629,1.603),.036,sides=7)
        line(m,(2.224*side,1.659,1.639),(2.637*side,1.616,1.652),.188,.012,BRASS)
        for z in (-1.113,-.514):
            m.branch(WOOD,(1.109*side,.591,z),(1.109*side,1.136,z),.091,sides=8)
        earthenware(m,(1.934*side,.622,.327),1.497,side>0.)
        earthenware(m,(2.089*side,.622,.901),.792,side<0.)
        with m.place((1.711*side,.622,-.391),yaw=side*.749):
            creel(m,(.0,.0,.0),.931)
    for y in (.802,1.134):
        m.box(TEAK,(.0,y,-.796),(2.698,.132,.887),bevel=.041)
    m.box(LAC,(.0,1.213,-.821),(1.441,.042,.847))
    flowering_rope(m,(-1.193,2.418,1.679),(1.193,2.418,1.679),.127,27)
    return m


def mooring():
    """A boat in the yard, supported under the keel by a lashed rack."""
    m = Part()
    for side in (-1.,1.):
        x = 1.14*side
        m.branch(TEAK,(x,.181,-.733),(x,.181,.748),.123,sides=8,caps=True)
        for z in (-.481,.481):
            pile(m,x,z,.584,.077)
            m.branch(OAK,(x,.116,z*.196),(x,.521,z),.046,.071,7)
            binding(m,x,z,.214,.091,2)
        m.branch(WOOD,(-1.613,.106,.42*side),(1.652,.106,.42*side),.103,sides=7,caps=True)
    bucket(m,-1.704,.413,-.012)
    earthenware(m,(2.046,.0,-.434),.704)
    return m


def braid(m,x0,y0,z0,length):
    for i in range(4):
        y = y0+i*.029
        m.profile(ROPE if i%2 else FIBRE,x0,z0,[(y,length-.021),(y+.007,length+.019),
                  (y+.034,length+.019),(y+.037,length-.015)],16)


def stakes():
    m = Part()
    for x,z,h in ((-.157,.116,.689),(.087,-.147,1.338),(.206,.197,.857)):
        pile(m,x,z,h,.129)
        binding(m,x,z,.137,.158)
        m.branch(TEAK,(x,h-.039,z),(x,h+.051,z),.131,.109,8,caps=True)
    braid(m,.013,.239,.033,.427)
    braid(m,.018,.389,.029,.419)
    line(m,(-.191,.539,.114),(.541,.067,-.511),.098,.031)
    return m


def hearth():
    """The charred ember ring stays at the original vigil coordinates."""
    m = Part()
    rng = Random(1138)
    m.profile(EMBER, .0,.0,[(-.07,.793),(.024,.607),(.029,.322)],16,caps=True)
    for j in range(15):
        a = tau*j/15
        stone(m,rng,(.663*sin(a),.021,.663*cos(a)),
              (rng.uniform(.114,.186),rng.uniform(.115,.263),rng.uniform(.132,.184)),7)
    for j in range(12):
        with m.place((.0,.061+.021*sin(j*3.42),.0),yaw=2.618*j):
            m.branch(COAL,(0,.0,.547),(.06,.038,.073),.048,.066,7,caps=True)
            m.branch(EMBER,(.064,.019,.155),(.06,.041,.067),.072,.058,6,caps=True)
    for j in range(18):
        a,r = j*1.973,rng.uniform(.917,1.147)
        tuft(m,rng,(r*sin(a),-.057,r*cos(a)),rng.uniform(.147,.326),11)
    return m


def bed():
    m = Part()
    rng = Random(1247)
    for j in range(41):
        x = (j-20)*.018
        z = rng.uniform(-.093,.129)
        a = (x,.024,z-.86+rng.uniform(-.137,.09))
        c = (x,.017,z+.86+rng.uniform(-.131,.12))
        b = (x+rng.uniform(-.083,.092),.049+.016*cos(j*4.173),z)
        shade = tint(FIBRE,.731+.367*rng.random())
        m.branch(shade,a,b,.009,.019,4)
        m.branch(shade,b,c,.019,.007,4)
    for j in range(22):
        p = (rng.uniform(-.328,.367),-.024,rng.uniform(-.903,.97))
        tuft(m,rng,p,rng.uniform(.112,.234),7)
    return m


def net():
    """A four metre fin net dries under catenary tension. The upper
    floats, sinker line, mesh and stretcher share the same nodes."""
    m = Part()
    def node(x,y):
        u, v = x/18., y/8.
        drop = 4*u*(1.-u)
        return ((u-.5)*(4.03-.314*v),
                2.483-.53*drop-v*(1.636-.211*drop),
                .097+drop*(.103-.224*v+.063*sin(8.*u+v)))
    for side in (-1.,1.):
        x = side*2.019
        pile(m,x,.0,2.729,.074)
        m.branch(WOOD,(x,.013,-.713),(x,1.419,.0),.069,.052,6)
        m.branch(OAK,(x,.146,.0),(x*.679,.142,-.146),.063,sides=7)
        binding(m,x,.0,.607,.092)
    for j in range(18):
        for y in (0,8):
            a,b = node(j,y),node(j+1,y)
            m.branch(ROPE,a,b,.018,sides=5)
            if not j%2:
                if y==0:
                    m.branch(LAC,a,add(a,mul(sub(b,a),.618)),.057,.041,7,caps=True)
                else:
                    m.branch(TEAK,a,add(a,(.0,-.099,.0)),.027,.043,6,caps=True)
        for i in range(8):
            phase = (i+j)%2
            m.branch(FIBRE,node(j,i+phase),node(j+1,i+1-phase),.009,sides=4)
    for j in (0,18):
        for i in range(8):
            m.branch(ROPE,node(j,i),node(j,i+1),.017,sides=5)
        m.branch(ROPE,node(j,8),(-2.019 if j==0 else 2.019,.62,.0),.021,sides=5)
    bucket(m,-1.621,.064,.0)
    braid(m,.759,.0,.207,.266)
    braid(m,.713,.127,.139,.263)
    return m


def paddle(m,x,y,z,tilt,turn):
    p = (x,y,z)
    q = (x+tilt,y+1.144,z+turn)
    m.branch(CANE,p,q,.039,.031,7,caps=True)
    r = add(q,(tilt*.346,.416,turn*.346))
    m.branch(CANE,q,r,.03,.043,7,caps=True)
    for side in (-1.,1.):
        a,b,c = add(q,(.143*side,.043,.0)),add(r,(.117*side,.027,.0)),add(r,(.0,.089,.0))
        for back in (False,True):
            m.face(LAC,(q,a,b,r),reverse=back)
            m.face(GOLD,(r,b,c),reverse=back)


def oarshop():
    """A rack of paddles under a narrow cloth shade."""
    m = Part()
    for x in (-1.54,1.54):
        for z in (-.683,.683):
            pile(m,x,z,2.619+.279*z,.086)
        m.branch(TEAK,(x,2.293,-.836),(x,2.759,.843),.072,sides=8,caps=True)
        m.branch(OAK,(x,.553,-.714),(x,.553,.852),.081,sides=8,caps=True)
        m.branch(CANE,(x,1.834,-.689),(x*.687,2.64,.671),.044,sides=6)
    m.branch(TEAK,(-1.687,1.147,.066),(1.716,1.147,.066),.097,sides=7,caps=True)
    m.branch(OAK,(-1.782,.234,.328),(1.8,.234,.328),.129,sides=8,caps=True)
    for z in (-.711,.711):
        m.branch(TEAK,(-1.718,2.488+.264*z,z),(1.753,2.488+.268*z,z),.067,sides=7,caps=True)
    def corner(i,j):
        x, z = (i-9)*.204, (j-3)*.297
        sag = .113*sin(pi*i/18)+.116*sin(pi*j/6)
        return (x,2.653+.269*z-sag+.024*cos(4.1*i+.391*j),z)
    for j in range(6):
        for i in range(18):
            face = [corner(i,j),corner(i,j+1),corner(i+1,j+1),corner(i+1,j)]
            colour = BLUE if i%6 else RICE
            for back in (False,True):
                m.face(colour,face,reverse=back)
    for j in range(5):
        paddle(m,-1.249+.411*j,.087,.476,.076*sin(3.937*j),-.267)
    bucket(m,1.208,.565,.0)
    earthenware(m,(.618,.0,.606),.981,True)
    return m


def offerings():
    m = Part()
    earthenware(m,(-.106,.0,.084),1.314)
    earthenware(m,(.419,.0,.183),.869,True)
    with m.place((-.314,.0,-.413),yaw=-.071):
        creel(m,(.0,.0,.0),.681)
    braid(m,.297,.003,-.316,.189)
    for x,z,size in ((-.523,.462,.169),(.219,.515,.127)):
        m.profile(BRASS,x,z,[(.0,size*.37),(.053,size*.621),(.123,size),
                  (.142,size*.967),(.063,size*.427)],12,caps=True)
        for j in range(8):
            a = tau*j/8
            p = (x+size*.572*cos(a),.101,z+size*.571*sin(a))
            m.branch(GOLD,p,add(p,(.028*sin(a),.069,.019*cos(a))),.051,.038,6,caps=True)
    return m


def amaranth():
    """Tasselled grains among new grass and smooth rounded pebbles."""
    m = Part()
    rng = Random(11741)
    for i in range(12):
        p = ((i-5.5)*.181,-.029,.241*sin(i*2.612))
        tuft(m,rng,p,rng.uniform(.174,.379),9)
        if i%4==1:
            stone(m,rng,add(p,(.0,.0,.337)),(.129,.095,.166),6)
        if i%3==1:
            continue
        stem = (.228*cos(2.574*i),.573+.24*cos(i*3.411),.181*sin(1.844*i))
        spike = add(p,stem)
        m.branch(GREEN,p,spike,.014,.008,5)
        m.branch(LAC,spike,add(spike,(stem[0]*.571,.188,.0)),.046,.009,6,caps=True)
        for j in range(4):
            leaf(m,add(p,mul(stem,j*.139+.274)),i+2.371*j,1.007-.142*j)
    return m


def parts():
    return {"GuhaHall":verandah(),"GuhaEaves":hallroof(),"GuhaIndigo":curtains(),
            "BoatRack":mooring(),"ReedCleat":stakes(),"CharRing":hearth(),"KushaBed":bed(),
            "RiverNet":net(),"PaddleShop":oarshop(),"FerryGoods":offerings(),
            "GrainBed":amaranth()}
