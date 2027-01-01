"""The Ganga and the inland search, from the messenger's eye level.

The bends follow the six existing fishing boat positions. Bathing stairs,
moorings and reed beds occupy the low shelf. The high banks are behind the
entire steering envelope, including a little clearance beyond the wing.
"""
from math import atan2, sin, cos, tau
from random import Random

from flight_earth import band, cap, mesh, shade, stand, strata, vertices, woods
from freshet import Reeds, margins
from mesh import Part, add, tint
from rivers import (CANE, FIBRE, MUD, OAK, RED, ROPE, WOOD, binding, creel,
                    line, rush, stone, tuft)
from shrineriver import quay, shrine, sill

# Longitudinal coordinates, centre of the navigable channel, half-width.
TURNS = ((-46., -14., 8.74), (-28., -1.63, 10.47), (-22., -3.97, 9.613),
         (-14., 3.11, 10.074), (-6., 3.83, 9.647), (.66, -2.611, 8.36),
         (8., -4.591, 9.197), (16., 2.466, 9.783), (24., 3.149, 8.637),
         (32., -2.716, 9.18), (44., 2.17, 8.87))
FOOTS = ((-14.267, 8.191, 2.36, 5.34), (13.49, -8.614, 2.61, 4.331),
         (12.347, 17.953, 2.37, 3.091), (-7.36, -33.33, 5.613, 2.611))
STAIRS = ((-16.121, 8.163, .423, -8.369, 2.101, 2.541),
          (15.641, -8.614, .416, 7.349, -1.744, 2.721),
          (-7.376, -34.317, .341, -.183, -4.419, 2.691))
SITES = ((-26.1, 10.31, 6.931, 7.714, 2.916),
         (24.71, -11.114, 6.613, 7.661, 3.113),
         (-29.18, -15.147, 8.371, 8.524, 4.21),
         (29.697, 14.171, 7.761, 8.681, 3.357),
         (-8.41, -39.34, 8.661, 5.951, 2.927),
         (9.213, -37.83, 8.314, 7.164, 4.128))
FIRE = ((-13., 11., 1.057), (-4., -3., 1.121), (14., -6., 1.326), (4., -18., 1.956))
SANDSTONE = ('ba7340', 0)
CREAM = ('ffdda2', 0)
GILT = ('e4952c', 4)
PINK = ('ad4732', 0)
LOTUS = ('ffcc89', 1)


def channel(z):
    if z < TURNS[0][0]:
        return TURNS[0][1:]
    for (a, x, r), (b, u, w) in zip(TURNS, TURNS[1:]):
        if z < b:
            t = band(z, a, b)
            return x+(u-x)*t, r+(w-r)*t
    return TURNS[-1][1:]


def delta(x, z):
    s = strata(x, z)
    centre, width = channel(z)
    offset = abs(x-centre)-width+.773*s
    flood = -1.12+band(offset, -2.423, 2.374)*(1.676+.173*s)
    d = abs(x)
    hill = band(d, 17.937, 27.176)
    rear = band(z, -30.413, -39.)
    landing = max(hill, rear)
    flood = max(flood, -1.131+1.541*band(z, -31.516, -34.117))
    bluff = 3.916+2.22*sin(.223*z+.133*x)+1.264*s
    bluff += 4.846*cap(x, z, -33., -6., 13.711, 13.07, .186)
    bluff += 6.716*cap(x, z, 34.1, -19., 10.121, 12.81, .217)
    high = flood+(bluff-flood)*landing
    for px, pz, w, h, level in SITES:
        high += (level-high)*cap(x, z, px, pz, w, h, .739)
    for px, pz, w, h in FOOTS:
        high += (.182-high)*cap(x, z, px, pz, w, h, .853)
    # Cut each approach along its own gradient. The upper terrace at the
    # rear would otherwise cover the bottom two thirds of the stairs.
    for px, pz, y, dx, dz, rise in STAIRS:
        if abs(x-px) > abs(dx)+4. or abs(z-pz) > abs(dz)+4.:
            continue
        f = max(.0, min(1., ((x-px)*dx+(z-pz)*dz)/(dx*dx+dz*dz)))
        d2 = (x-px-f*dx)**2+(z-pz-f*dz)**2
        offset = .094+.181*band(f, .917, .644)
        high = min(high, high+(y+rise*f-offset-high)*band(d2, 10., 3.193))
    if -39. < z < -29. and 4. < x < 14.:
        # Ghat faces down river. Its steps rise over the ledge, finishing
        # just below the shrine terrace.
        stairs = .517+.727*(-z-30.261)
        apron = band(abs(x-9.213), 4.6, 2.76)*band(z, -29., -30.)*band(z, -38., -36.)
        high = min(high, high+(stairs-.671-high)*apron)
    rim = band(d, 46., 37.)*band(z, -50., -44.71)*band(z, 46., 34.711)
    return -1.413+(1.413+high)*rim


def path(x, z):
    road = max(band(abs(z-8.163+.251*(x+16.121)), 1.731, .71)*band(x, -12., -15.)*band(x, -30., -26.),
               band(abs(z+8.614+.237*(x-15.641)), 1.436, .613)*band(x, 12., 16.)*band(x, 29., 25.),
               band(abs(x+7.36), 2.131, .747)*band(z, -31.97, -34.71)*band(z, -42., -39.))
    low = band(abs(x), 23., 18.)*band(z, -29., -23.)
    road = max(road, low*band(abs(x+16.721+.637*sin(.361*z)), 1.388, .271),
               low*band(abs(x-16.184+.637*sin(.413*z)), 1.341, .321))
    cover = max(cap(x, z, u, v, w*.843, d*.851) for u, v, w, d, h in SITES)
    return road, 1.-.653*cover


def forests(x, z):
    if abs(x) < 20.763 and z > -33.76:
        return .0
    if abs(x) < 19.412 and z < -32. and z > -39. and abs(x+7.16) < 7.474:
        return .0
    if path(x, z)[1] < .648:
        return .0
    if abs(x-9.21)<5.24 and -39. < z < -30.:
        return .0
    return .847+.361*cos(x*.417+.584*z)


def flats():
    shore, reeds = Part(), Reeds()
    rng = Random(4912)
    for side in (-1, 1):
        for i in range(74):
            z = 31.8-i*.839+rng.uniform(-.11, .31)
            centre, width = channel(z)
            x = centre+side*width
            if any(abs(x-px) < 5.74 and abs(z-pz) < d+1.11 for px, pz, w, d in FOOTS):
                continue
            if abs(z-7.76) < 3.161 and side < 0.:
                continue
            if side > 0. and abs(z+8.471) < 3.:
                continue
            if side > 0. and z < -28.88:
                continue
            u = x+side*rng.uniform(-.971, .781)
            r = rng.uniform(.297, .831)
            if i % 3 == 0 and (sin(.523*z+side) > -.423 or r > .592):
                stone(shore, rng, (u, -.184, z), (1.418*r, r, .913*r), 7)
            elif i % 3 == 1 and cos(.419*z+side) < .611:
                for j in range(2):
                    stone(shore, rng, (u-side*.417*j, -.118, z+.377*j),
                          (r*.707, r*.783, r*.839), 7)
            if i % 4 or rng.random() > .469:
                x1 = x+side*.819
                y = delta(x1, z)
                if y < -.189:
                    continue
                tuft(reeds, rng, (x1, y-.197, z), rng.uniform(.634, 1.106), 11)
                if i % 4 == 1:
                    rush(reeds, (x1-.217*side, y-.149, z+.351), .922*r, .387*i, True)
    return shore, reeds


def hedges(rows, trunks, leaves, seed, limit, allow):
    """Low flowering scrub and thick grass margins. The crown height
    stays below the floor of the manoeuvring space even in a gust."""
    rng = Random(seed)
    starts = [q for row in rows for q in row
              if q[0][1] > .163 and q[1][1] > .561 and q[2][0] < .281 and allow(q[0])]
    rng.shuffle(starts)
    grass = Reeds()
    shade_points = []
    for i, ((x, h, z), n, uv) in enumerate(starts[:limit]):
        lush = .718+.212*cos(1.193*x+.573*z)+.181*sin(1.247*z-.316*x)
        r = min(.559, rng.uniform(.429, .709)*lush)
        stand(trunks, leaves, (x, h-.347*r, z), r, i+seed)
        shade_points.append((x+.316*r, z-.216*r, 2.586*r, 2.356*r, .873))
        if i >= 149:
            continue
        for j in range(2):
            origin = x+rng.uniform(-.357, .387), h-.166, z+rng.uniform(-.37, .271)
            tuft(grass, rng, origin, rng.uniform(.513, .942), 7)
    shade(rows, shade_points)
    return grass


def footbridge(m, x, z, y, dx, dz, rise):
    """Split logs and pegged retaining rails cut into the upper slope."""
    steps = 14
    span = (dx*dx+dz*dz)**.5
    size = span/steps
    with m.place((x, y, z), atan2(dx, dz)):
        for j in range(steps):
            h = rise*(j+.5)/steps
            p = size*(j+.5)
            m.box(tint(OAK, .947+.077*sin(1.891*j)), (0, h-.112, p), (2.138, .213, size+.011))
            if j % 2 == 0:
                for s in (-1, 1):
                    m.branch(WOOD, (.967*s, -.471, p), (.967*s, h+.797, p), .093, .067, 6, caps=True)
                    binding(m, s*.967, p, h+.561, .087)
        for s in (-1, 1):
            m.branch(OAK, (.957*s, .711, .04), (.957*s, rise+.69, span), .059, sides=6)
            m.branch(WOOD, (.719*s, -.136, 0.), (.719*s, rise-.134, span), .119, sides=7)


def landings():
    m = Part()
    for spec in STAIRS:
        footbridge(m, *spec)
    for x, z, yaw in [(-16.433, 5.327, -.686), (14.531, -11.914, .419),
                      (-4.476, -34.194, .917), (11.38, 21.52, 2.133)]:
        h = max(.121, delta(x, z))
        with m.place((x, h, z), yaw):
            for j in range(7):
                m.box(FIBRE if j % 2 else OAK, (0, .131, .241*j), (1.971, .134, .227))
            for u in (-.831, .831):
                for v in (0., 1.419):
                    m.branch(OAK, (u, -1.184, v), (u, .612, v), .097, .077, 7, caps=True)
                    binding(m, u, v, .409, .107)
            creel(m, (.315, .17, .481), .879)
            creel(m, (-.314, .176, .867), .671)
    return m


def ghat():
    """The tower in the distance mesh continues into a stone ghat,
    with two corner lamps and flanking colonnades along the upper tier."""
    m = Part()
    with m.place((9.213, 4.128, -37.83)):
        m.box(PINK, (0, -.851, 0), (7.313, 1.702, 6.228), bevel=.516)
        m.box(LOTUS, (0, .058, 0), (7.431, .226, 6.296), repeat=11)
        m.box(CREAM, (0, .218, 0), (7.574, .121, 6.361), bevel=.361)
        m.box(PINK, (0, .524, 0), (4.823, .497, 4.756), bevel=.473)
        m.box(GILT, (0, .751, 0), (4.901, .134, 4.771), bevel=.326)
        m.box(LOTUS, (0, .993, 0), (4.717, .372, 4.687), repeat=6)
        m.box(CREAM, (0, 1.219, 0), (4.813, .164, 4.814), bevel=.419)
        for j in range(6):
            m.box(SANDSTONE, (0, 1.202-.177*j, 2.398+.161*j), (1.934, .241, .211))
        rng = Random(1344)
        for j in range(18):
            y, z = .171-.218*j, 3.227+.279*j
            for k in range(-2, 3):
                m.box(tint(CREAM, rng.uniform(.84, .983)), (k*.741, y-.14, z),
                      (.736, .279, .309), lower=.403)
            for side in (-1, 1):
                x = side*2.097
                m.box(PINK, (x, .5*(y-4.49), z), (.517, y+4.78, .306))
                m.box(SANDSTONE, (x, y+.216, z), (.614, .147, .279))
                if j % 5 == 1:
                    m.profile(GILT, x, z, [(y+.246,.171), (y+.729,.096), (y+.943,.184),
                                           (y+1.024,.136), (y+1.287,.024)], 7)
            if j % 2 == 0:
                m.box(PINK, (0, y-1.576, z), (3.821, 2.741, .671))
        for side in (-1, 1):
            for i in range(5):
                x, z = side*3.217, .0+1.153*(i-2)
                m.profile(CREAM, x, z, [(.287,.217), (.427,.269), (.611,.169),
                          (1.804,.119), (1.916,.274), (2.169,.274)], 8)
                m.profile(GILT, x, z, [(.84,.144), (.984,.164)], 8)
            m.box(LOTUS,(side*3.217,2.239,0),(1.113,.161,6.201),repeat=2)
            m.box(PINK,(side*3.217,2.399,0),(1.264,.167,6.439),bevel=.114)
            m.box(GILT,(side*3.217,2.521,0),(1.071,.08,6.148),bevel=.116)
    return m


def river():
    rows = vertices(-47., 47., -51., 47., 96, 92, 5410, delta, path)
    trunks, leaves = woods(rows, 6623, forests, 311)
    def border(p):
        x, h, z = p
        return (-30. < z < 32. and abs(x) < 20. and h < .782
                and all(abs(x-u) > w+.361 or abs(z-v) > d+.312 for u, v, w, d in FOOTS))
    grass = hedges(rows, trunks, leaves, 723, 189, border)
    shade(rows, [(x, z, w*.794, d*.804, .693) for x, z, w, d, h in SITES])
    shade(rows, [(x, z, w, d, .621) for x, z, w, d in FOOTS])
    stones, reeds = flats()
    terrain = mesh(rows)
    return {"DeltaTerrace": terrain, "DeltaGroves": trunks, "DeltaLeaves": leaves,
            "DeltaStones": stones, "DeltaReeds": reeds, "DeltaLandings": landings(),
            "DeltaGhat": ghat(), "DeltaBrush": grass, "DeltaWetland": margins(terrain, False),
            "DeltaPorch": shrine(), "DeltaQuays": quay(STAIRS), "DeltaSill": sill()}


# The inland leg follows a smaller river across low paddies. Preserve the
# footprints of all four hearths as well as the approach to the white plume.
HAMLETS = ((-13., 11., 7.07, 5.82, 1.057), (-4., -3., 6.947, 5.85, 1.121),
           (14., -6., 7.43, 6.27, 1.326), (4., -18., 8.613, 7.61, 1.956))
FARMS = ((-21.7, -9.624, 9.643, 5.471, 1.473, -.153),
         (-14.947, -16.64, 9.23, 5.843, 1.874, -.273),
         (-8.962, -24.371, 10.827, 5.741, 2.213, -.236),
         (9.037, 3.164, 10.601, 5.644, 1.089, .13),
         (21.079, 4.764, 10.661, 7.031, 1.283, -.213),
         (-3.916, 16.934, 11.412, 5.884, 1.215, -.416),
         (18.731, -22.94, 9.74, 8.345, 2.619, .084))
BOROUGHS = ((-30.861, 6.34, 10.323, 6.713, 2.439),
            (26.861, -10.271, 8.613, 9.671, 2.783),
            (-16.291, -35.18, 9.26, 7.413, 4.817))


def fork(x):
    return 8.5+1.23*cos(.2*x)+.364*x+1.351*sin(.31*x)


def terrace(x, z, site):
    px, pz, w, d, level, yaw = site
    dx, dz = x-px, z-pz
    if abs(dx) > w or abs(dz) > w:
        return .0
    u, v = dx*cos(yaw)-dz*sin(yaw), dz*cos(yaw)+dx*sin(yaw)
    k = max(abs(u)-.5*w, abs(v)-.5*d)
    return band(k, 2.631, .917)


def field(x, z):
    s = strata(x, z)
    edge = abs(z-fork(x))+.531*s
    river = band(edge, 2.237, 5.782)
    high = -1.27+river*(2.187+.411*s+.221*sin(.413*z))
    rise = max(band(abs(x)+s, 20.256, 42.), band(-z+2.*s, 25., 44.))
    high += rise*(6.571+2.89*sin(.254*z+.089*x)+1.893*s)*band(edge, 5., 11.)
    for site in FARMS:
        high += (site[4]-high)*terrace(x, z, site)
    for a, b, w, d, h in HAMLETS+BOROUGHS:
        high += (h-high)*cap(x, z, a, b, w, d, .79)
    a, b = x+8.344, z-4.78
    if abs(a) < 5.4 and abs(b) < 8.:
        u, v = a*cos(.376)+b*sin(.376), b*cos(.376)-a*sin(.376)
        high += (1.111-high)*band(abs(u), 2.361, 1.267)*band(abs(v), 3.541, 5.397)
    rim = band(abs(x), 49., 42.)*band(z, -54., -46.)*band(z, 44., 33.)
    return -1.471+(1.471+high)*rim


def lane(x, z):
    fork_x = .587*z+.831*sin(.42*z)-.921
    walk = max(band(abs(x+.464*z+6.), 1.676, .329)*band(x, -17., -12.),
               band(abs(x+fork_x+5.), 1.376, .337)*band(z, -22., -19.)*band(z, -3., -5.),
               band(abs(z+3.+.146*(x+4.)+1.034*sin(x*.43)), 1.771, .381)
               *band(x, -10., -4.)*band(x, 23., 14.))
    yards = max(cap(x, z, px, pz, w, d, .21) for px, pz, w, d, h in HAMLETS)
    return max(.83*yards, walk*band(z, 19., 15.)*band(z, -23., -18.)), 1.-.297*yards


def canopy(x, z):
    if (max(terrace(x, z, s) for s in FARMS) > .66 or
        max(cap(x, z, a, b, w, d) for a, b, w, d, h in HAMLETS+BOROUGHS) > .174):
        return .0
    if abs(x+8.344+.394*(z-4.78)) < 2.613 and abs(z-4.78) < 7.517:
        return .0
    # Nothing between the camera and a cooking fire or its drifting smoke.
    if abs(x) < 17. and z > -19.:
        if z < 24. and any(abs(x-px*(36.16-z)/(36.16-pz)) < 2.717
                           and pz-1.61 < z < pz+10.691 for px, pz, h in FIRE):
            return .0
        return .548
    return .87+.34*sin(x*.813-z*.479)


def crossing():
    bridge = Part()
    def arch(u):
        return 1.108+.903*(1.-u*u/(5.741**2))
    with bridge.place((-8.344, .0, 4.78), -.376):
        for i in range(39):
            z = .298*(i-19)
            bridge.box(tint(OAK, .813+.13*cos(2.91*i)), (0, arch(z), z), (2.647, .167, .309))
        for side in (-1, 1):
            x = side*1.19
            for j in range(7):
                z = (j-3)*1.864
                y = arch(z)
                bridge.branch(WOOD, (x, -1.561, z), (x, y+.927, z), .114, .068, 7, caps=True)
                binding(bridge, x, z, y+.628, .093, 2)
                bridge.profile(RED, x, z, [(y+.271, .099), (y+.381, .095)], 7)
                if j == 6:
                    continue
                v = z+1.864
                h = arch(v)
                line(bridge, (x, y+.68, z), (x, h+.68, v), .114, .054)
                bridge.branch(OAK, (x, y-.17, z), (x, h-.17, v), .156, sides=7)
                bridge.branch(CANE, (x, y-.894, z), (x, h-.241, v), .093, sides=6)
                bridge.branch(CANE, (x, y-.241, z), (x, h-.894, v), .093, sides=6)
    return bridge





def borough():
    """A cluster of plastered houses with deep shaded verandas."""
    m = Part()
    for i, (x, z, yaw, s) in enumerate([(-3.419, -.37, .317, .936),
                                       (.19, -1.673, -.084, 1.197),
                                       (3.964, -1.17, -.313, .826),
                                       (2.306, 1.74, -.064, .818)]):
        with m.place((x, .0, z), yaw, s):
            clay = ('c78446', 0) if i%2 else ('e1cd93', 0)
            m.box(SANDSTONE, (0, -.103, 0), (3.361, .639, 3.27), bevel=.049)
            m.box(clay, (0, 1.018, -.193), (2.916, 1.711, 2.284))
            m.box(PINK, (0, .426, -.17), (3.051, .331, 2.344))
            m.box(('3c2921', 3), (0, .961, .99), (.747, 1.421, .157))
            m.box(LOTUS, (0, 1.751, .984), (2.969, .174, .137), repeat=6)
            for side in (-1,1):
                x1 = 1.34*side
                m.branch(OAK, (x1,.216,1.475), (x1,2.071,1.475), .089, sides=6)
                m.box(WOOD, (.893*side,1.184,.964), (.532,.593,.096))
                m.box(OAK, (.893*side,1.506,1.044), (.637,.064,.21))
                m.box(WOOD, (x1*1.093,1.176,.157), (.058,.564,.719))
                m.box(PINK, (x1*1.14,1.53,.161), (.31,.11,.838))
            for k in range(5):
                a, b = k/5, (k+1)/5
                def square(t):
                    w = 1.916-1.073*t
                    d = 1.761-1.677*t
                    y = 1.896+1.374*t
                    return [(-w,y,d), (w,y,d), (w,y,-d), (-w,y,-d)]
                e, f = square(a), square(b)
                ink = ('ba7d3d',3) if i%3 else ('8d472c',0)
                for j in range(4):
                    m.face(ink, [e[j-1], e[j], f[j], f[j-1]], shade=(.694,.713,.947,.931))
                    m.branch(WOOD,e[j],f[j],.047,sides=4)
                    m.branch(OAK,e[j-1],e[j],.043,sides=3)
            m.branch(WOOD,(-.959,3.271,0),(.959,3.271,0),.139,sides=6,caps=True)
    return m


def compound():
    """A low bamboo fence and storage jars just beyond each hearth.
    Leave a broad gap on the side nearest the path."""
    m = Part()
    for i, (x,z,w,d,h) in enumerate(HAMLETS):
        with m.place((x,h,z)):
            for side in (-1,1):
                if i == 0 and side == 1:
                    continue
                count = 11 if i != 3 else 13
                last = None
                for n in range(count):
                    a = (n+1)*2.449/(count+1)
                    u, v = .72*side*w*sin(a), .66*d*cos(a)
                    y = .711+.081*sin(i*1.476+n*1.287)
                    m.branch(OAK,(u,-.31,v),(u,y,v),.076,.053,sides=5,caps=True)
                    if last:
                        for h0 in [.246, .486]:
                            m.branch(CANE,add(last,(.0,h0,.0)),(u,h0,v),.054,sides=4)
                    last = u,.0,v
            for j in range(3):
                u = 1.931+.406*j
                v = .98+.252*cos(3.61*j)
                y = .439+.193*sin(4.761*j)
                if i==0:
                    u, v = -.63*u, 2.14+.551*j
                m.profile(PINK,u,v,[(-.057,.144),(.37*y,.222),(.87*y,.187),
                          (y,.101),(y+.069,.137)],8,caps=True)
                m.profile(CREAM,u,v,[(.437*y,.223),(.59*y,.219)],8)
    return m


def firewood():
    m = Part()
    for i, (x, z, h) in enumerate(FIRE):
        with m.place((x,h,z), i*1.387):
            # The first three cooking courtyards use a ring of clay over
            # stacked logs. The last is a whitewashed masonry fire altar.
            if i == 3:
                m.box(SANDSTONE, (0,.031,0), (2.577,.164,2.577), bevel=.134)
                m.box(CREAM, (0,.161,0), (2.364,.142,2.364), bevel=.161)
                m.box(LOTUS, (0,.239,0), (1.874,.126,1.874), repeat=6)
                for u in (-1,1):
                    for v in (-1,1):
                        m.profile(GILT,.893*u,.893*v,[(.251,.103),(.419,.157),(.561,.116),(.729,.051)],7)
            for n in range(12):
                with m.place(yaw=tau*n/12.):
                    m.box(PINK if i!=3 else CREAM,(0,.181,.677),(.361,.362,.217))
                    if n%2==0:
                        m.branch(WOOD,(.0,.343,.591),(.0,.479,-.541),.097,.128,sides=6,caps=True)
                    m.profile(('ff8a27',12),.0,.374,[(.346,.163),(.611,.12),(.714+.18*sin(13*n),.043)],6,caps=True)
            m.profile(('ffe588',12),.0,.0,[(.449,.398),(.81,.23),(1.067,.036)],8,caps=True)
            if i<3:
                for j in range(3):
                    a=tau*j/3
                    m.branch(OAK,(.933*sin(a),.0,.933*cos(a)),(-.114*sin(a),1.649,-.114*cos(a)),
                             .049,.036,sides=6)
                m.profile(('573832',7),0,0,[(.921,.211),(1.17,.356),(1.219,.283),(1.28,.311)],12,caps=True)
                binding(m,.0,.0,1.301,.093)
    return m


def banks():
    m=Reeds()
    rng=Random(233)
    for i in range(112):
        x=-38.88+i*.699
        if abs(x+8.3)<3.1:
            continue
        for side in (-1,1):
            z=fork(x)+side*(4.+.317*sin(.493*x+side))
            y=field(x,z)
            if y<-.312 or y>1.431:
                continue
            if rng.random()<.36:
                r=rng.uniform(.376,.836)
                stone(m,rng,(x,y-.266,z),(r,r*.71,r*.81),6)
            else:
                tuft(m,rng,(x,y-.122,z),rng.uniform(.574,1.228),8)
    return m


def inland():
    import rice
    rows = vertices(-50.,50.,-56.,46.,93,91,6221,field,lane)
    trunks, leaves = woods(rows,1562,canopy,389)
    shade(rows,[(x,z,w*.67,d*.63,.536) for x,z,w,d,h in HAMLETS+BOROUGHS])
    shade(rows,[(x+.291,z-.41,2.717,2.871,.781) for x,z,h in FIRE])
    shade(rows,[(x+.89,z-.813,3.61,3.34,.861) for x,z in
                [(-15.624,10.213),(-1.494,-4.579),(7.73,-19.18),(-6.861,-4.323),
                 (16.814,-7.261),(.877,-19.826),(13.711,-9.238),(-17.11,11.637),
                 (-8.778,-3.187),(10.183,-5.34),(4.58,-22.483),(-1.427,-17.847)]])
    terrain = mesh(rows)
    return {"InlandTerrace":terrain,"InlandGroves":trunks,"InlandLeaves":leaves,
            "InlandHearths":firewood(),"InlandBridge":crossing(),"InlandShore":banks(),
            "InlandHouses":borough(),"InlandFence":compound(),"InlandWetland":margins(terrain, True),
            **rice.parts(FARMS)}


def parts():
    return {**river(), **inland()}
