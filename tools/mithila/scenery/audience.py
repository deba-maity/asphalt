"""The Ayodhya audience room, fitted to its four lotus capitals and draperies."""
from math import cos, pi, sin, tau

from mesh import Part
from palace import (BRONZE, CREAM, DARK, FRIEZE, GOLD, RED, ROSE, SAND,
                    WOOD, arch, flower, urn)
from regalia import arch_band, drop

JADE = ("164650", 4)
RUBY = ("8d202d", 4)


def halo(m, n):
    """A raised sunwheel behind the existing embossed seat."""
    for j in range(n):
        def point(phase, r, z):
            a = tau*(j+phase)/n
            return r*cos(a), r*sin(a), z
        for r, rr, z, zz, mat in ((.041, .677, .018, .047, RUBY), (.677, .738, .047, .081, GOLD),
                                   (.738, .889, .081, .059, JADE), (.889, .947, .059, .021, GOLD),
                                   (.947, .964, .021, -.081, BRONZE)):
            m.face(mat, [point(0, r, z), point(0, rr, zz), point(1, rr, zz), point(1, r, z)])
        base = point(.5, .897, .087)
        peak = point(.5, 1.148 if j % 2 else 1.029, -.024)
        mid = point(.5, .971, .135)
        for angle in (.076, .924):
            point0 = point(angle, .937, .016)
            m.face(GOLD, [base, point0, mid], reverse=angle > .5)
            m.face(GOLD, [point0, peak, mid], reverse=angle > .5)
        p = point(.5, .811, .08)
        m.branch(CREAM, p, (p[0], p[1], .113), .043, .024, 7, caps=True)
    m.branch(RUBY, (0, 0, -.021), (0, 0, .047), .076, .087, 10, caps=True)


def throne():
    m = Part()
    # Model coordinates are local to the existing seat, which disappears
    # together with the sunwheel when the room becomes a private chamber.
    with m.place((0, 1.883, -.864), scale=.918):
        halo(m, 36)
    for sign in (-1, 1):
        x = 1.08*sign
        m.box(ROSE, (x, .119, -.83), (.351, .224, .325), bevel=.041)
        m.profile(GOLD, x, -.83, [(.226, .164), (.289, .14), (.387, .15),
                                   (.519, .09), (1.962, .081), (2.144, .143), (2.216, .129)],
                  16, flutes=.089)
        m.profile(JADE, x, -.83, [(.623, .093), (1.779, .086)], 10)
        for j in range(4):
            y = .692+.301*j
            m.profile(BRONZE, x, -.83, [(y, .104), (y+.041, .104)], 10)
            flower(m, (x, y+.133, -.738), .089, 7, True)
        urn(m, x, 2.172, -.83, .418)
        with m.place((x, 1.148, -.711)):
            flower(m, (0, 0, 0), .181, 10)
    with m.place((0, 0, -.829)):
        path = [(1.101*i/15, 2.188+.671*max(0, cos(i*pi/30))**.58+.213*(1-abs(i/15))**4)
                for i in range(-15, 16)]
        arch_band(m, path, .121, .109, RED)
    flower(m, (0, 3.054, -.668), .174, 11, True)
    return m


def cornice():
    m = Part()
    # The arch follows the upper edge of the curtain. Keep its whole
    # central opening clear for seated and standing coverage.
    with m.place((0, .0, -2.841)):
        arch(m, 7.092, 2.618, .487, .31, WOOD, 11)
        m.box(FRIEZE, (0, 3.286, .011), (7.304, .14, .414), repeat=12)
        m.box(BRONZE, (0, 3.17, .147), (7.337, .059, .214))
        for side in (-1, 1):
            for j in range(5):
                x = side*(2.171+j*.203)
                y = 3.122
                drop(m, x, y, .105, .264+.108*abs(j-2), .061)
            for j in range(3):
                x = (3.132-.286*j)*side
                flower(m, (x, 3.041, .163), .137-.022*j, 8)
        flower(m, (0, 3.178, .235), .18, 10, True)
    for side in (-1, 1):
        with m.place((side*3.56, 0, 0), yaw=-side*pi/2):
            arch(m, 5.648, 2.491, .613, .373, WOOD, 7)
            m.box(SAND, (0, 3.28, 0), (5.71, .197, .521), bevel=.043)
            m.box(FRIEZE, (0, 3.228, .261), (5.711, .122, .061), repeat=9)
            for j in (-1, 0, 1):
                flower(m, (j*1.67, 3.134, .253), .143, 8, True)
    return m


def reveal():
    # A recessed carved sill and a deep pointed head. The existing
    # perforated stone screen remains the middle layer of the window.
    m = Part()
    for s in (-1, 1):
        x = s*.851
        m.box(WOOD, (x, 1.594, .152), (.146, 3.188, .104), bevel=.024)
        m.profile(BRONZE, x, .204, [(.174, .088), (.527, .077), (.704, .051),
                                     (2.58, .054), (2.799, .088), (2.981, .084)], 8)
        m.profile(CREAM, x, .204, [(.884, .059), (2.296, .058)], 8)
        for y in (.684, .863, 2.273, 2.454, 2.781):
            m.profile(GOLD, x, .204, [(y, .085), (y+.045, .085)], 8)
    with m.place((0, 0, .179)):
        arch(m, 1.696, 2.554, .468, .126, SAND, 5)
    m.box(FRIEZE, (0, .396, .137), (1.619, .23, .084), repeat=3)
    m.box(CREAM, (0, .553, .166), (1.749, .083, .245), bevel=.041)
    m.box(DARK, (0, .196, .151), (1.624, .179, .104))
    flower(m, (0, .384, .212), .141, 8)
    return m


def blossom(m, x, y, z, r):
    with m.place((x, y, z), scale=r):
        for i in range(6):
            with m.place(yaw=i*tau/6):
                m.face(("ff913c", 8), [(-.53, .37, .3), (0, -.23, 0), (.53, .37, .3), (0, .79, .93)])
        m.branch(("f4cc3b", 8), (0, .0, 0), (0, .76, 0), .28, .2, 5, caps=True)


def courtyard():
    # A flowering bough in the real gap behind the jali. Its parallax
    # differs from the screened sky, particularly in reverse angles.
    m = Part()
    path = [(-1.373, 0, 0), (-1.159, .756, .027), (-1.174, 1.263, .055),
            (-.832, 1.807, -.032), (-.297, 2.193, .13), (.51, 2.309, .161), (1.273, 2.863, .04)]
    for i, (a, b) in enumerate(zip(path, path[1:])):
        m.branch(WOOD, a, b, .119-.017*i, .108-.017*i, 7)
    for j in range(13):
        x, y, z = path[2+j % 5]
        dx = .724*cos(j*2.4)
        dy = .73*sin(j*2.37)
        tip = (x+dx, y+dy, z+.35*sin(j*1.614))
        m.branch(WOOD, (x, y, z), tip, .041, .013, 5)
        with m.place(tip):
            for i in range(12):
                with m.place(yaw=i*2.4+j):
                    h = .277*sin(1.845*i+j)-.092
                    d = .28+.12*sin(.97*i+j)
                    paint = [("4e7833", 8), ("31573b", 8), ("7fa633", 8)][(i+j) % 3]
                    p = [(0, 0, 0), (-.078, h*.58+.053, .53*d), (0, h, d), (.078, h*.58+.053, .53*d)]
                    for rev in (False, True):
                        m.face(paint, p, reverse=rev, shade=(.51, .79, 1., .86))
        if j % 3:
            blossom(m, tip[0], tip[1]+.098, tip[2], .114)
    return m


def water_lily(m, petals, pink):
    # Nested cups. Each curved petal has a central crease, a lifted tip
    # and a dark, narrower reverse for low angles across the rim.
    for layer, count in enumerate((petals, petals-1, 5)):
        paint = (("da4668", "f47f97", "ffc8cf") if pink else
                 ("f79c48", "ffd185", "fff0c3"))[layer], 0
        for index in range(count):
            with m.place(yaw=tau*(index+.39*layer)/count):
                length = 1.-.192*layer
                high = .504+.176*layer+.067*cos(index*7.2)
                w = .394-.067*layer
                root = (0., 0., .045)
                a = (-w, high*.42, .49*length)
                b = (0., high*.313, .577*length)
                c = (w, high*.42, .49*length)
                tip = (.076*cos(index*6.9), high, length)
                for face in [(root, a, b), (root, b, c), (a, tip, b), (b, tip, c)]:
                    m.face(paint, face, shade=[.68 if v == root else 1.13 if v == tip else .91 for v in face])
                    m.face(paint, face, reverse=True, shade=(.7, .81, .71))
    m.profile(("ffc037", 0), 0, 0, [(.107, .098), (.495, .191), (.58, .104)], 9, caps=True)


def offering():
    # Lift a broad shallow copper vessel on a fluted foot. The dark
    # surface just below the lip supports small floating blossoms.
    m = Part()
    m.profile(BRONZE, 0, 0, [(0., .175), (.016, .183), (.043, .172),
                             (.083, .102), (.122, .079), (.151, .107),
                             (.202, .08), (.263, .194)], 32)
    m.profile(GOLD, 0, 0, [(.058, .15), (.073, .149), (.107, .091)], 32, flutes=.043)
    m.profile(GOLD, 0, 0, [(.252, .167), (.29, .283), (.341, .38),
                            (.399, .46)], 56, flutes=.054)
    m.profile(BRONZE, 0, 0, [(.38, .437), (.404, .463), (.436, .468), (.447, .445),
                             (.412, .427), (.37, .331)], 48)
    for y, r in ((.401, .461), (.43, .468), (.142, .104), (.018, .184)):
        m.profile(GOLD, 0, 0, [(y-.006, r-.003), (y, r+.005), (y+.008, r-.003)], 48)
    for i in range(32):
        with m.place(yaw=tau*i/32):
            m.face(JADE, [(-.022, .417, .466), (0, .408, .467),
                          (.022, .417, .466), (0, .426, .469)])
    m.profile(("143c36", 5), 0, 0, [(.399, .408), (.416, .437)], 40, caps=True)
    for j in range(11):
        with m.place(yaw=j*tau/11.):
            m.face(("48682f", 0), [(-.129, .423, .294), (.009, .426, .423),
                                    (.116, .418, .297), (0., .424, .058)])
            with m.place((.018*cos(j*2.3), .421, .324+.023*sin(j*1.72)),
                         yaw=j*.61, scale=.09+.011*cos(j)):
                water_lily(m, 7, j % 3 != 0)
    for j in range(5):
        with m.place(yaw=j*tau/5.):
            with m.place((.041, .432, .162), yaw=j*.393, scale=.104):
                water_lily(m, 8, j % 2 == 0)
    with m.place((0., .443, 0.), scale=.119):
        water_lily(m, 9, True)
    return m


def ceiling_panel():
    """One suspended coffer. The viewing direction is from below."""
    m = Part()
    lacquer = ("954836", 3)
    m.box(WOOD, (.0, -.031, .0), (1.421, .075, 1.421), lower=.938, bevel=.053)
    # Each square meets its neighbours at the centre of a narrow rail.
    for j in range(4):
        with m.place(yaw=j*pi/2):
            m.box(lacquer, (0., -.078, .664), (1.329, .129, .091), lower=.921)
            m.box(BRONZE, (0., -.135, .664), (1.318, .037, .094), lower=.974)
            m.box(FRIEZE, (0., -.117, .621), (1.227, .063, .019), repeat=4)
            m.box(GOLD, (0., -.151, .664), (1.304, .014, .026), lower=.979)
            m.box(GOLD, (0., -.071, .553), (1.126, .013, .023), lower=.982)
            # Mitred corners, a narrow second square in gilded relief.
            m.branch(BRONZE, (.081, -.079, .543), (.542, -.079, .081), .031, sides=5)
            m.branch(GOLD, (.103, -.069, .479), (.479, -.069, .103), .014, sides=5)
            m.profile(BRONZE, .43, .43, [(-.121,.033),(-.102,.091),(-.066,.117)], 10, caps=True)
            m.profile(GOLD, .43, .43, [(-.141,.029),(-.121,.05),(-.099,.041)], 8, caps=True)
    for i in range(12):
        with m.place(yaw=tau*i/12.):
            tip = (0., -.084, .484 if i%3==0 else .404)
            heart = (0., -.193, .221)
            heel = (0., -.143, .076)
            for sign in (-1., 1.):
                left = (sign*.053,-.102,.193)
                right = (sign*.062,-.108,.287)
                # Three facets catch the near lamp at three different angles.
                for j, edge in enumerate(((heel,left),(left,right),(right,tip))):
                    m.face([BRONZE,GOLD,CREAM][j], [heart,*edge], reverse=sign<0.)
    m.profile(BRONZE, 0., 0., [(-.221,.057),(-.183,.108),(-.093,.143)], 14)
    m.profile(GOLD, 0., 0., [(-.253,.027),(-.227,.072),(-.198,.08)], 14, caps=True)
    return m


def courtyard_wall():
    """A low parapet and domed kiosks in the gap beyond the lattice."""
    m = Part()
    m.box(ROSE, (0., .342, 0.), (14.39, .667, .38), lower=.41)
    m.box(FRIEZE, (0., .693, 0.), (14.49, .167, .449), repeat=19)
    for i in range(-7,8):
        x = i*.969
        m.box(SAND,(x,.911,0.),(.234,.377,.216))
        m.box(CREAM,(x,1.116,0.),(.279,.081,.288))
        if i!=7:
            m.box(BRONZE, (x+.485,1.027,0.), (.97,.076,.114))
            m.box(WOOD, (x+.485,.906,0.), (.97,.05,.096))
    for x in (-5.81,-.967,4.844):
        with m.place((x, .826, -.037)):
            for i in (-1.,1.):
                m.profile(SAND,i*.531,0.,[(.0,.117),(.267,.074),(.957,.061),
                                             (1.139,.112),(1.271,.137)],8)
            m.box(FRIEZE, (0.,1.278,0.), (1.511,.149,.736), repeat=4)
            arch(m,1.062,.777,.402,.118,ROSE,4)
            m.profile(BRONZE, 0.,0.,[(1.332,.711),(1.446,.566),(1.708,.434),
                                       (1.853,.267),(1.941,.051)],14)
            urn(m,0.,1.909,.0,.77,True)
            # A sheltered flame visible through the perforated panels.
            m.branch(BRONZE, (0.,1.24,0.),(0.,.743,0.),.022,sides=4)
            m.profile(("ffbf72",9),0.,0.,[(.477,.042),(.556,.128),(.732,.078)],8)
            m.profile(GOLD,0.,0.,[(.399,.031),(.507,.123)],8,caps=True)
    return m


def sun_panel():
    """A pilaster casing between successive windows in the side walls."""
    m = Part()
    with m.place((0,0,.0)):
        # Set the inlay behind the pillar opening and ahead of the original
        # wall. The wider jamb plugs the reveal beside each stone screen.
        m.box(ROSE, (0.,1.576,-.026), (1.322,3.174,.339), lower=.568)
        m.box(WOOD, (0.,1.536,.137), (1.079,2.733,.062), bevel=.093)
        m.box(("395150",3), (0.,1.531,.171), (.821,2.202,.021), bevel=.057)
        for s in (-1.,1.):
            m.box(FRIEZE, (s*.569,1.572,.191), (.139,2.974,.123), repeat=1)
            m.box(BRONZE, (s*.481,1.572,.236), (.041,2.936,.142))
            m.profile(GOLD,s*.431,.24,[(.276,.057),(.724,.021),(2.529,.021),(2.676,.059)],7)
            for y in (.243,2.643):
                m.box(BRONZE, (s*.552,y,.262), (.243,.327,.142), bevel=.043)
                flower(m, (s*.552,y,.338), .099, 8)
        for y in (.223,2.797):
            m.box(FRIEZE,(0.,y,.232),(.889,.293,.183),repeat=3)
        for y in (.409,2.613):
            m.box(GOLD,(0.,y,.214),(.847,.033,.093))
        # A sun seal and a pair of opposed climbing tendrils.
        m.branch(BRONZE,(0.,1.54,.166),(0.,1.54,.213),.361,.337,24,caps=True)
        flower(m,(0.,1.54,.224),.31,12,True)
        for sy in (-1.,1.):
            for s in (-1.,1.):
                def curve(i):
                    a = pi*i/8.
                    return s*(.221-.129*cos(1.54*a)), 1.54+sy*(.374+.581*i/8.), .216
                for k in range(8):
                    m.branch(BRONZE,curve(k),curve(k+1),.023,.017,5)
                flower(m, curve(8), .069,6)
                for i in (2,5):
                    x,y,z = curve(i)
                    tip = (.021*s,y+sy*.119,z)
                    for sign in (-1,1):
                        ridge = (x*.527+sign*.018,y+sy*(.062+.051*sign),z+.017)
                        m.face(GOLD if sign<0 else CREAM,[(x,y,z),ridge,tip],reverse=sy*s*sign<0)
            flower(m,(0.,1.54+sy*.671,.214),.113,8)
    return m


def parts():
    return {"SunPanel": sun_panel(), "TeakCeiling": ceiling_panel(), "OuterWalk": courtyard_wall(),
            "SunWheel": throne(), "ChamberCornice": cornice(), "ScreenFrame": reveal(),
            "CourtBough": courtyard(), "LotusBasin": offering()}
