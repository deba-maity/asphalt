"""The stream, the winged stone and Panchavati in the return flight.

Each of the three marks is tied to the same meandering river. Cut the
cottage frame to the width of the existing gables and earthen plinth so
the roof, the leaf toran and the window bands match the earlier hut.
"""
from math import sin, cos, tau
from random import Random

from ashram import BRICK, CHALK, CLAY, CORD, DARK, FIBRE, LATERITE, WOOD, jar
from coast import spur
from flight_earth import band, cap, mesh, shade, strata, vertices, woods
from mesh import Part, add, mul, sub, tint
from orchard import jatayu_relief
from pampa import basin, ledge, sheet, vines
from rivers import stone, tuft


MOSS = ('537542', 11)
ROCK = ('9c7047', 14)
GREY = ('6c665e', 14)
SILVER = ('e9ddd0', 0)
OCHRE = ('de922d', 0)
PINK = ('f2929f', 8)
LEAF = ('66813e', 8)
FERN = ('588737', 8)
BOWL = ('b07839', 4)
SANDSTONE = ('d8b883', 0)
SLATE = ('675449', 11)
RUBY = ('a03923', 6)
HEIGHT = 1.057


def shoreline(x):
    return -2.416+2.61*cos(.218*x)+.721*sin(.764*x)+.237*sin(1.27*x)


def terrain(x, z):
    s = strata(x, z)
    shore = shoreline(x)
    high = 1.654+.439*s+4.679*band(z, -13.57, -34.72)
    high += 4.179*cap(x, z, 25.41, -21., 10.9, 12., .066)
    high += 5.483*cap(x, z, -25.72, -10.17, 12.174, 17.19, .217)
    high += 3.161*cap(x, z, -3.45, -23., 9.263, 7.837, .092)
    wide = high*band(abs(x), 42., 33.)*band(z, -37.46, -29.31)
    value = -1.446+(wide+1.446)*band(shore-z+1.277*s, -1.814, 4.52)
    value = min(value, -1.271+(wide+1.271)*band(abs(x), 42., 37.)*band(z, -38., -31.))
    # An open-backed lake feeds the meander below Hanuman's rock.
    lake = cap(x, z, -14.88+.61*s, -19.326, 8.407, 8.671, .689)
    creek = band(abs(x+8.38+.686*sin(z*.647)+s), 3.326, 1.241)*band(z, -25., -18.)
    value += (-1.277-value)*max(lake, creek)
    # A narrow channel returns behind the cottage and the two almond trees.
    side = band(abs(x-24.66-2.137*sin(z*.364)-.641*s), 4.536, 1.413)*band(z, -28., -21.)
    value += (-1.377-value)*side
    shoulder = cap(x, z, -15., -11.688, 6.611, 5.462, .641)
    value += (1.794+.414*s-value)*shoulder
    # Flat, separate clearings permit the same doorway, steps and memorial.
    for px, pz, w, d in ((15., -12., 8.936, 8.614), (0., -5., 6.427, 6.371)):
        value += (HEIGHT-value)*cap(x, z, px, pz, w+.216*s, d+.436*s, .719)
    return value


def path(x, z):
    shrine = band(abs(x), 1.97, 1.332)*band(z, -6.37, -3.61)
    lane = band(abs(x-15.+.192*(z+12.)), 1.421, .941)*band(z, -13., -10.118)
    trace = band(abs(z+8.43+2.071*sin(.409*x-.63)), .946, .369)*band(x, -2., .93)*band(x, 16., 13.)
    yard = cap(x, z, 15.2, -12.64, 5.193, 4.337, .519)
    stone = cap(x, z, .027, -5.117, 3.739, 3.147)
    return max(shrine, lane, trace), 1.-.834*max(yard, stone)


def grove(x, z):
    if abs(z+11.781) < 6.191 and abs(x-15.) < 5.241:
        return .0
    if abs(z+5.) < 4.519 and abs(x) < 4.361:
        return .0
    if abs(z+12.) < 6.39 and abs(x+15.) < 5.919:
        return .0
    return .761+.419*cos(.677*x-.719*z)


def cottage():
    """A reed wall, tied bamboo roof and a shaded inner room."""
    m = Part()
    m.box(LATERITE, (0, .057, 0), (5.19, .139, 3.912), bevel=.137)
    m.box(('573526', 0), (0, 1.146, -.731), (5.013, 2.239, 1.917))
    m.box(('9e6832', 3), (0, .183, 1.891), (1.946, .186, .814))
    m.box(FIBRE, (0, .121, 2.461), (1.217, .049, .896))
    for i in range(4):
        half = 2.578 if i % 2 == 0 else 1.912
        d = 1.914 if i % 2 == 0 else 2.58
        with m.place(yaw=i*tau/4):
            for j in range(-19, 20):
                x = j*half/19
                if i == 0 and abs(x) < .914:
                    continue
                col = tint(FIBRE, .866+.141*cos(3.17*j+i))
                m.branch(col, (x, .137, d), (x, 2.366, d), .085, .083, 5)
            for s in (-1, 1):
                width = half-.911 if i == 0 else half
                x = s*(half-width*.5)
                for h in (.422, .536, 1.166, 1.831, 2.226):
                    m.box(DARK if h < 1.9 else WOOD, (x, h, d), (width+.062, .071, .211))
                if i in (1, 3) and s == 1:
                    m.box(DARK, (.385, 1.428, d+.128), (.881, .643, .037))
                    for k in range(7):
                        m.branch(CORD, (.037+.118*k, 1.076, d+.141), (.037+.118*k, 1.776, d+.141), .019)
                for xx in ((s*half, s*(half-width)) if i == 0 else (s*half,)):
                    m.branch(WOOD, (xx, 0., d), (xx, 2.519, d), .119, .081, 7)
    for side in (-1, 1):
        underside = [(0, 3.64, -2.537), (3.316*side, 2.063, -2.537),
                     (3.316*side, 2.063, 2.753), (0, 3.64, 2.753)]
        m.face(DARK, underside)
        m.face(DARK, underside, reverse=True)
        for k in range(25):
            z0, z1 = -2.51+.209*k, -2.245+.209*k
            dz = .051*sin(k*2.31)
            for j in range(6):
                def edge(u, z):
                    x = .548*u
                    return side*x, 3.731-.474*x+.041*sin(1.791*k+u), z
                paint = tint(('c7984b', 0), .77+.123*sin(1.836*k+1.63*j)+.072*j*.33)
                a, b = edge(j, z0), edge(j+1., z0+dz)
                c, d = edge(j+1., z1+dz), edge(j, z1)
                m.face(paint, (a, b, c, d), reverse=side > 0, shade=(.744, 1., 1., .68))
                m.face(DARK, (a, b, c, d), reverse=side < 0)
        for z in (-2.247, -.871, .487, 1.837):
            m.branch(DARK, (0, 3.681, z), (3.298*side, 2.17, z), .059, .084, 7, caps=True)
    for j in range(3):
        y = .209+.046*j
        m.box(CHALK, (0, y, 2.294-j*.047), (1.746, .014, .026))
    m.branch(WOOD, (0, 3.758, -2.697), (0, 3.758, 2.82), .147, sides=9, caps=True)
    for i in range(8):
        z = -2.579+.741*i
        m.branch(CORD, (0, 3.758, z-.046), (0, 3.758, z+.046), .161, sides=7)
    # The open door reveals an inner bench and a woven mat.
    m.box(DARK, (0, .397, .539), (2.137, .106, .456))
    for x in (-.936, .936):
        m.box(WOOD, (x, .264, .527), (.087, .303, .273))
    jar(m, (-.531, .447, .49), 1.273, OCHRE)
    jar(m, (-.214, .447, .549), .731, CLAY)
    m.box(('fac675', 9), (.274, 1.476, .261), (.783, .733, .038))
    for k in range(6):
        m.box(DARK, (-.091+.151*k, 1.463, .294), (.047, .862, .037))
    for i in range(14):
        m.box(CORD if i % 5 == 0 else WOOD, (0, .147, .779+.081*i), (1.51, .028, .081))
    return m


def garland(m, p, size, colour, seed):
    x, y, z = p
    for j in range(6):
        a = j*tau/6+seed*.341
        root = (x, y+.056*size, z)
        tip = (x+.091*size*sin(a), y+size*(.113+.037*cos(3.61*j+seed)), z+.091*size*cos(a))
        mid = add(root, mul(sub(tip, root), .63))
        rim = (.046*size*cos(a), .016*size, -.046*size*sin(a))
        m.face(colour, (root, sub(mid, rim), tip, add(mid, rim)), shade=(.716, .969, 1., .769))
    m.branch(OCHRE, (x, y, z), (x, y+.151*size, z), .033*size, .046*size, 5, caps=True)


def memorial():
    """A stepped bank, clay lamps and petals around the winged stone."""
    m = Part()
    with m.place((0, HEIGHT, -5.)):
        for j in range(3):
            width = 3.467+j*.841
            m.box(tint(SLATE, 1.146-.051*j), (0, -.017-.092*j, .057),
                  (width, .179, 2.614+.734*j), bevel=.264)
        for side in (-1, 1):
            with m.place((side*1.941, 0, 1.529)):
                m.profile(SLATE, 0, 0, [(-.183, .337), (.093, .413), (.162, .346),
                          (.437, .246), (.536, .316)], 10, caps=True)
                m.profile(BOWL, 0, 0, [(.531, .216), (.614, .127), (.79, .326), (.826, .311),
                          (.757, .196)], 10, caps=True)
                m.profile(('ffbd5a', 9), 0, 0, [(.793, .067), (.921, .094), (1.166, .011)], 7)
            for k in range(11):
                x = side*(.167+.149*k)
                z = 1.281+.166*cos(1.661*k)
                garland(m, (x, .084, z), 1.49+.241*sin(k*3.61), SILVER if k % 3 == 1 else OCHRE, k)
        for k in range(5):
            z = 2.331+.628*k
            m.box(tint(SANDSTONE, .794+.093*sin(1.31*k)), (0, -.171, z),
                  (2.466, .421, .583), bevel=.119)
        for i in range(5):
            y = -.073-.187*i
            z = 5.364+.44*i
            m.box(SLATE, (0, y-.247, z), (3.438+.411*i, .579, .441), bevel=.093)
    return m


def promontory():
    out, water = Part(), Part()
    rng = Random(61631)
    # The speaking camera looks towards the old meeting rock from the
    # southeast. The lake is behind it, the narrowed outlet to its east.
    spur(out, rng, (-15., -.533, -12.), (2.112, 2.373), 4.389, ROCK, count=13, top=MOSS, flat=True)
    for k in range(13):
        a = k*tau/13
        x, z = -15.+2.296*sin(a), -12.+2.683*cos(a)
        w = rng.uniform(.941, 1.583)
        h = 2.986+.524*sin(k*3.81)+.31*cos(k*5.63)
        spur(out, rng, (x, -.39, z), (w, w*1.116), h, ROCK if k % 3 else GREY, count=7, top=MOSS)
        if k % 3 == 0:
            vines(out, rng, (x, h-.531, z), h*.541, tau*.5-a)
    for x, z, h, width in [(-17.8, -26.936, 4.561, 1.391), (-12.076, -25.431, 3.234, 1.034)]:
        with out.place((x, 0, z), yaw=tau*.5), water.place((x, 0, z), yaw=tau*.5):
            ledge(out, (0., h, 0.), (width*2.174, h+1.141, 2.266), GREY)
            sheet(water, (.0, h+.136, .294), (-.211, -.117, -2.611), width, width*1.623, .721)
            basin(water, (.0, .089, -2.471), (width*2.341, 1.596), "pool")
            basin(water, (.0, -.127, -2.719), (width*1.727, 1.27), "mist")
            for side in (-1, 1):
                spur(out, rng, ((width*.83+.613)*side, -.516, .034), (1.133, 1.771),
                     h+1.073, ROCK, count=8, top=MOSS)
                vines(out, rng, (width*side*.851, h+.041, 0.), h*.461, 0.)
    for i in range(52):
        a, r = i*2.419, .697+.339*sin(i*.936)
        x, z = -15.84+r*5.72*sin(a), -11.927+r*5.231*cos(a)
        if terrain(x, z) < .452 or terrain(x, z) > 2.397:
            continue
        y = terrain(x, z)-.127
        if i % 3:
            tuft(out, rng, (x, y, z), rng.uniform(.501, 1.013), 11)
        else:
            stone(out, rng, (x, y, z), (r*.663, r*.733, r*.951), 7)
    return out, water


def lake():
    ledges, plants = Part(), Part()
    rng = Random(26845)
    # A low, receding sequence of ledges leaves a winding passage of
    # water between the tree on the rock and the forest above the falls.
    for i in range(38):
        a = tau*i/38
        x, z = -15.114+7.217*sin(a), -19.317+6.237*cos(a)
        if z > -15.174 or abs(x+17.8) < 1.37 and z < -21. or abs(x+12.) < 1.51 and z < -19.:
            continue
        r = rng.uniform(.811, 1.741)
        h = rng.uniform(1.311, 3.618)
        spur(ledges, rng, (x, -.866, z), (r*1.197, r), h+.673, ROCK if i % 2 else GREY,
             count=8, top=MOSS)
        tuft(plants, rng, (x, h-.357, z), r*.837, 9)
        if i % 2 == 0:
            vines(plants, rng, (x, h-.197, z+.497), h*.761, 2.617)
    for i in range(56):
        a = i*2.41
        r = 2.861+.346*sin(i*3.41)
        x, z = -15.+r*sin(a), -12.+r*cos(a)
        # The meeting rock is the one near target. Small ferns and
        # flowering roots nestle in the seam below the last shelf.
        y = 1.963+.344*cos(i*2.796)
        stone(ledges, rng, (x, y-.276, z), (.621, .814, .764), 7)
        if i % 2:
            tuft(plants, rng, (x, y+.174, z), .914, 9)
        else:
            garland(plants, (x, y+.374, z), 1.667, PINK if i % 4 == 2 else OCHRE, i)
    for i in range(34):
        a = tau*i/34
        r = 1.531+.187*sin(i*3.711)
        x, z = -15.+r*sin(a), -12.+r*cos(a)
        tuft(plants, rng, (x, 3.616, z), .459+.367*cos(i*1.771), 9)
        if i % 4 == 0:
            garland(plants, (x, 3.821, z), 1.631, SILVER, i)
    for p, z in [(-13.47, -17.619), (-17.7, -20.713), (-10.594, -18.733)]:
        for k in range(14):
            x, v = p+rng.uniform(-1.12, 1.12), z+rng.uniform(-.717, .863)
            if terrain(x, v) > -.199:
                continue
            y = .131+.017*sin(k*4.731)
            plants.profile(LEAF, x, v, [(y-.226, .017), (y-.021, .091), (y, .246)], 8, caps=True)
            if k % 3 == 0:
                garland(plants, (x, y-.023, v), 1.671, PINK, k)
    return ledges, plants


def gully():
    """Folded granite flanking the spring. Follow the actual steep bank
    with each stone instead of wrapping a smooth cylindrical lake wall."""
    m = Part()
    rng = Random(591126)
    for i in range(16):
        z = -21.611+.936*i
        x = -19.217-.341*sin(i*1.914)
        w = 1.064+.359*cos(1.18*i)
        base = min(-.471, terrain(x, z)-1.)
        top = terrain(x-1.613, z)+.531*sin(.701*i)
        h = min(6.77, max(2.331, top-base))*(.533+.467*band(z, -8., -17.))
        spur(m, rng, (x, base, z), (w, 1.284*w), h, GREY if i % 3 == 1 else ROCK,
             count=8, top=MOSS)
        if i % 2:
            vines(m, rng, (x+.371*w, base+h*.986, z), h*.477, -1.871)
        for j in range(2):
            x1, z1 = x+.613+.457*j, z+.437*sin(j*2.331+i)
            y = min(terrain(x1, z1), base+h*.661)
            if y < -.241:
                continue
            spur(m, rng, (x1, -.686, z1), (1.031, 1.217), y+1.041, ROCK,
                 count=7, top=MOSS)
            tuft(m, rng, (x1, y+.216, z1), rng.uniform(.571, 1.124), 12)
    for i in range(27):
        x = -21.761+.544*i
        z = -26.693-.621*cos(.841*i)
        h = terrain(x, z-1.59)
        if h < 1.463:
            continue
        if abs(x+17.8) < 1.617 or abs(x+12.08) < 1.36:
            continue
        base = min(-.089, terrain(x, z)-.436)
        spur(m, rng, (x, base, z), (1.39, 1.611), h-base+.547, ROCK if i % 2 else GREY,
             count=7, top=MOSS)
    # Bed the roots into the top ledge and break up the bare grassy plane.
    for i in range(19):
        a = i*2.47
        x, z = -15.67+.447*sin(a), -12.27+.539*cos(a)
        y = 3.767+.026*sin(i*1.3)
        stone(m, rng, (x, y, z), (.264, .247, .286), 6)
        if i % 2:
            tuft(m, rng, (x, y+.094, z), .329, 7)
    return m


def flowers():
    m = Part()
    rng = Random(276245)
    for j in range(62):
        if j < 36:
            x = 15.+(-1. if j % 2 else 1.)*rng.uniform(1.63, 3.883)
            z = rng.uniform(-10.163, -7.137)
        else:
            a = (j-36)*.211
            x, z = sin(a)*3.119, -5.+cos(a)*2.443
            if abs(x) < 1.641 and z > -5.:
                continue
        y = terrain(x, z)
        colour = (PINK, SILVER, OCHRE, ('e45932', 8))[j % 4]
        size = rng.uniform(.893, 1.624) if j < 36 else rng.uniform(.437, .963)
        m.branch(FERN, (x, y-.319, z), (x, y+.414*size, z), .026, .017, 4)
        for k in range(7):
            with m.place((x, y-.086, z), yaw=2.411*k+.736*j, scale=size):
                tip = (0, .23+.217*cos(j+1.893*k), .486)
                m.face(LEAF if k % 3 else FERN, ((0, 0, 0), (-.116, .183, .231), tip,
                                                (.089, .143, .217)), shade=(.547, .897, 1., .718))
        garland(m, (x, y+.373*size, z), size*1.313, colour, j)
    return m


def household():
    m = Part()
    # Short split-cane fencing leaves the path to the water open.
    for side in (-1, 1):
        last = []
        for k in range(13):
            x, z = 15.+side*(4.373+.071*sin(k*2.811)), -14.661+.621*k
            y = terrain(x, z)
            p = (x, y-.224, z)
            tip = x-.034*side, y+.813+.071*sin(k*1.713), z
            m.branch(tint(WOOD, .913+.123*cos(k*3.119)), p, tip, .047, .039, 6, caps=True)
            row = []
            for i in range(4):
                q = x+.047*side, y+.203+i*.16, z
                if last:
                    m.branch(FIBRE, last[i], q, .029, sides=4)
                m.branch(CORD, (x, q[1]-.043, z), (x, q[1]+.041, z), .053, sides=6)
                row.append(q)
            last = row
    with m.place((15., HEIGHT, -12.), yaw=.273):
        for side in (-1, 1):
            for k in range(3):
                z = 1.977+.319*k
                with m.place((1.733*side, 0, z)):
                    if side > 0:
                        jar(m, (.0, 0., .0), .961+.147*cos(k), CLAY if k == 1 else BRICK)
                    else:
                        m.branch(WOOD, (-.491, .083, 0), (.37, .093, 0), .106, .103, 7, caps=True)
        for i in range(3):
            m.box(tint(CLAY, .837+.093*i), (.0, -.021-.041*i, 2.97+.516*i),
                  (1.937-.117*i, .164, .464), bevel=.053)
        for s in (-1, 1):
            for k in range(7):
                def fold(t):
                    return s*(.891-.334*t), 2.147-.186*t, 1.999+.039*cos(t*12.973)
                def toe(t):
                    return s*(.813-.217*t), .311+.096*t, 1.971+.041*sin(t*18.637)
                a, b = k/7, (k+1)/7
                m.face(RUBY if k < 6 else CORD, (fold(a), toe(a), toe(b), fold(b)), reverse=s > 0)
    return m


def shoreline_detail():
    m = Part()
    rng = Random(6112)
    # Work from both sides of the banks. Reeds break the straight joining
    # line where the water enters the lake and at the foot of the stair.
    for i in range(121):
        x = -32.+.536*i
        if abs(x) < 2.61:
            continue
        z = shoreline(x)
        for j in range(29):
            if terrain(x, z) > .021:
                break
            z -= .231
        if terrain(x, z) < -.079:
            continue
        r = rng.uniform(.37, .963)
        if i % 3 == 1:
            tuft(m, rng, (x, -.176, z), r*1.293, 11)
        else:
            stone(m, rng, (x, -.164, z+.403), (r, .814*r, r*1.113), 6)
            if i % 5 == 0:
                tuft(m, rng, (x+.293, .051, z-.631), r*1.161, 13)
    return m


def parts():
    rows = vertices(-44., 44., -39., 9., 103, 77, 8627, terrain, path)
    stems, canopy = woods(rows, 17193, grove, 357)
    rock, stream = promontory()
    ledges, plants = lake()
    shade(rows, [(-14., -12., 4.66, 4.271, .79), (15.72, -13.49, 6.133, 5.471, .81)])
    return {"MemoryTerrace": mesh(rows), "MemoryGroves": stems, "MemoryLeaves": canopy,
            "JatayuRelief": jatayu_relief(),
            "MemoryHut": cottage(), "MemoryLamps": memorial(),
            "MemoryRock": rock, "MemorySpring": stream, "MemoryShore": shoreline_detail(),
            "MemoryLedge": ledges, "MemoryFern": plants, "MemoryGully": gully(),
            "MemoryFence": household(), "MemoryFlowers": flowers()}
