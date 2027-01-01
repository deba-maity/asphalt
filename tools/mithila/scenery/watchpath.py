"""Shingle path and Banyan stair as they appear from the river patrol.

The old lane continues around the outside of the broken altar, while
the shingle is set flush into the ground so the walker keeps their stride.
"""
from math import cos, pi, sin, tau
from random import Random

from mesh import Part, tint
from ashram import CHALK, petal
from palace import BRONZE, GOLD
from palace_garden import smooth, limb
from rivers import tuft, stone
from woodland import DARK, fern, ginger, ledge

ASH = ('938572',14)
SUN = ('b6a684',14)
SLATE = ('74685a',14)
SHADOW = ('51473f',14)
SEAM = ('504536',14)
OCHRE = ('b35831',0)
MOSS = ('718338',14)
CORD = ('ca8242',0)


def step(m,rng,center,w,d,h,ink,chips=.06,green=False):
    """An eight-sided shard with chipped corners and a separate dressed lip."""
    with m.place(center):
        cuts = [rng.uniform(.53,1.37)*chips for i in range(4)]
        ring = []
        for j,(u,v) in enumerate(((1.,1.),(1.,-1.),(-1.,-1.),(-1.,1.))):
            edge = cuts[j]
            a,b = (u*(.5*w-edge),v*.5*d),(u*.5*w,v*(.5*d-edge))
            ring.extend([a,b] if j%2==0 else [b,a])
        old = None
        bevel = min(.034,.249*h)
        for y,s,dye in [(-h,1.037,SHADOW),(-bevel,1.,ink),(.0,.948,ink)]:
            row = [(x*s,y,z*s) for x,z in ring]
            if old:
                for j in range(8):
                    k = (j+1)%8
                    m.face(tint(dye,.963+.123*cos(j*3.1)),[old[j],old[k],row[k],row[j]],
                           shade=[.733,.733,1.,1.])
            old = row
        peak = (.026,.009,-.031)
        for i in range(8):
            dye = MOSS if green and i in [3,4] else ink
            m.face(dye,[peak,row[i],row[(i+1)%8]],shade=[1.036,.917,.931])


def trail(z):
    return .291*z+1.242*sin(.321*z)


def shingle():
    m = Part()
    rng = Random(31727)
    nudges = [(-.49,-.13),(.48,.017)]
    for j in range(37):
        z = (j-18)*.705
        cx = trail(z)
        spread = 1.023+.193*sin(z*2.134)
        for side in [-1,1]:
            x = cx+side*(spread+rng.uniform(-.043,.24))
            w = rng.uniform(.186,.453)
            d = rng.uniform(.322,.656)
            with m.place((x,.0,z+rng.uniform(-.107,.109)),yaw=rng.uniform(-.026,.466)):
                step(m,rng,(0,rng.uniform(.034,.083),0),w,d,.137,
                     rng.choice([ASH,SLATE,SUN]),chips=.051,green=j%3==0)
            if j%3==1:
                tuft(m,rng,(x+side*.283,-.017,z+.136*side),rng.uniform(.113,.337),9)
        # Isolated old treads lie between the more recent gravel banks.
        if j%7==0 or j in [11,23,29]:continue
        for dx,dz in nudges:
            if rng.random()<.273:continue
            with m.place((cx+dx,0,z+dz),yaw=.247+.363*cos(.321*z)):
                step(m,rng,(0,rng.uniform(.0,.004),0),rng.uniform(.47,.879),
                     rng.uniform(.249,.546),.109,rng.choice([SUN,ASH]),chips=.083)
        side = 1. if j%2 else -1.
        for i in range(4):
            position = (cx+side*rng.uniform(.57,1.046),-.021,z+rng.uniform(-.36,.351))
            w = rng.uniform(.047,.14)
            stone(m,rng,position,(w,.031,.741*w),5)
    return m


def marker():
    """Three bands of vermilion on the stone flank the pass."""
    m = Part()
    rng = Random(475)
    for j,(h,w,d) in enumerate([(.216,1.34,1.07),(.351,1.19,.931),(.541,1.057,.843),
                                (.717,1.046,.731),(.848,.891,.661),(.969,.813,.538)]):
        with m.place((.093*sin(j),.0,.079*cos(j)),yaw=j*.227):
            step(m,rng,(0,h,0),w,d,.383 if not j else .237,tint(ASH,.89+j*.046),chips=.099)
    m.profile(SLATE,.0,.0,[(.942,.263),(1.051,.241),(1.056,.213),
              (1.476,.198),(1.584,.179),(1.691,.067)],9,caps=True)
    for j in range(3):
        h = 1.214+j*.066
        m.profile(OCHRE if j!=1 else CHALK,.0,.0,[(h,.219),(h+.034,.218)],9)
    m.profile(CHALK,.0,.0,[(1.597,.171),(1.68,.09),(1.72,.044)],9,caps=True)
    # Red cord knotted against the dark cap, free ends down the side.
    m.branch(CORD,(.0,1.161,.21),(.247,1.143,.236),.011,.017,7)
    for u in [-1,1]:
        m.branch(OCHRE,(.243,1.143,.236),(.287+.048*u,.932,.276),.018,.023,7)
    for side in [-1,1]:
        ginger(m,(.534*side,-.031,.426),.731,1.214*side,True)
        stone(m,rng,(.613*side,.031,-.411),(.361,.213,.267),7)
    return m


def altar():
    """A broken stair climbing to the last carved stones under the fig."""
    m = Part()
    rng = Random(4628)
    for j in range(7):
        y = .164+j*.184
        z = -3.482+.451*j
        cut = .197*sin(j*1.217)-.076
        for side in (-1,1):
            length=1.213-side*cut+.031*cos(j)
            if (j,side) in [(2,1),(4,-1),(5,-1)]:length*=.623
            center = cut+side*(length*.5+.017)
            with m.place((center,y,z),yaw=rng.uniform(-.048,.048)):
                step(m,rng,(.0,.0,.0),length,.516,.292,rng.choice([SLATE,ASH,SUN]),green=j>4)
                # Fine vermilion edges remain visible on a few risers.
                if j in [2,3,6]:
                    m.box(OCHRE,(.0,-.067,-.261),(length*.74,.031,.017))
            if j%2==0:
                ledge(m,rng,(1.47*side,y*.39-.271,z+.192),(.417,.661+.47*y,.622),ASH,7)
    # Fill the stair below the nosing down to the stone footing.
    for j in range(7):
        y = .164+j*.184
        z = -3.467+.451*j
        m.box(SEAM,(.0,y*.5-.121,z+.062),(2.091,y+.033,.513),bevel=.053)
    m.box(SLATE,(.0,.611,.258),(2.671,1.393,1.616),bevel=.17)
    for i in [-1,0,1]:
        step(m,rng,(i*.946,1.421,.217),.951,1.61,.196,tint(SUN,.996+.063*i),chips=.121,green=i<0)
    with m.place((-.174,1.419,.538),yaw=pi):
        for k in range(3):
            step(m,rng,(.0,.134+.133*k,.0),1.113-.114*k,.823-.086*k,.147,
                 SLATE if k==1 else ASH,chips=.067)
        m.box(ASH,(.0,.652,.0),(.79,.731,.521),bevel=.109)
        m.box(OCHRE,(.0,.643,.267),(.454,.411,.022),bevel=.043)
        for k in range(12):
            petal(m,(.0,.644,.283),k*tau/12,.179,.027,CHALK)
        m.profile(BRONZE,0,0,[(1.003,.149),(1.077,.181),(1.095,.129),
                  (1.198,.061),(1.257,.046),(1.29,.191),(1.34,.197)],13,caps=True)
        m.profile(GOLD,0,0,[(1.332,.207),(1.361,.209),(1.359,.168),(1.326,.14)],13)
    for x,z,w,h,d in [(-1.149,-.067,.926,1.65,1.141),(-1.821,-.278,.688,.844,1.411),
                      (-1.461,.963,.713,1.196,.983),(1.294,.126,.873,1.47,1.137),
                      (1.339,-1.165,.521,1.137,1.139),(-.09,1.041,1.423,.941,.737)]:
        ledge(m,rng,(x,-.203,z),(w,h,d),SLATE,9)
    # Roots slide down the cracked left stair and meet the tree at +X.
    # Trace the cracked stones with a single spreading root. Shorter
    # tendrils peel away into the joints between intact treads.
    line = [(2.901,.449,.287,.156),(2.014,.596,.076,.151),
            (1.691,.836,-.721,.13),(1.433,1.117,-1.031,.114),
            (1.077,1.13,-1.372,.104),(.818,1.077,-1.62,.108),
            (.632,.934,-1.882,.099),(.461,.918,-1.981,.091),
            (.377,.774,-2.18,.084),(.467,.723,-2.424,.087),
            (.757,.561,-2.73,.082),(.82,.483,-2.896,.067),
            (1.006,.353,-3.146,.051),(1.188,.297,-3.344,.041),
            (1.349,.102,-3.601,.029),(1.428,-.12,-3.927,.017)]
    limb(m,smooth(line,4),DARK,9,flatten=True)
    limb(m,smooth([(.684,.94,-1.866,.05),(.742,.85,-2.192,.056),
                   (.849,.749,-2.356,.041),(1.046,.699,-2.422,.034),
                   (1.288,.481,-2.728,.02),(1.503,.313,-2.868,.01)],3),DARK,6,flatten=True)
    limb(m,smooth([(.53,.719,-2.476,.046),(.42,.606,-2.659,.038),
                   (.391,.565,-2.873,.043),(.281,.431,-3.01,.036),
                   (.174,.364,-3.224,.027),(.191,.326,-3.363,.019),
                   (.133,.181,-3.416,.008)],3),DARK,6,flatten=True)
    for side in (-1,1):
        for k in range(5):
            p = ((1.667+.39*cos(k*1.57))*side,-.021,-3.41+k*.977)
            ginger(m,p,.836+.326*sin(k*2.413),k*1.99,k%3==0)
        fern(m,(1.519*side,-.037,-3.611),.917,.611*side,True)
    return m


def parts():
    return {'ShinglePath':shingle(),'PatrolCairn':marker(),'SentryAltar':altar()}
