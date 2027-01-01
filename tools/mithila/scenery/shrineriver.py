"""Riverside arcade, water steps and joining platforms on the Ganga.

The terrace is modelled in its own coordinates. Its return walls stop at
the width of the eighteen existing steps. Low timber landings close the
short rise between the stone steps and each fishing path.
"""
from math import atan2, cos, pi, sin, tau
from random import Random

from mesh import Part, add, tint
from rivers import FIBRE, OAK, WOOD, binding, creel, line

ASHLAR = ('d6915d', 0)
IVORY = ('ffe1ae', 0)
BAND = ('fff1be', 1)
LATTICE = ('c68949', 2)
OCHRE = ('b34829', 0)
DARK = ('412133', 0)
COPPER = ('b14d2a', 4)
GOLD = ('f8b342', 4)
LIGHT = ('ffd578', 12)
BLOSSOM = ('ff9621', 0)


def bowl(m, p, size):
    with m.place(p, scale=size):
        m.profile(COPPER,0,0,[(0,.261),(.087,.197),(.173,.343),(.268,.506),(.31,.503)],10)
        m.profile(GOLD,0,0,[(.276,.502),(.343,.521),(.366,.131)],10)
        for k in range(6):
            a = tau*k/6
            x, z = .379*sin(a), .379*cos(a)
            m.profile(LIGHT,x,z,[(.299,.048),(.416,.091),(.643+.036*sin(2*k),.008)],5)
        m.profile(LIGHT,0,0,[(.316,.152),(.58,.143),(.914,.013)],6)


def recess(m):
    """The deep sill carries a small oil lamp. A scalloped sandstone
    hood stands clear of the inner screen and catches the morning sun."""
    m.box(DARK, (.0,2.231,.026), (1.124,1.731,.074))
    m.box(LATTICE, (.0,2.237,.076), (.864,1.371,.061), repeat=1)
    for s in (-1.,1.):
        x = s*.524
        m.profile(ASHLAR, x,.211, [(1.267,.151),(1.617,.089),(2.476,.079),(2.714,.134)],8)
        m.profile(IVORY, x,.211, [(1.41,.139),(1.529,.143),(1.596,.089)],8)
        m.profile(GOLD, x,.211, [(2.517,.087),(2.589,.127)],8)
    outer = [(-.611,2.701),(-.419,2.791),(-.357,2.967),(-.183,3.027),
             (.0,3.271),(.183,3.027),(.357,2.967),(.419,2.791),(.611,2.701)]
    for (x, y), (u, v) in zip(outer, outer[1:]):
        a, b = (x,y,.246), (u,v,.246)
        m.face(IVORY, (a,b,add(b,(0,.092,0)),add(a,(0,.092,0))))
        m.face(OCHRE, (a,(x,y,.011),(u,v,.011),b))
        m.face(ASHLAR, (a,b,(u,3.521,.133),(x,3.521,.133)),shade=(.843,.843,.621,.621))
    m.box(IVORY, (0,1.359,.254), (1.311,.143,.624),bevel=.061)
    m.box(BAND, (0,1.213,.173), (1.243,.153,.444),repeat=3)
    bowl(m,(0,1.437,.392),.511)


def wing(m, side):
    with m.place((9.213+3.624*side,0,-31.771)):
        m.box(OCHRE,(0.,1.861,-1.54),(2.429,4.341,3.08),bevel=.147,lower=.373)
        for j, (paint, y, d, h) in enumerate([
                (OCHRE,.147,1.114,1.017),(ASHLAR,.731,.961,.179),(BAND,.934,.781,.218),
                (OCHRE,1.096,.711,.168),(ASHLAR,3.493,.371,.131),(BAND,3.647,.497,.176),
                (OCHRE,3.836,.527,.237),(IVORY,4.027,.613,.157)]):
            z = (d-2.941)*.5
            m.box(paint,(.0,y,z),(2.553,h,d+2.941),bevel=.091 if j in (0,3,4,7) else 0,
                  repeat=5 if paint==BAND else None, lower=.617 if j else .279)
        for x in (-.613,.613):
            with m.place((x,.0,.0)):
                recess(m)
        # One staircase continues into the water. The opposite wing is
        # already on the dry shelf and meets the grassy path on one step.
        if side<0:
            for j in range(4):
                m.box(ASHLAR if j%2 else IVORY,(-.088,.343-.178*j,1.231+.296*j),
                      (2.589,.391,.352),lower=.483)
        else:
            m.box(ASHLAR,(0.,.317,1.133),(2.414,.816,.577),bevel=.103,lower=.463)
        for x in (-1.112,1.112):
            m.profile(IVORY,x,-.091,[(4.081,.166),(4.241,.181),(4.34,.101),
                      (5.041,.089),(5.116,.163),(5.227,.146)],8)
            bowl(m,(x,5.214,-.091),.583)
        m.box(OCHRE,(0,4.274,-.091),(2.161,.367,.279),bevel=.036)
        m.box(BAND,(0,4.53,-.091),(2.133,.159,.342),repeat=7)
        m.box(GOLD,(0,4.627,-.091),(2.171,.057,.369))
        for j in range(6):
            x = .319*(j-2.5)
            m.profile(COPPER,x,-.091,[(4.634,.081),(4.851,.043),(4.914,.101)],6)
        m.box(ASHLAR,(0,4.983,-.091),(2.174,.164,.331),bevel=.03)
        for j in range(4):
            z = -.141-.673*j
            m.box(OCHRE,(1.147*side,4.226,z),(.253,.299,.694))
            m.box(IVORY,(1.147*side,4.431,z),(.291,.119,.691))
        # Side buttresses with peeling paint at the high-water mark.
        for s in (-1.,1.):
            x = s*1.151
            for k in range(6):
                m.box(ASHLAR if k%2 else OCHRE,(x,1.279+.411*k,-.818),(.232,.407,1.631),
                      lower=.819)


def shrine():
    m = Part()
    for sign in (-1,1):
        wing(m,sign)
    with m.place((9.213,5.303,-35.311)):
        for j in (-2,-1,1,2):
            x = j*.883
            m.box(OCHRE,(x,.627,.0),(.111,1.342,.173))
            m.profile(BAND,x,0,[(.074,.171),(.217,.117),(.346,.084),
                      (1.031,.094),(1.117,.149),(1.29,.171)],8,repeat=4)
            m.profile(GOLD,x,0,[(.266,.116),(.304,.117),(.339,.103)],8)
            if abs(j) == 2:
                m.box(OCHRE,(x,-.613,.041),(.781,1.216,1.184),bevel=.11)
                m.box(BAND,(x,-.041,.041),(.871,.179,1.236),repeat=3)
                bowl(m,(x,.043,.331),.591)
            if abs(j) == 1:
                m.box(ASHLAR,(x,-.187,.017),(.243,.437,.469))
            if j == 2:
                break
            # Individual blossoms strung between the porch pillars.
            length = .883 if j != -1 else 1.766
            count = 12 if j != -1 else 24
            for k in range(count):
                u = k/count
                y = 1.187-.181*sin(u*pi)
                m.profile(BLOSSOM if k%3 else IVORY,x+length*u,.096,
                          [(y-.067,.033),(y,.058),(y+.044,.036)],4)
        m.box(BAND,(0,1.374,0),(3.972,.188,.463),repeat=9)
        m.box(GOLD,(0,1.496,0),(4.061,.061,.517))
    return m


def quay(stairs):
    m = Part()
    rng = Random(881)
    for j, (x,z,h,dx,dz,rise) in enumerate(stairs):
        with m.place((x,h,z),atan2(dx,dz)):
            for i in range(7):
                lift = -.054-.154*(i//4)
                m.box(tint(OAK,rng.uniform(.86,1.057)),(0,lift-.079,-.144-.271*i),
                      (2.513,.164,.269))
            for s in (-1,1):
                m.branch(WOOD,(s*.736,-.233,0),(s*.736,-.384,-1.901),.123,sides=6)
                for k in range(2):
                    a,b = s*1.179,-.221-1.471*k
                    m.branch(OAK,(a,-1.241,b),(a,.673-.15*k,b),.102,.073,7,caps=True)
                    binding(m,a,b,.391-.151*k,.091)
                line(m,(s*1.179,.393,-.221),(s*1.179,.246,-1.692),.117,.041,FIBRE)
            if j<2:
                creel(m,(.617 if j==0 else -.617,-.051,-.489),.734)
    return m


def sill():
    """Tapered stone base under the houses above each river landing."""
    m = Part()
    stone = ('846d50', 0)
    plaster = ('d8a363', 0)
    m.box(stone, (.0,-.621,.206),(4.143,1.099,3.942), bevel=.119)
    m.box(plaster,(.0,-.097,.204),(4.287,.196,4.123), bevel=.179)
    for j in range(4):
        m.box(tint(stone, 1.184-.064*j),(.0,-.179-.166*j,2.327+.253*j),
              (1.618,.269,.297),bevel=.027,lower=.634)
    for sign in (-1,1):
        for j in range(5):
            m.box(tint(stone,.89+.071*(j%3)),(1.993*sign,-.597,.694*j-1.149),
                  (.337,.887,.641), bevel=.073)
        m.box(stone,(1.004*sign,-.413,2.257),(.416,.697,.563))
    return m
