"""Nala's five-lane deck. The local origin of every tile is a footfall.

Stone and slate are seated on rubble, reeds and sal are tied to transverse
bearers. The moving load and the final span use the same mesh. The three
white cuts on slate identify a low stone even after the tide wets it.
"""
from math import cos, sin, tau

from mesh import Part, tint


LANE = 2.042
SPAN = 2.729
STONE = (('897363', 0), ('9b8573', 0), ('a58d7c', 0))
SLATE = ('414955', 0)
WHITE = ('efdbab', 1)
WOOD = ('8a4d2c', 2)
HEART = ('d6a76a', 3)
REED = ('727442', 4)
CORD = ('ddac64', 5)
BRASS = ('cf8937', 6)
RED = ('ae3922', 7)
SIGNALS = (RED, ('459b8b', 7), ('e0a445', 7))
AXES = (-1, 1)


def flagstone(m, paint, seed, w, d, base, *, chips=True):
    # Low chisel marks interrupt the bevel. The outermost lip still fits
    # inside a single cell so a complete stone can drop between neighbours.
    g = seed*1.39
    hx, hz = w*.5, d*.5
    cuts = [.172+.062*sin(i*4.09+g) for i in range(8)]
    outline = [(-hx+cuts[0], hz), (hx-cuts[1], hz),
               (hx, hz-cuts[2]), (hx, -hz+cuts[3]),
               (hx-cuts[4], -hz), (-hx+cuts[5], -hz),
               (-hx, -hz+cuts[6]), (-hx, hz-cuts[7])]
    if chips:
        contour = []
        for k, (x, z) in enumerate(outline):
            contour.append((x, z))
            if k % 2:
                continue
            u, v = outline[k+1]
            notch = .5+.26*sin(3.87*k+g)
            for t in (notch-.135, notch, notch+.071):
                f = .961 if t == notch else 1.
                contour.append(((x+(u-x)*t)*f, (z+(v-z)*t)*f))
        outline = contour
    rows = [
        [(x*.966, base, z*.957) for x, z in outline],
        [(x*.995, -.362+.052*sin(2.1*i+g), z*.994) for i, (x, z) in enumerate(outline)],
        [(x, -.091+.031*sin(2.82*i+g), z) for i, (x, z) in enumerate(outline)],
        [(x*.927, -.007+.01*cos(1.56*i+g), z*.952) for i, (x, z) in enumerate(outline)],
    ]
    if chips:
        rows.insert(1, [(x*.945, -.463+.052*sin(2.1*i+g), z*.945)
                        for i, (x, z) in enumerate(outline)])
    levels = [.38, .58, .71, .947, 1.043] if chips else [.48, .71, .947, 1.02]
    heart = (.19*sin(g), .019, .131*cos(g))
    for i, _ in enumerate(outline):
        j = (i+1) % len(outline)
        for k, (low, high) in enumerate(zip(rows, rows[1:])):
            a, b = levels[k:k+2]
            m.face(paint, (low[i], low[j], high[j], high[i]), shade=(a, a, b, b))
        m.face(paint, (heart, rows[-1][i], rows[-1][j]), shade=(1.097, .968, .968))
        m.face(paint, ((0, base, 0), rows[0][j], rows[0][i]), shade=(.42, .57, .57))


def block(seed, low=False):
    m = Part()
    paint = SLATE if low else STONE[seed]
    flagstone(m, paint, seed, LANE-.022, SPAN-.027, -1.723 if low else -2.318)
    for i in range(11):
        x, z = .692*sin(i*7.451+seed*2.7), .859*cos(i*3.479+seed*2.07)
        r = .066+.037*cos(i*2.37)
        # Shell and mica flakes, partly embedded in the tread.
        m.face(tint(paint, 1.137), [(x-r, .018, z+.051), (x+.06, .022, z),
                                   (x, .019, z-.017), (x-.056, .021, z+.002)])
    if low:
        for dx in (-.24, 0, .24):
            m.box(WHITE, (dx, .026, 0), (.058, .046, .389), bevel=.014)
    return m


def lengthwise_log(m, paint, x, y, start, end, radius, sides=8, *, split=False):
    """A log exposing end grain at both ends and a flattened standing face."""
    def point(i, z):
        a = i*tau/sides
        return x+radius*sin(a), y+radius*min(.87, cos(a)), z

    for i in range(sides):
        a, b = point(i, start), point(i+1, start)
        c, d = point(i+1, end), point(i, end)
        shade = .83+.196*cos(tau*(i+.5)/sides)
        bark = tint(paint, 1.113) if split and i in (0, sides-1) else paint
        m.face(bark, (a, d, c, b), shade=(shade,)*4)
        for left, right in ((a, b), (c, d)):
            # Keep the cut ends flush and sealed when the load swings.
            center = (x, y, left[2])
            m.face(HEART, (center, left, right), shade=(1.16, .731, .731))


def bound(m, paint, a, b, radius, n=6):
    m.branch(paint, a, b, radius, sides=n)


def support(m, x, z, width, r, foot=-2.74):
    m.branch(WOOD, (x-width, -.38, z), (x+width, -.38, z), r, r*1.053, 8, caps=True)
    for s in AXES:
        pos = x+s*(width-.165)
        m.branch(WOOD, (pos, foot, z), (pos, -.394, z), r*1.061, r*.824, 7)
        for y in (-.564, -.631):
            bound(m, CORD, (pos, y, z), (pos, y+.047, z), r*.934, 7)


def logs(reeds):
    m = Part()
    count = 12 if reeds else 7
    radius = .495*LANE/count
    material = REED if reeds else WOOD
    for i in range(count):
        x = (i-(count-1)*.5)*2.*radius
        z = SPAN*.489+.006*sin(i*1.39)
        y = -radius*.862-.008*sin(i*2.131)
        lengthwise_log(m, tint(material, 1.035+.138*cos(i*4.519)), x, y, -z, z, radius,
                       8, split=not reeds)
        if not reeds:
            for s in AXES:
                # Sapwood ring and a darker heart in the end grain.
                start = (x, y, s*(z-.009))
                end = (x, y, s*(z+.005))
                m.branch(tint(HEART, .778), start, end, radius*.677, sides=7, caps=True)
        if reeds:
            for j in range(4):
                joint = z*(.451*j-.679)+.103*sin(i*5.38+j)
                bound(m, tint(HEART, .77), (x, y, joint), (x, y, joint+.03), radius*1.045)
    for s in AXES:
        z = .823*s
        if reeds:
            # Thin culms need a bearer between the mat and the trestle.
            m.box(tint(WOOD, .89), (0, -.198, z), (1.978, .114, .171))
        support(m, 0, z, 1.002, .157)
        for j in range(-1, 2):
            line = z+.058*j
            bound(m, CORD, (-.989, .006, line), (.989, .006, line), .023)
            for edge in AXES:
                x = edge*.989
                bound(m, CORD, (x, .006, line), (x, -.486, line), .023)
                bound(m, CORD, (x, -.486, line), (.782*edge, -.508, line), .022, 4)
        for side in AXES:
            # Double binding at the trestle. Its two tails are tied off
            # down the side, outside the walking surface.
            a = (.754*side, .024, z-.106)
            b = (.932*side, .024, z+.099)
            bound(m, CORD, a, b, .019)
            bound(m, CORD, (a[0], .022, b[2]), (b[0], .022, a[2]), .018)
    return m


def pennant(m, signal, top=1.487, scale=1.):
    # UV.x measures distance from the mast. Only the free edge can move.
    def point(t, v):
        return ((.016+.876*t)*scale, top-scale*(.349-.252*t)*v,
                .062*sin(7.53*t)*scale)

    for i in range(10):
        a, b = i/10, (i+1)/10
        m.face(signal, (point(a, 0), point(a, 1), point(b, 1), point(b, 0)),
               uv=((a, 0), (a, 1), (b, 1), (b, 0)))


def stake(signal):
    m = Part()
    m.profile(WOOD, 0, 0, [(-.4, .063), (1.612, .043)], 8, caps=True)
    for i in range(5):
        y = .314+i*.236
        bound(m, WHITE if i % 2 else (RED[0], 1), (0, y, 0), (0, y+.079, 0), .064, 8)
    for y in (1.054, 1.098, 1.485, 1.531):
        bound(m, CORD, (0, y, 0), (0, y+.037, 0), .068, 8)
    m.profile(BRASS, 0, 0, [(1.547, .071), (1.58, .091), (1.616, .083),
                             (1.664, .041), (1.702, .009)], 8, caps=True)
    pennant(m, signal)
    return m


def brace():
    m = Part()
    for s in AXES:
        z = s*.548
        foot = (0, 0, z)
        m.box(SLATE, (0, .082, z), (1.387, .177, .488), bevel=.082)
        m.branch(WOOD, foot, (0, 3.531, 0), .131, .071, 10, caps=True)
        for hand in AXES:
            m.branch(WOOD, (.477*hand, .094, z), (0, 1.616, 0), .084, .071, 7, caps=True)
            bound(m, BRASS, (.477*hand, .122, z), (.448*hand, .218, z*.95), .113, 8)
        for y in (.26, .34, .42, 1.21, 1.27, 1.33):
            at = z*(1-y/3.531)
            bound(m, CORD, (0, y, at), (0, y+.053, at-.009*s), .147, 9)
    for j in range(4):
        y = 3.033+j*.059
        bound(m, CORD, (0, y, 0), (0, y+.053, 0), .163, 9)
    # The pivot remains in place as the boom rocks and slews.
    m.branch(BRASS, (-.237, 3.367, 0), (.237, 3.367, 0), .129, sides=10, caps=True)
    return m


def boom():
    m = Part()
    m.branch(WOOD, (0, 0, -3.289), (0, 0, 1.936), .097, .172, 10, caps=True)
    for z in (-2.821, 1.344):
        m.branch(HEART, (-.827, 0, z), (.827, 0, z), .081, sides=8, caps=True)
        for side in AXES:
            for x in (.593, .724):
                bound(m, (RED[0], 1), (side*x, 0, z), (side*(x+.038), 0, z), .114, 8)
            bound(m, BRASS, (side*.779, 0, z), (side*.831, 0, z), .094, 8)
            for k in range(-1, 2):
                knot = side*(.681+k*.031)
                bound(m, CORD, (knot-.014, 0, z), (knot+.014, 0, z), .106, 8)
        for j in range(-2, 3):
            at = z+j*.066
            bound(m, CORD, (0, 0, at), (0, 0, at+.056), .129 if z < 0 else .181, 9)
    for side in AXES:
        z, r = (-3.289, .109) if side < 0 else (1.936, .18)
        m.branch(BRASS, (0, 0, z-.061*side), (0, 0, z+.015*side), r, r*.881, 9, caps=True)
    return m


def line():
    m = Part()
    m.branch(CORD, (0, 0, 0), (0, 1, 0), .028, sides=7, caps=True)
    return m


def rail(m, x, start, end):
    start, end = start+.147, end-.147
    for j in range(4):
        z = start+(end-start)*j/3
        bound(m, WOOD, (x, -.421, z), (x, 1.102, z), .086)
        bound(m, CORD, (x, .879, z), (x, .993, z), .102)
        m.branch(BRASS, (x, 1.082, z), (x, 1.253, z), .092, .047, 6, caps=True)
        if j == 3:
            continue
        for k in range(4):
            def rope(t):
                return x, .921-.167*sin(t*tau*.5), z+t*(end-start)/3
            bound(m, CORD, rope(k*.25), rope((k+1)*.25), .031, 4)


def span():
    m = Part()
    # Distant approach. A double spar marks each join, and both ends
    # remain tied off when this is the last section at the landing.
    for j in range(-1, 2):
        for i in range(-2, 3):
            with m.place((i*LANE, 0, j*SPAN)):
                k = (2*i+j*4) % 3
                if (j+i*2) % 5:
                    flagstone(m, STONE[k], k, LANE-.029, SPAN-.033, -2.582, chips=False)
                else:
                    for b in range(7):
                        x = (b-3)*LANE/7
                        lengthwise_log(m, tint(WOOD, 1+.106*(b % 3)), x, -.123,
                                       -SPAN*.491, SPAN*.491, .144, 6)
                    for s in AXES:
                        support(m, 0, .829*s, 1., .154)
                        bound(m, CORD, (-.966, .006, .829*s), (.966, .006, .829*s), .029)
    for s in AXES:
        rail(m, s*4.344, -1.5*SPAN, 1.5*SPAN)
    return m


def parts():
    return {**{f'SetuStone{i}': block(i) for i in range(3)},
            'SetuLow': block(2, True), 'SetuLog': logs(False), 'SetuReed': logs(True),
            **{f'SetuFlag{i}': stake(paint) for i, paint in enumerate(SIGNALS)},
            'SetuBrace': brace(), 'SetuBoom': boom(), 'SetuLine': line(), 'SetuSpan': span()}



def gatefoot():
    """A raised threshold where the ocean gate meets the rocky mainland.

    The wall models are already scaled by 0.841 in Z at sea. Build the
    plinth in world metres and align the tower bases with those sockets.
    """
    from fortress import AGATE, BASALT, FRIEZE, GOLD, PLATE, SLATE, guardian, sconce

    sill = Part()
    sill.box(SLATE, (0, .986, -5.417), (77.8, 4.118, 13.446))
    for side in AXES:
        for j in range(6):
            x = (5.91+6.*j)*side
            sill.box(tint(BASALT, 1-.037*(j % 3)), (x, 1.146, .786), (5.991, 3.789, 1.447))
            sill.box(AGATE, (x, 2.891, 1.3), (5.991, .27, .624))
            sill.box(FRIEZE, (x, 2.83, 1.565), (5.991, .161, .188), repeat=14)
        for station in (5.91, 23.91):
            x, z = station*side, 1.664*.841
            sill.profile(SLATE, x, z, [(-1.664, 2.721), (1.98, 2.473), (2.68, 2.171),
                                      (2.899, 2.184), (3.063, 2.283)], 16, caps=True)
            sill.profile(AGATE, x, z, [(2.591, 2.278), (2.717, 2.327), (2.928, 2.352)], 16)
            sill.profile(PLATE, x, z, [(2.795, 2.396), (2.84, 2.411)], 16)

    stairs = Part()
    rise = (3.104-1.248)*.1
    # End the top landing just inside the doors. The first stone seats
    # against the last complete five-lane row without covering its tread.
    stairs.box(SLATE, (0, .122, 6.032), (5.824, 2.108, 10.032))
    stairs.box(BASALT, (0, 1.148, 9.48), (5.736, .2, 3.14))
    stairs.box(AGATE, (0, 1.951, 2.224), (5.368, 2.306, 2.508))
    for i in range(10):
        h = 1.248+(i+1)*rise
        z = 7.914-.448*i
        stairs.box(tint(BASALT, .997+.056*cos(i*1.471)), (0, (h+.947)*.5, z-.224),
                   (5.231, h-.947, .452))
        stairs.box(AGATE, (0, h-.037, z-.061), (5.226, .079, .165), bevel=.021)
        stairs.box(PLATE, (0, h-.109, z+.014), (5.211, .024, .025))
        for s in AXES:
            stairs.box(SLATE, (s*2.493, (h+1.118)*.5, z-.221), (.487, h-.282, .447))
    for side in AXES:
        x = side*2.493
        for z, ground, size in [(8.221, 1.248, 1.), (3.247, 3.104, .751)]:
            with stairs.place((x, ground, z), scale=size):
                stairs.box(SLATE, (0, .307, 0), (.814, 1.394, .828), bevel=.087)
                stairs.box(AGATE, (0, .948, 0), (.891, .137, .897), bevel=.114)
                stairs.box(GOLD, (0, 1.037, 0), (.814, .039, .826))
                guardian(stairs, (0, .584, .414), .336)
                stairs.profile(PLATE, 0, 0, [(1.04, .358), (1.143, .341), (1.216, .194),
                                             (1.492, .129), (1.633, .273)], 9)
                sconce(stairs, 0., 1.684, 0., .821)
        for dx in (-.139, .139):
            stairs.branch(AGATE, (x+dx, 1.903, 8.175), (x+dx, 3.918, 3.311), .163, sides=8)
        stairs.branch(GOLD, (x, 2.066, 8.221), (x, 4.064, 3.316), .047, sides=7)
        for j in range(6):
            z = 10.812-.473*j
            stairs.box(tint(BASALT, 1.233+.154*sin(j*4.31)), (side*2.604, 1.261, z),
                       (.435, .139, .462), bevel=.032)
    return {"SetuSill": sill, "SetuStair": stairs}
