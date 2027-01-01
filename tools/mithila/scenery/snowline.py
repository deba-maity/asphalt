"""Asymmetric Himalayan divides seen from Hanuman's elevated glacial stage.

The three foreground summits have authored bearings and distinct profiles.
A second, continuous fold of lower ridges encircles the pass. Surface normals,
exposure, local snow retention and sky visibility share the single GLB surface.
"""
from math import cos, floor, pi, sin, tau
from random import Random

from mesh import Part, add, cross, sub, tint, unit


def ease(t):
    t = min(1., max(0., t))
    return t*t*(3.-2.*t)


def sample(x, z, seed):
    """Bilinear value noise in fixed terrain coordinates."""
    i, j = floor(x), floor(z)
    u, v = ease(x-i), ease(z-j)

    def line(row):
        def corner(col):
            n = col*1619+row*31337+seed*1013
            n = (n ^ (n >> 13))*60493
            return ((n*n*19990303+n*1376312589) & 65535)/32767.5-1.
        return (1.-u)*corner(i)+u*corner(i+1)
    return line(j)*(1.-v)+line(j+1)*v


def linear(t, knots):
    for i in range(1, len(knots)):
        b, high = knots[i]
        if t <= b:
            a, low = knots[i-1]
            return low+(high-low)*(t-a)/(b-a)
    return knots[-1][1]


def sheet(m, rows, slot, closed=True):
    """Join at the less distorted diagonal and shade across the shared edge."""
    coordinates, uv, shade, normals, triangles = [], [], [], [], []
    last = []
    for row in rows:
        ids = []
        for point, texel, exposure in row:
            ids.append(len(coordinates))
            coordinates.append(point)
            uv.append(texel)
            shade.append(exposure)
            normals.append((0., 0., 0.))
        if last:
            for i in range(len(ids) if closed else len(ids)-1):
                j = (i+1) % len(ids)
                if len(last) == 1:
                    triangles.append((last[0], ids[j], ids[i]))
                    continue
                a, b, c, d = last[i], last[j], ids[j], ids[i]
                if abs(coordinates[a][1]-coordinates[c][1]) < abs(coordinates[b][1]-coordinates[d][1]):
                    triangles.extend([(a, b, c), (a, c, d)])
                else:
                    triangles.extend([(a, b, d), (b, c, d)])
        last = ids
    for tri in triangles:
        a, b, c = (coordinates[i] for i in tri)
        n = cross(sub(b, a), sub(c, a))
        for i in tri:
            normals[i] = add(normals[i], n)
    normals = [unit(n) for n in normals]
    paint = (1., 1., 1., (16*slot+6)/255.)
    for tri in triangles:
        m.face(paint, [coordinates[i] for i in tri],
               uv=[uv[i] for i in tri], normals=[normals[i] for i in tri],
               shade=[shade[i] for i in tri])


# Each row describes how quickly the crest falls away, followed by the
# spines that divide its cirques. Angles run clockwise from the far valley.
PROFILES = [
    [(0, 1.), (.128, .887), (.184, .872), (.33, .636), (.46, .592),
     (.507, .518), (.64, .361), (.89, .194), (1., 0.)],
    [(0, 1.), (.147, .928), (.267, .86), (.35, .732), (.431, .721),
     (.486, .656), (.53, .65), (.62, .387), (.847, .251), (1., 0.)],
    [(0, 1.), (.157, .847), (.329, .693), (.462, .529), (.649, .441),
     (.77, .272), (.914, .113), (1., 0.)]]
SPINES = [
    [(.353, .39), (1.255, .64), (2.377, .382), (3.362, .47), (4.561, .73), (5.04, .291)],
    [(.067, .528), (1.381, .572), (2.346, .44), (3.052, .531), (3.91, .656), (4.868, .608)],
    [(.549, .579), (1.262, .613), (2.067, .447), (3.771, .39), (4.489, .594), (5.561, .416)]]


def crest(m, centre, width, height, depth, kind):
    # The summit point is not perturbed. The markers are projected from
    # these exact three vertices, including on the mirrored clue sequence.
    tip = add(centre, (0., height, 0.))
    rows = [[(tip, (1., .481), 1.)]]
    count = [88, 92, 80][kind]
    phase = 2.136*kind
    angularity = [1.326, 3.717, 1.714][kind]
    for row in range(1, 32):
        vertices = []
        for i in range(count):
            a = tau*i/count
            # Narrow fans meet at a true ridge. Adjacent samples can slide
            # along each fan, breaking the otherwise perfectly level rings.
            u = (row+.193*sin(27.31*a+row*4.71)*sin(pi*row/31))/31.
            base = a+.079*sin(4.17*u+phase)*sin(2*a+.387)+.017*cos(9*a+6.53*u)
            axis_x, axis_z = sin(base), -cos(base)
            shape = (abs(axis_x)**angularity+abs(axis_z)**angularity)**(-1./angularity)
            ridge = max(1.-abs(2.*sin((base-axis)*.5))/size for axis, size in SPINES[kind])
            ridge = max(-.39, ridge)
            wash = abs(sin(base*8.5+phase+1.07*u))-.5
            trough = abs(sin(base*14.5+.667*phase-2.27*u))-.5
            width_at = width*shape*u*(1.091+.311*ridge+.139*cos(3*a+phase)-.126*wash)
            bend = sin(pi*u)
            x = axis_x*width_at+width*bend*[.136, -.127, .161][kind]
            z = axis_z*width_at*depth+width*bend*[-.143, .029, -.087][kind]
            flake = sample(x*1.237, z*1.031, 977+kind)
            fault = sample(x*.521, z*.477, 3171+kind)
            band = linear(u, PROFILES[kind])
            rise = band+bend*(.213*(ridge-.36)-.079*wash-.067*trough+.052*fault+.033*flake)
            # The four herbal ledges must remain in front of the central
            # face. Lean the face back and extend its western shoulder.
            if kind == 2:
                rise -= .093*bend*ease((axis_z-.166)/.563)
                rise += (.132+.039*fault)*bend*ease((-axis_x-.523)/.46)
                x *= 1.107
            level = min(1.-u*(.217+.147*wash), rise)
            p = add(centre, (x, height*level, z))
            snow = .525-.327*ridge+.189*wash+.217*trough+.183*fault
            light = min(1., .82+.168*ridge-.132*wash+.073*flake)
            vertices.append((p, (level, snow), light))
        rows.append(vertices)
    sheet(m, rows, kind+1)


def three():
    m = Part()
    crest(m, (-20., -9.56, -25.), 13.861, 24.51, .834, 0)
    crest(m, (18.1, -11.55, -30.), 13.861, 29.41, .736, 1)
    crest(m, (-1.4, -8., -18.), 8.53, 15.21, .757, 2)
    return m


# A low notch keeps each target legible against the sky behind it. The
# surrounding higher cols come into view when the traveller turns around.
RIM = [(-pi, 17.), (-2.821, 8.), (-2.619, 24.7), (-2.263, 11.26),
       (-2.18, 14.3), (-1.86, 9.86), (-1.469, 27.413), (-1.352, 18.69),
       (-1.29, 20.4), (-.863, 8.17), (-.731, 13.82), (-.53, 3.13),
       (-.329, 12.711), (-.232, 8.732), (-.191, 9.142), (-.094, .42),
       (.069, 5.473), (.183, 14.274), (.267, 8.474), (.447, 4.33),
       (.634, 12.349), (.781, 10.979), (.976, 21.846), (1.233, 11.154),
       (1.447, 26.381), (1.871, 4.104), (2.101, 15.135), (2.218, 13.936),
       (2.673, 23.391), (2.836, 10.614), (pi, 17.)]


def cirque():
    m = Part()
    rows = []
    count = 380
    # Radius, nominal altitude, contribution of the skyline, relief weight.
    bands = [(24., -21.31, 0., .117), (29., -13.78, 0., .311),
             (31., -11.68, 0., .553), (34., -10.27, .073, .741),
             (35.5, -5.33, .064, .857), (37., -4.59, .07, .986),
             (39., -1.81, .13, 1.105), (42., -6.143, .12, .94),
             (45., -8.5, .064, .866), (48., -4.5, .116, .857),
             (50., -2.869, .231, .73), (52., -1.686, .292, .927),
             (54., -1.251, .351, .874), (56., -2., .32, .923),
             (58., -2.7, .431, .931), (60., -1.67, .51, 1.06),
             (61., -1.361, .689, 1.06), (63., -1., .831, .867),
             (65., -.327, .889, .712), (66., -.219, .938, .636),
             (68., 0., 1., .574)]
    for radius, base, high, detail in bands:
        vertices = []
        for i in range(count):
            a = i*tau/count-pi
            bend = sin(7*a)+.384*cos(19*a)+.217*sin(49*a)
            r = radius+(1.73+.4*cos(.141*radius))*bend
            x, z = sin(a)*r, -cos(a)*r
            groove = abs(sin(23*a+1.913*sin(2*a)+.089*r))
            horn = abs(sin(8*a-.163*r+1.087*cos(3*a)))
            frost = sample(x*.539, z*.539, 1867)
            rib = sample(x*.261, z*.261, 3712)
            slope = .913-.127*groove-.087*horn+.183*rib
            crest_line = linear(a, RIM)
            score = (4.27*rib+1.534*frost+3.7*slope-3.09)
            level = base+high*crest_line+score*detail
            snow = .31*groove+.416*horn+.342*frost+.171*high
            light = min(1., .297+.853*slope+.064*frost)
            vertices.append(((x, level, z), ((level+4.)*.071, snow), light))
        rows.append(vertices)
    sheet(m, rows, 4)
    return m


def shelf():
    """One connected escarpment supporting the four medicinal rock gardens."""
    from alpine import cedar, rosette
    from himalayan import SLATE, ICE, GNEISS, FIRN, icicles
    m = Part()
    rng = Random(24479)
    gardens = [(-3.642+1.41*j, 4.631+cos(j*2.281)-.581) for j in range(4)]
    shoulder = [
        (-7.016, .17), (-6.48, 1.271), (-5.74, 1.75), (-5.419, 3.26),
        (-4.79, 3.73), (-4.426, 3.891), (-4.193, 4.818), *gardens,
        (1.159, 4.614), (1.673, 3.616), (1.859, 2.47), (2.746, 1.932),
        (3.634, 1.211), (4.178, .081)]
    stone = [
        (-11., -11.348, SLATE), (-3.176, -11.764, SLATE), (-1.371, -11.169, GNEISS),
        (-1.012, -11.796, FIRN), (-.271, -12.409, SLATE), (-.127, -12.194, SLATE),
        (.033, -12.894, ICE), (.177, -13.387, SLATE), (.233, -12.977, GNEISS),
        (.481, -13.488, SLATE), (.619, -13.241, GNEISS), (.659, -13.741, ICE),
        (.836, -14.037, GNEISS), (.879, -13.893, SLATE), (.952, -14.043, GNEISS),
        (1., -14.372, ('95ac66', 5)), (1., -15.094, ('769158', 5)),
        (.927, -16.761, ('66814a', 5)), (.421, -18.317, GNEISS),
        (-2.311, -18.912, SLATE), (-10., -18.971, SLATE)]
    prev = []
    for i in range(63):
        x = -7.016+i*.179
        height = linear(x, shoulder)
        crest = max(.341, height-.238+.087*sin(5*x))
        row = []
        for j, (k, z, _) in enumerate(stone):
            pocket = cos(4*x+.431*j)+.543*sin(11*x-.636*j)
            run = (sin(3*x+1.171)+.587*sin(7.26*x)+.179*pocket)*(.631-.471*max(.0, k))
            level = k if k < 0 else crest*k
            row.append((x, level+.161*pocket*(1.-min(1., abs(k))), z+run))
        if prev:
            for j in range(1, len(row)):
                ink = stone[j][2]
                if j in (3, 6, 11, 15, 16, 17):
                    patch = .317*sin(2*x-.86*j)+sample(x*1.293, j*.426, 5786)
                    if patch < -.019:
                        ink = SLATE if j != 16 else GNEISS
                    elif j in (11, 15) and patch < .477:
                        ink = GNEISS
                shade = .793+.084*sin(4*x+j*.16)+rng.uniform(-.046, .146)
                m.face(tint(ink, shade), [prev[j-1], row[j-1], row[j], prev[j]],
                       shade=(.704, .77, 1., .964))
                if j in (3, 6, 11) and rng.random() < .113:
                    icicles(m, rng, prev[j], row[j], rng.uniform(.381, .801))
            if i in (5, 9, 14, 48, 54, 56):
                cedar(m, row[16], rng.uniform(.831, 1.487), 1.421*i, tiers=4)
            elif i % 2 == 1:
                rosette(m, row[15], rng.uniform(.416, .897), i, leaves=7)
        prev = row
    return m


def moraines():
    """A crevassed stream of ice far beneath the climbing platforms."""
    m = Part()
    rows = []
    # Smaller advancing lobes and dark tongues of rock between them. The
    # outsides reach under the existing walls and both ends drop below
    # the original valley, avoiding an exposed edge in high reverse views.
    lobes = [(-16.3, -18.), (-14.7, -8.), (-12.8, -7.), (-11.3, -5.7),
             (-10.2, -6.2), (-8.3, -9.7), (-5.4, -9.3), (-2.2, -10.4),
             (-1.71, -11.7), (-.073, -11.9), (1.99, -10.4), (3.7, -10.1),
             (4.7, -9.9), (7.8, -9.4), (10.4, -6.1), (12.5, -6.6),
             (14.7, -7.4), (16.3, -18.)]
    cuts = [-31.4, -27.572, -22.367, -19.29, -16.172, -9.387, -4.729,
            -1.136, 1.492, 4.029, 9.36, 16.032, 19.617, 22.308, 27.174, 30.502]
    # Cluster samples on each side of a fissure to give it a wall and lip.
    depths = [37., 35., 32.87]+[c+dz for c in reversed(cuts)
                                for dz in (.941, .288, -.092, -.339, -1.012)]+[-33., -35., -37.]
    for step in depths:
        row = []
        for i in range(77):
            u = (i/38.-1.)*16.3
            shift = .283*sample(u*1.17, step*.167, 644)
            z = step+.019*u*u+.671*sin(.319*u+step*.174)+shift
            bend = 2.64*sin(z*.214)+1.461*sin(z*.33)
            x = u+bend*(1.-ease(abs(u)/16.3))
            crag = sample(x*.677, z*.649, 789)
            ridge = sample(x*.239, z*.221, 2135)
            chip = sample(x*1.764, z*1.613, 5179)
            depth = min(abs(step-c) for c in cuts)
            tear = (1.-ease(depth/.389))*(.89+.96*ridge+.441*crag)
            peak = ease((abs(u)-6.)/4.1)
            bank = .432*crag+.682*ridge+.256*chip
            rise = linear(u, lobes)+bank*(1.+.773*peak)-tear*1.918
            level = min(-3.923, rise)-ease((abs(step)-31.)/6.)*14.
            firn = .574-.539*peak+.197*crag+.169*ridge-.284*tear
            light = max(.336, .797+.059*crag+.112*ridge+.073*peak-.183*tear)
            row.append(((x, level, z), (firn, ridge), light))
        rows.append(row)
    sheet(m, rows, 5, closed=False)
    return m


def mist():
    """Conservative hull around the density field of a bank of spindrift."""
    m = Part()
    profile = [(1.083*sin(i*pi/10), 1.083*cos(i*pi/10)) for i in range(-4, 5)]
    m.profile(('ffffff', 0), 0., 0., profile, 16, caps=True)
    return m
