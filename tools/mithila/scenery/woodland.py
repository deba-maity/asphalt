"""Dandaka forest-floor details and cliff faces. Y up, units in metres.

The existing trunks and boulders supply both the positions and the
occlusion clearances. Keep the roots low and the stalks near the centre.
"""
from math import cos, sin, pi, tau
from random import Random
from mesh import Part, add, mul, sub, tint, unit
from rivers import tuft
from coast import cluster

DARK = ('534130', 3)
BARK = ('837059', 3)
MOSS = ('63713a', 8)
FROND = ('769547', 8)
CANARY = ('adc56a', 8)
STALK = ('747343', 3)
SLATE = ('605d58', 14)
GREY = ('716656', 14)
GRASS = ('637846', 14)


def fern(m, base, size, angle, simple=False):
    """An arched rachis and paired, downturned leaflets."""
    with m.place(base, yaw=angle, scale=size):
        for k in range(6 if not simple else 4):
            a = k*2.4
            ray, cross = (sin(a), 0, cos(a)), (cos(a), 0, -sin(a))
            h = .306+.152*sin(k*3.84)
            reach = .617-.139*cos(k*1.67)
            paint = FROND if k%2 else CANARY

            def mid(t):
                return add((0, h*t+.249*sin(t*pi), 0), mul(ray, reach*t))

            for j in range(2):
                m.branch(STALK, mid(j*.5), mid((j+1)*.5), .012, .006, 3)
            count = 3 if simple else 7
            for i in range(count):
                t = .12+.79*i/count
                r = (.078+.058*sin(pi*t))*(1.15-t*.64)
                for side in (-1, 1):
                    tip = add(mid(t+.154), add(mul(cross, r*side), (0, -.071, 0)))
                    inner = mid(t)
                    outer = mid(t+.749/count)
                    bend = add(mid(t+.14), mul(cross, r*.72*side))
                    for flip in (False, True):
                        m.face(paint, [inner, outer, tip, bend], shade=(.51, .63, .92, .85), reverse=flip)


def buttress(simple=False):
    m = Part()
    for i in range(7):
        a = tau*(i+.17*sin(i*1.92))/7
        size = .924+.207*cos(i*3.17)
        with m.place(yaw=a, scale=size):
            rings = [(.006, .211, .891, .174), (-.032, .531, .526, .153),
                     (.016, .836, .249, .136), (.063, 1.079, .094, .077),
                     (-.019, 1.411, -.026, .036)]
            cross = []
            for x, z, h, width in rings:
                arch = [(x-width*1.46, -.106, z), (x-width*.72, .63*h, z),
                        (x, h, z), (x+width*.85, .42*h, z), (x+width*1.56, -.126, z)]
                if cross:
                    for j in range(4):
                        dye = BARK if j in (1, 2) else DARK
                        m.face(dye, [cross[j], arch[j], arch[j+1], cross[j+1]],
                               shade=(.63, .65, .79, .82) if j<2 else (.79, .76, .56, .49))
                cross = arch
            if simple:
                continue
            m.branch(DARK, (-.021, .183, .405), (-.134, .068, .611), .054, .041, 5)
            m.branch(DARK, (-.13, .068, .605), (-.34, -.032, .781), .041, .018, 5)
    if not simple:
        fern(m, (-.277, .015, .879), .836, 1.67)
        fern(m, (-.876, 0, -.493), .812, 2.26, True)
        rng = Random(336)
        for j in range(5):
            tuft(m, rng, (.961*cos(j*1.4), -.015, 1.083*sin(j*1.4)), .292, 5)
    return m


def bamboo(simple=False):
    m = Part()
    for j in range(6):
        a = tau*j/6
        height = 2.61+.62*sin(1.+a*4.56)
        radius = .026+.017*(j%2)
        with m.place((sin(a)*.266, -.036, cos(a)*.266), yaw=a):
            def node(t):
                return (.058*sin(t*3.2), height*t, .234*t+.367*t*t)

            shade = tint(STALK, .841+.211*sin(j*.715))
            count = 2 if simple else 7
            for k in range(count):
                m.branch(shade, node(k/count), node((k+1)/count), radius, radius, 4 if simple else 6)
                if not simple and k:
                    p = node(k/count)
                    m.branch(('b1aa6f', 3), p, add(p, (0, .031, 0)), radius+.008, radius+.004, 6)
            for k in ([0, 2] if simple else range(4)):
                p = node(1.-k/7)
                side = 1 if (k+j)%2 else -1
                end = add(p, (side*.333, .152, .031))
                m.branch(DARK, p, end, .018, .008, 4)
                cluster(m, end, side*1.613, .411+.093*sin(2.378*j), MOSS if k%3 else FROND)
                if not simple:
                    cluster(m, p, 2.7*k, .316, FROND)
    if not simple:
        fern(m, (.159, .012, .073), .819, .63)
    return m


def ledge(m, rng, p, axes, dye, count=8, simple=False, lean=.18):
    """A tilted outcrop, rounded a little where the bedding breaks."""
    x, y, z = p
    sx, sy, sz = axes
    outline = []
    for i in range(count):
        a = tau*(i+rng.uniform(-.156,.156))/count
        r = rng.uniform(.788, 1.136)
        outline.append((r*sin(a), r*cos(a)))
    gradient = rng.uniform(-.179, .218) * min(1., 6.3/sy)
    bands = [(-.24, 1.2, .38), (.42, .98, .82), (.49, .901, .69),
             (.501, .993, .74), (.823, .889, .91), (1, .69, 1.0)]
    if simple:
        bands = [bands[0], bands[4], bands[5]]
    prev = []
    for j, (t, w, light) in enumerate(bands):
        row = []
        for u, v in outline:
            rel = t+gradient*u+.074*v+.029*sin(6*u+v+t*3)
            row.append((x+sx*(u*w+lean*t), y+sy*rel, z+v*w*sz))
        if prev:
            for i in range(count):
                k = (i+1)%count
                pigment = tint(dye, .917+.133*sin(i*3.91))
                m.face(pigment, [prev[i], prev[k], row[k], row[i]], shade=(old, old, light, light))
        prev, old = row, light
    peak = (x+sx*lean, y+sy*1.056, z)
    for i in range(count):
        m.face(GRASS, [peak, row[i], row[(i+1)%count]], shade=(1.,.77,.82))
    return peak


def outcrop(simple=False):
    m = Part()
    rng = Random(141)
    ledge(m, rng, (0, -.14, 0), (.729, .702, .451), SLATE, 9, simple)
    ledge(m, rng, (-.332, -.06, .259), (.373, .377, .384), GREY, 7, simple)
    ledge(m, rng, (.447, -.06, -.166), (.41, .532, .321), GREY, 8, simple)
    if not simple:
        for j in range(6):
            a = j*2.27
            place = (.67*sin(a), -.071, .522*cos(a))
            ledge(m, rng, place, (.258, .162, .203), GREY, 6, True)
        fern(m, (-.328, .233, .244), .426, .862, True)
        fern(m, (.15, .512, -.044), .487, 2.4, True)
        for j in range(4):
            tuft(m, rng, (.35*sin(j), .444, .213*cos(j)), .192, 5)
    return m


def escarpment(steep):
    """Model space is one short reach of the outer ridge, facing +Z."""
    rng = Random(91464 if steep else 331672)
    m = Part()
    for i in range(11):
        x = (i-5)*3.16
        z = 2.61*cos(i*1.279)
        peak = (.618+.493*sin(i*.42+.216)) if steep else .457+.267*cos(1.68+i*.81)
        h = (13+1.76*sin(i*3.694)+3.37*cos(i*.69))*peak+5.36
        lip = ledge(m, rng, (x, -1., z), (6.39, h, 6.12), GREY if steep else SLATE,
                    count=10, lean=.246 if steep else -.167)
        # A stepped cap and scattered vegetation break up the skyline.
        if i%3 != 1:
            ledge(m, rng, add(lip, (-.153, -1.36, .683)), (3.32, 2.098, 3.39),
                  SLATE, count=7, simple=True, lean=-.25)
            for j in range(5):
                p = add(lip, (1.185*sin(j*2.4), .295, 1.053*cos(j*2.4)))
                ledge(m, rng, p, (1.372, 1.+.532*cos(i+j), 1.067),
                      GRASS, count=5, simple=True, lean=.065)
        for j in range(4):
            q = (x+rng.uniform(-2.31, 2.31), -.82, z+rng.uniform(3.4, 6.2))
            ledge(m, rng, q, (rng.uniform(1.093,2.926), h*rng.uniform(.287,.81), 3.88),
                  rng.choice([SLATE, GREY, ('8a7058', 14)]), count=7, lean=.239)
        for j in range(3):
            p = (x+sin(1.4*i+2.*j), -.29, z+8.43+1.17*cos(i*1.74+j))
            ledge(m, rng, p, (2.66, rng.uniform(1.57,3.114), 2.05), SLATE, count=6, simple=True)
    return m


def banyan():
    """Crown for the existing Shyama hanging roots, including the outer fans.

    Reuse the game tree atlas and its vertex wind so the visible foliage
    and its shadows move together. Root tops span 5.33 to 7.78 metres.
    """
    m = Part()
    rng = Random(3814)
    for j in range(33):
        angle = 2.4*j
        extent = 4.31*(j/32)**.48
        base = (sin(angle)*extent, 8.11-.302*extent+rng.uniform(-.641,.493), cos(angle)*extent)
        for k in range(11):
            a = angle+tau*k/11
            side = (cos(a), 0, -sin(a))
            ray = (sin(a), 0, cos(a))
            t = rng.uniform(-1.81, 1.992)
            normal = unit((sin(a), .782+.397*t, cos(a)))
            tip = add(add(base, mul(ray, rng.uniform(1.211, 2.312))), (0, t, 0))
            half = mul(side, rng.uniform(.731, 1.421))
            dye = (.542+.131*cos(a), .536+.161*t, .699, (34. if k%5==4 else 33.)/255.)
            root = mul(half, .617)
            # The crown shader is double-sided. A narrow stem end and
            # wide leaf end give each spray a different silhouette.
            m.face(dye, [sub(base, root), add(base, root), add(tip, half), sub(tip, half)],
                   uv=[(.019, .981), (.981, .981), (.981, .019), (.019, .019)],
                   normals=[normal]*4, shade=(.56, .56, 1., 1.))
    return {"ShyamaCrown": m}


def parts():
    groups = {'Buttress': buttress, 'Bamboo': bamboo, 'ForestLedge': outcrop}
    result = {name+('Far' if lod else ''): make(lod)
              for name, make in groups.items() for lod in (False, True)}
    result['StoneCrest'] = escarpment(True)
    result['StoneShelf'] = escarpment(False)
    return result
