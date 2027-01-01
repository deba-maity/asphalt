"""Small reef islands for the outer horizon of the moving ocean stage.

The opening through the rock is a real tunnel. It must be readable from
both ends of the crossing as well as from the higher flight cameras. All
described sections start below the lowest water on the fourth evening.
"""
from math import cos, pi, sin, tau
from random import Random

from mesh import Part, add, mul, sub, tint

LAVA = ('624f49', 0)
GRANITE = ('756963', 0)
SHALE = ('504b51', 0)
GOLD = ('a5764e', 0)
SAND = ('c89b63', 1)
LITTER = ('707433', 2)
FOLIAGE = [('9abc74', 8), ('688855', 8), ('bfbb6c', 8), ('598b69', 8)]
BARK = ('6d4931', 4)
FROND = ('709536', 5)


def outcrop(m, rng, at, radii, h, paint, top, sides=8, *, shelf=False):
    """Salt-split basalt. Horizontal shelves intersect vertical joints.

    Keep the start and end of a crack at the same azimuth across ledges.
    A few bent edges between them split one face in the middle, so the cliff
    catches light as weathered slabs instead of a row of cylinders.
    """
    x, z = at
    rx, rz = radii
    phase = rng.random()*tau
    incline = rng.uniform(-.143, .131)
    lean = rng.uniform(-.211, .246)
    low = -1.67
    layers = [(low, 1.131, .62), (.126*h, .943, .732), (.54*h, .764, .77),
              (.819*h, .728, .893), (.91*h, .756, .872), (h, .561, 1.013)]
    if shelf:
        layers = [(low, 1.197, .63), (-.08, .943, .776), (.23*h, .807, .737),
                  (.281*h, .931, .94), (.584*h, .741, .833), (.639*h, .674, .721),
                  (.706*h, .823, .967), (.848*h, .76, .915), (.908*h, .772, .907),
                  (h, .611, 1.043)]
    rays = []
    for i in range(sides):
        start = tau*(i+rng.uniform(-.121, .121))/sides
        # Keep the small shingle simple. Most of it will be under water.
        offsets = [(0., 1.)]
        if h >= 1.63:
            offsets.append((.19+.206*abs(sin(i+phase)), .816 if i%3 else .683))
            if i%2 == 1:
                offsets.append((.553, .973))
        for offset, size in offsets:
            a = start+offset*tau/sides
            r = (1.+.099*sin(3*a+phase)+.144*cos(5*a-phase))*size
            rays.append((a, r*sin(a), r*cos(a), size))
    old = []
    dark = .6
    for j, (height, scale, shade) in enumerate(layers):
        row = []
        lift = max(0., height/h)
        for a, u, v, _ in rays:
            lip = 1.+.094*sin(a*3.231+phase+2.638*lift)+.024*cos(5.*a+1.64*j)
            notch = .127*sin(3.*a+phase)+.051*v+incline*u+.076*cos(7.*a-phase)
            y = height+notch*(.447+.553*lift)*min(h, 3.761)
            row.append((x+rx*(u*scale*lip+lean*lift), y, z+rz*(v*scale*lip-.377*lean*lift)))
        if old:
            for i, (a, _, _, k) in enumerate(rays):
                n = (i+1) % len(rays)
                hue = tint(paint, 1.+.061*cos(j*4.091)+.092*sin(a*7.038))
                l, r = k**.683, rays[n][3]**.683
                m.face(hue, (old[i], old[n], row[n], row[i]), shade=(dark*l, dark*r, shade*r, shade*l))
        old, dark = row, shade
    for i in range(len(rays)):
        m.face(top, ((x+lean*rx, h+.037, z-.377*lean*rz), old[i], old[(i+1) % len(rays)]),
               shade=(1., .962, .949))


def footing(m, at, minimum=.531):
    """Seat plant roots on the highest solid substrate under the stem."""
    x, z = at
    vertices = list(m.vertices)
    ids = m.triangles
    bed = None
    for i in range(0, len(ids), 3):
        a = vertices[ids[i]]
        if a[11] >= 48./255.:
            continue
        b, c = vertices[ids[i+1]], vertices[ids[i+2]]
        p, q = b[0]-a[0], c[0]-a[0]
        r, s = b[2]-a[2], c[2]-a[2]
        det = p*s-q*r
        if abs(det) < .00001:
            continue
        u = ((x-a[0])*s-(z-a[2])*q)/det
        v = ((z-a[2])*p-(x-a[0])*r)/det
        if u >= 0 and v >= 0 and u+v <= 1:
            y = a[1]+u*(b[1]-a[1])+v*(c[1]-a[1])
            if bed is None or y > bed:
                bed = y
    if bed is None or bed < minimum:
        raise ValueError(f"Unrooted sea scrub at {x:g} {z:g}")
    return x, bed, z


def sprig(m, foot, tip, span, leaf, tile):
    # UV gutter matches the sprays on the surrounding headland.
    uv = [((tile%4+.018+.964*u)*.25, (tile//4+.018+.964*v)*.25)
          for u, v in ((0, 1), (1, 1), (1, 0), (0, 0))]
    m.face(leaf, (sub(foot, mul(span, .591)), add(foot, mul(span, .591)),
                  add(tip, span), sub(tip, span)), uv, shade=(.58, .549, 1.132, 1.0))


def bush(m, at, size, leaf):
    """Coppiced windswept shrub. Three limbs support the leaf fans."""
    w, h, d = size
    phase = 2.63*at[0]+3.11*at[1]
    root = footing(m, at)
    knee = add(root, (.163*w, .399*h, -.113*d))
    m.branch(BARK, add(root, (0, -.248, 0)), knee, .093*w, .071*w, 4)
    for i in range(3):
        a = tau*i/3+phase
        tip = add(knee, (.51*w*sin(a), h*(.417+.207*cos(1.871*i+phase)), .617*d*cos(a)))
        m.branch(BARK, knee, tip, .056*w, .019*w, 3)
        for j in range(7):
            b = a+2.4*j
            rise = sin(3.74*j+a)
            fan = add(tip, (.741*w*sin(b), h*(.412+.443*rise), .633*d*cos(b)))
            span = (.717*w*cos(b), .35*h*rise, -.676*d*sin(b))
            sprig(m, sub(tip, (0, .291*h, 0)), fan, span, leaf, (i+2*j)%2)
    for j in range(7):
        a = j*2.4+phase
        fan = add(root, (w*sin(a), h*(.49+.253*cos(a)), d*cos(a)))
        sprig(m, root, fan, (.592*w*cos(a), .18*h, -.591*d*sin(a)), leaf, 14 if j%2 else 1)


def vine(m, at, fall, phase):
    # Trail creepers from the rim down the seaward face.
    root = footing(m, at)
    for j in range(3):
        foot = root
        last = foot
        for i in range(1, 6):
            end = add(foot, (.186*(j-1)+.083*sin(i*1.43+phase), -fall*(.121+.036*j)*i, .238*i+.139*cos(i*1.711+j)))
            m.branch(BARK, last, end, .041-.004*i, .036-.004*i, 3)
            sprig(m, last, add(end, (.22*sin(j+phase), -.284, .241)),
                  (.33-.026*i, .064, .115*sin(phase+i)), FOLIAGE[(i+j)%4], 14 if i%2 else 1)
            last = end


def palm(m, base, scale, phi):
    """Arched coconut trunk with a terminal cluster and paired leaflets."""
    with m.place(footing(m, base), phi, scale):
        last = (0., -.311, 0.)
        for i in range(1, 7):
            t = i/6
            crown = (1.217*t*t-.207*t, 3.546*t, .453*sin(t*1.68))
            m.branch(tint(BARK, .91+.22*t), last, crown, .144-.009*i, .134-.009*i, 6)
            last = crown
        for i in range(15):
            a = i*2.4
            length = 1.61+.332*sin(a*3.14+.217)
            colour = tint(FROND, .79+.026*i+.146*cos(i*3.647))
            height = -1.461+.127*i+.116*sin(a*2.31)
            old = None
            for j in range(6):
                t = j/5
                width = .046+.243*sin(pi*t)
                lift = (.573+.136*cos(a*2.381))*sin(pi*t)+height*t
                mid = add(crown, (length*t*sin(a), lift, length*t*cos(a)))
                strip = [add(mid, (s*width*cos(a), -.127*abs(s)*sin(pi*t), -s*width*sin(a)))
                         for s in (-1, 0, 1)]
                if old is not None:
                    for s in (0, 1):
                        m.face(colour, (old[s], old[s+1], strip[s+1], strip[s]),
                               uv=((s-1, t-.2), (s, t-.2), (s, t), (s-1, t)),
                               shade=(.857+.18*t, .941+.116*t, .978+.173*t, .931+.183*t))
                old = strip


def cay(m, rng):
    """Taper the sand down to a scalloped beach on the lagoon side."""
    n = 38
    rim = []
    for j, (y, radius, light) in enumerate(((-1.83, 1.047, .63), (-.114, .963, .671), (.361, .886, .791),
                                          (.794, .733, .931), (1.187, .532, .999), (1.263, .264, 1.))):
        layer = []
        for i in range(n):
            a = tau*i/n
            wave = sin(2*a+.253)+.361*cos(a*5.61)+.133*sin(11*a-j*.617)
            x = (6.861+.718*wave)*sin(a)*radius
            z = (4.428+.663*cos(3*a)-.315*wave)*cos(a)*radius+.373*radius
            layer.append((x, y+.217*wave*radius+.079*cos(x+.389*j), z))
        if rim:
            for i in range(n):
                k = (i+1)%n
                m.face(SAND, (rim[i], rim[k], layer[k], layer[i]), shade=(shade, shade, light, light))
        rim, shade = layer, light
    for i in range(n):
        m.face(SAND, ((0., 1.312, .017), rim[i], rim[(i+1)%n]))
    # Volcanic fragments, mainly on the leeward edge.
    for i in range(27):
        a = 1.619*sin(4.427*i+2.04)
        r = rng.uniform(.591, .933)
        x, z = 6.791*sin(a)*r, 4.47*cos(a)*r+.362
        size = (.63+.42*sin(5.176*i))*(1.109-.673*cos(a))
        outcrop(m, rng, (x, z), (size, .87*size), .175+size*(.991+sin(1.63*i)*.627),
                SHALE if i%2==0 else LAVA, GRANITE, 5)


def boulder(m, at, bed, size, paint):
    x, z = at
    phase = x*1.91+z*3.617
    top = []
    skirt = []
    for j in range(6):
        a = j*tau/6+phase
        q = size*(1.+.191*sin(3.411*j+phase))
        skirt.append((x+1.344*q*sin(a), bed-.232-.831*q, z+1.164*q*cos(a)))
        top.append((x+.849*q*sin(a), bed+q*(.391+.136*cos(2.*a)), z+.761*q*cos(a)))
    for j in range(6):
        k = (j+1)%6
        m.face(paint, (skirt[j], skirt[k], top[k], top[j]), shade=(.516, .564, .864, .938))
        m.face(paint, ((x, bed+size*.64, z), top[j], top[k]))


def beachwood(m, rng):
    """Broken beachrock and kelp at the high tide mark, under the palms."""
    for i in range(16):
        x, z = -3.82+.417*i, 1.97+.47*sin(i*2.193)
        _, bed, _ = footing(m, (x, z), .061)
        r = .37+.214*cos(2.13*i)
        boulder(m, (x, z), bed, r, GRANITE)
        if i%4 == 1:
            bush(m, (x, z), (r*1.47, .254, .39), FOLIAGE[i%4])
    for j in range(5):
        x, z = -2.87+1.39*j, 2.951+.36*cos(2.871*j)
        for h in range(4):
            p = x+rng.uniform(-.346, .487), z+rng.uniform(-.27, .33)
            _, bed, _ = footing(m, p, -.31)
            r = .13+.116*sin(1.273*h+1.403*j)
            boulder(m, p, bed, r, GOLD if h%2 else LAVA)


def spindrift(m, rng, x, z, count, height):
    for i in range(count):
        u = x+.84*i+.197*sin(1.921*i)
        v = z+.667*sin(2.798*i)
        q = .67+.213*cos(i*4.231)
        outcrop(m, rng, (u, v), (q*1.13, q), height*(.72+.38*cos(i*1.347)),
                SHALE if i % 2 else LAVA, GRANITE, 5)


def arch():
    m = Part()
    rng = Random(54461)
    # Walk a half ellipse in the vertical plane. Each station has a
    # ceiling, a lip, two broken faces and a narrow vegetated crown.
    profile = [(.0, -1.04), (.14, -.836), (.21, -.964), (.756, -.908),
               (1., -.633), (1., .633), (.791, .941), (.221, .981), (.0, 1.06)]
    old = []
    for i in range(27):
        a = pi*(i/26-.5)
        rim = []
        for j, (radial, side) in enumerate(profile):
            x = sin(a)*(2.351+2.541*radial)
            y = .331+cos(a)*(2.588+2.866*radial)
            if i in (0, 26):
                y -= 2.041
            z = side*(1.163+.339*abs(sin(a))+.162*sin(4.176*i+.89*j))+.174*sin(a*2.983)
            rim.append((x+.153*sin(i*2.941+j*.861), y+.191*sin(i*2.127+j*.661), z))
        if old:
            for k in range(len(rim)):
                u = (k+1) % len(rim)
                pigment = LITTER if k == 4 else SHALE if k == len(rim)-1 else GRANITE
                m.face(tint(pigment, .917+.144*cos(i*2.31+k)),
                       (old[k], old[u], rim[u], rim[k]))
        old = rim
    for s in (-1, 1):
        outcrop(m, rng, (s*4.654, .112*s), (2.683, 2.624), 3.75+.64*s,
                GRANITE if s < 0 else LAVA, LITTER, 10, shelf=True)
        outcrop(m, rng, (s*5.87, -1.1), (2.46, 2.457), 2.143-.413*s, LAVA, GOLD, 7)
        for i in range(6):
            a = tau*i/6
            bush(m, (s*4.654+1.13*cos(a), 1.543*sin(a)),
                 (1.257, .797+.218*cos(i*1.65), .823), FOLIAGE[i % 4])
        spindrift(m, rng, 4.117*s-.673, 2.732*s, 4, .981)
    for i in range(-2, 3):
        bush(m, (i*.953, .204*cos(2.*i)), (.927, .669, 1.071), FOLIAGE[i % 4])
        if i%3:
            vine(m, (.93*i, .563), 1.389+.512*sin(2.676*i), i*1.41)
    for s in (-1, 1):
        outcrop(m, rng, (s*3.85, 1.742), (1.284, 1.319), 2.237+.34*s, SHALE, GOLD, 6, shelf=True)
        bush(m, (s*3.849, 1.722), (.967, .58, .647), FOLIAGE[1])
    for i in range(7):
        f = 2.297+.47*i
        for side in (-1, 1):
            r = .64+.296*sin(i*1.719+side)
            outcrop(m, rng, (f*side, 1.68+.336*cos(i)), (r, r*.771),
                    2.151+1.389*cos(i*2.08), LAVA, GRANITE, 5)
    palm(m, (4.214, 1.113), .612, -.673)
    return m


def cliff():
    m = Part()
    rng = Random(6207)
    outcrop(m, rng, (-.894, -.273), (4.361, 3.569), 7.169, SHALE, LITTER, 10, shelf=True)
    for i in range(10):
        a = tau*i/10
        x = 4.32*sin(a)
        z = 2.948*cos(a)
        h = 4.341+1.581*cos(1.842*a)+1.073*sin(4.062*a)
        outcrop(m, rng, (x, z), (1.913, 1.397), h, GRANITE if i % 2 else LAVA,
                LITTER if i % 3 else GOLD, 7, shelf=i % 3 == 2)
        if i % 3:
            bush(m, (x, z), (1.231, .847, 1.197), FOLIAGE[i % 4])
        if cos(a) > .0:
            vine(m, (x, z+.741), 2.012+.416*sin(i*1.264), a)
            outcrop(m, rng, (1.208*x, z+.583), (.991, 1.256), h*.684, SHALE, GRANITE, 6)
    for i in range(11):
        a = tau*i/11
        bush(m, (-1.191+1.93*sin(a), 1.47*cos(a)),
             (.93+.16*sin(a), .779+.279*cos(3.74*i), .958), FOLIAGE[i % 4])
    outcrop(m, rng, (5.871, 1.008), (1.531, 1.891), 1.47, LAVA, GOLD, 6)
    palm(m, (-1.713, -.639), .731, 1.239)
    palm(m, (-.863, .526), .611, -1.057)
    for i in range(7):
        x, z = -4.067+1.253*i, 4.119+.481*sin(5.711*i)
        h = 1.331+.716*cos(i*3.773)
        outcrop(m, rng, (x, z), (.972, .783), h, LAVA, GRANITE, 6)
        if i%3:
            bush(m, (x, z), (.713, .417, .731), FOLIAGE[i%4])
    spindrift(m, rng, -3.727, 4.341, 8, 1.27)
    return m


def spit():
    m = Part()
    rng = Random(7763)
    cay(m, rng)
    for i in range(-3, 4):
        height = 1.63+.619*cos(i*1.67)
        x, z = 1.392*i, -.4+.77*sin(2.482*i)
        outcrop(m, rng, (x, z), (1.68, 1.261), height, GOLD, LITTER, 6)
        bush(m, (x, z), (1.491, .846, 1.117), FOLIAGE[(i+1) % 4])
        if i % 2:
            palm(m, (x, z+.284), .913+.189*sin(7.351*i), i*1.483)
    beachwood(m, rng)
    spindrift(m, rng, -5.729, -2.814, 9, .893)
    return m


def needle():
    m = Part()
    rng = Random(6968)
    outcrop(m, rng, (-.44, .673), (1.76, 2.074), 8.76, LAVA, LITTER, 8, shelf=True)
    outcrop(m, rng, (1.581, -.764), (1.868, 1.471), 5.464, SHALE, LITTER, 8, shelf=True)
    outcrop(m, rng, (-1.862, .187), (1.473, 1.897), 3.211, GRANITE, GOLD, 8)
    for i in range(4):
        x, z = -1.611+.764*i, 1.907-.173*sin(i*1.411)
        outcrop(m, rng, (x, z), (.902, .931), 3.961+1.615*cos(1.742*i), GRANITE, LITTER, 6)
    vine(m, (-.472, 1.738), 2.264, 1.994)
    for i in range(5):
        a = tau*i/5
        bush(m, (-.292+.819*sin(a), .686+.916*cos(a)),
             (.725, .587+.176*cos(a), .681), FOLIAGE[i % 4])
    for i in range(5):
        x, z = -2.252+.957*i, 2.536-.244*cos(5.189*i)
        h = .937+.461*sin(i*2.141)
        outcrop(m, rng, (x, z), (.818, .742), h, LAVA, GRANITE, 6)
        if i%2:
            bush(m, (x, z), (.593, .297, .711), FOLIAGE[i%4])
    bush(m, (-2.392, -.117), (.614, .479, .819), FOLIAGE[0])
    vine(m, (1.715, .136), 1.381, .871)
    spindrift(m, rng, -3.51, 2.182, 7, 1.489)
    return m


def parts():
    return {'ReefEye': arch(), 'ReefCliff': cliff(), 'ReefSpit': spit(), 'ReefNeedle': needle()}
