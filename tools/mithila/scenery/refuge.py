"""Subterranean orchard, bronze spillway and gold fish."""
from math import cos, sin, tau
from random import Random
from mesh import Part, tint, add, sub, mul, unit
from palace import shaft, flower, arch, urn, FRIEZE, BRONZE, GOLD

SLATE = ('453442', 0)
ROSE = ('84402d', 0)
WARM = ('f2a549', 9)
PEACOCK = ('256461', 0)
ENAMEL = ('499584', 0)
CREAM = ('ffd69b', 0)


def diya(m, reach):
    """Turned cups suspended from three rails. Only the small wick emits."""
    for i in range(3):
        x,z = .243*sin(i*tau/3),.243*cos(i*tau/3)
        m.branch(BRONZE,(x,.227,z),(.0,.821,.0),.014,.012,4)
    m.branch(GOLD,(0,.756,0),(0,reach,0),.019,.023,6)
    m.profile(GOLD,0,0,[(.709,.024),(.782,.083),(.854,.061),(.964,.023)],7)
    m.profile(BRONZE,0,0,[(-.113,.013),(.013,.076),(.086,.083),
                             (.163,.207),(.21,.253),(.237,.187)],12,caps=True)
    m.profile(GOLD,0,0,[(.192,.241),(.224,.272),(.241,.237)],12)
    m.branch(WARM,(.0,.218,.0),(.011,.343,.0),.083,.061,7)
    m.branch(('fff2b4',9),(.011,.342,.0),(.056,.533,.0),.061,.006,7)


def medallion():
    """The two ends of Hema's grove frame the path with the same flower.
    The tracery behind the curved, gilt petals catches the light."""
    m = Part()
    m.box(SLATE,(0,3.857,-.414),(5.341,7.831,.382))
    for y,w,h,d,paint in [(.11,5.322,.228,1.719,ROSE),(.237,5.273,.047,1.68,GOLD),
                         (.378,5.317,.244,1.43,FRIEZE),(.506,5.29,.056,1.448,GOLD),
                         (.788,5.28,.512,1.113,PEACOCK),(1.069,5.33,.089,1.248,BRONZE),
                         (1.117,5.412,.056,1.262,GOLD),(5.87,5.378,.173,.807,BRONZE),
                         (6.212,5.354,.601,.817,FRIEZE),(6.58,5.319,.081,.831,GOLD)]:
        m.box(paint,(0,y,.163),(w,h,d),repeat=4 if paint==FRIEZE else None,bevel=.032)
    with m.place((0,3.32,.132)):
        # All points in the rosette lie in XY. Angles turn counterclockwise.
        def p(t,r,z):
            return cos(t)*r,sin(t)*r,z
        n = 64
        for i in range(n):
            a,b = tau*i/n,tau*(i+1)/n
            panel = [(0,0,-.103),p(a,2.192,-.103),p(b,2.192,-.103)]
            m.face(WARM,panel,uv=[(.5+.176*x,.562-.176*y) for x,y,z in panel])
            for r,u,z,v,paint in [(1.95,2.06,.031,.118,GOLD),(2.06,2.143,.118,.113,PEACOCK),
                                    (2.143,2.172,.113,.064,GOLD),(.458,.647,.414,.181,BRONZE)]:
                m.face(paint,[p(a,r,z),p(a,u,v),p(b,u,v),p(b,r,z)],shade=(.88,1.,.97,.85))
        for i in range(16):
            a = tau*i/16
            side = .127
            radius = 1.811 if i%2==0 else 1.381
            ring = [p(a,.473,.368),p(a-side,.951,.262),p(a-side*.69,radius*.799,.148),
                    p(a,radius,.292),p(a+side*.69,radius*.799,.148),p(a+side,.951,.262)]
            peak = p(a,radius*.764,.421)
            for k in range(len(ring)):
                m.face(ENAMEL if k in (0,1,2) else PEACOCK,[ring[k-1],ring[k],peak],
                       shade=(.831,.856,1.093))
                delta = sub(ring[k],ring[k-1])
                m.branch(GOLD,sub(ring[k-1],mul(delta,.06)),add(ring[k],mul(delta,.06)),.024,.018,4)
            m.branch(GOLD,p(a,1.924,.062),p(a,2.108,.149),.061,.046,6,caps=True)
        flower(m,(0,0,.461),.722,16,True)
        m.branch(ENAMEL,(0,0,.61),(0,0,.693),.184,.106,12,caps=True)
        m.branch(GOLD,(0,0,.681),(0,0,.731),.066,.011,8,caps=True)
    for side in (-1,1):
        shaft(m,2.462*side,.461,5.773,.276)
        for x in (1.213,1.727):
            m.branch(BRONZE,(side*x,5.731,.423),(side*x,5.731,.737),.058,.073,6)
            with m.place((side*x,1.131,.59),scale=.683):
                diya(m,6.8)
        for j in range(3):
            flower(m,(side*(.42+.751*j),.794,.753),.222,8,False)
        urn(m,side*1.843,5.925,.427,.907)
    arch(m,4.738,4.22,1.43,1.057,ROSE,7)
    return m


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
    with m.place((0,.996,.611)):
        m.branch(BRONZE,(0,-.138,-.431),(0,.024,0),.091,.069)
        m.profile(BRONZE,0,0,[(-.037,.063),(.027,.13),(.081,.117),(.157,.288),(.192,.27)],12,caps=True)
        m.profile(GOLD,0,0,[(.127,.249),(.174,.311),(.204,.271)],12)
        m.branch(WARM,(0,.191,0),(.004,.312,0),.078,.053,8)
        m.branch(('fff4b2',9),(.004,.312,0),(-.031,.48,.017),.053,.006,8)
    shaft(m,-2.625,.361,5.316,.413)
    arch(m,5.27,4.158,1.564,.7,('824023',0),7)
    with m.place((-2.361,2.345,1.251),scale=.94):
        diya(m,2.76)
    m.branch(BRONZE,(-2.361,4.897,.279),(-2.361,4.897,1.32),.087,.056,6)
    for j in range(18):
        p,q = [((u-.5)*4.69,5.031-.709*sin(tau*.5*u),.716) for u in (j/18,(j+1)/18)]
        m.branch(GOLD,p,q,.037,.031,5)
        if j%2==0:
            m.branch(BRONZE,p,add(p,(0,-.109,0)),.019,.029,5)
            m.branch(CREAM,add(p,(0,-.101,0)),add(p,(0,-.263,0)),.053,.008,5)
    return m


def tree_curb():
    """A planting cut in the stone, with tiny saffron flowers in the bed."""
    m = Part()
    rng = Random(1671)
    m.profile(('4d352a',0),.0,.0,[(.012,.663),(.058,.637)],20,caps=True)
    m.profile(BRONZE,.0,.0,[(.01,.781),(.066,.742),(.102,.699),(.113,.642),(.059,.606)],24)
    m.profile(GOLD,.0,.0,[(.034,.781),(.053,.759)],24)
    for i in range(31):
        a = tau*i/31
        r = rng.uniform(.337,.561)
        with m.place((r*sin(a),.041,r*cos(a)),yaw=a+.317*cos(i*2.763)):
            for j in range(5):
                tip = (.258*sin(j*2.4),rng.uniform(.111,.429),.233*cos(j*2.4))
                side = .087*cos(j*2.4),0,-.087*sin(j*2.4)
                mid = (.41*tip[0],tip[1]*.861,.41*tip[2])
                colour = tint(ENAMEL if j%2 else ('728342',0),rng.uniform(.827,1.111))
                leaf = [(0,0,0),sub(mid,side),tip,add(mid,side)]
                for back in (False,True):
                    m.face(colour,leaf,shade=(.53,.82,1.,.711),reverse=back)
            if i%2==0:
                height = .213+.094*cos(i*1.063)
                m.branch(('657241',0),(0,0,0),(0,height,0),.017,.012,4)
                m.profile(('e88625',0),.0,.0,[(height,.02),(height+.068,.086),
                          (height+.1,.062)],7,flutes=.44,caps=True)
    for _ in range(27):
        a = rng.uniform(.0,tau)
        r = rng.uniform(.788,1.474)
        with m.place((r*sin(a),.019,r*cos(a)),yaw=rng.uniform(.0,tau),
                     scale=rng.uniform(.037,.098)):
            dye = tint(('eaa21c',0),rng.uniform(.77,1.21))
            for side in (-1,1):
                m.face(dye,[(0,.21,.0),(0,.1,1.),(.363*side,.031,.11),(0,.01,-1.)],
                       shade=(.714,.837,1.,.873),reverse=side<0)
    return m


def spring():
    m = Part()
    # The footprint matches the rectangular avoidance bounds in the game.
    for s in (-1,1):
        for i in range(-3,4):
            m.box(PEACOCK,(s*1.695,.084,.51*i),(.174,.173,.505),bevel=.052)
            m.box(GOLD,(s*1.642,.173,.51*i),(.036,.017,.502))
            m.box(PEACOCK,(.457*i,.078,s*1.717),(.452,.161,.177),bevel=.047)
            m.box(GOLD,(.457*i,.162,s*1.673),(.451,.016,.027))
        for k in (-1,1):
            x,z = s*1.604,k*1.622
            m.profile(BRONZE,x,z,[(0,.159),(.17,.164),(.224,.131),
                                   (.261,.061),(.37,.085),(.427,.059)],12,caps=True)
            m.profile(GOLD,x,z,[(.187,.157),(.217,.148),(.239,.116)],12)
            end = (x-.218*s,.354,z-.218*k)
            m.branch(GOLD,(x,.376,z),end,.067,.047,9,caps=True)
            m.branch(PEACOCK,add(end,(.019*s,.004,.019*k)),add(end,(-.002*s,-.001,-.002*k)),.034,.029,9,caps=True)
            urn(m,x,.426,z,.211)
    # The glass surface and the fish are separate draws. Caustics move
    # across a tiled floor under both of them.
    m.box(('164645',0),(0,.023,0),(3.39,.018,3.43))
    for j in range(10):
        for i in range(10):
            x,z = (i-4.5)*.321,(j-4.5)*.321
            colour = ('3c9584',0) if (i+j)%2 else ('397c76',0)
            m.face(tint(colour,.97+.08*sin(i*1.456+j*2.901)),
                   [(x-.152,.034,z+.152),(x+.152,.034,z+.152),
                    (x+.152,.034,z-.152),(x-.152,.034,z-.152)])
    for ring in range(2):
        for i in range(64):
            a,b = tau*i/64,tau*(i+1)/64
            def point(t,offset):
                r = 1.21 if ring else .738+.129*sin(8*t)
                return (r+offset)*sin(t),.037,(r+offset)*cos(t)
            m.face(GOLD,[point(a,0),point(a,.021),point(b,.021),point(b,0)])
    return m


def spillway():
    # Four inward jets spring from the bronze corner spouts.
    m = Part()
    for s in (-1,1):
        for k in (-1,1):
            last = []
            for i in range(14):
                u = i/13
                x,z = s*(1.397-.39*u), k*(1.415-.39*u)
                y = .351+.121*u-.348*u*u
                radius = .027-.007*u+.013*u**9
                tangent = unit((-.39*s,.121-.696*u,-.39*k))
                normal = unit((k,0,-s))
                side = unit(sub((0,1.,0),mul(tangent,tangent[1])))
                row = [add((x,y,z),add(mul(normal,radius*cos(tau*j/7)),
                                         mul(side,radius*sin(tau*j/7)))) for j in range(7)]
                if last:
                    for j in range(7):
                        uv = [(j/7,(i-1)/13),((j+1)/7,(i-1)/13),((j+1)/7,u),(j/7,u)]
                        m.face(('a7ebe3',0),[last[j-1],last[j],row[j],row[j-1]],uv=uv)
                last = row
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
        # Two extra rows below the entry landing keep its screens behind
        # the camera, including the far edge of the water-and-fruit errand.
        for j in range(-2,18):
            x,z = (i-4.5)*1.612, 6.4-j*1.617
            paint = tint(('9f7f66',0),.96+.066*cos(2.56*i+1.44*j))
            m.box(paint,(x,-.048,z),(1.604,.123,1.608),bevel=.027)
    # A dark lining under the joints closes the threshold at either end.
    m.box(SLATE,(0,-.066,-5.553),(16.31,.138,32.29))
    for z in [-21.624,10.711]:
        m.box(SLATE,(0,4.,z),(16.712,9.817,.241))
    for s in [-1,1]:
        for j in range(6):
            m.box(FRIEZE,(s*4.69,.009,7.723-j*5.27),(.331,.012,5.272),repeat=6)
            m.box(PEACOCK,(s*4.914,.009,7.723-j*5.27),(.116,.012,5.272))
        for j in range(-1,6):
            z = 5.15-j*5.27
            m.branch(('552f2a',3),(s*7.67,5.71,z),(0,8.174,z),.329,.347,9)
            m.branch(GOLD,(s*7.67,5.383,z),(0,7.833,z),.047,.052,6)
            m.branch(BRONZE,(s*7.18,5.73,z),(s*4.94,5.917,z),.107,.082,6)
            m.branch(BRONZE,(s*4.94,5.917,z),(s*4.94,6.566,z),.083,.084,6)
        m.face(SLATE,[(s*8.3,5.868,10.715),(.0,8.4,10.715),(.0,8.4,-22.),
                      (s*8.3,5.868,-22.)],reverse=s<0)
        m.branch(('552f2a',3),(s*3.54,7.018,10.69),(s*3.54,7.018,-21.78),.156,.156,8)
    return {"RefugeArcade":arcade(), "RefugePortal":medallion(), "RefugePaving":m,
            "TreeCurb":tree_curb(), "SpringRim":spring(), "BronzeJets":spillway(),
            "GoldFish":fish()}
