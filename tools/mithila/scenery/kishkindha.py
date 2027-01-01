"""Kishkindha's receiving court as seen from the returning Pushpaka.

A copper and sandstone landing sits within reach of two suspension walks.
The ceremonial axis stays completely open. Beyond it, bridges run between
the inhabited granite shelves, each with a different round forest hall.
"""
from math import atan2, sin, cos, tau
from random import Random

from mesh import Part, tint
from coast import spur
from flight_earth import band, cap, mesh, shade, strata, vertices, woods
from palace import BRONZE, CREAM, DARK, FRIEZE, GOLD, ROSE, WOOD, flower, urn
from pampa import basin, ledge, sheet, vines
from pushpaka import lamp
from rivers import stone, tuft

SLATE = ('686455', 11)
GRANITE = ('967553', 11)
COPPER = ('a67356', 0)
MOSS = ('547441', 11)
GREEN = ('43745a', 5)
TILE = ('a84f32', 5)
GOLDSTONE = ('d3a453', 0)
IVORY = ('fbebe2', 0)
TEAL = ('287577', 0)
CORD = ('c19156', 3)
LIGHT = ('ffba53', 9)
LEVEL = 1.294
SEATS = ((-21.3, -3.4, 3.461, 4.6), (-16., -23.3, 7.433, 7.26),
         (-2.961, -25.317, 10.246, 7.154), (11.72, -24., 7.93, 5.85),
         (23.97, -13.41, 6.157, 6.816), (22.5, 3.47, 3.964, 6.261))
LINKS = ((0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (-1, 0), (-1, 5))


def point(t, radius, h):
    return radius*sin(t*tau), h, radius*cos(t*tau)


def ring(m, paint, r, width, y, n=96, rise=0.):
    for i in range(n):
        t, u = i/n, (i+1)/n
        m.face(paint, (point(t, r, y), point(t, r+width, y+rise),
                       point(u, r+width, y+rise), point(u, r, y)))


def landing():
    court, lamps = Part(), Part()
    # The landing height (1.294 m) is measured to the top of the paving.
    # A small dogleg on the apron takes Tara all the way to the first step.
    court.profile(ROSE, 0, 0, [(-.86, 7.721), (.818, 7.527), (.929, 7.336)], 56, caps=True)
    court.profile(FRIEZE, 0, 0, [(.866, 7.537), (1.073, 7.482)], 72, repeat=84)
    court.profile(GOLD, 0, 0, [(1.051, 7.546), (1.112, 7.546), (1.161, 7.371)], 72)
    court.profile(COPPER, 0, 0, [(1.093, 7.362), (1.246, 7.272), (1.267, 7.119)], 72, caps=True)
    court.box(ROSE, (0, .338, 7.65), (4.217, 1.734, 2.875), bevel=.145)
    court.box(GOLDSTONE, (0, 1.222, 7.669), (4.118, .137, 2.828), bevel=.093)
    for side in (-1, 1):
        for r in (1.401, 1.79):
            court.box(GOLD, (r*side, LEVEL-.021, 7.817), (.049, .061, 2.359))
    for k in range(5):
        court.box(COPPER, (0, LEVEL-.178-.107*k, 9.17+.294*k), (3.836, .183, .419), bevel=.059)
        court.box(CREAM, (0, LEVEL-.097-.107*k, 9.17+.294*k), (3.863, .044, .442))
    for j in range(12):
        n = 12*(1+j//2)
        s = .565
        radius = .363+j*s
        paint = (TEAL, GREEN, CREAM, GOLDSTONE, GOLDSTONE, GOLDSTONE,
                 GOLDSTONE, GOLDSTONE, GOLDSTONE, CREAM, TEAL, GOLDSTONE)[j]
        for k in range(n):
            def tile(i, r):
                return point((i+.423*(j % 2))/n, r, LEVEL)
            court.face(tint(paint, .97+.064*sin(2.811*k+1.347*j)),
                       (tile(k+.012, radius), tile(k+.012, radius+s-.012),
                        tile(k+.988, radius+s-.012), tile(k+.988, radius)))
    court.profile(GOLD, 0, 0, [(1.257, .397), (LEVEL+.004, .372)], 24, caps=True)
    ring(court, BRONZE, 7.111, .157, LEVEL, rise=-.06)
    for r in (1.439, 2.061, 2.194, 4.663, 4.848, 5.366, 5.442, 5.982, 6.576, 7.023):
        ring(court, GOLD if r < 4.7 else BRONZE, r, .046, LEVEL+.016)
    # Petals and narrow gold cusps surround the centre. The outer compass
    # points and the white lane at the foot of the stair remain readable
    # after the hull has covered the central medallion.
    for j in range(32):
        with court.place((0, LEVEL+.011, 0), yaw=tau*j/32):
            tip = (0, .014, 4.578 if j % 2 == 0 else 3.716)
            heart = (0, .019, 2.912)
            root = (0, .012, 2.271)
            for side in (-1, 1):
                edge = (.228*side, .007, 3.166)
                edge1 = (.293*side, .001, 3.171)
                court.face(CREAM if side > 0 else IVORY, (heart, edge, tip))
                court.face(ROSE if j % 4 == 0 else GOLD, (root, edge, heart))
                court.face(BRONZE, (edge, edge1, tip))
                court.face(BRONZE, (root, edge1, edge))
            court.face(TEAL, ((0, .007, 4.938), (.173, .014, 5.078),
                             (0, .011, 5.313), (-.173, .014, 5.078)))
    for j in range(48):
        with court.place((0, LEVEL+.013, 0), yaw=tau*j/48):
            court.face(GOLD, ((0, 0, 6.034), (.216, 0, 6.281),
                             (0, 0, 6.513), (-.216, 0, 6.281)))
            court.face(ROSE, ((0, .006, 6.144), (.116, .006, 6.281),
                             (0, .006, 6.398), (-.116, .006, 6.281)))
    for j in range(24):
        if j % 6 in (0, 1, 5):
            continue
        with lamps.place(point(j/24, 7.411, 1.104), yaw=tau*j/24):
            lamps.profile(COPPER, 0, 0, [(-.21, .281), (.237, .187), (.431, .136)], 8)
            lamps.profile(GOLD, 0, 0, [(.123, .261), (.193, .241)], 8)
            lamp(lamps, (0, .457, 0), .875)
            if j % 6 != 4:
                angle = tau/24.
                last = (0, .303, 0)
                for k in range(1, 7):
                    a = angle*k/6
                    nxt = (7.411*sin(a), .303-.137*sin(tau*k/12), 7.411*(cos(a)-1.))
                    lamps.branch(BRONZE, last, nxt, .033, sides=5)
                    lamps.branch(GOLD, nxt, (nxt[0], nxt[1]-.084, nxt[2]), .047, .066, 6)
                    last = nxt
    return court, lamps


def floor(x, z):
    s = strata(x, z)
    # One continuous landing, split by a pool on the valley side.
    center = cap(x, z, 0., 1.17, 13.33+s, 13.971+.613*s, .652)
    height = (-1.37+(2.318+.074*s)*center)
    d = abs(x)+s*1.31
    hill = band(d, 14.7, 26.)*band(d, 42., 34.)*band(z, 25., 12.)*band(z, -38., -29.)
    h = 3.981+1.813*s+2.716*sin(z*.268+.611*x)
    height = max(height, -1.32+hill*(1.32+h))
    backs = band(z, -14.39+.733*s, -26.)*band(z, -41., -34.36)*band(d, 36.1, 24.91)
    h = 6.83+1.924*s+1.211*sin(x*.361-z*.527)
    height = max(height, -1.43+backs*(1.43+h))
    for u, v, y, r in SEATS:
        height += (y-height)*cap(x, z, u, v, r+.311*s, r+.432*s, .641)
    # The stone walk attaches to the two low shelves.
    for sign in (-1, 1):
        height += (.717-height)*cap(x, z, sign*8.776, 0, 3., 3.097, .734)
    # Cut a channel through each shoulder. Otherwise the approach planks
    # can vanish into the hillside where the suspension curve meets stone.
    under = clearance(x, z, 1.593)
    return min(height, under-.349)


def paths(x, z):
    stone = band(abs(x), 2.31, 1.756)*band(z, 13.17, 9.46)
    road = band(abs(z), 1.394, 1.063)*band(abs(x), 10.57, 9.45)
    shadow = band(x*x+z*z, 77., 53.)
    for px, pz, y, r in SEATS:
        shadow = max(shadow, cap(x, z, px, pz, r*.961, r*.946))
    return max(stone, road), 1.-.879*shadow


def position(key):
    x, z, h, r = SEATS[key]
    return x, h, z


def track(source, dest):
    start = position(source) if source >= 0 else ((-7.176 if dest == 0 else 7.176), LEVEL, 0)
    x, y, z = start
    tx, ty, tz = position(dest)
    length = ((tx-x)**2+(tz-z)**2)**.5
    gap = .071 if source < 0 else 2.117
    extent = length-gap-2.12
    return start, (tx-x)/length, (tz-z)/length, gap, extent, ty-y


ROUTES = [track(i, j) for i, j in LINKS]


def level(t, span, climb, shore):
    fall = (.037 if shore else .063)*span*(4.*t*(1.-t))
    return climb*t-fall+.085


def clearance(x, z, radius):
    high = 100.
    for i, ((u, y, v), dx, dz, gap, span, climb) in enumerate(ROUTES):
        if abs((x-u)*dz-(z-v)*dx) > radius:
            continue
        distance = (x-u)*dx+(z-v)*dz-gap
        if -.193 <= distance <= span+.193:
            high = min(high, y+level(distance/span, span, climb, LINKS[i][0] < 0))
    return high


def grounds():
    rows = vertices(-43., 43., -42., 26., 99, 81, 7616, floor, paths)
    def cover(x, z):
        if abs(x) < 18.8 and -17.9 < z < 22.:
            return .0
        if paths(x, z)[1] < .413 or clearance(x, z, 2.173) < 81.:
            return .0
        return .793+.41*sin(x*.649-z*.433)
    trunks, leaves = woods(rows, 1966, cover, 332)
    shade(rows, [(x, z, r, r, .683) for x, z, y, r in SEATS])
    return mesh(rows), trunks, leaves


def tor(m, rng, x, z, w, d, h):
    """An exposed granite buttress. The upper face steps back at each
    ledge, and the base continues below the water rather than clipping
    against the steep outer bank."""
    offset = rng.uniform(.0, tau)
    axes = []
    for k in range(9):
        a = tau*k/9+offset
        r = 1.+.169*sin(a*2+.871*offset)+.114*cos(a*4+1.126*offset)
        axes.append((r*sin(a), r*cos(a)))
    row = []
    for i, (y, size, light) in enumerate((
            (-.231, 1.326, .437), (.121, 1.213, .614), (.176, 1.02, .936),
            (.361, .921, .683), (.437, 1.003, .796), (.611, .867, .927),
            (.647, .663, 1.), (.816, .627, .731), (.971, .549, .897), (1., .373, 1.))):
        ring = []
        for j, (u, v) in enumerate(axes):
            drift = (.041*u-.026*v)*h
            a = x+w*(u*size+.146*(y-.41)+.051*sin(1.861*j+2.73*i))
            b = z+d*(v*size+.16*u*y-.11*y+.063*sin(1.239*i+j))
            level_y = y*h+drift+.032*h*sin(3.71*j+1.74*i)
            ring.append((a, level_y, b))
        if row:
            for j in range(9):
                k = (j+1) % 9
                paint = MOSS if i == 9 or i == 6 and j % 3 == 0 else SLATE if i in (1, 3, 7) else GRANITE
                m.face(paint, (row[j], row[k], ring[k], ring[j]), shade=(.766, .746, light, light))
        row = ring
    for j in range(9):
        m.face(MOSS, ((x, h*1.08, z), row[j], row[(j+1) % 9]), shade=(1., .816, .911))


def rocks():
    out, fern = Part(), Part()
    rng = Random(21971)
    for x, z, h, broad in SEATS:
        for j in range(11):
            a = j*tau/11
            r = rng.uniform(1.17, 2.427)
            u, v = x+.641*broad*sin(a), z+.674*broad*cos(a)
            if clearance(u, v, 1.344+1.361*r) < 81.:
                continue
            if abs(u+9.34) < 2.16 or abs(u-5.931) < 1.814:
                continue
            rise = h*rng.uniform(.817, .984)
            tor(out, rng, u, v, r, r*1.21, rise)
            vines(fern, rng, (u+.086*r, .976*rise, v+.381*r), .274*rise, 3.14-a*.31)
    # Stagger small granite ledges right down to the water. A strip of
    # plants grows between the high, bare wall and the reflective pool.
    for j in range(37):
        x = -18.+j
        if abs(x+9.34) < 2.937 or abs(x-5.931) < 2.713:
            continue
        z = -17.92+.921*cos(j*1.769)
        rise = 1.437+2.71*max(.0, cos(j*1.923))+.696*rng.random()
        tor(out, rng, x, z, 1.424, 1.973, rise)
        if j % 2 == 0:
            vines(fern, rng, (x, rise*.964, z+.848), rise*.488, 2.769)
            tuft(fern, rng, (x, rise*.987, z), 1.276, 14)
        for side in (-1, 1):
            stone(out, rng, (x+.57*side, -.113, z+2.127+.734*side), (1.136, 1.034, .837), 7)
    for k in range(39):
        u = 8.317+.481*sin(k*3.54)
        a = k*tau/39
        x, z = u*sin(a), u*cos(a)
        if abs(x) < 2.61 or abs(z) < 1.942:
            continue
        r = rng.uniform(.573, 1.439)
        spur(out, rng, (x, -.676, z), (r, r*.845), rng.uniform(1.01, 1.814), GRANITE,
             count=6, top=MOSS if k % 4 == 0 else SLATE)
    return out, fern


def walks():
    m = Part()
    for (source, dest), (start, dx, dz, gap, extent, climb) in zip(LINKS, ROUTES):
        bearing = atan2(dx, dz)
        count = round(extent/.427)
        yaw = .114 if dest % 2 == 0 else -.127
        def road(t):
            d = gap+t*extent
            arch = (4.*t*(1.-t))
            # Lower landings use a rising timber stair. Over the ravines
            # the suspended walkway sags between two sets of stone pegs.
            return yaw*arch, level(t, extent, climb, source < 0), d
        with m.place(start, bearing):
            last = []
            for i in range(count+1):
                u, h, d = road(i/count)
                if i < count:
                    pl = tint(WOOD, 1.+.212*sin(i*3.61))
                    a, b, c = road((i+.5)/count)
                    m.box(pl, (a, b-.073, c), (1.717, .146, .976*extent/count))
                post = i == count or i % 4 == 0
                row = []
                for side in (-1, 1):
                    anchor = u+side*.824
                    if post:
                        m.branch(WOOD, (anchor, h-.376, d), (anchor, h+.961, d), .067, .047, 6)
                        m.profile(GOLD, anchor, d, [(h+.867, .063), (h+.947, .084), (h+1.093, .023)], 6)
                        if i in (0, count):
                            m.profile(ROSE, anchor, d, [(h-1.35, .327), (h+.156, .233)], 6, caps=True)
                    for k, (paint, r, delta) in enumerate(((BRONZE, .071, -.143), (CORD, .031, .867))):
                        row.append((anchor, h+delta, d))
                        if last:
                            m.branch(paint, last[len(row)-1], row[-1], r, sides=5)
                last = row
    return m


def roof(m, height, r, rise, paint):
    with m.place((0, height, 0)):
        form = [(0., 1.), (.116, 1.037), (.273, .863), (.611, .621), (1., .257)]
        m.profile(DARK, 0, 0, [(-.171, .927*r), (.012, .997*r)], 16, caps=True)
        m.profile(paint, 0, 0, [(y*rise, radius*r) for y, radius in form],
                  32, flutes=.031, repeat=16)
        m.profile(GOLD, 0, 0, [(.076*rise, 1.036*r), (.142*rise, 1.033*r)], 32)
        m.profile(BRONZE, 0, 0, [(.931*rise, .361*r), (rise, .319*r)], 16, caps=True)
        for j in range(16):
            with m.place(yaw=tau*j/16):
                for a, b in zip(form[1:], form[2:]):
                    m.branch(BRONZE, (0, a[0]*rise, a[1]*r),
                             (0, b[0]*rise, b[1]*r), .047, .036, 4)
                if j % 2 == 0:
                    urn(m, 0, .124*rise, r*1.037, .459, True)


def hall(tall):
    m = Part()
    broad = 2.847 if tall else 2.19
    m.profile(ROSE, 0, 0, [(-3.143, broad*.761), (-.381, broad*.877),
              (-.274, broad*1.112), (.126, broad)], 16, caps=True)
    m.profile(FRIEZE, 0, 0, [(-.191, broad*1.094), (.004, broad*1.067)], 16, repeat=24)
    m.profile(GOLD, 0, 0, [(.0, broad*1.067), (.091, broad*1.021)], 16)
    for j in range(12):
        with m.place(point(j/12, broad*.809, 0), j*tau/12):
            m.branch(WOOD, (0, .023, 0), (0, 2.671, 0), .186, .106, 8)
            for y in (.217, 1.863, 2.282):
                m.profile(BRONZE, 0, 0, [(y, .177), (y+.141, .194)], 7)
            m.branch(COPPER, (0, 1.792, 0), (0, 2.641, .876), .097, .112, 5)
            if j % 3 == 0:
                flower(m, (0, 1.289, .178), .349, 7)
            else:
                m.branch(GOLD, (0, .671, .181), (0, 1.423, .181), .047, sides=6)
    m.profile(DARK, 0, 0, [(0, broad*.576), (2.714, broad*.571)], 12, caps=True)
    for j in range(10):
        with m.place(point(j/10, broad*.577, 0), j*tau/10):
            m.box(LIGHT if j % 3 == 0 else WOOD, (0, 1.226, .011), (.494, 1.517, .076))
            m.box(GOLD, (0, 1.962, .061), (.616, .146, .144))
    roof(m, 2.751, broad*1.091, 1.587, TILE if tall else GREEN)
    y = 4.317
    if tall:
        m.profile(COPPER, 0, 0, [(3.524, 1.567), (5.95, 1.414)], 12, caps=True)
        for i in range(10):
            with m.place(point(i/10, 1.477, 0), tau*i/10):
                m.box(LIGHT if i % 2 == 0 else DARK, (0, 5.031, 0), (.413, 1.079, .094))
                m.box(BRONZE, (.37, 5.046, .014), (.116, 1.736, .187))
        roof(m, 5.979, 2.178, 1.671, GREEN)
        y = 7.623
    urn(m, 0, y-.059, 0, 1.037)
    return m


def flowers():
    """Floating lotus beds seen behind Tara as she reaches the steps."""
    m = Part()
    rng = Random(55879)
    for px, pz in [(-12.21, 6.76), (12.39, 8.321), (-8.174, -12.93), (7.916, -12.49)]:
        for k in range(27):
            x, z = px+rng.uniform(-2.4, 2.47), pz+rng.uniform(-1.621, 1.748)
            if floor(x, z) > -.33:
                continue
            y = .147+.067*sin(k*1.89)
            size = rng.uniform(.186, .371)
            leaf = ('478645', 0) if k % 2 == 0 else ('739d49', 0)
            for j in range(8):
                def lip(i):
                    return point(i*.111+1.761*k, size, .027+.017*sin(3.13*i))
                with m.place((x, y, z)):
                    m.face(leaf, ((0, 0, 0), lip(j), lip(j+1)), shade=(.723, 1., 1.))
            m.branch(leaf, (x, -.441, z), (x, y, z), .021, sides=4)
            if k % 3:
                continue
            for i in range(9):
                with m.place((x, y, z), yaw=i*tau/9, scale=size*1.171):
                    tip = (0, .72+.273*cos(i*2.776), .51)
                    for side in (-1, 1):
                        m.face(('fa91aa', 0) if i % 2 else IVORY,
                               ((0, 0, 0), (.231*side, .383, .427), tip),
                               shade=(.714, .946, 1.), reverse=side < 0)
    return m


def springs():
    """Two cataracts enter the pool below the highest forest bridge."""
    lip, water = Part(), Part()
    rng = Random(1531)
    for i, (x, z, h, size) in enumerate([(-9.34, -18.614, 6.617, 1.), (5.931, -19.132, 5.297, .883)]):
        with lip.place((x, 0., z), tau*.5, size), water.place((x, 0., z), tau*.5, size):
            ledge(lip, (0., h, 0.), (4.378, h+.631, 2.476), SLATE)
            for s in (-1, 1):
                spur(lip, rng, (s*2.441, -1., .723), (1.343, 1.831), h+1.611, GRANITE, count=8, top=MOSS)
                for j in range(4):
                    x1 = s*(1.271+.621*j)
                    z1 = -.171-.239*j
                    y1 = h+.089-.151*j
                    vines(lip, rng, (x1, y1, z1), 1.731+1.111*rng.random(), .546*s)
                    tuft(lip, rng, (x1, y1, z1+.167), .697+.386*rng.random(), 9)
                for j in range(6):
                    w = rng.uniform(.437, 1.217)
                    p = s*(2.+rng.uniform(-.41, 1.217)), -.176, -.71-.442*j
                    stone(lip, rng, p, (w*1.097, w*1.74, w*1.416), 7)
                    if j % 2 == 1:
                        tuft(lip, rng, (p[0], w*1.39, p[2]), w*.921, 11)
            sheet(water, (-.173, h+.137, .33), (-.334, -.16, -3.19), 1.766, 2.716, .121+.136*i)
            sheet(water, (.659, h+.118, .224), (1.118, -.122, -2.661), .719, .971, .846-.216*i)
            basin(water, (0., .109, -2.991), (3.136, 1.89), "pool")
            basin(water, (.014, -.091, -3.481), (2.615, 1.883), "mist")
    # Reeds soften the base of the terrace and break up the broad bank.
    for i in range(81):
        angle = i*tau/81
        r = rng.uniform(8.171, 10.741)
        x, z = r*sin(angle), r*cos(angle)
        if abs(x) < 2.436 or abs(z) < 1.613 or floor(x, z) < .167:
            continue
        y = floor(x, z)
        size = rng.uniform(.511, 1.061)
        stone(lip, rng, (x, y-.296, z), (size, size*.758, size*1.176), 6)
        tuft(lip, rng, (x+.131, y-.097, z-.171), size, 13)
    return lip, water


def ridgetown():
    """The same towers are seen on the return flight and from the shore."""
    return {"RidgeHall": hall(True), "RidgePorch": hall(False)}


def parts():
    tiles, lights = landing()
    outcrop, shrubs = rocks()
    slopes, trees, leaves = grounds()
    springside, falls = springs()
    return {"RidgeCourt": tiles, "RidgeLamps": lights, "RidgeWalks": walks(),
            "ValleyRocks": outcrop, "ValleyFerns": shrubs,
            "ValleyLotus": flowers(), "ValleySpouts": springside, "ValleySpray": falls,
            "ValleyTerrace": slopes, "ValleyGroves": trees, "ValleyLeaves": leaves}
