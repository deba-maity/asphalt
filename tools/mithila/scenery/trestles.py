"""The floating work yards at the two deep cuts. +Z faces the work."""
from math import cos, sin, tau

from mesh import Part, add, tint
from setu import (AXES, BRASS, CORD, HEART, REED, SIGNALS, SLATE, STONE, WOOD,
                  bound, flagstone, lengthwise_log, pennant)

SAIL = ('d7ad72', 9)
TAR = ('523428', 2)
RUST = ('953525', 1)


def loop(m, paint, points, radius=.026, sides=5):
    for a, b in zip(points, points[1:]+points[:1]):
        bound(m, paint, a, b, radius, sides)


def timber():
    m = Part()
    # Each sling runs from a hand to a pair of binding loops. The top
    # four strand junctions are fixed by company/timber_sling.gd.
    with m.place(yaw=tau/4):
        for k in (-1, 0, 1):
            lengthwise_log(m, tint(WOOD, 1.11+.119*k), -k*.267, k*.123, -2.868, 2.868, .176, 12)
    for s in AXES:
        for side in AXES:
            x = 1.93*s+.106*side
            contour = [(x, y, z) for y, z in ((.318, -.171), (.318, .171), (.305, .341),
                       (.164, .468), (.022, .433), (-.318, .171), (-.318, -.171), (-.305, -.341),
                       (-.164, -.468), (-.022, -.433))]
            loop(m, CORD, contour, .038, 7)
            for z in (-.171, .171):
                m.branch(CORD, (x-.047, .318, z), (x+.047, .318, z), .052, sides=8, caps=True)
        for slope in AXES:
            bound(m, CORD, (1.93*s-.133, .311, -.278*slope), (1.93*s+.133, .311, .263*slope), .032)
    return m


def sheave(m, x, y, z):
    bound(m, CORD, (x-.091, y, z), (x+.091, y, z), .177, 10)
    for s in AXES:
        m.branch(BRASS, (x+s*.079, y, z), (x+s*.114, y, z), .213, sides=10, caps=True)
    m.branch(TAR, (x-.167, y, z), (x+.167, y, z), .082, sides=8, caps=True)


def yard():
    m = Part()
    # Driven piles continue well below the lowest swell. The four crossed
    # braces leave open water moving visibly under the working floor.
    for s in AXES:
        for u in AXES:
            x, z = s*1.286, u*1.624
            m.branch(TAR, (x*1.19, -2.12, z*1.17), (x, 2.039, z), .247, .143, 8, caps=True)
            for y in (.991, 1.114, 1.739, 1.827):
                p = (x*(1+.045*(2.-y)), y, z*(1+.041*(2.-y)))
                bound(m, CORD, p, add(p, (0, .069, 0)), .216, 8)
            m.branch(WOOD, (x, 1.224, z), (-x, -.371, z), .093, .104, 7)
            m.branch(WOOD, (x, 1.244, z), (x, -.281, -z), .111, .091, 7)
        m.box(WOOD, (s*1.176, 1.29, 0), (.279, .3, 4.247))
    for i in range(-6, 7):
        m.box(tint(WOOD, 1.14+.112*sin(i*3.72)), (0, 1.513, i*.321),
              (3.617+.158*sin(i*1.737), .17, .313))
    # Twin inclined masts with a deep timber boom over open water.
    for s in AXES:
        low, high = (s*1.02, 1.539, -.951), (s*.169, 6.714, -.164)
        m.branch(WOOD, low, high, .181, .113, 8, caps=True)
        m.branch(TAR, (s*1.311, 1.561, .996), (s*.592, 4.163, -.533), .124, .094, 7)
        bound(m, CORD, (s*1.334, 1.845, -1.652), high, .044)
        m.branch(WOOD, (s*.884, 1.526, .691), (s*.113, 5.43, 4.268), .158, .104, 8, caps=True)
        bound(m, CORD, high, (s*.141, 5.303, 4.123), .036)
        bound(m, CORD, (s*.114, 5.342, 4.126), (s*.479, 4.014, 2.872), .034)
    for y in (6.256, 6.388, 6.527):
        bound(m, CORD, (-.381, y, -.162), (.381, y, -.162), .083)
    m.branch(WOOD, (-.711, 5.333, 4.17), (.711, 5.333, 4.17), .113, sides=8, caps=True)
    # A timber packet hangs level from two slings on the cross spar.
    for z in (-1, 0, 1):
        with m.place((0, 2.196, 4.112+.301*z), tau/4):
            lengthwise_log(m, tint(WOOD, 1.+z*.14), 0, 0, -1.623, 1.624, .16)
    for s in AXES:
        sheave(m, .459*s, 5.224, 4.165)
        for z in AXES:
            bound(m, CORD, (.459*s, 5.225, 4.166+z*.156), (.896*s, 2.144, 4.122+z*.444), .037)
        bound(m, CORD, (.896*s, 2.058, 3.668), (.896*s, 2.058, 4.581), .041)
        for z in AXES:
            bound(m, CORD, (.896*s, 2.058, 4.122+z*.444), (.896*s, 2.171, 4.122+z*.444), .04)
    bound(m, CORD, (0, 5.314, 4.142), (0, 6.47, -.211), .044)
    bound(m, CORD, (0, 6.47, -.211), (0, 2.15, -1.617), .051)
    m.branch(WOOD, (-.847, 2.15, -1.617), (.847, 2.15, -1.617), .131, sides=8, caps=True)
    for i in range(-5, 6):
        x = i*.076
        bound(m, CORD, (x, 2.15, -1.617), (x+.069, 2.15, -1.617), .216, 9)
    for s in AXES:
        m.box(TAR, (s*.61, 1.888, -1.617), (.161, .818, .191))
    m.branch(WOOD, (0, 6.351, -.187), (0, 7.564, -.187), .073, .054, 6, caps=True)
    with m.place((0, 0, -.183)):
        pennant(m, SIGNALS[0], 7.489, 1.617)
    return m


def raft_frame(m):
    for j in range(-5, 6):
        extent = 3.473-.028*j*j
        lengthwise_log(m, tint(REED, 1.16+.083*cos(j*2.4)), j*.331, .011, -extent, extent, .174)
    for s in AXES:
        for j in range(2):
            z = s*(1.953+.113*j)
            m.branch(WOOD, (-1.961, .214, z), (1.961, .214, z), .092, sides=7, caps=True)
            for i in (-4, -1, 2, 5):
                x = i*.331-.118
                loop(m, CORD, [(x, y, z+dz) for y, dz in
                     ((.299, -.097), (.306, .111), (-.192, .196), (-.192, -.174))], .026)
    for j in range(-5, 6):
        m.box(tint(HEART, .861+.147*cos(j*3.78)), (j*.294, .334, 0),
              (.283, .093, 4.616+.1*sin(1.66*j)))


def canopy(m):
    for s in AXES:
        for u in AXES:
            x, z = 1.319*s, 1.278*u
            bound(m, TAR, (x, .221, z), (x, 2.381, z), .069)
            bound(m, CORD, (x, 2.027, z), (x, 2.224, z), .087)
        bound(m, WOOD, (1.319*s, 2.203, -1.579), (1.319*s, 2.203, 1.579), .063)
        for end in AXES:
            bound(m, WOOD, (0, 2.677, 1.283*end), (1.319*s, 2.203, 1.278*end), .053)
    bound(m, WOOD, (0, 2.677, -1.582), (0, 2.677, 1.582), .071)
    for i in range(-6, 6):
        def roof(k, z):
            return k*.257, 2.728-.091*abs(k)-.153*cos(k*.826)**2*(k/6)**2, z*1.614
        m.face(SAIL, (roof(i, 1), roof(i+1, 1), roof(i+1, -1), roof(i, -1)),
               uv=(((i+6)/12, 0), ((i+7)/12, 0), ((i+7)/12, 1), ((i+6)/12, 1)))
        for s in AXES:
            a, b = roof(i, s), roof(i+1, s)
            m.face(('983720', 8), (a, b, add(b, (0, -.247, 0)), add(a, (0, -.247, 0))),
                   uv=(((i+6)/12, 0), ((i+7)/12, 0), ((i+7)/12, 1), ((i+6)/12, 1)))


def raft():
    m = Part()
    raft_frame(m)
    canopy(m)
    for i in range(-1, 2):
        for s in AXES:
            x, z = s*.542+.119*sin(2.1*i), i*1.076
            m.profile(tint(RUST, .991+.146*sin(i+3.871*s)), x, z,
                      [(.374, .262), (.572, .404), (.853, .417), (1.083, .19), (1.152, .215)], 9)
            m.profile(HEART, x, z, [(1.12, .211), (1.214, .241)], 9, caps=True)
            m.profile(CORD, x, z, [(.722, .426), (.781, .426)], 9)
    return m


def cargo():
    m = Part()
    raft_frame(m)
    for j in range(-1, 2):
        for i in AXES:
            with m.place((.696*i, .983, 1.268*j)):
                flagstone(m, STONE[(j+i) % 3], j+2*i, 1.367, 1.213, -.627, chips=False)
        for k in (-1, 0, 1):
            z = j*1.268+.084*k
            loop(m, CORD, [(x, y, z) for x, y in
                 ((-1.527, .182), (-1.354, 1.), (1.354, 1.), (1.527, .182), (1.483, -.194), (-1.483, -.194))], .044)
    return m


def marker():
    m = Part()
    m.profile(SLATE, 0, 0, [(-1.627, .461), (-.334, .32), (.35, .45), (.662, .268)], 7)
    m.branch(WOOD, (0, .238, 0), (0, 3.713, 0), .143, .072, 7, caps=True)
    for n in range(5):
        y = .749+.341*n
        bound(m, CORD if n % 2 else RUST, (0, y, 0), (0, y+.171, 0), .148-.008*n, 7)
    m.profile(BRASS, 0, 0, [(3.544, .099), (3.711, .152), (3.878, .036)], 8, caps=True)
    pennant(m, SIGNALS[2], 3.523, 1.53)
    return m


def parts():
    return {'SetuBundle': timber(), 'SetuYard': yard(), 'SetuFloat': raft(),
            'SetuCargo': cargo(), 'SetuMarker': marker()}
