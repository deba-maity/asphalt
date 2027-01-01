"""Carved coping, a hammered lotus and stone hamsas for the palace pools."""
from math import atan2, cos, pi, sin, tau

from mesh import Part, tint
from metalwork import facets
from palace import BRONZE, CREAM, DARK, FRIEZE, GOLD, ROSE, flower

PEARL = ("f7e5cb", 0)
INLAY = ("145357", 5)
CORAL = ("c24936", 4)
PINK = ("d95064", 5)


def coping(far):
    # Keep the step on the outer 49 cm of the old wall. The fillet and
    # drains turn the corner instead of overlapping at the mitre.
    m = Part()
    for side in range(4):
        with m.place(yaw=side*pi*.5):
            m.box(ROSE, (6.565, .158, 6.565), (.815, .318, .815), bevel=.076)
            m.box(CREAM, (6.565, .341, 6.565), (.82, .093, .82), bevel=.041)
            if not far:
                m.box(BRONZE, (6.565, .264, 6.565), (.829, .03, .829), bevel=.071)
                for x in (-6.565, 6.565):
                    flower(m, (x, .147, 6.982), .127, 8)
            m.box(FRIEZE, (0, .143, 6.951), (12.29, .178, .069), repeat=18)
            m.box(INLAY, (0, .294, 6.732), (12.309, .042, .188))
            if far:
                continue
            for loc in (-.12, .12):
                m.box(GOLD, (0, .308, 6.732+loc), (12.297, .014, .018))
            for j in range(-9, 10):
                with m.place((j*.636, .317, 6.732), yaw=pi*.25):
                    m.box(GOLD, (0, 0, 0), (.118, .011, .118))
                    m.box(ROSE, (0, .006, 0), (.069, .006, .069))
    return m


def petal(m, paint, width, length, slope, low):
    # A bowl-shaped shell with a raised centre vein, a curled tip and a
    # darker reverse, in place of a plane painted on the bowl.
    n = 3 if low else 6
    def point(i, side):
        u = i/n
        w = width*(.028+sin(u*pi)**.763)
        return (side*w, u*slope+.151*u*u+.067*side*side*w,
                .113+length*(1.24*u-.24*u**4)+.036*(1-abs(side))*sin(pi*u))
    for j in range(n):
        for side in (-1, 0):
            quad = [point(j, side), point(j, side+1), point(j+1, side+1), point(j+1, side)]
            for back in (False, True):
                m.face(paint if not back else tint(paint, .79), quad,
                       shade=(.65+.31*j/n, .71+.22*j/n, .84+.15*j/n, .89+.11*j/n), reverse=back)


def lotus(low):
    m = Part()
    # Hide the old finial inside the golden bud. All eight existing
    # streams still depart the original bowl at y=2.34.
    m.profile(BRONZE, 0, 0, [(2.321, .443), (2.467, .34), (2.606, .182)], 14)
    m.profile(GOLD, 0, 0, [(2.587, .19), (2.956, .248), (3.187, .156),
                            (3.401, .029), (3.56, .008)], 16, flutes=.159)
    for j in range(10):
        with m.place((0, 2.351, 0), yaw=tau*j/10):
            petal(m, PINK if j % 2 else CORAL, .198, .724, .197, low)
        with m.place((0, 2.445, 0), yaw=tau*(j+.5)/10):
            petal(m, CREAM, .143, .343, .589, low)
        if not low:
            with m.place(yaw=tau*j/10):
                m.branch(GOLD, (0, .788, .757), (0, 1.577, .586), .024, .015, 5)
                flower(m, (0, 1.163, .71), .133, 8)
    return m


def neck(m, low):
    # Cross-sections in the local normal plane along the S of the neck.
    # Tangents are vertical at the breast and slope forward below the head.
    path = [(.23, .758, .231), (.439, .822, .213), (.613, .992, .148),
            (.653, 1.121, .102), (.582, 1.239, .091), (.42, 1.368, .079),
            (.319, 1.499, .081), (.347, 1.653, .079), (.474, 1.732, .103),
            (.596, 1.751, .118)]
    count = 6 if low else 12
    rings = []
    normals = []
    for k, (z, y, r) in enumerate(path):
        prev, nex = path[max(0, k-1)], path[min(len(path)-1, k+1)]
        tilt = atan2(nex[0]-prev[0], nex[1]-prev[1])
        row, ns = [], []
        for j in range(count):
            theta = tau*j/count
            v = sin(theta), -sin(tilt)*cos(theta), cos(tilt)*cos(theta)
            row.append((v[0]*r, y+v[1]*r, z+v[2]*r))
            ns.append(v)
        rings.append(row)
        normals.append(ns)
    for j in range(len(rings)-1):
        for k in range(count):
            ids = [(j, k-1), (j, k), (j+1, k), (j+1, k-1)]
            m.face(GOLD if j in (2, 7) else PEARL, [rings[a][b] for a, b in ids],
                   normals=[normals[a][b] for a, b in ids])


def plume(m, side, phase, low):
    # Sweep a folded, tapered sheet over the round body. The rachis is
    # raised along the centre of each quill, with a gold outermost flight.
    stride = 3 if low else 7
    def tip(i, edge):
        u = i/stride
        lift = sin(u*pi)
        fan = sin(pi*.71*u)
        r = (.011+.061*lift**.713)*edge
        y = .691+.155*phase+.042*lift+(.126+.273*phase)*u*u+r
        x = .261+.132*fan+.045*phase-.147*u*u-.027*abs(edge)*lift
        z = .207-.314*phase-(.891+.127*phase)*u+.039*edge*lift
        return (side*x, y, z)
    paint = GOLD if phase < .04 else (PEARL if phase < .68 else CREAM)
    for i in range(stride):
        for panel in (-1, 0):
            pts = [tip(i, panel), tip(i+1, panel), tip(i+1, panel+1), tip(i, panel+1)]
            for reverse in (False, True):
                m.face(paint, pts, shade=(.654, .804, .978, .947), reverse=reverse)


def hamsa(low):
    m = Part()
    count = 9 if low else 18
    # The bronze plinth rises from the submerged pavement in the corner
    # left open by the lily clusters, just inside the coping.
    m.profile(ROSE, 0, 0, [(.031, .529), (.251, .497), (.416, .36)], count)
    m.profile(INLAY, 0, 0, [(.22, .523), (.249, .524), (.374, .412)], count, flutes=.04)
    m.profile(GOLD, 0, 0, [(.261, .515), (.286, .495)], count)
    m.profile(GOLD, 0, 0, [(.386, .391), (.495, .508), (.579, .464)], count, caps=True)
    facets(m, (0, .747, -.039), (.347, .292, .61), PEARL, count, count//2)
    neck(m, low)
    facets(m, (0, 1.766, .611), (.132, .124, .193), PEARL, count, count//2)
    m.branch(BRONZE, (0, 1.744, .711), (0, 1.718, .793), .083, .075, 9)
    m.branch(GOLD, (0, 1.726, .778), (0, 1.668, .978), .077, .019, 9, caps=True)
    m.profile(GOLD, 0, .603, [(1.832, .135), (1.862, .149), (1.884, .123)], count)
    if not low:
        m.profile(INLAY, 0, .603, [(1.888, .111), (1.917, .077), (1.936, .026)], 12, caps=True)
    for side in (-1, 1):
        facets(m, (side*.116, 1.789, .679), (.021, .026, .031), DARK, 8, 4)
        facets(m, (side*.248, .822, -.196), (.164, .214, .516), CREAM, count, count//2)
        feathers = 4 if low else 8
        for j in range(feathers):
            plume(m, side, j/(feathers-1), low)
        if not low:
            with m.place((side*.404, .824, -.067), yaw=pi*side*.5):
                flower(m, (0, 0, 0), .122, 9)
    return m


def parts():
    return {key+("Far" if low else ""): make(low)
            for key, make in [("Coping", coping), ("Hamsa", hamsa), ("LotusFinial", lotus)]
            for low in (False, True)}
