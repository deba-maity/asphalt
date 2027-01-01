"""Near ground sculpted to the existing collision footprints of forest trees and tors.

The chest-high face of a tor stays inside a solid, while the last rings of
leaf mould taper into the same ground receiving shadows under a walker's feet.
"""
from math import sin, cos, tau
from random import Random
from mesh import Part, add, cross, mul, sub, unit


# Shared contour samples for the near/far pair and everything on the soil.
# The first metre is hidden inside the tree or stone's walking boundary.
STEPS = 24
RINGS = ((0, .328), (.284, .319), (.497, .281), (.684, .202),
         (.842, .104), (.977, .043), (1.31, .021), (1.88, .02),
         (2.41, .017), (2.98, .018), (3.61, .008), (4.51, -.054))


def bed(ring, ray):
    r, y = RINGS[ring]
    a = tau*(ray % STEPS)/STEPS
    if not ring:
        return (0, y, 0), .534
    strake = .627*cos(7*a+.185*r)+.373*cos(10*a-.69*r)
    wave = .545*sin(3*a+.329*r)+.232*sin(5*a-.37*r)+.216*cos(a)
    grade = 1+.057*wave-.09*strake
    if ring > 5:
        grade += min(.22, .12*(r-1))*wave
    h = y*(1+.212*wave-.093*strake)
    if ring in (2, 3, 4):
        h += .034*cos(2*a+.183*r)
    a += .011*sin(6*a+.418*ring)-.044*r
    shadow = min(1., .513+.358*r-.083*strake+.064*wave)
    if ring > 5:
        shadow = min(1., .624+.11*(r-1)+.083*wave-.083*strake)
    return (sin(a)*r*grade, h, cos(a)*r*grade), shadow


def soil(simple):
    m = Part()
    # In avenue.gdshader alpha marks a raised floor vertex. Sampling the
    # same atlas and using the district material preserves every path,
    # cloud and live moving shadow across the perimeter.
    earth = (1., 1., 1., .5)
    step = 2 if simple else 1
    rings = [0, 2, 4, 6, 8, 10, 11] if simple else list(range(len(RINGS)))
    rays = list(range(0, STEPS, step))
    mesh = [[bed(i, j) for j in rays] for i in rings]
    light = {}
    for row in range(len(rings)):
        for j in range(len(rays)):
            if row == 0:
                normal = (0, 1, 0)
            else:
                a, b = mesh[row-1], mesh[min(row+1, len(rings)-1)]
                reach = sub(b[j][0], a[j][0])
                side = sub(mesh[row][(j+1)%len(rays)][0], mesh[row][j-1][0])
                normal = unit(cross(reach, side))
            light[row,j] = normal
    for i in range(1, len(rings)):
        for j in range(len(rays)):
            k = (j+1)%len(rays)
            ids = [(i-1, j), (i, j), (i, k)]
            if i > 1:
                ids.append((i-1, k))
            m.face(earth, [mesh[u][v][0] for u,v in ids],
                   normals=[light[t] for t in ids],
                   shade=[mesh[u][v][1] for u,v in ids])
    return m


BARK = ('a68a68', 3)
BROWN = ('725339', 3)
SHELL = ('ddbe8a', 0)
RUSSET = ('b76028', 3)
CUFF = ('ffe1a2', 0)


def bracket(m, root, yaw, size):
    # Thin overlapping fans grow directly from the exposed roots.
    with m.place(root, yaw, size):
        before = None
        for i in range(9):
            a = (i-4)*.33
            r = .18+.012*sin(4*a)
            edge = (r*sin(a), -.024*sin(3.5*a), r*cos(a))
            now = [add(mul(edge, t), (0, h, 0)) for t,h in
                   [(.19, .054), (.68, .038), (.89, .024), (1., .019), (.94, 0), (.24, -.069)]]
            if before:
                for j, dye in enumerate([RUSSET, SHELL, CUFF, SHELL, BROWN]):
                    m.face(dye, [before[j], before[j+1], now[j+1], now[j]],
                           shade=(.72, .934, .961, .702))
            before = now


def shoot(m, rng, centre):
    for j in range(5):
        angle = 2.41*j
        root = add(centre, (0, -.036, 0))
        axis = (sin(angle), 0, cos(angle))
        across = mul((cos(angle), 0, -sin(angle)), .071)
        mid = add(add(centre, mul(axis, .093)), (0, rng.uniform(.112, .268), 0))
        length = rng.uniform(.334,.583)
        neck = add(mid, add(mul(axis, .47*length), (0, .023, 0)))
        tip = add(add(centre, mul(axis, length)), (0, .102+.064*sin(2.63*j), 0))
        dye = ('7c9a47' if j%3 else '9bb35a', 8)
        for sign in (-1, 1):
            edge = add(add(mid, mul(across, sign)), (0, -.027, 0))
            corner = add(add(neck, mul(across, .786*sign)), (0, -.043, 0))
            for reverse in (False, True):
                m.face(dye, [root, edge, mid], shade=(.267,.789,.634), reverse=reverse)
                m.face(dye, [mid, edge, corner, neck], shade=(.634,.789,.944,.812), reverse=reverse)
                m.face(dye, [neck, corner, tip], shade=(.812,.944,.961), reverse=reverse)


def flares(simple):
    m = Part()
    rng = Random(3956)
    for ray in (1, 5, 9, 12, 15, 19, 22):
        # Each root follows exactly the same samples as its earth collar.
        width = rng.uniform(.19, .249)
        arc = rng.uniform(.178, .231)
        tip = 9 if ray%2 else 10
        ends = None
        ridge = []
        for i in range(3, tip+1):
            p = bed(i, ray)[0]
            direction = sub(bed(i, ray+1)[0], bed(i, ray-1)[0])
            side = unit((direction[0], 0, direction[2]))
            p = add(p, mul(side, .113*sin(1.643*i+ray)+.094*cos(ray+1.161*i)))
            extent = width*(1.176-i/(tip+1))*(1.+.23*cos(.97*ray+2.07*i))
            h = arc*(1.-(i/tip)**.8)-.022+.027*sin(i*1.729+ray)
            ridge.append(add(p, (0, h, 0)))
            ribs = [add(p, add(mul(side, x*extent), (0, z, 0)))
                    for x,z in [(-1.34, -.086), (-.71, .74*h), (.09, h), (.67, .83*h), (1.21, -.069)]]
            if ends:
                for j in range(4):
                    m.face(BARK if j in [1,2] else BROWN, [ends[j], ribs[j], ribs[j+1], ends[j+1]],
                           shade=(.46, .823, 1.14, .97) if j<2 else (.97, 1.01, .747, .48))
            ends = ribs
        if simple:
            continue
        # Two tapers emerge from each buttress. The ends return below
        # the soil, even where the main root changes direction.
        for side in (-1,1):
            start = 3 if side==1 else 4
            old = add(ridge[start], (0, -.033, 0))
            for j in range(3):
                target = bed(start+j+4, ray+side)[0]
                end = add(target, (.078*cos(ray+j), .012-.029*j*j, .074*sin(ray+2*j)))
                m.branch(BARK, old, end, .044-.013*j, .036-.011*j, 5, caps=True)
                old = end
        if ray in (1, 12, 19):
            for i, scale in [(5, .674), (6, .837), (7, .924)]:
                root = add(ridge[i-3], (0, -.019, 0))
                bracket(m, root, ray*tau/STEPS+1.04-.53*sin(2.4*i), scale)
        if ray in (1, 9, 19):
            shoot(m, rng, bed(8, ray+1)[0])
            shoot(m, rng, bed(9, ray-1)[0])
            if ray!=9:shoot(m, rng, bed(8, ray)[0])
    return m


def face(m, points, sky, cut):
    # Schist carries exposure, sky visibility and eroded bands in RGB.
    # The shader then continues the bedding planes through nearby rocks.
    m.face((.974, 1., cut, 1.), points, shade=sky)


def stack(m, rng, origin, scale, simple, lean, steps=10):
    with m.place(origin, yaw=rng.uniform(-.219, .416)):
        sx, sy, sz = scale
        rim = []
        for i in range(steps):
            a = tau*(i+rng.uniform(-.147, .149))/steps
            r = rng.uniform(.808, 1.022)
            rim.append((sin(a)*r, cos(a)*r, rng.uniform(-.04,.032)))
        phase = .63*origin[0]+.441*origin[2]
        level = rng.uniform(.356,.619)
        # The ledges dip through adjacent stones. A narrow partial joint
        # reaches the face on one side, pinching out before the other.
        bands = [(-.26, 1.14, .51), (.114, 1.08, .61), (level-.094, 1., .69),
                 (level, .984, .69), (level+.087, .96, .731), (.762, .904, .819),
                 (.902, .741, .918), (.984, .591, .953)]
        if simple:
            bands = [bands[i] for i in (0, 2, 5, 7)]
        before = []
        for t, width, shade in bands:
            edge = []
            for i, (u, v, notch) in enumerate(rim):
                groove = max(0., .38+.68*u-.29*v) if t==level else 0.
                wrinkle = .042*sin(5.83*u-4.91*v+5.2*t)
                radius = width+wrinkle-.092*groove
                dx = radius*u+lean*t
                dz = radius*v-.147*t
                tilt = t+.173*dx-.051*dz+notch+.025*cos(5.312*dx-3.44*dz+.26*t+phase)
                edge.append((dx*sx, tilt*sy, dz*sz))
            if before:
                for j in range(steps):
                    l = (j+1)%steps
                    cut = .24 if t==level and j<steps//2 else .082
                    face(m, [before[j], before[l], edge[l], edge[j]],
                         (last,last,shade,shade), cut)
            before, last = edge, shade
        top = (sx*lean, sy*(1.024+.173*lean), -.147*sz)
        for i in range(steps):
            face(m, [top, edge[i], edge[(i+1)%steps]], (1.,.948,.862), .063)


def tor(simple):
    # Place the jointed cap in the rock's own collision column. The
    # lower boulders around it retain the familiar district silhouette.
    m = Part()
    rng = Random(3861)
    stack(m, rng, (-.128, .019, -.113), (.603, 1.046, .534), simple, -.137, 13)
    stack(m, rng, (.277, -.027, .141), (.417, .914, .527), simple, .18, 11)
    stack(m, rng, (-.194, .015, .428), (.463, .719, .321), simple, .23, 8)
    stack(m, rng, (.293, .014, -.426), (.307, .686, .273), simple, .046, 8)
    return m


def parts():
    groups = {'LoamFold': soil, 'SalRoots': flares, 'SchistTor': tor}
    return {name+('Far' if far else ''): make(far)
            for name, make in groups.items() for far in (False, True)}
