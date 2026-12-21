"""Sumantra's team. Coordinates and pivots in team.gd, metres, +Z forward."""
from kiln import Mesh, np, array, unit, pigment, up, east, along, sin, cos, tau, pi, rng

# Vertex alpha selects the finish in draught.gdshader.
LEATHER, GOLD, BROCADE, COAT, EYE, HORN, LOCK = range(1, 8)
bay = 'a75b34'
umber = '361816'
red = '98291e'
bronze = 'ba682f'
gold = 'f3b757'
jade = '327877'
hair = '291914'
poll = array((0., 1.31, .65))
dock = array((0., 1.48, -.916))
face = array((0., 2.052, 1.435))
nose = unit(array((0., -.655, .756)))
brow = np.cross(nose, east)


def smooth(rows, n=2):
    """Interpolated cross sections, retaining the two end stations."""
    rows = array(rows, float)
    p = np.vstack((rows[:1], rows, rows[-1:]))
    a, b, c, d = (p[i:i + len(rows) - 1] for i in range(4))
    t = np.arange(n)[:, None, None] / n
    q = b + .5*t*((c-a) + t*(2*a-5*b+4*c-d + t*(3*(b-c)+d-a)))
    return np.vstack((q.swapaxes(0, 1).reshape(-1, rows.shape[1]), rows[-1:]))


def blend(a, b, t):
    return pigment(a) + (pigment(b) - pigment(a)) * t[..., None]


def lock(m, path, width, shade, axis, n=5):
    """Broad, flattened strands, pinched to a point at the free end."""
    path = array(path)
    t = np.linspace(0, tau, n + 1)[:, None]
    ring = []
    for p, tangent, r in zip(path, np.gradient(path, axis=0), width):
        v = unit(np.cross(axis, tangent))
        u = unit(np.cross(tangent, v))
        ring.append(p + r*(u*np.cos(t) + .53*v*np.sin(t)))
    m.grid(ring, shade, LOCK, True, True)


def button(m, p, axis, radius, stone=jade):
    """Recessed stone in a rolled gold setting."""
    x = unit(np.cross(axis, up))
    ax = (x, axis, np.cross(x, axis))
    m.turn(p, [(-radius*.17, radius*.84), (0., radius), (.008, radius*.92),
               (.012, radius*.67), (.009, radius*.41)], gold, GOLD, 10, ax)
    m.bulb(p + .01*axis, (radius*.58, .011, radius*.58), stone, 0, 9, 4, ax)


# Top of spine, underside, half-width. The same continuous surface runs
# from the croup through the withers to the poll. No joint at the chest.
BACK = [
    (1.30, -1.087, 1.24, -1.087, .047),
    (1.431, -1.03, 1.049, -1.037, .205),
    (1.556, -.89, .962, -.893, .300),
    (1.612, -.73, .929, -.712, .345),
    (1.603, -.559, .933, -.535, .338),
    (1.565, -.393, .896, -.381, .331),
    (1.54, -.192, .828, -.199, .368),
    (1.553, .008, .776, -.003, .383),
    (1.601, .217, .765, .212, .368),
    (1.658, .394, .795, .39, .324),
    (1.69, .496, .823, .564, .309),
    (1.724, .57, .882, .768, .296),
    (1.802, .665, .989, .916, .293),
    (1.91, .796, 1.124, 1.002, .271),
    (2.018, .941, 1.304, 1.069, .229),
    (2.096, 1.072, 1.498, 1.111, .185),
    (2.131, 1.203, 1.679, 1.19, .157),
    (2.132, 1.309, 1.815, 1.302, .151),
    (2.075, 1.391, 1.94, 1.432, .105),
]


def back_point(stations, a):
    top, spine, low, belly, width = stations.T
    s, c = np.sin(a), np.cos(a)
    y = low + (top-low)*(.5+.5*s)
    z = belly + (spine-belly)*(.5+.5*s)
    # Flatter sides at the ribs; tapered crest and breast cleft.
    shoulder = np.exp(-((z-.684)/.284)**2)
    taper = np.clip((y-1.217)*1.4, 0., 1.)
    x = width*c*(1.05-.216*np.maximum(s, 0.)**2-.123*taper*s)
    x *= 1. - .066*shoulder*np.cos(4*a) + .048*np.exp(-((z+.608)/.095)**2)
    z -= .026*np.exp(-((y-1.09)/.186)**2 - (x/.063)**2 - ((z-1.)/.238)**2)
    # A long hollow under each side of the mane and a rounded windpipe.
    x *= 1. - .107*np.exp(-((y + .712*z - 2.526)/.085)**2-((z-1.026)/.357)**2)
    return np.stack((x, y, z), axis=-1)


def torso(m):
    rows = smooth(BACK, 3)
    a = np.linspace(0, tau, 33)
    p = np.stack([back_point(rows, angle) for angle in a], axis=1)
    x, y, z = p.transpose(2, 0, 1)
    high = np.sin(a)
    # Countershading, dark dorsal stripe and the folds at the flank.
    light = .94+.116*np.cos(high*2.1) + .032*np.sin(9*z+6*y)
    light -= .13*np.exp(-((z+.412)/.118)**2-((y-1.18)/.217)**2)
    light -= .136*np.exp(-((z-.722)/.26)**2-((y-1.19)/.223)**2)
    light -= .197*np.exp(-((z-.126)/.121)**4)
    light -= .222*np.exp(-((y-1.102)/.122)**4-((z-.863)/.366)**4)
    light -= .159*np.exp(-((x/.069)**2)-((y-1.186)/.208)**2-((z-.991)/.11)**2)
    brown = np.clip(1.02-.48*np.maximum(high, 0.)**8-.173*np.exp(-((y-1.14)/.22)**2), 0., 1.)
    m.grid(p, blend('492320', bay, brown), COAT, closed=True, tint=light)


def mane(m):
    # Slide the roots along the neck sections, and comb each lock down
    # and back over the surface. The shorter hairs part to the right.
    neck = smooth(BACK, 12)
    for j in range(42):
        root = 9.6 + (7.5/41.)*j
        side = 1. if j%7 == 1 else -1.
        sweep = .94+.11*cos(.83*j)
        fall = (.73 if side>0 else 1.184) + .155*sin(2.159*j)+.111*cos(.875*j)
        width = .78 if side>0 else 1.
        path = []
        for f, lift in zip((.0,.08,.21,.38,.6,.75,.865,1.), (-.016,.051,.065,.054,.037,.03,.023,.014)):
            curl = f*f*.187*sin(f*9.+j)
            station = neck[int(round(12*(root-sweep*f**1.47+curl)))]
            a = pi*.5-side*fall*f
            point = back_point(station[None], a)[0]
            path.append(point+lift*(cos(a)*east+sin(a)*up))
        shade = [hair, '37201b', '261914', '49251c'][j%4]
        lock(m,path,width*array([.019,.03,.037,.042,.037,.029,.013,.001]),shade,along)
        if j%3:
            # Thin loose ends break up the edge beyond the heavier locks.
            tips = array(path[3:]) + array([[.012*side,.012,.0],[.021*side,.0,.006],
                    [.017*side,-.014,.014],[.015*side,-.023,.011],[.022*side,-.037,.015]])
            lock(m,tips,[.007,.009,.007,.005,.0008],shade,along,4)


# Stations along the nasal bone, dorsal and ventral offsets, width.
# The projecting jaw shallows before the bridge widens into the muzzle.
SKULL = [
    (-.171, .039, -.058, .038),
    (-.14, .091, -.145, .101),
    (-.08, .139, -.214, .134),
    (.006, .153, -.238, .156),
    (.072, .151, -.237, .165),
    (.131, .151, -.223, .167),
    (.188, .146, -.18, .146),
    (.241, .132, -.13, .131),
    (.321, .113, -.107, .117),
    (.396, .109, -.106, .109),
    (.454, .112, -.103, .108),
    (.487, .116, -.109, .117),
    (.536, .122, -.121, .122),
    (.572, .113, -.114, .115),
    (.606, .079, -.106, .093),
    (.619, .052, -.078, .059),
    (.625, .018, -.021, .018),
]


def skull_point(stations, a):
    u, high, low, width = stations.T
    s, c = np.sin(a), np.cos(a)
    h = low + (.5+.5*s)*(high-low)
    x = width*c*(1.+.16*s*s)
    # The eye is set into a hollow between the brow and cheek ridge.
    bump = .027*np.exp(-((u-.081)/.052)**2-((h-.073)/.063)**2)
    bump -= .021*np.exp(-((u-.14)/.035)**2-((h-.064)/.038)**2)
    bump += .014*np.exp(-((u-.157)/.091)**2-((h-.013)/.026)**2)
    bump += .007*np.exp(-((u-.332)/.126)**2-((h-.046)/.014)**2)
    x += c*bump
    return face + u[..., None]*nose + h[..., None]*brow + x[..., None]*east


def skull(m):
    stations = smooth(SKULL, 3)
    angles = np.linspace(0, tau, 41)
    p = np.stack([skull_point(stations, a) for a in angles], axis=1)
    u = (p-face)@nose
    h = (p-face)@brow
    jaw = np.exp(-((u-.149)/.097)**2-((h+.115)/.075)**2)
    bridge = np.exp(-((u-.34)/.17)**2-((h-.051)/.04)**2)
    eye = np.exp(-((u-.133)/.052)**2-((h-.066)/.05)**2)
    light = .951 + .071*jaw + .11*bridge - .417*eye - .12*np.cos(angles*4.)
    light -= .173*np.exp(-((u-.391)/.049)**2)
    light -= .164*np.exp(-((u-.053)/.067)**2-((h-.141)/.044)**2)
    tip = np.clip((u-.407+.014*np.cos(angles*7.))/.116, 0., 1.)
    m.grid(p, blend(bay, '48312d', tip), COAT, closed=True, tint=light)
    for side in (-1., 1.):
        eye_detail(m, side)
        muzzle(m, side)


def eye_detail(m, s):
    # A dark oblique almond set under a soft brow. Room between the lid
    # and the corneal surface lets the lids settle over it in a blink.
    center = face + .14*nose + .063*brow + .158*east*s
    out = unit(s*east + .389*brow + .233*nose)
    horizontal = unit(np.cross(up, out))*-s
    vertical = unit(np.cross(out, horizontal))*-s
    t = np.linspace(-1., 1., 13)
    grid, color = [], []
    for v in np.linspace(-1., 1., 9):
        h = (1.-t*t)**.75
        x, y = t*.043, (.006*t + h*v*(.024 if v>0 else .019))
        radius = np.hypot(t, h*v*.667)
        rise = .022 - .012*radius*radius-.003*v*v
        grid.append(center + np.outer(x, horizontal) + np.outer(y, vertical) + np.outer(rise, out))
        pupil = np.hypot((x-.002)*51., (y-.001)*133.)
        iris = (1.-np.clip((radius-.34)/.378, 0., 1.))*np.clip(pupil-.826, 0., 1.)
        color.append(blend('100e12', 'b9652a', iris))
    m.grid(grid, color, EYE, s>0)
    for k in (-1, 1):
        path = grid[-1 if k>0 else 0]
        m.cable(path, .005 if k<0 else .007, '2d1917', 6, EYE)
        fold = path + .008*vertical*k - .007*out
        m.cable(fold, .012, '693423' if k>0 else '78422d', 6, EYE)


def muzzle(m, s):
    # A recessed nostril, the raised wing and the split between the lips.
    center = face + .543*nose + .084*brow + s*.089*east
    out = unit(.79*s*east+.62*brow+.208*nose)
    x = unit(np.cross(out, nose))*s
    y = np.cross(x, out)*s
    angle = np.linspace(.0, tau, 15)[:, None]
    rim = (.029*np.cos(angle)*(1.+.243*np.sin(angle))*x + .044*np.sin(angle)*y)
    cup = [center + scale*rim + offset*out for scale, offset in
           [(.005, .011), (.51, .012), (.77, .016), (.88, .02),
            (1., .023), (1.138, .017), (1.35, -.008)]]
    c = ['190f12', '130e11', '211315', '432b28', '674234', '52352e', '422523']
    m.grid(cup, array([pigment(k) for k in c])[:, None, :], HORN, s<0, True)
    lip = [(.107, .497, -.06), (.112, .537, -.059), (.108, .571, -.054),
           (.092, .598, -.038), (.061, .618, -.021), (0., .628, -.008)]
    points = [face+s*east*x+u*nose+v*brow for x, u, v in smooth(lip)]
    m.cable(points, .005, '241516', 5, HORN)
    m.cable([p-.008*brow+.001*nose for p in points], .008, '634239', 5, HORN)

def bridle(m):
    # A hand-stitched nose band shaped to the taper of the bridge.
    a = np.linspace(0., tau, 31)
    rows = []
    for u, pad in [(.366, .006), (.369, .014), (.412, .014), (.416, .006)]:
        station = array([[np.interp(u, array(SKULL)[:, 0], col) for col in array(SKULL).T]])
        ring = np.vstack([skull_point(station, angle) for angle in a])
        rows.append(ring + (.005+pad)*(np.cos(a[:, None])*east + np.sin(a[:, None])*brow))
    m.grid(rows, red, LEATHER, closed=True)
    for row in rows[1:3]:
        m.cable(row, .004, gold, 5, GOLD)
    button(m, face+.39*nose+.129*brow, brow, .026)
    # Each brass bit ring sits exactly at the rein attachment in team.gd.
    for s in (-1., 1.):
        bit = array((s*.144, 1.777, 1.789))
        m.cable([bit+.034*(cos(a)*up+sin(a)*along) for a in np.linspace(.0, tau, 13)], .006, gold, 6, GOLD)
        cheek = [(s*x,y,z) for x,y,z in [(.112,2.143,1.234),(.156,2.089,1.317),(.177,1.984,1.428),
                 (.178,1.916,1.507),(.152,1.85,1.614),(.138,1.81,1.718),(.142,1.794,1.773)]]
        m.cable(cheek, .019, umber, 7, LEATHER)
        m.cable([array(p)+s*.016*east for p in cheek], .008, red, 6, LEATHER)
        m.cable([bit, (.125*s,1.802,1.754), (.114*s,1.786,1.729)], .012, bronze, 6, GOLD)
        button(m, array(cheek[2])+s*.019*east, s*east, .048)
        # Rolled browband and small chased pendant on the forehead.
        arch = [(s*x,y,z) for x,y,z in [(.157,2.044,1.367),(.172,2.087,1.455),
                (.147,2.117,1.503),(.084,2.131,1.551),(.0,2.103,1.593)]]
        curve = smooth(arch)
        m.cable(curve, .021, red, 7, LEATHER)
        for side in (-1., 1.):
            m.cable(curve+.018*nose*side+.006*brow, .005, gold, 5, GOLD)
    button(m, array((.0,2.094,1.608)), brow, .041, 'a12819')
    # Forelock parts to either side of the brow ornament. Individual tips
    # curve over the band instead of ending on a straight horizontal line.
    for j in range(11):
        x = .009*(j-5)
        side = -1. if j<7 else 1.
        sweep = side*(.061+.022*sin(j*2.31))
        drop = .062+.041*cos(j*2.704)
        lock(m, [(x,2.124,1.32), (x*1.38,2.202,1.416), (x*1.72,2.207,1.486),
                 (x*.89+.47*sweep,2.181,1.541), (x*.51+sweep*.72,2.14,1.577),
                 (x*.48+sweep,2.088-.67*drop,1.61+.023*cos(j)),
                 (x*.51+sweep+.013*side,2.081-drop,1.628+.02*cos(j))],
             [.015,.021,.017,.019,.014,.008,.0008], '361f1c' if j%2 else hair, east)


def ear():
    m = Mesh('pinna')
    # A leaf curling in at the tip, with the ear opening forward.
    stations = smooth([(-.045,-.005,-.006,.034,.042),(.005,.0,.0,.052,.044),
                (.057,.012,.007,.055,.042),(.111,.027,.015,.048,.032),
                (.16,.041,.018,.034,.023),(.196,.041,.024,.019,.016),
                (.223,.029,.033,.002,.003)])
    a = np.linspace(.0, tau, 17)
    y, x, z, w, d = stations.T[:, :, None]
    cavity = np.maximum(np.sin(a), 0.)**2*np.clip((y-.011)/.054, 0., 1.)
    points = np.stack((x + w*np.cos(a), y+0*a, z+d*(np.sin(a)-1.51*cavity)), axis=-1)
    color = blend(bay, '47241a', np.clip(y*4.7, 0., 1.))
    m.grid(points, color, COAT, True, True, tint=1.-.65*cavity)


def trappings(m):
    # A padded girth and narrow overcheck following the actual ribs.
    rows = []
    for i in np.linspace(.29,.936,7):
        profile = array([array(BACK[7])*(1.-i)+array(BACK[8])*i])
        ring = []
        for a in np.linspace(.0,tau,29):
            p = back_point(profile, a)[0]
            ring.append(p+.024*(cos(a)*east+sin(a)*up))
        rows.append(array(ring))
    color = array([pigment(c) for c in (umber,red,red,red,red,red,umber)])
    m.grid(rows, color[:,None,:], BROCADE, closed=True)
    for row in (rows[0], rows[-1]):
        m.cable(row, .009, bronze, 5, GOLD)
    for s in [-1., 1.]:
        # The trace buckle and the guide at the withers are used by coach.gd.
        girth = array((s*.436,1.172,.128))
        chest = smooth([(0.,1.1,1.027),(.138*s,1.107,1.012),(.26*s,1.109,.953),
                 (.36*s,1.124,.869),(.406*s,1.144,.747),(.433*s,1.156,.592),
                 (.422*s,1.172,.363),girth])
        straps = [chest+h*up + h*(.198*along-.116*s*east) for h in (-.076,.076)]
        m.grid(straps, red, LEATHER, s<0)
        for line in straps:
            m.cable(line, .013, umber, 6, LEATHER)
            m.cable(line + .009*(s*east+along), .006, gold, 5, GOLD)
        for j in (3,6,10,12):
            axis = unit(s*east*(j/9.)+along*max(.0,1.-j/9.))
            m.bulb(chest[j]+axis*.011, (.019,.019,.019), gold, GOLD, 6, 4)
        button(m, girth, s*east, .065)
        # Strap climbs the shoulder, meeting its partner over the withers.
        path = smooth([(.393*s,1.141,.826),(.37*s,1.321,.739),(.273*s,1.523,.586),
                      (.194*s,1.631,.483),(.097*s,1.684,.433),(.0,1.699,.421)])
        m.cable(path, .025, umber, 7, LEATHER)
        m.cable(path+.012*(s*east+up), .012, red, 6, LEATHER)
        button(m, path[4]+.024*s*east, east*s, .044, '9c261b')
    button(m, array((0.,1.102,1.043)), along, .097, '2f6965')
    m.bulb((0.,1.102,1.063),(.031,.031,.012),bronze,GOLD,10,5)
    m.bulb((0.,1.102,1.071),(.018,.018,.008),gold,GOLD,8,5)
    for a in np.linspace(0,tau,11)[:-1]:
        m.bulb((.072*cos(a),1.102+.072*sin(a),1.053), (.012,.012,.009), 'fee391', GOLD, 5, 3)
    m.turn((0.,.965,1.046),[(-.038,.036),(-.03,.041),(.002,.032),(.015,.018),(.043,.012)],
           bronze, GOLD, 11)
    m.bulb((0.,.922,1.046),(.013,.017,.013),gold,GOLD,7,4)


def tail():
    m = Mesh('switch')
    # Preserve the workshop's random stream for subsequent sets.
    for j in range(10):
        x = rng.uniform(-.081,.081)
        length = .881+rng.random()*.251
        s = .069*sin(j*2.4)
        path = [(x*.33,1.48,-.916),(x*.53,1.475,-1.07),
                (x,1.347,-1.146+s*.42),(x+s*.47,1.143,-1.18+s),
                (x+s*.61,.917,-1.208+s),(x+s,.71,-1.255+s),
                (x+s*.76,1.577-length,-1.284+s),(x+s*.45,1.48-length,-1.31+s)]
        lock(m, array(path)-dock, [.036,.048,.061,.061,.057,.051,.036,.002],
             [hair,'361f19','211619'][j%3],east,6)


def soften_join(m, torso, hinge):
    """Match the torso normal field where the shoulder rolls under the skin."""
    points = m.points[0]
    upper = points[:,1]>-.169
    sample = points[upper].copy()
    target = sample[:,:3].copy()
    side = np.where(target[:,0]<0.,-1.,1.)
    target[:,0] *= side
    target += (.215,1.075,hinge)
    delta = target[:,None,:]-torso[None,:,:3]
    distance = np.sum(delta*delta,axis=-1)
    weights = np.exp(-distance/.008)
    weights /= np.maximum(1.e-10,weights.sum(axis=1,keepdims=True))
    surface = weights@torso[:,3:9]
    surface[:,0] *= side
    falloff = np.clip((sample[:,1]+.169)/.363,.0,.89)
    weight = falloff*np.exp(-distance.min(axis=1)/.011)
    sample[:,3:9] += weight[:,None]*(surface-sample[:,3:9])
    sample[:,3:6] /= np.linalg.norm(sample[:,3:6],axis=-1,keepdims=True)
    points[upper] = sample


def limbs(barrel):
    # A high, swept-back scapula leads into a short elbow and an almost
    # straight cannon. The stifle, by contrast, comes ahead of the hock.
    for rear in [False, True]:
        m = Mesh('hind' if rear else 'fore')
        shape = [(-.651,-.083,.018,.022),(-.61,-.091,.054,.072),
                 (-.574,-.097,.063,.099),(-.515,-.07,.071,.108),
                 (-.41,.021,.085,.126),(-.308,.099,.113,.164),
                 (-.176,.085,.141,.235),(-.022,.026,.165,.284),
                 (.151,-.016,.179,.287),(.295,-.022,.167,.255),
                 (.397,-.009,.117,.188),(.467,.005,.041,.096)] if rear else [
                 (-.649,-.012,.016,.016),(-.62,-.013,.051,.058),
                 (-.586,-.011,.061,.074),(-.54,-.013,.057,.067),
                 (-.496,-.011,.05,.057),(-.428,-.018,.06,.073),
                 (-.339,-.031,.081,.103),(-.237,-.061,.1,.132),
                 (-.151,-.052,.126,.168),(-.04,.028,.146,.192),
                 (.096,.074,.175,.218),(.217,.043,.15,.207),
                 (.313,.014,.121,.178),(.41,-.065,.055,.114)]
        y,z,w,d = smooth(shape).T[:, :, None]
        a = np.linspace(0,tau,19)
        bulge = np.exp(-((y+.012)/.275)**2)
        points = np.stack((w*np.cos(a)*(1.+.041*bulge*np.cos(4*a)),
                           y+0*a, z+d*np.sin(a)), axis=-1)
        shadow = .94 + .098*np.sin(a*3.+y*5.2)*bulge + .035*np.sin(a*5.+y*11.)
        pigment_mix = np.clip((y+.516)*3.69,.0,1.)
        m.grid(points, blend('37211e',bay,pigment_mix), COAT, True, True, tint=shadow)
        soften_join(m,barrel,-.69 if rear else .57)
        if rear:continue
        m = Mesh('hoof')
        y,z,w,d = smooth([(-.447,.023,.041,.047),(-.418,.011,.048,.052),
            (-.387,-.014,.046,.053),(-.356,-.029,.047,.052),(-.318,-.029,.055,.067),
            (-.285,-.025,.05,.056),(-.23,-.017,.034,.042),(-.103,-.011,.036,.048),
            (-.053,-.008,.039,.051),(-.013,-.002,.052,.061),(.025,.0,.042,.044)]).T[:, :, None]
        points = np.stack((w*np.cos(a),y+0*a,z+d*np.sin(a)), axis=-1)
        m.grid(points,'33221f',COAT,True,True,tint=.93+.083*np.cos(5*a+y))
        m = Mesh('shoe')
        profile = [(0.,.006,.003,.003),(0.,.006,.071,.092),(.014,.006,.073,.093),
                   (.025,.005,.071,.088),(.079,-.016,.062,.064),(.093,-.023,.058,.056),
                   (.102,-.024,.041,.044)]
        y,z,w,d = array(profile).T[:, :, None]
        points = np.stack((w*np.cos(a)*(1.-.14*np.sin(a)),y+0*a,z+d*np.sin(a)), axis=-1)
        m.grid(points,'594334',HORN,True,True,tint=.886+.136*np.cos(a*4.-y*16.))


def make():
    m = Mesh('mare')
    torso(m)
    barrel = m.points[0]
    mane(m)
    trappings(m)
    m = Mesh('crest')
    skull(m)
    bridle(m)
    for points in m.points:
        points[:,:3] -= poll
    ear()
    tail()
    limbs(barrel)
