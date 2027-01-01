"""Three stations and the bronze hanging lamps in the sleeping hall."""
from math import cos, pi, sin, tau

from mesh import Part, tint
from palace import BRONZE, FRIEZE, GOLD, flower

BLUESTONE = ("494056",0)
PATINA = ("4e4b49",4)
RED = ("8e3725",4)
SHELL = ("ffe7bd",12)
WINE = ("893129",0)
WICK = ("ffae43",7)
POOL = ("429eaf",14)


def foot(m, size=1.):
    with m.place(scale=size):
        m.profile(BLUESTONE,0,0,[(.004,.471),(.043,.481),(.091,.47),(.106,.414)],18,caps=True)
        m.profile(BRONZE,0,0,[(.081,.453),(.109,.447),(.122,.396),(.133,.432)],24)
        m.profile(PATINA,0,0,[(.114,.382),(.247,.293),(.283,.274)],28,caps=True,flutes=.14)
        m.profile(GOLD,0,0,[(.246,.281),(.253,.303),(.283,.286)],28)


def band(m, r, y, dz, n, scheme=GOLD):
    """A chased lozenge, with four polished facets and a copper boss."""
    for k in range(n):
        with m.place((0, y, 0),k*tau/n):
            pts = [(0,-dz,r),(.79*pi*r/n,0.,r),(0,dz,r),(-.79*pi*r/n,0.,r)]
            for i in range(4):
                m.face(scheme if i%2 else BRONZE, [pts[i-1],pts[i],(0,0,r+.034)])
            m.branch(RED,(0,0,r+.026),(0,0,r+.043),.021,.012,6,caps=True)


def vessel():
    m = Part()
    foot(m,1.148)
    m.profile(RED,0,0,[(.277,.344),(.32,.362),(.379,.248),(.471,.241),
                       (.527,.308),(.566,.399),(.607,.423)],36)
    m.profile(GOLD,0,0,[(.347,.327),(.373,.319),(.383,.258)],36)
    for k in range(16):
        with m.place(yaw=k*tau/16):
            m.branch(BRONZE,(0,.3,.312),(0,.687,.551),.039,.046,7)
    m.profile(BRONZE,0,0,[(.553,.353),(.637,.526),(.771,.654),(.913,.712),
                           (1.057,.74),(1.134,.721),(1.191,.751)],48)
    band(m, .718,.939,.128,20)
    for y,r in [(.661,.556),(.802,.671),(1.088,.741),(1.14,.736)]:
        m.profile(GOLD,0,0,[(y-.017,r),(y,r+.018),(y+.013,r+.008)],40)
    m.profile(FRIEZE,0,0,[(.682,.594),(.778,.673)],40,repeat=10)
    m.profile(GOLD,0,0,[(1.161,.743),(1.196,.792),(1.229,.791),(1.241,.762),
                         (1.241,.692),(1.218,.678)],48)
    m.profile(PATINA,0,0,[(1.219,.678),(1.108,.683),(.839,.591),(.689,.431),
                           (.646,.269),(.628,.059)],48)
    m.profile(RED,0,0,[(.649,.321),(.646,.039)],32,caps=True)
    for side in (-1,1):
        for k in range(14):
            def grip(i):
                a = pi*i/14
                return side*(.706+.278*sin(a)),.993+.118*sin(a),.204*cos(a)
            m.branch(GOLD,grip(k),grip(k+1),.046,sides=7,caps=True)
        with m.place((.749*side,.937,0),side*pi/2):
            flower(m,(0,0,.026),.124,8,True)
    return m


def shell():
    m = Part()
    foot(m,.891)
    m.profile(BLUESTONE,0,0,[(.217,.252),(.316,.28),(.451,.224),
                              (.593,.19),(.709,.242),(.746,.32)],16,flutes=.117)
    m.profile(FRIEZE,0,0,[(.297,.257),(.41,.247)],24,repeat=6)
    m.profile(GOLD,0,0,[(.591,.199),(.617,.218),(.661,.214)],24)
    m.profile(BRONZE,0,0,[(.731,.296),(.773,.365),(.819,.374),(.851,.346)],24,caps=True)
    m.box(WINE,(0.,.861,0.),(.592,.071,.391),bevel=.076)
    # A pear-shaped shell, ending in a short ringed mouthpiece.
    for i,(x,y,ry,rz) in enumerate([
        (-.486,1.137,.049,.049),(-.388,1.135,.057,.057),(-.296,1.119,.071,.082),
        (-.173,1.093,.119,.12),(-.094,1.079,.159,.173),(.023,1.095,.189,.224),
        (.132,1.14,.246,.248),(.191,1.146,.232,.239),(.264,1.159,.167,.169),
        (.292,1.159,.149,.148),(.339,1.171,.121,.116),(.381,1.163,.072,.066),
        (.412,1.169,.048,.049),(.467,1.156,.009,.009)]):
        ring = []
        for j in range(36):
            t = j*tau/36
            rib = 1.+.043*cos(t*12+i*.396)
            ring.append((x,y+ry*sin(t)*rib,rz*cos(t)*rib))
        if i:
            for j in range(36):
                tone = tint(SHELL,.82 if j%3==1 else .977)
                m.face(tone,[prev[j-1],prev[j],ring[j],ring[j-1]],reverse=True)
        prev = ring
    for x,r in [(-.472,.062),(-.427,.069),(-.351,.076)]:
        m.branch(GOLD,(x,1.137,0),(x+.019,1.137,0),r,sides=14)
    # Flared lip. Recess the centre behind the curled ivory bead.
    for i in range(36):
        def opening(j,t):
            a = j*tau/36
            v = 1.+.114*cos(3*a)
            return (.012+.203*cos(a)*t,1.164+.161*sin(a)*t*v,.361+.077*sin(a)*t-.082*(1.-t))
        a,b = opening(i-1,1.),opening(i,1.)
        m.branch(SHELL,a,b,.026,sides=6,caps=True)
        m.face(("ae5d42",12),[a,b,opening(i,.32),opening(i-1,.32)],shade=(1.,1.,.263,.263))
        m.face(("482520",12),[opening(i-1,.32),opening(i,.32),opening(i,0)])
        outer = (.014+.232*cos(i*tau/36),1.154+.181*sin(i*tau/36),.082)
        prev = (.014+.232*cos((i-1)*tau/36),1.154+.181*sin((i-1)*tau/36),.082)
        m.face(SHELL,[prev,outer,b,a],shade=(.712,.631,1.,1.))
    for side in (-1.,1.):
        x = .185*side
        m.branch(BRONZE,(x,.783,0),(x,.989,.041),.059,.034,7)
        m.branch(GOLD,(x,.884,.073),(x,1.056,.173),.02,.032,8)
    return m


def jar():
    m = Part()
    foot(m,.751)
    m.profile(BRONZE,0,0,[(.193,.203),(.236,.314),(.324,.411),(.467,.451),
                           (.614,.452),(.746,.38),(.831,.287),(.884,.236),
                           (.971,.23),(1.018,.273)],36)
    band(m,.447,.536,.113,16)
    m.profile(FRIEZE,0,0,[(.682,.419),(.762,.373)],28,repeat=8)
    for y,r in [(.264,.361),(.395,.444),(.661,.434),(.821,.305),(.941,.243)]:
        m.profile(GOLD,0,0,[(y-.017,r),(y,r+.012),(y+.016,r)],32)
    m.profile(GOLD,0,0,[(.989,.251),(1.045,.323),(1.088,.33),(1.109,.301),
                        (1.088,.259),(1.051,.236)],36)
    m.profile(PATINA,0,0,[(1.057,.236),(.939,.214)],28)
    m.profile(POOL,0,0,[(1.048,.236),(1.051,.004)],36,caps=True)
    for side in (-1,1):
        for k in range(14):
            def loop(j):
                t = j*pi/14
                return (side*(.35+.215*sin(t)-.102*cos(t)),.698+.258*cos(t),0.)
            m.branch(RED,loop(k),loop(k+1),.039,sides=7,caps=True)
        with m.place((side*.56,.72,0.),side*pi/2):
            flower(m,(0,0,.013),.077,9,True)
    return m


def hanging():
    m = Part()
    m.branch(BRONZE,(0,0,0),(0,-2.934,0),.022,.029,sides=7)
    for j in range(3):
        with m.place(yaw=tau*j/3.):
            m.branch(GOLD,(0,-2.738,0),(0,-3.437,.37),.017,.026,sides=5)
    m.profile(BRONZE,0,0,[(-3.674,.069),(-3.573,.314),(-3.481,.419),(-3.424,.419),
                           (-3.422,.367),(-3.489,.281)],24,caps=True)
    m.profile(GOLD,0,0,[(-3.499,.42),(-3.467,.436),(-3.456,.417)],24)
    m.profile(WICK,0,0,[(-3.431,.338),(-3.417,.186)],18,caps=True)
    for j in range(7):
        with m.place(yaw=j*tau/7):
            h = .233+.079*cos(j*7.31)
            m.profile(WICK,0,.219,[(-3.412,.063),(-3.373,.078),(-3.317,.055),(-3.41+h,.004)],7)
    return m
