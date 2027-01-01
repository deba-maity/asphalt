"""Pushpaka's last landing in Lanka, with the palace water gardens to either side."""
from math import cos, sin, tau
from random import Random

from citadel import BASALT, BRICK, WING, eaves
from mesh import Part, add, tint
from palace import BRONZE, CREAM, DARK, FRIEZE, GOLD, ROSE, SHADE, WOOD
from palace import arch, bracket, canopy, flower, hanging, molding, portal, shaft, urn
from pushpaka import hamsa, wing

KINGFISHER = ('216868', 5)
IVORY = ('f8e0b7', 0)
STEEL = ('365058', 0)
CLOTH = ('214b67', 6)
COPPER = ('a55d38', 4)


def court_roof(m, span, height, paint):
    """Folded copper ridge with the upturned hips of the city watch houses."""
    half = span*.5
    for side in (0, tau*.5):
        with m.place((0, height, 0), side):
            def lip(t):
                return t*half, .31*abs(t)**4, 2.153

            def high(t):
                return t*(half-.663), 1.26+.128*abs(t)**6, 0.

            for j in range(16):
                a, b = j/8-1, (j+1)/8-1
                m.face(tint(paint, .926+.076*(j % 2)), [lip(a), lip(b), high(b), high(a)])
                m.face(SHADE, [lip(a), high(a), high(b), lip(b)])
                m.branch(BRONZE, lip(a), lip(b), .062, sides=5)
                if j % 2 == 0:
                    m.branch(GOLD, lip(a), high(a), .039, .021, 5)
            m.face(paint, [lip(1.), (half, .31, -2.153), high(1.)])
            m.branch(GOLD, lip(1.), high(1.), .071, .051, 6)
            m.branch(GOLD, (half, .31, -2.153), high(1.), .071, .051, 6)
            urn(m, half-.663, 1.36, 0, .868, True)
    m.branch(BRONZE, (.664-half, height+1.291, 0), (half-.664, height+1.291, 0), .089, sides=7)


def gallery():
    """Two five-petal arches open onto a deep shaded passage."""
    m = Part()
    molding(m, -.074, 5.572, 3.89, [(BASALT, .179, -.128), (FRIEZE, .274, -.211),
                                    (BRONZE, .054, -.117), (CREAM, .117, 0)])
    m.box(BRICK, (0, 2.143, -1.48), (5.548, 3.476, .383))
    m.box(STEEL, (0, 2.844, -1.261), (5.581, 1.914, .116), lower=.43, upper=.516)
    m.box(WOOD, (0, 3.783, 0), (5.556, .213, 3.861))
    m.box(FRIEZE, (0, 3.936, 0), (5.573, .196, 4.018), repeat=11)
    m.box(BRONZE, (0, 4.027, 0), (5.576, .074, 4.116))
    # Each adjoining pair shares a pier. Slide the shafts into the bay
    # so two adjacent modules form a thicker, deeply reeded pier.
    for x in (-2.583, 0., 2.583):
        shaft(m, x, 1.516, 3.753, .154)
        bracket(m, x, 3.173, 1.599, .588, .391, GOLD)
        m.box(BRONZE, (x, 2.212, -1.137), (.193, 3.123, .173))
    for x in (-1.2915, 1.2915):
        with m.place((x, 0, 1.516)):
            arch(m, 2.583, 2.706, .911, .217, ROSE)
            m.box(BRICK, (0, .803, 0), (2.477, .587, .211), repeat=4)
            m.box(FRIEZE, (0, .824, .082), (2.347, .36, .051), repeat=3)
            m.box(CREAM, (0, 1.121, 0), (2.45, .119, .311))
            m.box(DARK, (0, 1.983, -2.713), (1.993, 2.876, .071))
            for i in range(-2, 3):
                m.box(BRONZE, (i*.371, 1.978, -2.653), (.076, 2.837, .091))
            for y in (1.298, 2.426, 2.913):
                m.box(WOOD, (0, y, -2.547), (2.162, .112, .117))
            flower(m, (0, 1.997, -2.543), .379, 9)
    court_roof(m, 5.579, 4.079, KINGFISHER)
    return m


def gateway():
    m = Part()
    for sign in (-1, 1):
        x = sign*2.533
        for z in (-1.299, 1.299):
            shaft(m, x, z, 5.102, .368)
            m.box(BRONZE, (x, .181, z), (1.14, .368, 1.135), bevel=.109)
            m.box(FRIEZE, (x, .471, z), (1.069, .197, 1.073), repeat=2, bevel=.077)
        with m.place((x, 0, 0), sign*tau*.25):
            arch(m, 2.599, 3.412, 1.564, .273, BRICK)
        with m.place((x, 5.617, 0), scale=.94):
            eaves(m, .0, 1.45, .994, WING)
            m.box(BASALT, (0, .97, 0), (1.511, 1.426, 1.516))
            for j in range(4):
                with m.place(yaw=j*tau*.25):
                    flower(m, (0, 1.412, .789), .284, 8, True)
            eaves(m, 1.698, 1.253, .632, BRICK, False)
            urn(m, 0, 2.267, 0, 1.098)
        for j in range(4):
            m.box(ROSE if j%2 else FRIEZE, (0, .113+j*.224, sign*(1.96-.39*j)),
                  (4.377, .227, .472), repeat=8)
            m.box(CREAM, (0, .216+j*.224, sign*(2.17-.39*j)),
                  (4.428, .067, .13))
    m.box(BASALT, (0, .397, 0), (4.368, .921, 1.256))
    m.box(CREAM, (0, .887, 0), (4.454, .091, 1.378))
    with m.place((0, .911, -.492)):
        portal(m, 4.377, 4.129, FRIEZE, False)
    for side in (0., tau*.5):
        with m.place(yaw=side):
            with m.place((0, 0, 1.299)):
                arch(m, 5.07, 3.422, 1.588, .396, ROSE, 7)
                for x in (-2.533, 2.533):
                    bracket(m, x, 4.239, .32, .853, .846, BRONZE)
                flower(m, (0, 5.387, .929), .388, 11, True)
    molding(m, 5.133, 6.734, 4.373, [(BRONZE, .113, -.379), (FRIEZE, .314, -.184),
                                       (CREAM, .112, 0), (GOLD, .043, -.157)])
    with m.place((0, 5.647, 0)):
        canopy(m, 1.954, 2.198, KINGFISHER)
    return m


def hangings():
    """Dyed drapes and fresh garlands hang from the pair of lintels."""
    m = Part()
    for x in (-1.219, 1.219):
        with m.place((x, 0., 0)):
            def cord(t):
                return (t-.5)*2.436, 3.692-.649*sin(t*3.14159), .125+.134*sin(t*3.14159)
            last = []
            for j in range(25):
                t = j/24
                a = cord(t)
                row = []
                for i in range(6):
                    k = i*.2
                    sag = .117+.883*sin(t*3.14159)
                    row.append(add(a, (0, .533*k*sag, -.046*sin(11.*k)*sag)))
                if last:
                    for i in range(5):
                        paint = CLOTH if i in (1, 2, 3) else GOLD
                        m.face(paint, (last[i], row[i], row[i+1], last[i+1]),
                               uv=((t-1/24, i*.2), (t, i*.2), (t, i*.2+.2), (t-1/24, i*.2+.2)))
                    point = add(a, (0, -.033, .053))
                    b = add(last[0], (0, -.033, .053))
                    m.branch(('ec8b2d', 0) if j % 5 else CREAM, b, point, .059, .054, 5)
                    if j % 3 == 0:
                        m.branch(BRONZE, point, add(point, (0, -.173, 0)), .012, .019, 5)
                        m.branch(GOLD, add(point, (0, -.173, 0)), add(point, (0, -.249, 0)), .016, .059, 6, caps=True)
                last = row
    # Pull the two drapes together into a chased padma boss.
    flower(m, (0, 3.719, .169), .188, 8, True)
    return m


# Each hamsa reappears at a scale less than the paired birds on the deck.
# Its open beak and the falling jet share the same origin and scale.
BIRD = (0., .704, 3.114)
SCALE = .566
SPOUT = (0., BIRD[1]+1.02*SCALE, BIRD[2]-.927*SCALE)
WATER = .292


def basin():
    m = Part()
    m.box(BASALT, (0., .057, 0.), (2.493, .24, 8.347), bevel=.117)
    m.box(BRONZE, (0., .171, 0.), (2.432, .078, 8.272), bevel=.114)
    for yaw in (0., tau*.5):
        with m.place(yaw=yaw):
            # The interior is open below the surface. Keep the four
            # projecting foot blocks visible above the reflected water.
            m.box(ROSE, (0, .252, 3.91), (2.341, .279, .341))
            m.box(FRIEZE, (0, .248, 4.077), (2.297, .14, .084), repeat=6)
            m.box(CREAM, (0, .411, 3.926), (2.412, .112, .452), bevel=.064)
            m.box(GOLD, (0, .471, 3.73), (2.311, .022, .047))
            m.box(FRIEZE, (1.089, .251, 0), (.255, .216, 7.482), repeat=1)
            m.box(CREAM, (1.093, .411, 0), (.34, .114, 7.402))
            m.box(COPPER, (1.219, .472, 0), (.024, .017, 7.39))
            m.box(GOLD, (.971, .471, 0), (.047, .022, 7.426))
            for j in range(7):
                with m.place((1.221, .267, 1.09*(j-3)), tau*.25):
                    m.box(BRONZE, (0, .0, 0), (.267, .281, .09), bevel=.028)
                    flower(m, (0, .023, .053), .117, 7, True)
            for side in (-1, 1):
                m.profile(BRONZE, 1.076*side, 3.919, [(.422,.122), (.549,.103), (.583,.151)], 9, caps=True)
                urn(m, 1.076*side, .583, 3.919, .269, True)
    m.profile(FRIEZE, 0., BIRD[2], [(.18, .424), (.361, .421), (.449, .391)], 16, caps=True)
    m.profile(BRONZE, 0., BIRD[2], [(.401, .29), (.524, .281), (.613, .429)], 14, caps=True)
    with m.place(BIRD, scale=SCALE):
        hamsa(m, 1)
        wing(m, -1)
    return m


def jet():
    """Liquid follows a parabolic fall from the beak, entering the pool
    just in front of the bird. Pass distance and angle to the fragment."""
    m = Part()
    x, y, z = SPOUT
    spill = 1.037
    level = WATER-.031
    corners = [(-1., -1.), (-1., 1.), (1., 1.), (1., -1.)]
    m.face(('ffffff', 11), [(u*.991, WATER, v*3.857) for u, v in corners], uv=corners)
    row = []
    for j in range(17):
        t = j/16
        p = (x, y-.197*t-(y-level-.197)*t*t, z-spill*t)
        a = -.197-2.*(y-level-.197)*t
        length = (a*a+spill*spill)**.5
        r = .031-.009*t+.003*sin(11.371*t)
        points, normals = [], []
        for i in range(7):
            q = i*tau/7
            n = (cos(q), sin(q)*spill/length, sin(q)*a/length)
            points.append(add(p, tuple(r*v for v in n)))
            normals.append(n)
        if row:
            for i in range(7):
                k = (i+1) % 7
                m.face(('ffffff', 12), [row[i], row[k], points[k], points[i]],
                       uv=[(i/7, t-1/16), ((i+1)/7, t-1/16), ((i+1)/7, t), (i/7, t)],
                       normals=[last[i], last[k], normals[k], normals[i]])
        row, last = points, normals
    return m


def lotuses():
    m = Part()
    rng = Random(71191)
    for k in range(37):
        # Keep the middle of the jet clear of stems.
        x = rng.uniform(-.694, .713)
        z = rng.uniform(-3.412, .979)
        if k in [0, 1, 2, 3]:
            x = .639*(-1 if k%2 else 1)
            z = 2.239+.731*(k//2)
        y = WATER+rng.uniform(.015, .064)
        r = rng.uniform(.098, .208)
        leaf = tint(('68a14e', 0), rng.uniform(.728, 1.))
        with m.place((x, y, z), yaw=2.331*k, scale=r):
            for j in range(11):
                def lip(i):
                    a = tau*i/12
                    size = 1.+.038*sin(i*1.861)
                    return sin(a)*size, .128+.096*cos(i*2.274), cos(a)*size
                mid = (0, -.056, 0)
                edge = lip(j)
                tip = lip(j+1)
                m.face(leaf, (mid, edge, tip), shade=(.513, .916, 1.))
                m.face(('a9c351', 0), ((0, -.042, 0), tip, (.025, -.044, 0)), reverse=tip[2] < 0)
            if k%4:
                continue
            m.branch(leaf, (0, -.534, 0), (0, .628, 0), .091, .058, 6)
            m.profile(('ffbe42', 0), 0, 0, [(.491,.112), (.846,.249), (.898,.137)], 8, caps=True)
            for layer in range(2):
                for j in range(9):
                    with m.place((0, .538, 0), yaw=tau*j/9+.318*layer, scale=1.-.257*layer):
                        colour = ('f5799b', 0) if k%3 else ('feede5', 0)
                        middle = (0, .22+.217*layer, .44)
                        tip = (0, .576+.683*layer+.086*cos(k*5.89+j), .904)
                        for s in (-1, 1):
                            side = (.184*s, .281+.247*layer, .433)
                            for a,b in [((0., 0., 0.), middle), (middle, tip)]:
                                for flip in (True, False):
                                    m.face(colour, (a, b, side), shade=(.752, 1., .931), reverse=flip)
    return m


def standard():
    """Low metal lamps at the turning points of the promenade."""
    m = Part()
    molding(m, -.054, .876, .884, [(BASALT, .177, 0), (FRIEZE, .316, -.104),
                                    (CREAM, .071, -.021), (BRONZE, .073, -.072)])
    m.profile(BRONZE, 0, 0, [(.568, .361), (.652, .318), (.72, .18),
                              (.873, .206), (1.013, .133), (1.348, .072)], 16, flutes=.083)
    for y in (.694, .92, 1.214, 1.417):
        m.profile(GOLD, 0, 0, [(y-.082,.096), (y,.153), (y+.019,.151), (y+.036,.111)], 12)
    for k in range(3):
        y = 1.163+.223*k
        r = .419-.088*k
        m.profile(COPPER, 0, 0, [(y-.079,.103), (y+.04,r), (y+.079,r+.016),
                                  (y+.057,r-.029), (y-.017,.103)], 16, caps=True)
        for j in range(9-k):
            with m.place((0, y, 0), yaw=tau*j/(9-k)+k*.314):
                m.branch(GOLD, (0, .056, r-.023), (0, .111, r+.051), .036, .017, 6, caps=True)
                m.profile(('ffae3d', 9), .0, r+.037, [(.091,.016), (.126,.02), (.194,.002)], 5)
    urn(m, 0, 1.639, 0, .298)
    return m


def curtain():
    m = Part()
    m.branch(BRONZE, (-1.221, .016, .016), (1.221, .016, .016), .068, sides=9, caps=True)
    hanging(m, ('98383e', 6), 1.361, 1.841)
    for side in (-1, 1):
        x = side*.838
        m.branch(GOLD, (x, .117, 0), (x, -.211, 0), .034, sides=7)
        m.branch(BRONZE, (x, -.217, 0), (x, -.451, 0), .025, .103, 8, caps=True)
        m.profile(GOLD, x, 0, [(-.523,.033),(-.472,.173),(-.419,.086)], 8)
    return m


def parts():
    return {
        "LaunchBay": gallery(),
        "LaunchDoor": gateway(),
        "LaunchSwag": hangings(),
        "LaunchCurtain": curtain(),
        "LaunchPool": basin(),
        "LaunchJet": jet(),
        "LaunchLotus": lotuses(),
        "LaunchLamp": standard(),
    }
