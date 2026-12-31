"""The Ashoka garden, its scalloped enclosure and Hanuman's lotus pool."""
from math import sin, cos, pi, tau
from random import Random
from mesh import Part, add, mul, sub, tint
from palace import arch, canopy, shaft, urn, flower, molding, FRIEZE, GOLD, BRONZE, SAND, ROSE, SHADE
from rivers import tuft, stone
from coast import cluster
from woodland import FROND, MOSS

RED = ('ad6047', 0)
TEAL = ('357b79', 5)
LIGHT = ('e7a468', 9)
PINK = ('f6ac9e', 0)
PETAL = ('de7185', 0)
PAD = ('4b8055', 0)


def wall(small):
    m = Part()
    height = 3.26 if small else 4.81
    w = 2.47
    m.box(RED, (0, height/2-.084, -.111), (w, height-.074, .286), upper=.71, lower=.61)
    for face in (-1, 1):
        with m.place((0, 0, -.114), 0 if face==1 else pi):
            m.box(SHADE, (0, height*.495, .152), (1.85, height*.719, .093))
            m.box(LIGHT, (0, height*.493, .207), (1.334, height*.49, .08), repeat=1)
            for side in (-1, 1):
                m.box(RED, (.839*side, height*.493, .232), (.237, height*.703, .24))
            bottom = height*.726
            with m.place((0, 0, .286)):
                arch(m, 1.69, bottom-.41, .39, .136, ROSE, 3)
            m.box(FRIEZE, (0, height*.245, .279), (1.822, .233, .287), repeat=3)
            m.box(SAND, (0, .359, .216), (w, .21, .37))
            if not small:
                flower(m, (0, height*.819, .311), .343, 8, True)
    # Adjacent sections share a pillar at the west end.
    shaft(m, -w/2, -.054, height-.17, .244, False)
    for y, h, d, paint in [(.116, .261, .843, SHADE), (height-.362, .233, .741, FRIEZE),
                            (height-.195, .101, .87, GOLD), (height-.074, .148, 1.06, TEAL)]:
        m.box(paint, (0, y, -.076), (w, h, d), repeat=4 if paint==FRIEZE else None)
    urn(m, -w/2, height, -.054, .783)
    return m


def gate():
    m = Part()
    for side in (-1, 1):
        shaft(m, 1.239*side, 0, 2.983, .259, True)
        m.box(SAND, (1.24*side, 3.129, 0), (.791, .291, 1.29), bevel=.045)
    arch(m, 2.54, 2.167, .672, 1.022, RED)
    molding(m, 2.978, 3.073, 1.121, [(FRIEZE,.19,.137), (GOLD,.046,.18), (TEAL,.097,.23)])
    for side in (-1, 1):
        with m.place((0, 2.972, .678*side), yaw=0 if side>0 else pi):
            flower(m, (0, 0, 0), .253, 10, True)
    return m


def gallery():
    m = Part()
    m.box(ROSE, (0, 2.11, 0), (2.71, 4.628, 2.622), bevel=.16, upper=.664)
    molding(m, 4.36, 2.75, 2.75, [(FRIEZE, .31, .18), (BRONZE, .161, .38)])
    for side in range(4):
        with m.place(yaw=side*pi/2):
            m.box(LIGHT, (0, 5.745, .74), (1.573, 1.69, .27), repeat=1)
            with m.place((0, 4.831, .991)):
                shaft(m, -.947, 0, 1.81, .139, False)
                arch(m, 1.927, 1.266, .404, .259, SAND, 3)
    with m.place((0, 6.609, 0)):
        canopy(m, 1.749, 1.966, TEAL, 10)
    return m


def lily(m, x, z, scale, phi, opened):
    with m.place((x, .105, z), yaw=phi, scale=scale):
        dye = tint(PAD, .86+.123*cos(phi))
        # A notch, softly corrugated edge and folds growing from the stem.
        def point(j):
            angle = j*(tau-.37)/15
            r = .248+.017*sin(3.16*j+phi)
            return sin(angle)*r, .028+.016*cos(2.19*j), cos(angle)*r
        for i in range(15):
            m.face(dye, [(0, 0, 0), point(i), point(i+1)], shade=(.511, .96, 1.))
        if not opened:
            return
        m.branch(PAD, (0, -.032, 0), (0, .143, 0), .016, sides=5)
        for j in range(15):
            a = j*2.4
            ray, tangent = (sin(a), 0, cos(a)), (cos(a), 0, -sin(a))
            base = (0, .116, 0)
            edge = .159 if j<8 else .093
            h = .21 if j<8 else .261
            point_on_rim = add(mul(ray, edge), (0, h, 0))
            mid = add(mul(ray, edge*.64), (0, .149, 0))
            sides = mul(tangent, .052)
            for rev in (False, True):
                m.face(PETAL if j<8 else PINK, [base, sub(mid, sides), point_on_rim, add(mid, sides)],
                       shade=(.56, .89, 1.37, 1.1), reverse=rev)
        m.profile(GOLD, 0, 0, [(.127, .031), (.192, .041)], 7, caps=True)


def pool():
    m = Part()
    rng = Random(6418)
    def ring(t, k, y):
        return 3.417*k*sin(t), y, 2.536*k*cos(t)
    for j in range(72):
        a = tau*j/72
        b = tau*(j+1)/72
        m.face(('f7ffff', 15), [(0, .101, 0), ring(a, 1., .101), ring(b, 1., .101)])
        m.face(('486563', 0), [ring(a, 1., -.044), ring(b, 1., -.044),
                               ring(b, 1., .101), ring(a, 1., .101)])
        # Leave the stepping-stone approaches clear, including the
        # guard's path on the far bank of the water.
        p = ring(a, 1.013, -.068)
        x, y, z = p
        sizes = (rng.uniform(.223, .421), rng.uniform(.207, .293), rng.uniform(.207, .337))
        stone(m, rng, p, sizes, 7)
        if z > -1.837 and abs(x)>2.113 and j%2==0:
            tuft(m, rng, ring(a, 1.058, .049), rng.uniform(.311,.662), 13)
        if j%3==2:
            pos = ring(a, rng.uniform(.68,.883), 0)
            if min((pos[0]-u)**2+(pos[2]-v)**2 for u,v in [(1.166,1.246),(1.792,-1.131),(-.863,-.601)]) > .553:
                lily(m, pos[0], pos[2], rng.uniform(.77,1.411), j*2.311, j%4<2)
    return m


def sprig():
    """From the bark to a spray of four-petalled flowers and glossy leaves."""
    m = Part()
    bark = ('87604b', 3)
    knee = (.036, -.198, .981)
    m.branch(bark, (0,0,0), knee, .053, .038, 6)
    for j in range(3):
        side = j-1
        apex = (side*.257, -.362-.131*j, 1.59-.19*abs(side))
        m.branch(bark, knee, apex, .031, .015, 5)
        for k in (-1,1):
            node = add(knee, mul(sub(apex,knee),.652))
            cluster(m, node, 1.269*k+.514*side, .39+.096*cos(j*1.472+k), MOSS if k<0 else FROND)
        for i in range(9):
            a = 2.4*i
            r = .047*i**.5
            p = add(apex,(r*sin(a),r*cos(a),.086-.009*i))
            hue = [('ed6327',0),('ff9441',0),('ffcb54',0)][(i+j)%3]
            m.branch(hue, apex, p, .018, .023, 4)
            with m.place(p, .61*side+.42*sin(a)):
                for k in range(4):
                    angle = a+k*pi*.5
                    left = (.037*cos(angle),-.037*sin(angle),0)
                    stem = (.04*sin(angle),.04*cos(angle),.024)
                    tip = (.075*sin(angle),.075*cos(angle),.046)
                    for flip in (False, True):
                        m.face(hue, [(0,0,0),add(stem,left),tip,sub(stem,left)],
                               shade=(.63,.875,1.2,.926),reverse=flip)
    return m


def enclosure():
    return {"FloweringSprig": sprig(), "GardenGate": gate(), "GardenWall": wall(False),
            "ForecourtWall": wall(True), "GardenPavilion": gallery()}


def bough():
    # One model along local +Z. The game fits both ends onto the existing
    # grove trunks and jump targets rather than assuming a fixed span.
    m = Part()
    bark = ('9f6c47', 3)
    pts = [(0,0,0), (.035,-.048,.711), (-.063,-.201,1.349),
           (.036,-.144,1.989), (.088,-.045,2.34), (0,0,3.)]
    for j, (start, end) in enumerate(zip(pts,pts[1:])):
        before = sub(start,mul(sub(end,start),.099))
        after = add(end,mul(sub(end,start),.072))
        m.branch(tint(bark, .891+.042*j),before,after,.169-.014*j,.155-.014*j,9,caps=True)
        if j==0:
            continue
        sign = -1 if j%2==0 else 1
        tip = add(start,(.374*sign,.123,.317))
        m.branch(bark,start,tip,.067,.027,6)
        for side in (-1,1):
            cluster(m,tip,.674*side,.417,FROND)
    return m


def perch():
    m = Part()
    bark = ('a26032',3)
    m.branch(bark,(0,-.036,0),(0,.072,0),.161,.113,7,caps=True)
    for j in range(9):
        a = tau*j/9
        tip = (.418*sin(a),.037*cos(1.67*j),.362*cos(a))
        m.branch(bark,(0,0,0),tip,.068,.031,6)
        for k in (-1,1):
            cluster(m,tip,a+.671*k,.361,FROND if j%3 else MOSS)
        if j%2==0:
            # Small paired flowers, highly visible against the dark foliage.
            for i in range(2):
                c = add(tip, (.097*i,.071,.046*i))
                m.profile(('fa9843',0),c[0],c[2],[(c[1]-.04,.017),(c[1]+.027,.069),
                          (c[1]+.047,.026)], 10, flutes=.42,caps=True)
    return m


def garden_lamp():
    m = Part()
    m.profile(BRONZE, 0, 0, [(0,.052),(.039,.044),(.112,.068),(.148,.107),(.17,.094)], 8,caps=True)
    m.profile(LIGHT, 0, 0, [(.173,.091),(.308,.082),(.34,.007)], 9)
    for i in range(6):
        a = i*tau/6
        x, z = .083*sin(a), .083*cos(a)
        m.branch(GOLD, (x,.147,z), (x,.311,z), .011,sides=4)
    m.profile(BRONZE,0,0,[(.301,.112),(.326,.117),(.387,.036),(.407,.009)],8)
    return m


def pond():
    m = Part()
    # The rim and top are continuous even for a camera near the water.
    m.profile(('948275', 7), 0, 0, [(-.381, .552), (.741, .465), (.927, .458),
              (1., .419)], 13, flutes=.042, caps=True)
    m.profile(SAND, 0, 0, [(.967, .421), (1.001, .423), (1.006, .391)], 13)
    return {"LotusPool": pool(), "PoolStep": m, "GardenLimb": bough(),
            "OrangeFlowers": perch(), "GardenLamp": garden_lamp()}
