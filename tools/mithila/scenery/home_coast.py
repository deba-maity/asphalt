"""Lanka and the mainland seen from Pushpaka.

The five-lane crossing uses the same stone cuts, log beds, bindings and
signal cloth as the section Nala builds. Its course bends through the
three existing observation points. Both shores have real tidal shelves.
"""
from math import atan2, sin, cos, tau
from random import Random

from mesh import Part, tint
from setu import (BRASS, CORD, REED, SIGNALS, SLATE, STONE, WOOD,
                  flagstone, lengthwise_log, pennant)
from flight_earth import MOSS, band, cap, mesh, shade, strata, vertices, woods
from coast import spur, SHALE, GRANITE


def road(x):
    return x, .542+2.99*band(abs(x), 6.731, 14.621), -6.42-3.59*band(abs(x), 0., 16.)


def yaw(x):
    return atan2(.1, road(x+.05)[2]-road(x-.05)[2])


class Course(Part):
    """Bend each slab and timber bed up the slope without tilting the posts.
    The two tightest curves are at the ends, nearest to the viewing lens."""
    def face(self, paint, points, *args, **kwargs):
        start = self.offset*.761
        def bend(p):
            x, y, z = self.transform(p)
            along = (x-start)*sin(self.yaw)+(z-road(start)[2])*cos(self.yaw)
            rise = road(start+along)[1]-road(start)[1]
            return p[0], p[1]+rise/self.scale, p[2]
        super().face(paint, [bend(p) for p in points], *args, **kwargs)


def promenade():
    stone = Course()
    lattice = Course()
    edges = Part()
    # Each course sits on its own shoulder or on a pair of trusses.
    for i in range(-21, 22):
        x = .761*i
        point, bearing = road(x), yaw(x)
        height = point[1]
        stone.offset, lattice.offset = i, i
        with stone.place(point, bearing, .277):
            for lane in range(-2, 3):
                tag = 17*i+7*lane
                if (i+17) % 18 in (0, 1, 2) or tag % 17 == 3:
                    continue
                with stone.place((2.042*lane, 0, 0)):
                    paint = SLATE if tag % 14 == 2 else STONE[(i+lane) % 3]
                    flagstone(stone, paint, tag, 2.031, 2.823, -2.468, chips=False)
        with lattice.place(point, bearing):
            if (i+17) % 18 not in (0, 1, 2):
                lattice.box(('665048', 0), (0, -.337-height*.5, 0),
                            (2.632, height+.397, .868), bevel=.131)
            for side in (-1, 1):
                z = side*.228
                lattice.branch(WOOD, (-1.573, -.196, z), (1.573, -.196, z),
                               .071, .065, 6, caps=True)
                if i % 2 == 1 or (i+17) % 18 in (0, 1, 2):
                    with lattice.place((1.474*side, 0, 0)):
                        lattice.branch(WOOD, (0, -height-.627, 0), (0, .096, 0),
                                       .124, .092, 7, caps=True)
                        lattice.branch(CORD, (0, -.101, 0), (0, .018, 0), .111, sides=7)
                        if height > 1.:
                            lattice.branch(WOOD, (0, -height-.247, .178),
                                           (0, -.21, 1.446), .071, sides=5)
            for lane in range(-2, 3):
                tag = 17*i+7*lane
                if (i+17) % 18 not in (0, 1, 2) and tag % 17 != 3:
                    continue
                paint = REED if tag % 3 == 0 else WOOD
                with lattice.place((.566*lane, 0, 0)):
                    for k in range(-2, 3):
                        lengthwise_log(lattice, tint(paint, 1.+.139*cos(tag*1.39+k)),
                                       k*.111, -.046, -.396, .396, .056, 5, split=True)
                    for side in (-1, 1):
                        lattice.branch(CORD, (-.281, .006, side*.232),
                                       (.281, .006, side*.232), .018, sides=5)
        for side in (-1, 1):
            with edges.place(point, bearing):
                if i % 2 == 1:
                    edges.branch(WOOD, (side*1.472, .036, 0), (side*1.472, .481, 0), .047, sides=6)
                    edges.profile(BRASS, side*1.472, 0, [(.435, .051), (.476, .086), (.561, .039)], 7)
                if (i+side) % 6 == 0:
                    with edges.place((1.47*side, .52, 0), yaw=-tau*.25):
                        edges.branch(WOOD, (0, -.09, 0), (0, .976, 0), .031, .023, 6, caps=True)
                        edges.branch(BRASS, (0, .869, 0), (0, .994, 0), .034, sides=6, caps=True)
                        pennant(edges, SIGNALS[(i//6+side) % 3], .911, .841)
            if i < 21 and i % 2 == 1:
                def rail(q):
                    t = yaw(q)
                    u, v, w = road(q)
                    return u+1.472*side*cos(t), v+.441, w-1.472*side*sin(t)
                a, b = rail(x), rail(x+1.522)
                c = .5*(a[0]+b[0]), .5*(a[1]+b[1])-.114, .5*(a[2]+b[2])
                edges.branch(CORD, a, c, .026, sides=5)
                edges.branch(CORD, c, b, .026, sides=5)
    return stone, lattice, edges


def floor(x, z):
    a = abs(x)
    crest = strata(x, z)
    # One sheltered bay and one open headland. The land behind the old
    # rampart and below the travellers' camp has no offshore gaps.
    if x < 0:
        beach = 20.8+3.86*sin(.226*z+.87)+crest*1.513
        interior = 3.41+.477*crest+6.5*cap(a, z, 37., -19., 12., 10.)
        interior += 3.24*cap(a, z, 42., 9., 14., 9.)
    else:
        beach = 18.8+3.41*sin(.284*z-1.35)+crest*1.39
        interior = 2.314+.509*crest+6.6*cap(a, z, 32., -14., 13., 16., .12)
        interior += 4.7*cap(a, z, 38., 11., 14., 17., .094)
    value = -1.41+(interior+1.41)*band(a-beach, -3.9, 4.)
    # Shelf for buildings and a continuous stepped road at either end.
    court = cap(a, z, 21., -10.36, 11.+.33*crest, 10.67+.471*crest, .627)
    value += (3.479-value)*court
    if x < 0.:
        for px, pz, width, height in ((29., -5., 5.763, 4.121), (34., -19., 7.54, 7.371),
                                      (27., -16., 6.318, 4.67), (35., 2., 8.263, 5.48)):
            value += (height-value)*cap(a, z, px, pz, width, width*.87, .615)
    tail = max(0., (a-35.)*.064)
    value = -1.49+(value+1.49)*band(a, 49.-.63*z*.13, 44.)*band(z, 19.-tail, 11.)*band(z, -36., -28.)
    return value


def trails(x, z):
    u = abs(x)
    path = band(abs(z+10.+.071*max(0., u-16.)**1.73), 1.74, 1.032)
    path *= band(u, 28.62, 21.)
    clearing = cap(u, z, 20., -10., 7.56, 6.89)
    if x < 0.:
        city = cap(u, z, 31., -10., 14., 15., .832)
        clearing = max(city, clearing)
    return path, 1.-.431*clearing


def cliffs():
    rng = Random(7363)
    rock = Part()
    for side in (-1, 1):
        for i in range(57):
            z = rng.uniform(-24., 12.)
            x = 9.161
            while x < 29. and floor(x*side, z) < .538:
                x += .581
            if x > 28. or abs(z+10.) < 2.474:
                continue
            w = rng.uniform(.427, 1.736)
            base = (x+rng.uniform(-2.3, 1.42))*side
            if abs(z-road(base)[2]) < 1.96+1.85*w:
                continue
            spur(rock, rng, (base, -.87, z), (w, w*1.233),
                 w*rng.uniform(1.56, 2.483), GRANITE if i % 2 else SHALE, count=6, top=MOSS)
    return rock


def arrivals():
    m = Part()
    # A course of low kerbstones leads into a copper-roofed western arch.
    # At the other end of the span only the trestles and a survey post remain.
    for direction in (-1, 1):
        for side in (-1, 1):
            for k in range(5):
                with m.place((direction*(16.587+.814*k), 3.503, -10.+1.53*side)):
                    m.box(STONE[k % 3], (0, -.061, 0), (.807, .317, .248), bevel=.031)
            with m.place((-18.48, 3.358, -10.+1.796*side)):
                if direction < 0:
                    m.box(SLATE, (0, 1.527, 0), (1.122, 3.237, .846), bevel=.079)
                    for y, t, w in ((.49, .178, 1.299), (1.973, .073, 1.239),
                                    (2.347, .111, 1.19), (2.833, .246, 1.377)):
                        m.box(BRASS, (0, y, 0), (w, t, w-.223))
                    for s in (-1, 1):
                        m.branch(BRASS, (.546, .296, .341*s), (.546, 2.937, .341*s), .047, sides=5)
                    m.profile(BRASS, 0, 0, [(3.121, .369), (3.386, .652), (4.246, .156),
                              (4.413, .216), (4.736, .04)], 8, phase=tau/16)
            if direction > 0:
                with m.place((18.137, 3.371, -10.+1.871*side)):
                    m.branch(WOOD, (0, 0, 0), (0, 3.317, 0), .096, .054, 7)
                    for k in range(6):
                        m.branch(CORD, (0, .419+k*.426, 0), (0, .546+k*.426, 0), .095-.006*k, sides=6)
                    pennant(m, SIGNALS[(side+1)//2], 3.189, 1.563)
                    m.profile(BRASS, 0, 0, [(3.26, .097), (3.411, .161), (3.684, .033)], 8, caps=True)
    with m.place((-18.48, 6.212, -10.)):
        m.box(SLATE, (0, 0, 0), (1.354, .319, 4.813))
        m.box(BRASS, (0, .179, 0), (1.507, .089, 4.936))
        for side in (-1, 1):
            m.face(('a64629', 2), ((side*.793, .224, 2.446),
                                   (side*.793, .224, -2.446), (0, .951, -2.036), (0, .951, 2.036)))
        m.branch(BRASS, (0, .953, -2.166), (0, .953, 2.166), .093, sides=6, caps=True)
        for edge in (-1, 1):
            for k in range(16):
                def arc(i, r):
                    a = (i-8)*tau/32
                    return edge*.568, -.941+r*.668*cos(a), r*sin(a)
                m.face(BRASS, (arc(k, 1.286), arc(k+1, 1.286),
                               arc(k+1, 1.467), arc(k, 1.467)))
                if edge > 0.:
                    a, b = arc(k, 1.286), arc(k+1, 1.286)
                    m.face(SLATE, (a, b, (-b[0], b[1], b[2]), (-a[0], a[1], a[2])))
                m.face(SLATE, (arc(k, 1.467), arc(k+1, 1.467),
                               (edge*.568, 0, arc(k+1, 1.467)[2]),
                               (edge*.568, 0, arc(k, 1.467)[2])))
    for side in (-1, 1):
        with m.place((20.633+.261*side, 3.491, -10.+3.76*side), .451*side):
            for j in range(3):
                for k in range(4-j):
                    lengthwise_log(m, WOOD, .212*(k-1.5+.5*j), .046+j*.177, -1.31, 1.31, .106, 7)
            for u in (-.646, .646):
                for s in (-1, 1):
                    m.branch(CORD, (s*.44, 0, u), (s*.211, .512, u), .032, sides=5)
                m.branch(CORD, (.211, .512, u), (-.211, .512, u), .032, sides=5)
    return m


def town():
    """Stepped courts, the descending parapet and the road from the gate."""
    m = Part()
    granite = ('73545a', 0)
    copper = ('ce8546', 4)
    inset = ('361f26', 0)
    carving = ('cb7749', 1)
    for x, y, z, yaw_r, w, d in (
            (-21.93, 3.482, -7.318, -.087, 2.261, 1.041),
            (-21.112, 3.484, -12.613, .341, 1.247, 1.247),
            (-27., 4.641, -16., .411, 1.941, 1.941),
            (-29., 4.172, -5., .176, 2.077, 2.077),
            (-34., 7.367, -19., .396, 3.137, 3.137)):
        with m.place((x, y-.016, z), yaw_r):
            m.box(granite, (0, -.941, 0), (2.04*w, 1.873, 2.04*d), bevel=.214)
            for k in range(3):
                m.box(copper if k == 1 else granite, (0, .147*k, 0),
                      (2.137*w-.186*k, .171, 2.137*d-.187*k), bevel=.081)
            for k in range(-1, 2):
                m.box(inset, (.364*w*k, .697, d*.761), (.231, .533, .317))
                m.box(carving, (.364*w*k, .961, d*.787), (.364, .113, .361), repeat=1)
    for i in range(8):
        for j in range(-1, 2):
            m.box(tint(('ae8869', 0), 1.+.087*cos(2.64*i+j)),
                  (-16.353-i*.717, 3.463, -10.+j*.877), (.691, .171, .853), bevel=.026)
    sections = [(-19.22, -11.862, 4.734), (-20.26, -13.813, 5.027),
                (-23.13, -15.456, 5.781), (-26.12, -17.496, 6.638),
                (-30.72, -17.173, 7.823), (-34.71, -19.617, 8.763)]
    for p, q in zip(sections, sections[1:]):
        dx, dz = q[0]-p[0], q[1]-p[1]
        with m.place((p[0], 0, p[1]), atan2(dx, dz)):
            count = 1+int((dx*dx+dz*dz)**.5/.773)
            width = (dx*dx+dz*dz)**.5/count
            for i in range(count):
                h = p[2]+(q[2]-p[2])*(i+.5)/count
                z = (i+.5)*width
                m.box(granite, (0, h-1.834, z), (.517, 3.741, width+.011))
                m.box(carving, (0, h+.047, z), (.569, .174, width+.016), repeat=2)
                m.box(copper, (0, h+.137, z), (.614, .063, width+.017))
                m.box(granite, (0, h+.314, z), (.357, .373, width*.647), bevel=.051)
    return m


def parts():
    stone, lattice, edges = promenade()
    out = {"SetuMasonry": stone, "SetuTrestle": lattice, "SetuLines": edges, "PassageRocks": cliffs()}
    out["PassageGate"] = arrivals()
    out["PassageTown"] = town()
    for side, kind in ((-1, "SetuWest"), (1, "SetuEast")):
        start, end = (-51., -8.) if side < 0 else (8., 51.)
        rows = vertices(start, end, -37., 21., 49, 65, 1366+side, floor, trails)
        def grove(x, z):
            if abs(z+10.) < 3.174 and abs(x) < 25.:
                return .0
            if trails(x, z)[1] < .76:
                return .0
            return .691+.436*cos(x*.533+.317*z)
        stems, fronds = woods(rows, 7319+side, grove, 206)
        sites = [(18., -10., 2.17, 2.94, .713), (21., -12., 3.54, 2.821, .864),
                 (21., -7., 3.364, 2.634, .847)]
        if side < 0:
            sites.extend([(26., -17., 4.748, 4.813, .945), (28., -6., 4.326, 5.136, .846),
                          (34., -1., 6.626, 4.72, .917), (32., -21., 5.115, 6.33, .89)])
        shade(rows, [(side*x, z, w, d, power) for x, z, w, d, power in sites])
        out[kind+"Terrace"] = mesh(rows)
        out[kind+"Groves"] = stems
        out[kind+"Leaves"] = fronds
    return out
