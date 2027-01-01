"""Dandaka forest-floor details and cliff faces. Y up, units in metres.

The existing trunks and boulders supply both the positions and the
occlusion clearances. Keep the roots low and the stalks near the centre.
"""
from math import cos, sin, pi, tau
from random import Random
import rootbeds
import figtree
from mesh import Part, add, cross, mul, sub, tint, unit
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

            # Root the leaflets on the actual stem segments. They use the
            # same sway channel so the stalk cannot drift away in the wind.
            nodes = [add((0, h*t+.249*sin(t*pi), 0), mul(ray, reach*t))
                     for t in (0, .296, .573, .787, 1.)]
            def mid(t):
                i = min(int(t*4), 3)
                return add(mul(nodes[i], 1+i-4*t), mul(nodes[i+1], 4*t-i))

            for j in range(4):
                m.branch(('768044', 8), nodes[j], nodes[j+1], .011-.0017*j, .009-.0017*j, 3)
            count = 3 if simple else 7
            for i in range(count):
                t = .12+.79*i/count
                r = (.078+.058*sin(pi*t))*(1.15-t*.64)
                for side in (-1, 1):
                    tip = add(mid(t+.156), add(mul(cross, r*side), (0, -.059, 0)))
                    inner = mid(t)
                    outer = mid(t+.648/count)
                    bend = add(mid(t+.055), mul(cross, r*.61*side))
                    for flip in (False, True):
                        m.face(paint, [inner, outer, tip, bend], shade=(.51, .63, .92, .85), reverse=flip)


def ginger(m, at, size, angle, flowers):
    """Broad arched leaves with a folded midrib and stacked bracts."""
    with m.place(at, angle, size):
        for k in range(7):
            a = 2.39*k
            ray = (sin(a), 0, cos(a))
            side = mul((cos(a), 0, -sin(a)), .106)
            h = .42+.171*sin(1.32*k)
            base = mul(ray, .027)
            mid = add(mul(ray, .167), (0, h, 0))
            fold = add(mid, (0, .059, 0))
            tip = add(mul(ray, .481), (0, h+.161*cos(3.5*k), 0))
            for j in (-1, 1):
                for back in (False, True):
                    m.face(FROND if k%3 else MOSS, [fold, tip, add(mid, mul(side, j)), base],
                           shade=(.933, 1.04, .843-.16*j, .36), reverse=back)
        if flowers:
            stalk = ('789e39', 8)
            m.branch(stalk, (0, 0, 0), (0, .661, 0), .019, .013, 4)
            for k in range(8):
                a = 2.4*k
                foot = (0, .446+.027*k, 0)
                ray = (sin(a), 0, cos(a))
                mid = add(foot, add(mul(ray, .049), (0, .047, 0)))
                side = mul((cos(a), 0, -sin(a)), .039)
                tip = add(foot, add(mul(ray, .071-.006*k), (0, .098, 0)))
                m.face(('df692f' if k<5 else 'f0bf45', 8),
                       [foot, add(mid, side), tip, sub(mid, side)], shade=(.57, .88, 1.19, .96))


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
        ginger(m, (.702, -.033, .312), .786, .471, True)
        ginger(m, (.612, -.014, -.521), .612, .738, False)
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
                m.branch(('61512d', 8), p, end, .018, .008, 4)
                cluster(m, end, side*1.613, .411+.093*sin(2.378*j), MOSS if k%3 else FROND)
                if not simple:
                    cluster(m, p, 2.7*k, .316, FROND)
    if not simple:
        fern(m, (.159, .012, .073), .819, .63)
        ginger(m, (-.515, -.017, .156), .639, 2.17, False)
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
    gradient = rng.uniform(-.183, .214)
    phase = x*3.17+.413*z
    cut = .496+.135*sin(phase)
    bands = [(-.24, 1.17, .38), (cut-.161, 1.04, .79), (cut-.037, .921, .72),
             (cut, .981, .81), (.784, .832, .94), (.978, .529, 1.0)]
    if simple:
        bands = [bands[0], bands[4], bands[5]]
    prev = []
    for j, (t, w, light) in enumerate(bands):
        row = []
        for u, v in outline:
            rel = t+gradient*u+.079*v+.054*sin(6*u+v+phase+t*3)
            width = w+.081*sin(3.5*u-2.7*v+t*5+phase)
            row.append((x+sx*(u*width+lean*t), y+sy*rel, z+sz*(v*width+.11*t*sin(phase))))
        if prev:
            for i in range(count):
                k = (i+1)%count
                pigment = tint(dye, .917+.133*sin(i*3.91))
                m.face(pigment, [prev[i], prev[k], row[k], row[i]], shade=(old, old, light, light))
        prev, old = row, light
    peak = (x+sx*lean, y+sy*1.043, z+sz*.11*sin(phase))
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
        ginger(m, (.686, -.036, .204), .617, 1.968, True)
        for j in range(4):
            tuft(m, rng, (.35*sin(j), .444, .213*cos(j)), .192, 5)
    return m


def scrub(m, rng, at, size, tree):
    """Bent trunks and wind-cut crowns on exposed shoulders of the ridge.
    Use the same fog channel as the rock below, including on the stems.
    """
    with m.place(at, rng.random()*tau, size):
        root = (0, -.18, 0)
        top = (.119, .917, .065) if tree else (0, .154, 0)
        if tree:
            m.branch(('4e4030', 14), root, top, .067, .041, 5)
        for j in range(3 if tree else 2):
            a = 2.38*j
            center = add(top, (.278*sin(a), .083+.233*sin(j*2.88), .313*cos(a)))
            if tree:
                m.branch(('4e4030', 14), (.076, .496, .039), center, .047, .021, 4)
            paint = rng.choice([('6a803e', 14), ('475e36', 14), ('829344', 14)])
            ring = []
            for i in range(6):
                angle = tau*i/6
                radius = rng.uniform(.326, .559)
                ring.append(add(center, (radius*sin(angle), rng.uniform(-.098, .077), radius*cos(angle))))
            high = add(center, (0, .231, 0))
            low = add(center, (0, -.264, 0))
            for i in range(6):
                m.face(paint, [high, ring[i-1], ring[i]], shade=(1.19, .89, .82))
                m.face(paint, [low, ring[i], ring[i-1]], shade=(.38, .84, .82))


def escarpment(steep):
    """One folded hillside facing +Z. Bury each end below the forest floor.
    Adjacent sections can overlap without vertical walls at the joins.
    """
    rng = Random(91464 if steep else 331672)
    m = Part()
    # Fraction of local height, distance toward the valley, stone and
    # exposure. Recesses and pale overhangs follow the same bedding.
    courses = [
        (0, 9.9, SLATE, .54), (.121, 8.87, SLATE, .631), (.183, 7.1, GRASS, .84),
        (.249, 6.81, SLATE, .72), (.274, 7.07, GREY, .67), (.401, 6.35, GREY, .87),
        (.438, 5.03, GRASS, .94), (.54, 4.64, SLATE, .66), (.571, 4.9, SLATE, .61),
        (.661, 4.66, GREY, .89), (.689, 3.33, GRASS, .94), (.798, 2.82, SLATE, .66),
        (.844, 3.09, GREY, .714), (.922, 2.63, GREY, .924), (.966, 1.76, GRASS, .966),
        (1., -.17, GRASS, 1.), (.871, -3.12, GRASS, .829), (.533, -5.3, SLATE, .71),
        (0, -8.31, SLATE, .527)]
    columns = []
    count = 51
    for i in range(count):
        x = (i-(count-1)*.5)*.913+rng.uniform(-.146, .146)
        edge = max(0., cos(x*pi/45.65))**.548
        if steep:
            rise = 17.71+3.86*cos(.231*x+.86)+2.17*cos(.576*x)+1.373*sin(.827*x)
        else:
            rise = 11.239+2.78*cos(.34*x-1.47)+.935*cos(.784*x)+.674*sin(1.38*x)
        height = rise*edge
        cut = 1.367*cos(.351*x+.294)+.663*cos(.753*x)+.612*sin(x*1.841)
        fault = rng.uniform(-.334, .368)
        side = .87*sin(.322*x+.47)
        row = []
        colours = []
        for j, (t, depth, dye, light) in enumerate(courses):
            bend = .926*cos(.667*x+4.13*t)+.536*sin(3.17*x+5.6*t)
            wave = sin(t*pi)*(.948*cos(.467*x)+.623*sin(.792*x-1.817*t))
            flake = .224*sin(2.751*i+.562*j)
            shear = .42*sin(.67*x+.442*j)
            pos = (x+t*side+shear, -1.561+height*t+edge*wave+flake, depth+cut+bend+fault)
            row.append(pos)
            coat = .978+.116*sin(2.16*i+.47*j)+.146*fault
            if j in (5, 9, 13) and bend > .44:
                dye = ('856b53', 14)
            elif j in (6, 10) and fault < .16:
                dye = GREY
            colours.append(tint(dye, coat))
        columns.append((row, colours))
        if height > 5.:
            if i % 3 == 1 or rng.random() < .36:
                scrub(m, rng, row[15], rng.uniform(1.24, 2.97), i%4 != 0)
            if i%5 in (2, 3):
                scrub(m, rng, row[14], rng.uniform(1.56, 2.539), False)
            if i%4 == 1:
                scrub(m, rng, row[10 if i%3 else 6], rng.uniform(1.227, 2.664), False)
            if i%3 == 1:
                # Broken blocks in the colluvium, away from walking routes.
                base = add(row[0], (0, .758, -.739))
                ledge(m, rng, base, (rng.uniform(1.42, 2.31), 1.19+(.189+.085*cos(1.731*i))*height, 1.98),
                      GREY, count=7, lean=.336*sin(i*.48))
                ledge(m, rng, add(base, (1.01, .35, 1.067)), (1.48, 1.66, 1.13),
                      SLATE, count=6, simple=True)
    # Average across a joint in one bed, leave a sharp edge at its lip.
    # This keeps faceted highlights on the overhangs without vertical bars.
    for i, (row, colours) in enumerate(columns):
        left = columns[max(i-1, 0)][0]
        right = columns[min(i+1, count-1)][0]
        normals = []
        for j in range(1, len(courses)):
            across = sub(add(right[j], right[j-1]), add(left[j], left[j-1]))
            n = unit(cross(across, sub(row[j], row[j-1])))
            normals.append(n)
            if i:
                low, light = courses[j-1][3], courses[j][3]
                m.face(colours[j], [left[j-1], row[j-1], row[j], left[j]],
                       normals=[previous[j-1], n, n, previous[j-1]],
                       shade=(low, low*.94, light, light*.98))
        previous = normals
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
    return {"ShyamaCrown": m, "ShyamaWood": figtree.make()}


def parts():
    groups = {'Buttress': buttress, 'Bamboo': bamboo, 'ForestLedge': outcrop}
    result = {name+('Far' if lod else ''): make(lod)
              for name, make in groups.items() for lod in (False, True)}
    result['StoneCrest'] = escarpment(True)
    result['StoneShelf'] = escarpment(False)
    result.update(rootbeds.parts())
    return result
