"""Riverbank sections, baskets, timber landings and a fishing station.

On the source meshes the water is in -Z, the path in +Z. The water
surface is 18 cm below the path. Piles and the outer stones continue
below it, so no flat base is exposed when the current moves.
"""
from math import sin, cos, tau, pi
from random import Random
from mesh import Part, add, cross, mul, tint, sub, unit

OAK = ('a57146', 3)
WOOD = ('77432b', 3)
CANE = ('cb9650', 3)
FIBRE = ('cba973', 0)
RED = ('b2362d', 0)
ROPE = ('9e7341', 0)
MUD = ('b8a17e', 7)
BASALT = ('827a70', 7)
ROCKS = ('817766', 'bcab96', '978478', 'a8a084', '8d897e')
SEDGE = ('859646', 'b7b855', '526e35', '728b45', '6f823a')


def stone(m, rand, p, radii, count=8):
    colour = (rand.choice(ROCKS), 7)
    offset = rand.random()*tau
    dx = rand.uniform(-.32, .32)
    dz = rand.uniform(-.24, .14)
    shell = []
    for j in range(count):
        a = offset+tau*(j+rand.uniform(-.22, .22))/count
        d = rand.uniform(.84, 1.11)
        shell.append((d*sin(a), d*cos(a)))
    x, y, z = radii
    rings = []
    for height, size in ((-.83, .95), (.16, 1.), (.79, .653)):
        ring = []
        for u, v in shell:
            ring.append(add(p, (x*(size*u+dx*height), y*(height+rand.uniform(-.12, .13)),
                                z*(size*v+dz*height))))
        rings.append(ring)
    # Water rounds the shoulder but leaves a broad plane on the lee side.
    # Keep the same coarse contour and share normals across the turned lip.
    crown = add(p, (x*dx, y, z*dz))
    rings.insert(2, [add(mul(add(a, b), .5), (x*u*.089, .061*y, z*v*.089))
                     for a, b, (u, v) in zip(rings[1], rings[2], shell)])
    rings.append([add(add(mul(a, .57), mul(crown, .43)), (0, .056*y, 0)) for a in rings[-1]])
    light = (.36, .71, .881, .97, 1.)
    normals = []
    for layer, ring in enumerate(rings):
        above = rings[layer+1] if layer+1 < len(rings) else [crown]*count
        below = rings[max(0, layer-1)]
        normals.append([unit(cross(sub(ring[(j+1)%count], ring[j-1]), sub(above[j], below[j])))
                        for j in range(count)])
        if layer:
            lo, hi = light[layer-1:layer+1]
            for j in range(count):
                k = (j+1) % count
                m.face(colour, [rings[layer-1][j], rings[layer-1][k], ring[k], ring[j]],
                       normals=[normals[-2][j], normals[-2][k], normals[-1][k], normals[-1][j]],
                       shade=(lo, lo, hi, hi))
    for j in range(count):
        k = (j+1) % count
        m.face(colour, [crown, ring[j], ring[k]], normals=[(0, 1, 0), normals[-1][j], normals[-1][k]])


def tuft(m, rand, p, size, blades):
    for i in range(blades):
        col = (rand.choice(SEDGE), 8)
        a = 2.401*i + rand.random()*.61
        reach = size*rand.uniform(.25, .86)
        h = size*rand.uniform(.54, 1.07)
        ray = (sin(a), 0, cos(a))
        cross = mul((cos(a), 0, -sin(a)), size*.049)
        root = add(p, mul(ray, reach*.18))
        fall = max(0., reach-h*.53)
        bend = add(add(p, mul(ray, reach*.351)), (0, h*.798, 0))
        tip = add(add(p, mul(ray, reach)), (0, h-.71*fall, 0))
        for reverse in (True, False):
            m.face(col, [sub(root, cross), add(root, cross), add(bend, cross), sub(bend, cross)],
                   [(0, 0), (1, 0), (1, .51), (0, .51)], shade=(.32, .32, .78, .81), reverse=reverse)
            m.face(col, [sub(bend, cross), add(bend, cross), tip],
                   [(0, .51), (1, .51), (.5, 1)], shade=(.78, .81, 1.19), reverse=reverse)


def shoal():
    """In-channel outcrop contained inside the charted unit-radius hazard."""
    m = Part()
    rng = Random(83117)
    stone(m, rng, (-.14, -.06, .03), (.493, .521, .417), 10)
    stone(m, rng, (.38, -.073, -.156), (.346, .314, .287))
    stone(m, rng, (.21, -.038, .261), (.256, .237, .326))
    for j in range(5):
        a = 2.593*j
        stone(m, rng, (.61*sin(a), -.03, .583*cos(a)), (.173, .156, .201), 6)
    return m


def rush(m, p, size, angle, simple):
    """Broad leaf fans and two tapering seed heads in the wet margin."""
    with m.place(p, yaw=angle, scale=size):
        for j in range(5 if simple else 9):
            a = 2.397*j
            ray = sin(a), 0, cos(a)
            reach = .427+.141*sin(1.72*j)
            edge = mul((cos(a), 0, -sin(a)), .061)
            root = mul(ray, .036)
            mid = add(mul(ray, reach*.31), (0, .617+.171*cos(a), 0))
            tip = add(mul(ray, reach), (0, .686+.284*cos(1.7*j), 0))
            knee = add(mul(add(root, mid), .49), mul(ray, -.054))
            high = add(mul(add(mid, tip), .5), (0, .103, 0))
            for back in (False, True):
                ink = (SEDGE[j%5], 8)
                lo, hi = mul(edge, .63), mul(edge, .58)
                m.face(ink, [root, add(knee, lo), sub(knee, lo)], shade=(.35, .71, .67), reverse=back)
                m.face(ink, [sub(knee, lo), add(knee, lo), add(mid, edge), sub(mid, edge)],
                       shade=(.67, .71, .938, .81), reverse=back)
                m.face(ink, [sub(mid, edge), add(mid, edge), add(high, hi), sub(high, hi)],
                       shade=(.81, .938, 1.12, .837), reverse=back)
                m.face(ink, [sub(high, hi), add(high, hi), tip], shade=(.837, 1.12, .92), reverse=back)
        for j in range(2):
            joint = (.184-.289*j, .936+.126*j, .192-.04*j)
            tip = add(joint, (.041-.089*j, .239-.054*j, .03))
            m.branch(('739152', 8), (0, 0, 0), joint, .021, .014, 4)
            m.branch(('ab6433', 8), joint, tip, .042, .033, 4, caps=True)
            if not simple:
                m.branch(('dfb377', 8), tip, add(tip, (.014-.03*j, .113, .01)), .014, .006, 4)


def silt(large, far=False):
    m = Part()
    seed = 1624 if large else 831
    rand = Random(seed)
    placement = Random(19+seed)
    for j in range(9):
        x = (j-4)*.61
        r = (.485+.312*cos(x*1.77)) if large else placement.uniform(.31, .51)
        p = (x, -.17, placement.uniform(-.26, .16))
        if far:
            # Keep the shoreline profile across the river.
            # Individual pebbles and blades are subpixel from the far bank.
            m.profile(MUD, x, p[2], [(-.512, r*.94), (-.102, r), (-.17+r*.6, r*.61)], 6, caps=True)
            continue
        stone(m, rand, p, (r, r*.689, r*.96))
        if j % 3 == 0:
            tuft(m, rand, (x, -.095, .362), r*1.02, 13)
    if large:
        rush(m, (-1.47, -.168, -.382), .847, .34, far)
        rush(m, (-1.07, -.124, -.517), .612, 2.87, far)
    else:
        rush(m, (.72, -.107, -.226), .538, .776, far)
    if far:
        return m
    for j in range(20):
        x = rand.uniform(-2.76, 2.76)
        r = rand.uniform(.041, .217)
        z = rand.uniform(.12, .61)
        stone(m, rand, (x, -.064, z), (r, r*.89, r*.683), 6)
    return m


def grass(far=False):
    m = Part()
    r = Random(7843)
    for j in range(8):
        x = (j-4)*.447
        p = (x, -.21, r.uniform(-.126, .29))
        tuft(m, Random(213+j), p, r.uniform(.55, 1.046), 3 if far else 13)
        for i in range(3):
            root = add(p, (r.uniform(-.21, .21), 0, r.uniform(-.192, .192)))
            ray = (r.uniform(-.362, .46), r.uniform(.89, 1.67), r.uniform(-.11, .21))
            start = add(root, ray)
            # A fine fan of pale, wind-bent flower panicles.
            if far:
                tip = add(start, (.131, .422, .023))
                for u, v, col, width in ((root, start, '859646', .043), (start, tip, 'fbe7ae', .035)):
                    tri = [add(u, (-width, 0, 0)), add(u, (width, 0, 0)), v]
                    m.face((col, 8), tri)
                    m.face((col, 8), tri, reverse=True)
                continue
            m.branch(('ad9e51', 8), root, start, .018, .011, 4)
            for j0 in range(3):
                a = add(start, mul(ray, .091*j0))
                b = add(a, (.065+.05*cos(j0*3.14), .232, .059*sin(j0*3.16+i)))
                m.branch(('fbe7ae', 8), a, b, .023, .006, 4)
    return m


def driftwood(far=False):
    m = Part()
    rand = Random(330)
    points = [(-2.25, -.19, .0), (-1.221, .164, -.38), (.22, .24, -.17),
              (1., .313, .024), (2.31, .096, .47)]
    for j, (a, b) in enumerate(zip(points, points[1:])):
        m.branch(OAK, a, b, .125+.046*j, .171+.046*j, 9, caps=True)
    if far:
        return m
    for j in range(11):
        a = rand.choice(points[2:])
        direction = (1 if a[0] > 2 else -1)*rand.uniform(.35, .87)
        spread = rand.uniform(-.92, .411)
        b = add(a, (direction*.527, rand.uniform(.046, .63), spread*.51))
        c = add(a, (direction, -.534, spread))
        m.branch(WOOD, a, b, .104, .071, 6)
        m.branch(OAK, b, c, .077, .034, 6)
        d = add(b, (.266, .246, -.196))
        m.branch(OAK, b, d, .044, .021, 5, caps=True)
    for j in range(6):
        x = rand.uniform(-1.51, 1.92)
        stone(m, rand, (x, -.15, .172), (.42, .351, .439))
        tuft(m, rand, (x, -.14, .37), .694, 11)
    # A pale split end and a tangle of roots on the upstream side.
    m.branch(('cf9e6a', 3), (2.294, .097, .467), (2.324, .096, .475), .223, .211, 9, caps=True)
    for j in range(7):
        a = tau*j/7
        p = (2.11, .114+.184*sin(a), .476+.184*cos(a))
        bend = add(p, (.28+.119*cos(3*a), .15*sin(a), .184*cos(a)))
        end = add(bend, (.413+.075*cos(2*a), -.526, .252*cos(a)))
        m.branch(WOOD, p, bend, .087, .056, 5)
        m.branch(OAK, bend, end, .056, .012, 5)
    return m


def binding(m, x, z, y, r, count=3):
    for i in range(count):
        h = y+i*.035
        m.profile(FIBRE if i % 2 == 0 else ROPE, x, z,
                  [(h, r), (h+.015, r+.013), (h+.035, r)], 8)


def pile(m, x, z, height, radius=.113):
    m.branch(OAK, (x, -.764, z), (x, height, z), radius*1.124, radius, 9, caps=True)
    binding(m, x, z, height-.214, radius+.014)
    m.profile(RED, x, z, [(height-.307, radius+.013), (height-.234, radius+.013)], 9)


def creel(m, origin, scale):
    with m.place(origin, scale=scale):
        shape = [(0., .299), (.087, .374), (.427, .4), (.59, .31), (.681, .244)]
        m.profile(CANE, 0, 0, shape, 16)
        m.profile(WOOD, 0, 0, [(.68, .244), (.66, .204), (.39, .221)], 16)
        m.profile(WOOD, 0, 0, [(.38, .214), (.39, .212)], 16, caps=True)
        for i in range(12):
            ray = (sin(tau*i/12), 0, cos(tau*i/12))
            for a, b in zip(shape[1:], shape[2:]):
                m.branch(ROPE, add(mul(ray, a[1]), (0, a[0], 0)),
                         add(mul(ray, b[1]), (0, b[0], 0)), .018, sides=4)
        binding(m, 0, 0, .623, .26, 2)
        binding(m, 0, 0, .105, .382, 2)
        binding(m, 0, 0, .342, .411, 2)


def line(m, a, b, sag, r, colour=FIBRE):
    p = a
    for j in range(1, 9):
        t = j/8
        q = add(add(a, mul(sub(b, a), t)), (0, -sag*4*t*(1-t), 0))
        m.branch(colour, p, q, r, sides=4)
        p = q


def landing():
    m = Part()
    rand = Random(318)
    for s in (-1, 1):
        m.branch(WOOD, (s*.731, -.094, .49), (s*.731, -.179, -2.705), .122, sides=8, caps=True)
    for j in range(11):
        r = rand.uniform(-.068, .068)
        with m.place((r, .04-.007*j, .32-j*.283), yaw=r*.23):
            m.box(tint(OAK, rand.uniform(.77, 1.21)), (0, 0, 0), (2.26, .113, .267), bevel=.022)
    for s in (-1, 1):
        for z in (.183, -2.34):
            pile(m, s*.996, z, .683+rand.uniform(-.11, .13))
        line(m, (s*.996, .462, .183), (s*.996, .531, -2.34), .216, .028)
    creel(m, (-.516, .084, -.28), .91)
    creel(m, (.479, .071, -.74), .73)
    for i in range(4):
        binding(m, .126, -1.826, .026+i*.029, .289-i*.038, 1)
    return m


def net(m, x, z, height):
    def knot(i, j):
        u, v = i/16, j/9
        return (x+3.2*(u-.5), height-v*1.521-.294*sin(pi*u)*(.72+v*.28),
                z+.161*sin(pi*u)*sin(1.35*pi*v))
    pile(m, x-1.6, z, height+.211, .068)
    pile(m, x+1.6, z, height+.211, .068)
    for j in range(10):
        for i in range(j % 2, 17, 2):
            for direction in (-1, 1):
                if j < 9 and 0 <= i+direction <= 16:
                    m.branch(FIBRE, knot(i, j), knot(i+direction, j+1), .009, sides=3)
            if j in (0, 9) and i < 15:
                m.branch(ROPE, knot(i, j), knot(i+2, j), .022, sides=4)
                p = knot(i, j)
                m.branch(MUD if j else CANE, p, add(p, (0, -.136, 0)), .036, .055, 5)
    for i in (0, 16):
        m.branch(ROPE, knot(i, 0), knot(i, 9), .023, sides=5)


def thatch(m, w, d, rise, seed):
    r = Random(seed)
    # Overlapping layers over the four slopes of a hipped roof.
    for level in range(4):
        t = level*.25
        def rim(v):
            y = rise*v
            a, b = w-v*(w*.69), d-v*(d-.079)
            return [(-a, y, b), (a, y, b), (a, y, -b), (-a, y, -b)]
        lo = rim(t)
        hi = rim(t+.293 if level < 3 else 1.)
        for j in range(4):
            k = (j+1) % 4
            a, b = lo[j], lo[k]
            c, e = hi[j], hi[k]
            for n in range(16):
                f = n/16
                p, q = add(a, mul(sub(b, a), f)), add(a, mul(sub(b, a), f+1/16))
                u, v = add(c, mul(sub(e, c), f)), add(c, mul(sub(e, c), f+1/16))
                p = add(p, (0, -.112, 0))
                q = add(q, (0, -.112, 0))
                mat = tint(('c5a465', 3), r.uniform(.74, 1.28))
                for reverse in (False, True):
                    m.face(mat, [p, q, v, u], shade=(1.04, 1., .58, .52), reverse=reverse)
                if level == 0:
                    end = add(p, (0, -r.uniform(.089, .253), 0))
                    m.face(mat, [p, end, q])
                    m.face(mat, [p, end, q], reverse=True)
    m.branch(OAK, (-w*.39, rise, 0), (w*.39, rise, 0), .155, sides=7, caps=True)
    for s in (-1, 1):
        for z in (-1, 1):
            m.branch(FIBRE, (s*w, -.073, z*d), (s*w*.326, rise+.064, z*.067), .042, sides=5)


def fishery():
    m = Part()
    for j in range(12):
        m.box(tint(OAK, .81+.115*cos(j*1.372)), (0, .549, j*.25-1.37), (4.2, .142, .237))
    for s in (-1, 1):
        z = 1.156*s
        m.branch(WOOD, (-2.38, .441, z), (2.37, .441, z), .129, sides=7, caps=True)
        for t in (-1, 1):
            x = 1.818*t
            pile(m, x, z, 2.986)
            binding(m, x, z, .701, .124)
            m.branch(CANE, (x, .61, z), (x*.657, -.272, z), .069)
            m.branch(CANE, (x, 2.12, z), (x*.647, 2.85, z), .072)
        m.branch(CANE, (-2.234, 2.84, z), (2.234, 2.84, z), .087, caps=True)
        for j in range(3):
            m.branch(CANE, (s*1.86, 1.16+j*.24, -1.19), (s*1.86, 1.16+j*.24, 1.18), .044)
    with m.place((0, 2.99, 0)):
        thatch(m, 2.47, 1.843, 1.374, 341)
    for i in range(4):
        creel(m, (-1.37+i*.793, .622, -.67+.423*sin(1.96*i)), .812+.227*cos(i*3.571))
    net(m, -4.17, -.369, 2.134)
    line(m, (1.847, 2.713, 1.15), (-1.847, 2.713, 1.15), .336, .024)
    for i in range(7):
        x = -.93+i*.267
        y = 2.396+x*x*.102
        m.branch(RED if i % 2 else CANE, (x, y, 1.15), (x, y-.296, 1.15), .041, .073, caps=True)
    return m


def steps():
    m = Part()
    r = Random(305)
    for i in range(5):
        for j in range(6):
            p = ((j-2.5)*1.03, -.046-i*.078, .416-i*.556)
            m.box(tint(MUD, r.uniform(.91, 1.13)), p, (1.021, .169, .578), bevel=.036)
    for side in (-1, 1):
        pile(m, 2.86*side, -.214, 1.27)
        pile(m, 2.86*side, -1.82, .783)
        line(m, (2.86*side, 1.128, -.214), (2.86*side, .67, -1.82), .236, .029)
        for n in range(3):
            stone(m, r, (side*(3.26+r.random()*.489), -.112, .219-n*.683), (.55, .48, .601))
    return m


def parts():
    return dict(RiverSilt=silt(False), RiverShale=silt(True), Kans=grass(),
                RiverSiltFar=silt(False, True), RiverShaleFar=silt(True, True),
                KansFar=grass(True), DriftwoodFar=driftwood(True),
                Driftwood=driftwood(), RippleCrag=shoal(),
                Jetty=landing(), Fishery=fishery(), WaterSteps=steps())
