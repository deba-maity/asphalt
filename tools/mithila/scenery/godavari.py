"""The low river terrace and grove of Jatayu, in bank-local metres."""
from math import cos, pi, sin, tau
from random import Random

from mesh import Part, tint
from forestpass import joint, sprout
from woodland import fern, ginger
from palace import GOLD, BRONZE, ROSE, FRIEZE
from palace_garden import limb, smooth

LAVA = ("6e5e57", 14)
SCHIST = ("726566", 14)
MICA = ("bba68f", 7)
WET = ("926d55", 7)
WOOD = ("926547", 3)
OCHRE = ("ef7b22", 0)
WHITE = ("ffebc3", 0)
RED = ("ca3829", 0)


def facet(m, x, y, z, length, width, paint, corners):
    # Worn stone slabs exposed by the low water. The lip breaks off
    # into a darker face below the water line.
    edge = [(-.5+corners[0], -.5), (.5-corners[1], -.5), (.5, -.5+corners[1]),
            (.5, .5-corners[2]), (.5-corners[2], .5), (-.5+corners[3], .5),
            (-.5, .5-corners[3]), (-.5, -.5+corners[0])]
    lower = None
    # Vary the worn edge alone. The underside and joints of each block
    # still fit the previous course. Keep the top face flat for the feet.
    rng = Random(round((x*7.13+z*23.91)*113))
    for h in (-.39, y-.036, y):
        ring = []
        for a, b in edge:
            scale = rng.uniform(.877, .974) if h == y else 1.
            ring.append((x+a*length*scale, h, z+b*width*scale))
        if lower:
            for i, p in enumerate(ring):
                j = (i+1)%len(ring)
                m.face(paint if h==y else WET, (lower[i], p, ring[j], lower[j]),
                       shade=(.671, 1., 1., .729))
        lower = ring
    for i, p in enumerate(lower):
        m.face(paint, [p, (x, y, z), lower[(i+1)%len(lower)]])


def petal(m, x, y, z, count, paint, r):
    with m.place((x, y, z), scale=r):
        for i in range(count):
            with m.place(yaw=tau*i/count):
                a = (.0, .0, .076)
                b = (-.336, .176, .62)
                c = (.032, .357+.176*sin(i*5.4), 1.)
                d = (.333, .177, .621)
                m.face(paint, [a, b, c, d], shade=(.7, .95, 1., .94))
                m.face(paint, [d, c, b, a], shade=(.91, 1., .83, .66))
        m.profile(OCHRE, 0, 0, [(0., .209), (.257, .233), (.413, .119)], 7, caps=True)


def lamp(m, p, size):
    with m.place(p, scale=size):
        m.profile(BRONZE, 0, 0, [(0., .151), (.039, .156), (.087, .114),
                                  (.117, .143), (.156, .222), (.194, .257)], 14)
        m.profile(GOLD, 0, 0, [(.181, .257), (.207, .261), (.219, .214)], 18)
        m.profile(WET, 0, 0, [(.183, .228), (.201, .211)], 16, caps=True)
        m.branch(WOOD, (.0, .187, .021), (.0, .262, -.271), .016, .023, 6)
        m.profile(("fff694", 9), 0., -.253, [(.219, .021), (.256, .042), (.293, .031),
                                               (.392, .003)], 8, caps=True)


def descent():
    m = Part()
    rng = Random(81121)
    for row, (index, y, z, width) in enumerate(((5, -.128, -1.136, .568), (5, -.067, -.606, .482),
                                                (4, .001, -.069, .599), (4, .003, .62, .733),
                                                (4, .002, 1.302, .61))):
        length = 1.28 if index==4 else 1.056
        for j in range(index):
            x = length*(j-(index-1)*.5)-.074
            paint = tint(MICA if row>1 else WET, rng.uniform(.83, 1.17))
            p = (x+rng.uniform(-.01,.01), y+rng.uniform(-.004, .006), z)
            facet(m, *p, length-.034, width-.014, paint, [rng.uniform(.023, .127) for _ in range(4)])
    # The stone bedding is solid below the cracked joints. Only the
    # gaps at the outer broken ledge can show a sliver of river water.
    m.box(("504033", 7), (-.076, -.205, .419), (4.889, .191, 2.246))
    for side in (-1, 1):
        with m.place((side*2.079, .004, -.012)):
            m.box(ROSE, (0, .047, 0), (.574, .123, .549), bevel=.059)
            m.profile(FRIEZE, 0, 0, [(.109, .273), (.192, .262)], 10, repeat=5)
            m.profile(GOLD, 0, 0, [(.186, .263), (.204, .272), (.218, .229)], 12, caps=True)
            lamp(m, (0., .218, .0), .731)
        for j in range(3):
            joint(m, rng, (side*(2.91+.386*j), -.331, -.83+.713*j),
                  .656, .592+.195*j, .647, side*j*.937, LAVA, True, True)
        fern(m, (side*2.72, -.033, 1.197), .741, side*1.27)
    for j in range(28):
        s = -1 if j%2 else 1
        x = s*rng.uniform(.313, 1.826)
        z = rng.uniform(-.792, -.421)
        if -.611 < x < .534:
            continue
        petal(m, x, -.061, z, 7, (OCHRE, RED, WHITE)[j%3], rng.uniform(.026, .06))
    # Small chips deposited in two fans by the receding river.
    for j in range(39):
        s = -1 if j%2 else 1
        x, z = s*rng.uniform(1.39, 2.52), rng.uniform(-.326, 1.56)
        if 1.66<abs(x)<2.42 and z<.397:
            continue
        r = rng.uniform(.013, .059)
        joint(m, rng, (x, .002, z), r, r*.619, r*.71, j*2.171, LAVA, False, True)
    return m


def islet():
    # Layered basalt, separated at the waterline by smaller weathered
    # boulders. No two adjacent fan fractures have the same spacing.
    rng = Random(10461)
    m = Part()
    for i in range(7):
        x = (i-3)*1.47
        z = .773*cos(1.247*i)
        h = 1.07+1.42*abs(sin(i*.731))+.29*cos(i*4.137)
        joint(m, rng, (x, -.427, z), 1.162, h, 1.51, .42*sin(i), LAVA, i in (1,3,5))
        for j in range(3):
            v = .52+.376*rng.random()
            p = (x+.914*(j-1.), -.373, z+1.66+.51*rng.random())
            joint(m, rng, p, v, .394+v*.521, v*.93, i*2.173+j*.286, SCHIST, True, True)
            if j%2:
                sprout(m, rng, (p[0], .267, p[2]), .607+v*.19, 7)
        fern(m, (x+.143, h*.76-.371, z+.516), .971, i*.682, True)
        if i in (1, 2, 5):
            sprout(m, rng, (x, h*.88-.4, z+.063), 1.37, 13)
            ginger(m, (x-.291, h*.928-.388, z+.137), 1.264, i*1.493, True)
    return m


def shingle():
    m = Part()
    rng = Random(317)
    for j in range(28):
        x = rng.uniform(-1.463, 1.493)
        z = rng.uniform(-1.617, 1.133)
        r = rng.uniform(.057, .293)
        p = (x, -.047-.181*max(0., -z), z)
        joint(m, rng, p, r, .61*r+.06, .86*r, j*1.371, WET if j%2 else MICA, False, True)
    for j in range(9):
        x, z = rng.uniform(-1.447, 1.447), rng.uniform(.041, .739)
        sprout(m, rng, (x, .0, z), rng.uniform(.461, .987), 7)
        if j%4==0:ginger(m, (x+.1, .0, z+.187), 1.077, j*1.411, True)
    return m


def snag():
    """Monsoon drift, with its root ball wedged against a broken boulder."""
    m = Part()
    rng = Random(3211)
    for x, z, size in ((-.771, -.041, 1.178), (.051, -.785, .817), (.515, .421, .596)):
        joint(m, rng, (x, -.358, z), size, size*1.218, size*.836, x*1.147, SCHIST, True, True)
    limb(m, smooth([(-.974, .633, .281, .497), (.144, .612, .046, .418),
                    (1.733, .112, -.266, .313), (2.421, .04, -.271, .249),
                    (3.581, .083, -.847, .166), (4.154, -.264, -1.389, .064)], 4), WOOD, 13)
    limb(m, smooth([(.893, .363, -.258, .218), (1.819, .823, -.984, .163),
                    (2.43, 1.192, -1.63, .097), (3.267, 1.261, -1.88, .014)], 3), WOOD)
    for i in range(9):
        a = tau*i/9+.511
        y, z = cos(a), sin(a)
        length = rng.uniform(1.172, 1.639)
        blade = [(-.834, .641, .293, .219), (-1.483, .746+y*.583, .219+z*.603, .148),
                 (-1.927, .764+y*length*.714, .128+z*.897, .114),
                 (-2.383, .588+y*length, .457+z*1.623, .078),
                 (-2.967, .447+y*length, .272+z*1.693, .009)]
        limb(m, smooth(blade, 3), tint(WOOD, rng.uniform(.861, 1.274)), 7, phase=a)
        if y > -.63:
            for n in (-1,1):
                sx, sy, sz, _ = blade[2 if n<0 else 3]
                limb(m, smooth([(sx,sy,sz,.051), (sx-.16, sy-.14, sz+.301*n, .043),
                                (sx-.4, sy-.063, sz+.473*n, .021),
                                (sx-.31, sy+.181, sz+.611*n, .006)], 3), WOOD, 6)
    for j in range(5):
        fern(m, (-1.586+j*.515, -.026, .946+.317*cos(j*1.32)), rng.uniform(.712, 1.3), j*2.167, True)
    return m


def bowls():
    """Flowers, three earthen vessels and a ring of low stones by the fire."""
    m = Part()
    rng = Random(415)
    earth = ("a34e32", 0)
    ash = ("f6c884", 0)
    for i in range(30):
        a = (i-14.5)*pi/27
        u, v = 1.754*sin(a), -1.242*cos(a)
        joint(m, rng, (u, -.021, v), .136, rng.uniform(.096, .194), .139, a, LAVA, False, True)
        if i%4!=1:
            petal(m, u*1.133, .008, v*1.19, 8, WHITE if i%5==0 else OCHRE, rng.uniform(.037, .068))
    for x, z, h in ((1.927, -.38, .798), (2.201, -.071, 1.14), (2.064, .271, .676)):
        with m.place((x, 0, z), scale=h):
            m.profile(earth, 0, 0, [(-.01, .147), (.097, .192), (.22, .221),
                                     (.309, .207), (.419, .112), (.448, .091), (.521, .111)], 17)
            m.profile(ash, 0, 0, [(.277, .217), (.286, .215), (.319, .201), (.328, .196)], 17)
            m.profile(earth, 0, 0, [(.498, .106), (.51, .125), (.54, .123),
                                     (.549, .106), (.54, .082), (.383, .08)], 16)
            m.profile(WET, 0, 0, [(.391, .084), (.401, .083)], 12, caps=True)
    lamp(m, (-2.281, .001, .048), .841)
    return m


def parts():
    return {"RiteSteps": descent(), "RiteIsle": islet(), "RiteShingle": shingle(),
            "RiteDrift": snag(), "RiteBowls": bowls()}
