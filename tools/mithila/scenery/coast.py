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
    # Offset the joints independently for each outcrop. Preserve the number
    # of samples so seeded plant positions elsewhere in each kit stay fixed.
    phase = 7.31*x+1.93*z+h*.586
    undercut = .377+.128*sin(phase)
    vein = .701+.112*cos(phase*1.673)
    shoulder = .849+.047*sin(phase*2.714)
    bands = [(-.28, 1.12), (undercut-.052, .943), (undercut, .813),
             (undercut+.053, .978), (vein, .879), (vein+.015, .893),
             (max(vein+.083, shoulder), .817), (1., .728 if flat else .612+.123*cos(phase))]
    slope_factor = min(1., (dx+dz)/h)
    last = []
    for band, (level, r) in enumerate(bands):
        rim = []
        for i, (u, v) in enumerate(shape):
            a = angles[i]
            slope = inclination*u+.038*v+slope_factor*.046*sin(phase+a)
            fault = .122*sin(phase+3*a)+.096*cos(phase*1.24+5*a)
            if flat:
                slope *= .52
                fault *= .37 if band < 6 else 0
            else:
                slope += level*level*.044*sin(phase+2*a)
            altitude = y+h*(level+slope+rng.uniform(-.006,.006))
            if flat and band >= len(bands)-2:
                altitude = y+h*(level+.38*min(0., slope)) if level < 1 else y+h
            radius = r*(1+fault+.064*cos(a*4+level*7.74+phase)*(not flat))
            run = .17*level*sin(phase)*(not flat)
            rim.append((x+dx*(u*radius+lean*level), altitude, z+dz*(v*radius+run)))
        if last:
            for j in range(count):
                k = (j+1) % count
                ao = (.59, .64, 1., .98) if band in (1, 4, 6) else (.91, .93, .67, .71)
                if band == 7:
                    ao = (.84, .87, 1., .96)
                ore = gold and band == 5 and sin(phase+2*angles[j]) > -.36
                m.face(SUN if ore else colors[j], [last[j], last[k], rim[k], rim[j]], shade=ao)
        last = rim
    point = (x+dx*lean, y+h, z+dz*.17*sin(phase)*(not flat))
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


def escarpment(m, foliage):
    """One continuous mass, with fins of gold and ledges of scrub.
    Vary the seam height along the strike of the rock to expose fragments
    of each bed where a buttress projects out of the slope.
    """
    levels = [(-1.28, 9.01, GRANITE), (.13, 8.09, GRANITE), (.72, 7.78, SHALE),
              (1.23, 7.32, COPPER), (1.41, 7.47, COPPER), (1.74, 6.62, FERN),
              (2.27, 6.53, COPPER), (3.34, 6.28, OCHRE), (3.51, 6.41, GOLD),
              (3.86, 5.67, FERN), (4.34, 5.27, GOLD), (4.61, 5.49, OCHRE),
              (4.82, 5.34, GOLD), (5.27, 4.68, FERN), (5.92, 4.49, OCHRE),
              (6.48, 4.18, COPPER), (6.63, 4.37, GOLD), (6.94, 3.87, OCHRE),
              (7.42, 3.66, GOLD), (7.60, 3.14, OCHRE)]
    count = 79
    last = []
    for j, (level, radius, ink) in enumerate(levels):
        row = []
        for i in range(count):
            a = tau*i/count
            cut = a+.031*level
            fade = min(1., (7.60-level)*.54)
            folds = .392*sin(3*cut)+.391*sin(7*cut)+.243*cos(19*a+level*.54)
            ribs = .446*cos(13*a+.23*level)+.239*sin(a*36)
            r = radius+(.138+.862*fade)*folds+fade*ribs
            y = level+fade*(.414*sin(4*cut)-.249*cos(7*a+.36*level)+.154*cos(19*a))
            row.append((r*sin(a), y, r*cos(a)))
        if last:
            for i in range(count):
                k = (i+1) % count
                a = tau*i/count
                lode = sin(8*a+.147*j)+.55*cos(3*a)+.34*sin(23*a)
                rock = SUN if j in (8, 12, 16) and lode > .746 else ink
                if ink == FERN and lode > .471:
                    rock = OCHRE
                exposure = .54 if j in (4, 6, 10, 14, 16) else .76
                m.face(tint(rock, .911+.138*lode),
                       [last[i], last[k], row[k], row[i]], shade=(exposure, exposure, .93, 1.))
                if j in (5, 9, 13, 17) and lode < -.413:
                    for n in range(3):
                        cluster(foliage if j == 9 else m, row[i], a+n*1.75, .71+.227*sin(4.36*i+n),
                                OLIVE if n % 2 else ('849d3e', 8))
        last = row
    # The host's feet and Hanuman's palm remain exactly at Y=7.60.
    for i in range(count):
        m.face(('d5a052', 13), [(0, 7.6, 0), last[i], last[(i+1) % count]], shade=(1., .83, .83))


def summit(foliage):
    m = Part()
    rng = Random(26710)
    escarpment(m, foliage)
    # Loose rock below the wave cut, clustered along the projecting spurs.
    for i in range(24):
        a = tau*i/24
        r = 7.45+.951*sin(a*3)+.47*cos(a*7)
        foot = (sin(a)*r, -.66, cos(a)*r)
        with m.place(foot, yaw=a+.71*cos(3*a)):
            spur(m, rng, (0, 0, 0), (.68+.344*sin(a*4), 1.36),
                 1.77+.651*cos(a*7.43), GRANITE, top=OCHRE if i%4 else FERN, count=7)
    for i, (x, z, h) in enumerate([(-5.79, 1.85, 5.21), (6.24, .64, 5.63), (1.61, 5.41, 5.54)]):
        spur(m, rng, (x, 0, z), (2.46, 2.28), h, COPPER, count=14, flat=True, gold=True, top=FERN)
        for j in range(9):
            a = tau*j/9
            p = (x+2.27*sin(a), -.28, z+2.29*cos(a))
            spur(m, rng, p, (1.264,1.313), h*rng.uniform(.343,.887), OCHRE,
                 count=8, top=FERN if j%3 else GOLD, gold=True)
            for n in range(3):
                cluster(foliage, (x+1.117*sin(a), h-.088, z+1.16*cos(a)), a+1.93*n,
                        .66+.21*sin(2.4*n+j), OLIVE if n else LEAF)
        palm(m, (x, h-.13, z), .651+i*.117, i*1.8)
        tree(m, rng, (x-1.13, h-.076, z+.32), .624, 1.35)
    for j in range(12):
        a = j*.253-1.41
        x, z = 2.46*sin(a), 2.09*cos(a)
        summit_garden(foliage, Random(501+j), x, z, .826+.284*sin(2.17*j))
        if j in (0, 2, 7, 10):
            tree(m, rng, (x, 7.567, z), .694+.219*cos(a*5.631), a, foliage)
    return m


def breakers():
    """Wave-cut ribs and the lower shelf rising with Mainaka."""
    rock = Part()
    rng = Random(86207)
    # Centres match the exposed reefs in sea.gdshaderinc. Leave gaps
    # between short spits so the ocean runs up almost to the cliff.
    for x, z, bearing, size in [(-7.13,-5.23,.56,1.),(4.73,-7.04,-.31,1.16),
                                (8.93,2.67,1.07,.89),(-2.6,7.14,-.4,.81)]:
        with rock.place((x,0,z),yaw=bearing,scale=size):
            for lane in range(3):
                run = rng.randint(3,6)
                for j in range(run):
                    t = j/(run-1)
                    reach = 1.08-.59*t
                    p = ((lane-1)*.948+.214*sin(.77*lane+j*.83),
                         -.674, j*.72-1.67+.36*(lane-1))
                    h = .902+.19*cos(j*2.65+lane)+1.637*t**2
                    spur(rock,rng,p,(reach,.829),h,GRANITE if lane else SHALE,
                         count=7,top=FERN if j==run-1 else OCHRE,gold=t>.57)
            for j in range(11):
                p = (rng.choice([-1,1])*rng.uniform(1.1,2.03),-.278,rng.uniform(-2.28,1.131))
                r = rng.uniform(.13,.41)
                spur(rock,rng,p,(r,.63*r),r*1.53+.139,SHALE,count=5)
    return rock


def mainaka():
    leaves = Part()
    return {"GoldenSummit": summit(leaves), "SummitLeaves": leaves,
            "WaveCutShelf": breakers()}


def strand():
    from trikuta import strand as island
    return island()
