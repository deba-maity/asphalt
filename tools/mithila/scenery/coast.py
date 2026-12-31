"""A golden island, fractured wave-cut cliffs and wind-pruned trees."""
from math import cos, sin, tau, pi
from random import Random
from mesh import Part, add, mul, sub, unit, tint

BARK = ('81502e', 3)
OLIVE = ('627337', 8)
LEAF = ('a9b858', 8)
COPPER = ('975330', 11)
GOLD = ('e6983b', 11)
SUN = ('ffd66d', 12)
GRANITE = ('706055', 11)
SHALE = ('5b5e68', 11)
FERN = ('788946', 11)
OCHRE = ('c6995f', 11)


def spur(m, rng, origin, radii, h, paint, *, count=8, top=None, flat=False, gold=False):
    """Sloping bedding planes, undercut faces and a closed, uneven top."""
    x, y, z = origin
    dx, dz = radii
    angles = [tau*(i+rng.uniform(-.19, .19))/count for i in range(count)]
    shape = [(sin(a)*rng.uniform(.85, 1.14), cos(a)*rng.uniform(.89, 1.14)) for a in angles]
    inclination = rng.uniform(-.093, .09)
    lean = rng.uniform(-.21, .23)
    colors = [tint(paint, rng.uniform(.87, 1.12)) for j in angles]
    bands = [(-.28, 1.12), (.39, .94), (.48, .85), (.51, .968),
             (.793, .916), (.809, .94), (.94, .847), (1., .712)]
    seam = 5 if gold else -1
    last = []
    for band, (level, r) in enumerate(bands):
        rim = []
        for u, v in shape:
            slope = inclination*u+.038*v
            altitude = y+h*(level+slope+rng.uniform(-.006,.006))
            if flat and band >= len(bands)-2:
                altitude = y+h*(level+.38*min(0., slope)) if level < 1 else y+h
            rim.append((x+dx*(u*r+lean*level), altitude, z+dz*v*r))
        if last:
            for j in range(count):
                k = (j+1) % count
                ao = (.55, .58, 1., .98) if band in (1, 4, 6) else (.91, .93, .72, .74)
                m.face(SUN if band == seam else colors[j], [last[j], last[k], rim[k], rim[j]], shade=ao)
        last = rim
    point = (x+dx*lean, y+h, z)
    for j in range(count):
        m.face(top or paint, [point, rim[j], rim[(j+1) % count]], shade=(1., .84, .9))


def palm(m, start, scale, yaw, simple=False):
    with m.place(start, yaw=yaw, scale=scale):
        # The trunk bends at the base, with short rings below the leaf scars.
        def point(t):
            return .77*t*t+.18*t, 4.16*t, .305*sin(4.*t)
        for j in range(7):
            a, b = point(j/7), point((j+1)/7)
            r = .211-.014*j
            m.branch(tint(BARK,.83+.07*(j % 3)), a, b, r, r-.017, 7)
            m.branch(('b58256', 3), b, add(b, (0, .057, 0)), r+.006, r-.01, 7)
        for k in range(12 if simple else 16):
            phi = 2.4*k
            ray = (sin(phi), 0, cos(phi))
            across = (cos(phi), 0, -sin(phi))
            length = 1.89+.56*cos(k*.91)
            slope = -.84+1.275*sin(.56+2.781*k)
            origin = point(1)
            segments = 6 if simple else 10

            def mid(t):
                return add(add(origin, mul(ray, t*length)), (0, t*slope+sin(t*pi*.94)*.742, 0))

            for j in range(segments):
                t, u = j/segments, (j+1)/segments
                for s in (-1, 1):
                    size = .074+.264*sin(pi*t)**.67
                    tip = add(mid(u+.042), mul(across, s*size))
                    tip = add(tip, (0, -size*(.74+.176*sin(j*8.76)), 0))
                    back = add(mid(t+.054), mul(across, s*(size*.89)))
                    back = add(back, (0, -size*.678, 0))
                    shade = (.59, .74, 1.15, .939)
                    col = tint(OLIVE if k % 3 else LEAF, .79+.172*sin(.42*k)+.167*t)
                    for order in (False, True):
                        m.face(col, (mid(t), mid(u), tip, back), shade=shade, reverse=order)


def cluster(m, origin, angle, radius, colour):
    """Drooping pairs of pointed leaves on a sunlit shoot."""
    with m.place(origin, angle, radius):
        for j, side in enumerate((-1, 1, -1, 1, 0)):
            z = .073*j
            x = side*(.38-.037*j)
            base = (0, .09*j, z)
            tip = (x, .057*j-.14, z+.611)
            joint = (x*.6, .142+.046*j, z+.33)
            left, right = add(joint, (-.113, -.063, x*.21)), add(joint, (.113, -.063, -x*.21))
            for flip in (True, False):
                m.face(tint(colour, 1+.171*sin(angle+j)), [base, left, tip, right],
                       shade=(.54, .89, 1.17, 1.03), reverse=flip)


def crown(m, rng, point, r, foliage=None):
    # Several small irregular leaf sprays break the silhouette of a bough.
    for j in range(7):
        phi = j*2.37
        radius = .69*r if j else .81*r
        centre = add(point, (r*.72*sin(phi), r*(.21+.33*sin(j*5.34)), r*.73*cos(phi))) if j else point
        paint = tint(OLIVE, rng.uniform(.69, 1.17))
        mid, rim = [], []
        for i in range(7):
            a = tau*i/7
            b = radius*rng.uniform(.73,1.21)
            mid.append(add(centre, (b*sin(a), b*rng.uniform(-.18,.22), b*cos(a))))
            rim.append(add(centre, (.68*b*sin(a+.14), b*.52, .68*b*cos(a+.14))))
        for i in range(7):
            k = (i+1) % 7
            # Bent normals make a continuous canopy behind the smaller shoots.
            a, b, c, d = (unit(sub(p, centre)) for p in (mid[i], mid[k], rim[k], rim[i]))
            m.face(paint, [add(centre, (0, -.54*radius, 0)), mid[k], mid[i]],
                   normals=[(0, -1, 0), b, a], shade=(.39, .67, .63))
            m.face(paint, [mid[i], mid[k], rim[k], rim[i]], normals=[a, b, c, d], shade=(.63, .67, 1., .94))
            m.face(paint, [rim[i], rim[k], add(centre, (0, .713*radius, 0))],
                   normals=[d, c, (0, 1, 0)], shade=(.94, 1., 1.115))
            if foliage is not None:
                cluster(foliage, m.transform(rim[i] if i%2 else mid[i]), m.yaw+tau*i/7,
                        radius*m.scale*(.7+.2*cos(phi+2.43*i)), LEAF if (i+j)%4==0 else paint)
            if i % 2 == 0:
                # Short paired leaves catch light along the rim. Large
                # triangular fins here read as yellow facets in close-up.
                greens = (tint(paint, rng.uniform(.91, 1.32)),
                          tint(LEAF, rng.uniform(.57, .824)))
                stem = add(mul(rim[i], .71), mul(mid[i], .29))
                for side in range(3 if foliage is not None else 2):
                    direction = tau*i/7 + (side-.5)*.621 + .173*sin(phi+i)
                    radial = (sin(direction), 0, cos(direction))
                    cross = (radial[2], 0, -radial[0])
                    midrib = add(stem, mul(radial, .298*radius))
                    width = mul(cross, radius*(.145-.018*side))
                    tip = add(add(stem, mul(radial, radius*(.552-.074*side))),
                              (0, -radius*(.304+.167*side), 0))
                    blade = [stem, sub(midrib, width), tip, add(midrib, width)]
                    for order in (False, True):
                        m.face(greens[side % 2], blade, shade=(.714, .957, .873, 1.093),
                               reverse=order)


def tree(m, rng, p, size, yaw, foliage=None):
    with m.place(p, yaw=yaw, scale=size):
        elbow = (.14, .77, .07)
        fork = (-.216, 1.27, .15)
        m.branch(BARK, (0, -.29, 0), add(elbow, (.013, .081, 0)), .218, .126, 8, caps=True)
        m.branch(BARK, add(elbow, (.012, -.14, 0)), add(fork, (0, .072, 0)), .132, .099, 7, caps=True)
        for j in range(5):
            a = j*tau/5
            m.branch(BARK, (.027, .341, 0), (.41*sin(a), -.096, .39*cos(a)), .122, .044, sides=5)
        for j in range(4):
            a = 2.391*j
            length = .63+.231*sin(a)
            bend = add(fork, (length*cos(a), .247+.139*j, length*sin(a)))
            tip = add(bend, (.16*cos(a), .34, .226*sin(a)))
            m.branch(BARK, elbow if j==0 else fork, add(bend, (0, .054, 0)), .089, .053, caps=True)
            m.branch(BARK, add(bend, (0, -.057, 0)), tip, .057, .031)
            crown(m, rng, tip, .43+.041*j, foliage)


def summit_garden(m, rng, x, z, size):
    # Grow along the rim only. The centre stays clear on both journeys.
    with m.place((x, 7.559, z), yaw=x+z, scale=size):
        for j in range(6):
            a = tau*j/6
            rho = rng.uniform(.161, .338)
            root = (.37*sin(a), -.094, .274*cos(a))
            spur(m, rng, root, (rho, .27), .21+.193*sin(j*3.411)**2,
                 rng.choice([COPPER, OCHRE, GOLD]), count=6, top=FERN)
            for k in range(3):
                cluster(m, add(root, (0, .228, 0)), a+k*1.421, .347+.218*rng.random(),
                        rng.choice([LEAF, OLIVE, ('99b24b', 8)]))


def summit(foliage):
    m = Part()
    rng = Random(26710)
    # The king and the palm contact are both on the original 7.60 m plane.
    # No protruding stone, tree or grass between those marks and the camera.
    spur(m, rng, (0, -.62, 0), (4.37, 4.33), 8.22, GOLD, count=21,
         top=('d5a052', 13), flat=True, gold=True)
    for j in range(23):
        a = tau*j/23
        r = 4.63+.419*sin(5*a)
        peak = 6.36+.542*cos(a*3.71)+.642*sin(a*5.93)+min(0,cos(a))*.87
        x, z = sin(a)*r, cos(a)*r
        stroke = rng.choice([GOLD, COPPER, OCHRE])
        spur(m, rng, (x, -.63, z), (1.76, 1.517), peak+.63, stroke,
             count=9, top=FERN if j % 4 == 0 else OCHRE, gold=j % 3 != 0)
        for k in range(3):
            arm = r+1.21+k*.773
            foot = (sin(a+.044*k)*arm, -.38, cos(a+.044*k)*arm)
            height = rng.uniform(.641, .91)*peak*(1.-.263*k)
            spur(m, rng, foot, (1.16, 1.368), height+.38, tint(stroke,.93),
                 count=7, gold=j % 4 == 0, top=FERN if k==0 else GRANITE)
    for i, (x, z, h) in enumerate([(-5.79, 1.85, 5.21), (6.24, .64, 5.63), (1.61, 5.41, 5.54)]):
        spur(m, rng, (x, 0, z), (2.98, 2.71), h, COPPER, count=14, flat=True, gold=True, top=FERN)
        for j in range(9):
            a = tau*j/9
            p = (x+2.46*sin(a), -.28, z+2.63*cos(a))
            spur(m, rng, p, (1.289,1.15), h*rng.uniform(.47,.916), GOLD,
                 count=8, top=FERN, gold=True)
        palm(m, (x, h-.13, z), .651+i*.117, i*1.8)
        tree(m, rng, (x-1.13, h-.076, z+.32), .624, 1.35)
    for j in range(12):
        a = j*.253-1.41
        x, z = 2.46*sin(a), 2.09*cos(a)
        summit_garden(foliage, Random(501+j), x, z, .826+.284*sin(2.17*j))
        if j in (0, 2, 7, 10):
            tree(m, rng, (x, 7.567, z), .694+.219*cos(a*5.631), a, foliage)
    return m


def mainaka():
    leaves = Part()
    return {"GoldenSummit": summit(leaves), "SummitLeaves": leaves}


def reef():
    """A fracture line below the city ramparts, open water in front."""
    m = Part()
    rng = Random(8302)
    for i in range(17):
        x = (i-8)*4.38
        height = 2.7+.45*cos(i*1.17)+.55*sin(i*3.31)
        if abs(i-8) > 5:
            height += (abs(i-8)-5)*.85
        z = 41.15+.66*cos(i*2.47)
        spur(m, rng, (x, -.8, z), (3.712, 3.62), height+.8, GRANITE, top=FERN)
        for j in range(3):
            p = (x+1.43*(j-1), -.76, z-rng.uniform(2.28, 4.372))
            spur(m, rng, p, (1.21, 1.49), rng.uniform(1.034, height+.56),
                 rng.choice([SHALE, GRANITE, ('826855', 11)]), count=6, top=FERN if j==0 else GRANITE)
        if i in (1, 3, 6, 12, 15):
            palm(m, (x, height-.31, z-1.6), .97 if i%2 else .71, x*.48, True)
        if i % 3 == 1:
            tree(m, rng, (x+.35, height-.12, z-1.27), 1.14, i)
    return m


def stacks():
    """Two stacks at the edge of a passage, on one submerged shelf."""
    m = Part()
    rng = Random(902)
    spur(m, rng, (0, -.48, 0), (5.08, 3.997), 1.246, SHALE, count=12)
    for j in range(10):
        a = j*tau/10
        x, z = 3.728*sin(a), 3.265*cos(a)
        h = .66+.76*cos(a*1.72)+.27*cos(a*5.61)
        spur(m, rng, (x, -.53, z), (1.677, 1.65), .91+h, GRANITE, count=6)
    for j, (x, z, h, r) in enumerate([(-1., .3, 5.69, 1.854), (1.42, -1.07, 3.721, 1.218)]):
        spur(m, rng, (x, -.45, z), (r, r*.817), h+.45, ('776353', 11), top=FERN, flat=True)
        palm(m, (x, h-.238, z), .786+j*.211, .831+3.407*j, True)
        tree(m, rng, (x-.53, h-.187, z-.24), .59, .721*j)
    return m


def strand():
    return {"RampartReef": reef(), "SeaStacks": stacks()}
