"""Subterranean orchard, bronze spillway and gold fish."""
from math import cos, sin, tau
from mesh import Part, tint
from palace import shaft, flower, arch, FRIEZE, BRONZE, GOLD

SLATE = ('453442', 0)
ROSE = ('84402d', 0)
WARM = ('f2a549', 9)


def arcade():
    m = Part()
    m.box(SLATE,(0,3.327,-.265),(5.341,6.692,.461))
    m.box(ROSE,(0,.478,.06),(5.34,.976,.381),bevel=.068)
    # Three lit recesses behind a pierced screen, separated by carved piers.
    for i in (-1,0,1):
        x = i*1.521
        m.box(WARM,(x,2.39,-.013),(1.367,2.81,.141),repeat=1)
        with m.place((x,.926,.113)):
            arch(m,1.43,1.96,.88,.272,ROSE,5)
            flower(m,(.0,3.179,.17),.281,8,True)
        for side in [-1,1]:
            shaft(m,x+.689*side,.212,3.363,.116,False)
    for y,h,paint in [(.15,.186,BRONZE),(.884,.242,FRIEZE),(1.043,.077,GOLD),
                      (4.469,.38,FRIEZE),(4.714,.094,GOLD),(5.714,.644,ROSE)]:
        m.box(paint,(0,y,.172),(5.384,h,.416),repeat=5)
    # A wick sits between turned bronze lips on the front of each screen.
    with m.place((0,.91,.611)):
        m.branch(BRONZE,(0,0,-.431),(0,.121,0),.091,.069)
        m.profile(BRONZE,0,0,[(.02,.069),(.207,.274),(.25,.317),(.268,.23)],12,caps=True)
        m.branch(('ffbb33',9),(0,.251,0),(.053,.583,0),.09,.016,8)
    shaft(m,-2.625,.361,5.316,.413)
    arch(m,5.27,4.158,1.564,.7,('824023',0),7)
    return m


def spring():
    m = Part()
    # The footprint matches the rectangular avoidance bounds in the game.
    for s in (-1,1):
        for i in range(-3,4):
            m.box(('76605a',0),(s*1.695,.084,.51*i),(.174,.173,.505),bevel=.052)
            m.box(GOLD,(s*1.642,.173,.51*i),(.036,.017,.502))
            m.box(('76605a',0),(.457*i,.078,s*1.717),(.452,.161,.177),bevel=.047)
            m.box(GOLD,(.457*i,.162,s*1.673),(.451,.016,.027))
        for k in (-1,1):
            m.profile(BRONZE,s*1.661,k*1.711,[(0,.159),(.17,.167),(.224,.131),(.261,.061)],10,caps=True)
    m.box(('112b2b',0),(0,.023,0),(3.39,.018,3.43))
    return m


def fish():
    m = Part()
    amber, saffron = ('ffb023',0), ('f17017',0)
    rings = []
    # Nose facing +Z. The last quarter bends in the current.
    for j,(z,r) in enumerate([(.257,.018),(.182,.069),(.091,.083),(-.11,.047),(-.182,.018)]):
        ring = [(sin(i*tau/10)*r,cos(i*tau/10)*r*.581,z) for i in range(10)]
        if rings:
            for i in range(10):
                m.face(tint(amber if i%3 else saffron,1.-.035*j),
                       [rings[-1][i-1],rings[-1][i],ring[i],ring[i-1]])
        rings.append(ring)
    for s in (-1,1):
        m.face(amber,[(.0,.0,-.107),(.086*s,.008,-.314),(.0,.0,-.251)])
        m.face(saffron,[(.056*s,.0,.082),(.151*s,.017,-.051),(.061*s,.0,-.034)])
        m.profile(('321f1f',0),.041*s,.167,[(.027,.014),(.041,.013),(.044,.006)],5,caps=True)
    return m


def sanctuary():
    m = Part()
    for i in range(10):
        for j in range(18):
            x,z = (i-4.5)*1.612, 6.4-j*1.617
            paint = tint(('98755b',0),.96+.095*cos(6.25*i+1.44*j))
            m.box(paint,(x,-.048,z),(1.604,.123,1.608),bevel=.027)
    # A dark lining under the joints closes the threshold at either end.
    m.box(SLATE,(0,-.066,-7.21),(16.31,.138,29.019))
    for z in [-21.624,7.374]:
        m.box(SLATE,(0,4.,z),(16.712,9.817,.241))
    for s in [-1,1]:
        m.box(SLATE,(8.126*s,3.11,5.984),(.931,6.72,2.012))
        with m.place((7.831*s,0,5.932),yaw=-s*tau/4.):
            m.box(ROSE,(0,2.471,.13),(1.71,5.046,.127),bevel=.041)
            for y in (.327,.681,3.994,4.63):
                m.box(FRIEZE,(0,y,.216),(1.73,.241,.166),repeat=3)
            flower(m,(0,2.278,.341),.791,12,True)
        for j in range(5):
            m.box(FRIEZE,(s*4.69,.017,4.811-j*5.42),(.331,.009,5.424),repeat=6)
        for j in range(6):
            z = 5.15-j*5.27
            m.branch(('552f2a',3),(s*7.67,5.71,z),(0,8.174,z),.329,.347,9)
        m.face(SLATE,[(s*8.3,5.868,7.53),(.0,8.4,7.53),(.0,8.4,-22.),(s*8.3,5.868,-22.)],reverse=s<0)
    return {"RefugeArcade":arcade(),"RefugePaving":m,"SpringRim":spring(),"GoldFish":fish()}
