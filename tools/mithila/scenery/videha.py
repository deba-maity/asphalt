"""Mithila's ceremonial avenue, the bow hall and the wedding mandapa.

The original pavilions have different spans at the river and in the palace.
The capitals sit on the pier centres. Only the carved ribs scale with span.
"""
from math import cos, pi, sin, tau

from mesh import Part
from palace import (BRONZE, CREAM, DARK, FRIEZE, GOLD, LATTICE, RED, ROOF,
                    ROSE, SAND, SHADE, WOOD, arch, bracket, canopy, flower, hanging,
                    molding, shaft, urn)
from regalia import arch_band, drop

COPPER = ("bf6531", 4)
VERMILION = ("a53322", 6)
IVORY = ("f6deb1", 4)
PEACOCK = ("0f6e68", 5)
WICK = ("ffb945", 9)
MAHOGANY = ("6b2335", 0)


def capital():
    m = Part()
    # An eight-sided lotus base and a pair of anklets clasp the existing column.
    for y, r in ((.231, .434), (1.343, .32), (2.918, .245), (3.138, .273), (3.525, .415)):
        m.profile(BRONZE, 0, 0, [(y-.047, .94*r), (y-.009, r*1.044),
                                   (y+.037, r*1.021), (y+.063, r*.956)], 12)
        m.profile(GOLD, 0, 0, [(y-.008, r*1.059), (y+.019, r*1.053)], 12)
    for side in range(4):
        with m.place(yaw=pi*.5*side):
            flower(m, (0., 1.029, .276), .217, 10)
            bracket(m, 0., 3.084, .166, .69, .631, ROSE)
            m.box(FRIEZE, (0., 3.732, .602), (.408, .154, .468), bevel=.046)
            m.box(GOLD, (0., 3.813, .606), (.46, .045, .491))
    m.profile(ROSE, 0, 0, [(5.036, .342), (5.139, .306), (5.275, .237)], 8, caps=True)
    urn(m, 0, 5.266, 0, .839)
    return m


def bay():
    m = Part()
    # Keep the sinusoidal cusps registered to author_courtyard.gallery.
    path = []
    for i in range(43):
        t = i/42
        curve = max(0., sin(pi*t))
        edge = 3.23+1.10*curve**.64+.112*abs(sin(7*pi*t))*curve**.35
        path.append(((t-.5)*3.5, edge))
    arch_band(m, path, .091, .245, CREAM)
    m.box(FRIEZE, (0, 4.814, .332), (3.499, .137, .12), repeat=7)
    m.box(DARK, (0, 4.908, .335), (3.499, .062, .131))
    m.box(GOLD, (0, 4.951, .345), (3.499, .038, .177))
    for side in (-1, 1):
        flower(m, (1.23*side, 4.384, .291), .217, 9)
        for i in range(3):
            urn(m, side*(.434+i*.413), 5.049, 0, .364, True)
        drop(m, side*1.149, 4.813, .419, .603, .091)
    flower(m, (0, 4.971, .449), .362, 12)
    # The shadow under the ambulatory reads as a coffered ceiling in reverse.
    for x in (-1.614, -.648, .648, 1.614):
        m.box(WOOD, (x, 4.778, -.927), (.143, .141, 1.427))
        m.box(BRONZE, (x, 4.708, -.929), (.121, .041, 1.413))
    return m


def wall():
    m = Part()
    # A continuous lower terrace with deep, dark pierced screens and
    # projecting stone ribs between the inner court and the skyline.
    m.box(ROSE, (0, 1.854, -.453), (7., 4.07, 1.), lower=.274)
    m.box(FRIEZE, (0, .529, .002), (6.99, .551, .362), repeat=8)
    m.box(BRONZE, (0, .874, .012), (6.99, .074, .372))
    m.box(FRIEZE, (0, 3.517, 0), (7., .477, .619), repeat=9)
    m.box(CREAM, (0, 3.847, -.31), (7., .187, 1.764))
    m.box(GOLD, (0, 3.961, -.337), (7., .064, 1.851))
    for i in range(4):
        x = -3.5+i*1.75
        shaft(m, x, .231, 3.437, .196, False)
        x += .875
        with m.place((x, 0, .248)):
            m.box(SHADE, (0, 2.128, -.166), (1.427, 2.321, .064))
            m.box(LATTICE, (0, 2.027, -.112), (1.316, 1.95, .061), repeat=1)
            m.box(GOLD, (0, 1.063, .017), (1.421, .074, .241))
            arch(m, 1.75, 2.49, .735, .225, SAND, 3)
        for j in (-1, 1):
            m.profile(SAND, x+.34*j, -.054, [(3.966, .154), (4.361, .108), (4.418, .062)], 6)
    m.box(CREAM, (0, 4.456, -.056), (7., .146, .377))
    return m


def pavilion():
    m = Part()
    # Set back the heavy masonry below a roof lantern open on all sides.
    m.box(SAND, (0, 2.253, 0), (4.811, 5.126, 4.811), lower=.27)
    molding(m, 4.758, 4.93, 4.93, [(FRIEZE, .316, .17), (IVORY, .097, .397),
                                   (COPPER, .144, .51)])
    for i in range(4):
        with m.place(yaw=i*pi*.5):
            for j in (-1, 0, 1):
                x = j*1.554
                m.box(BRONZE, (x, 2.792, 2.412), (1.23, 2.741, .164))
                m.box(LATTICE, (x, 2.753, 2.513), (1.124, 2.559, .102), repeat=1)
                m.box(CREAM, (x, 1.323, 2.491), (1.362, .134, .486))
            m.box(FRIEZE, (0, 1.141, 2.416), (4.816, .183, .347), repeat=6)
            with m.place((0, 5.227, 2.023)):
                for j in (-2, -1, 0, 1):
                    shaft(m, j*1.0115, 0., 2.077, .132, False)
                for j in (-1, 1):
                    m.branch(BRONZE, (j*1.934, 1.284, 0.), (j*2.131, 2.074, .53), .082, .128)
            urn(m, 2.384, 7.826, 2.384, 1.018, True)
    molding(m, 7.208, 4.68, 4.68, [(SAND, .177, .117), (FRIEZE, .285, .29),
                                   (CREAM, .089, .644), (COPPER, .102, .473)])
    with m.place((0, 7.821, 0)):
        canopy(m, 2.417, 2.629, ROOF, 14)
    return m


def standard():
    m = Part()
    for s in (-1, 1):
        m.branch(BRONZE, (s*.211, 4.619, -.711), (s*.211, 4.619, .0), .026, sides=7)
        m.branch(GOLD, (s*.211, 4.32, -.702), (s*.211, 4.619, -.114), .021, sides=6)
    m.box(BRONZE, (0., 4.616, 0.), (.733, .073, .073))
    with m.place((0., 4.613, 0.)):
        hanging(m, VERMILION, .569, 1.518)
    flower(m, (0, 3.773, .119), .196, 10)
    return m


def crown(sun):
    """Ribbed cap and gallery ornaments for the four garden pavilions.

    Width is normalized to one, all heights in metres. The original stone
    dome stays inside the metal skin, and supports the silk pennant.
    """
    m = Part()
    tile = COPPER if sun else PEACOCK
    rim = [(5.571,.362),(5.719,.391),(5.91,.388),(6.199,.334),
           (6.467,.237),(6.617,.156),(6.769,.071)]
    m.profile(tile,0,0,[(h,r,.732+.242*sin((h-5.63)*2.71)) for h,r in rim],
              48,flutes=.015,caps=True)
    for y,r in [(5.578,.37),(5.722,.399),(5.89,.394),(6.714,.096)]:
        m.profile(GOLD,0,0,[(y-.026,r),(y+.034,r)],48)
    for i in range(16):
        a = i*tau/16
        with m.place(yaw=a):
            for (y,r),(h,t) in zip(rim,rim[1:]):
                def rib(k,v,d):
                    return k*.0076,v,d+.0027
                for s in (-1,1):
                    m.face(BRONZE if s==1 else GOLD,[rib(s,y,r),rib(s,h,t),
                           (0,h,t+.013),(0,y,r+.013)],reverse=s<0)
            if i%2==0:
                m.profile(GOLD,0,.399,[(5.717,.009),(5.881,.015),(6.073,.001)],6,caps=True)
    m.profile(GOLD,0,0,[(6.711,.091),(6.86,.062),(6.917,.038),
                         (7.049,.044),(7.17,.019),(7.332,.001)],14,caps=True)
    for k in range(4):
        with m.place(yaw=k*pi*.5):
            long = k%2==0
            distance = .264 if long else .412
            posts = (-.404, 0., .404) if long else (-.257,.257)
            width = .404 if long else .514
            for i,x in enumerate(posts):
                for y,r in [(3.747,.054),(5.102,.041),(5.216,.047)]:
                    m.profile(BRONZE,x,distance,[(y,r),(y+.057,r)],10)
                if i>0:
                    with m.place((x-.5*width,0,distance+.029)):
                        arch(m,width,4.797,.413,.051,ROSE,3)
            m.box(FRIEZE,(0,5.374,distance+.057),(.93 if long else .648,.18,.039),repeat=4)
            m.box(GOLD,(0,3.572,distance+.143),(1.088 if long else .791,.067,.041))
    return m


def grand_door():
    # Behind the entrance to the southern arcade. The three projecting
    # bays keep the same central axis as the spire above them.
    m = Part()
    for centre in (-3.342,0.,3.342):
        height = 5.344 if centre==0. else 3.851
        with m.place((centre,0,4.221)):
            m.box(SAND,(0,4.217,.051),(3.37,8.527,.164),lower=.437)
            m.box(FRIEZE,(0,.576,.147),(3.361,.977,.324),repeat=6)
            m.box(SHADE,(0,.521*height,.187),(2.717,height,.16))
            if centre:
                m.box(LATTICE,(0,2.413,.293),(2.461,3.309,.11),repeat=1.3)
            else:
                for s in (-1,1):
                    x = s*.603
                    m.box(WOOD,(x,2.427,.279),(1.194,4.837,.111))
                    m.box(ROOF,(x,2.109,.363),(.832,3.651,.064),bevel=.077)
                    for i in range(6):
                        y = .477+i*.621
                        m.box(BRONZE,(x,y,.391),(1.052,.097,.047))
                        for dx in (-.369,.365):
                            m.branch(GOLD,(x+dx,y,.373),(x+dx,y,.471),.074,.041,7,caps=True)
                    m.box(GOLD,(s*.103,2.406,.437),(.063,4.81,.041))
                    flower(m,(x,2.187,.453),.314,9)
            with m.place((0,0,.577)):
                arch(m,2.691,height-1.408,1.327,.43,CREAM)
            for side in (-1,1):
                shaft(m,side*1.424,.571,height+.034,.21,True)
                bracket(m,side*1.361,height-.587,.543,.619,.991,BRONZE)
                flower(m,(side*1.074,height-.266,.807),.183,10)
                if centre:m.box(ROSE,(side*1.54,height+.317,.44),(.271,.728,.811))
            molding(m,height+.137,3.067,1.706,[(FRIEZE,.297,.158),(CREAM,.142,.421),(BRONZE,.084,.52)])
            if centre:
                m.box(SHADE,(0,height+.67,.51),(3.896,.244,1.843))
                for i in range(15):
                    x=(i-7)*.229
                    m.profile(CREAM,x,1.177,[(height+.731,.089),(height+.873,.062),
                              (height+1.173,.074),(height+1.281,.093)],8)
                m.box(BRONZE,(0,height+1.336,1.174),(3.632,.163,.267))
                for s in (-1,1):urn(m,s*1.561,height+1.409,1.177,.476)
            else:
                m.box(LATTICE,(0,height+1.903,.177),(1.861,2.11,.177))
                m.box(BRONZE,(0,height+.829,.253),(2.183,.13,.418))
                with m.place((0,height,.462)):
                    arch(m,2.061,2.366,.731,.212,ROSE)
                for s in (-1,1):shaft(m,s*1.059,.514,2.944,.14,False)
            m.box(FRIEZE,(0,8.353,.137),(3.419,.667,.448),repeat=6)
            m.box(GOLD,(0,8.791,.299),(3.528,.124,.646))
    return m


def procession():
    return {"VidehaPier": capital(), "VidehaCusp": bay(), "VidehaWall": wall(),
            "VidehaPavilion": pavilion(), "VidehaSilk": standard(),
            "EnamelChhatri":crown(False), "CopperChhatri":crown(True)}


def peacock(m, side):
    # Each bronze bird grows out of one of the two swept arms of the throne.
    with m.place((side*.739, .496, -.034)):
        spine = [(0, -.03, -.131, .096), (.02, .139, -.026, .079), (.048, .199, .013, .103),
                 (.081, .29, .029, .071), (.07, .374, .062, .045), (.035, .453, .086, .048),
                 (0, .509, .113, .063), (0, .542, .162, .064)]
        for a, b in zip(spine, spine[1:]):
            m.branch(BRONZE if b[1] < .2 else PEACOCK,
                     (side*a[0], a[1], a[2]), (side*b[0], b[1], b[2]), a[3], b[3], 10, caps=True)
        m.profile(PEACOCK, 0, .14, [(.473, .014), (.492, .055), (.538, .079), (.587, .061), (.611, .031)], 12, caps=True)
        for x in (-.047, .047):
            m.branch(IVORY, (x, .548, .167), (x*1.569, .553, .177), .026, .019, 10, caps=True)
            m.branch(DARK, (x, .546, .171), (x*1.634, .553, .181), .017, .013, 8, caps=True)
        m.branch(GOLD, (0, .52, .178), (0, .481, .263), .043, .006, 7, caps=True)
        for j in (-1, 0, 1):
            m.branch(GOLD, (0, .563, .121), (j*.046, .656, .094), .008, .017, 5, caps=True)
        for j in range(6):
            a = .27*j
            m.branch(PEACOCK if j % 2 else GOLD, (.09*side, .237, -.048),
                     (side*(.148+.082*sin(a)), .157+.239*sin(a), -.518-.139*cos(a)), .042, .027, 6)
        m.branch(BRONZE, (.013, .233, .016), (.013, .342, -.645), .051, .06, 10)
        m.branch(VERMILION, (.013, .287, -.071), (.013, .399, -.645), .044, .051, 10)


def seat():
    m = Part()
    # These pieces lock to the step risers, not the walkable marble.
    for i in range(3):
        h, z, half = .115+i*.14, 1.071-.115*i, 2.7-.18*i
        m.box(FRIEZE, (0, h-.041, z), (2.*half, .098, .038), repeat=21)
        m.box(BRONZE, (0, h+.017, z), (2.*half, .022, .047))
        m.box(GOLD, (0, h+.027, z+.012), (2.*half, .009, .041))
        m.box(RED, (0, h+.038, z-.086), (1.729, .004, .231))
        for s in (-1, 1):
            m.box(GOLD, (s*.842, h+.042, z-.086), (.021, .006, .231))
    m.box(MAHOGANY, (0, 1.136, -.838), (1.422, 1.154, .151), bevel=.074)
    for side in (-1, 1):
        peacock(m, side)
        m.profile(BRONZE, side*.801, -.712,
                  [(.42, .146), (.57, .138), (.644, .118), (1.426, .1), (1.56, .144), (1.638, .091)], 14, flutes=.09)
        urn(m, side*.801, 1.619, -.712, .348)
        flower(m, (side*.804, 1.448, -.612), .126, 9)
    with m.place((0., 0., -.712)):
        path = []
        for j in range(33):
            t = j/32.
            path.append(((2.*t-1.)*.843, 1.409+.331*sin(pi*t)**.68+.063*sin(5*pi*t)**2))
        arch_band(m, path, .12, .122, COPPER)
        flower(m, (0., 1.673, .101), .204, 12)
    m.box(GOLD, (0., .504, .116), (1.567, .071, .096), bevel=.019)
    m.box(RED, (0., .593, .085), (1.361, .11, .064), bevel=.023)
    return m


def diya():
    m = Part()
    # Tall deepastambha. The shafts and tier heights leave the sightline to
    # the dais open even from the centre of the wedding pavilion.
    m.profile(BRONZE, 0, 0, [(0, .224), (.063, .244), (.104, .229), (.183, .148), (.21, .14),
                             (.324, .066), (1.157, .066), (1.341, .093), (1.5, .046)], 12, flutes=.07, caps=True)
    for i in range(3):
        h, size = .723+.356*i, .247-.038*i
        m.profile(GOLD, 0, 0, [(h-.113, .089), (h-.068, size*.63),
                              (h, size), (h+.021, size), (h+.047, size*.91)], 16, caps=True)
        m.profile(DARK, 0, 0, [(h+.031, size*.922), (h+.051, size*.918)], 16, caps=True)
        for j in range(5):
            with m.place(yaw=j*tau/5+i*.427):
                m.branch(BRONZE, (0, h-.03, size*.781), (0, h+.059, size+.038), .083, .047, 6)
                m.profile(WICK, 0, size+.031, [(h+.037, .023), (h+.084, .041), (h+.119, .031),
                                              (h+.167+.026*sin(i+j*2), .003)], 6)
    urn(m, 0, 1.477, 0, .234)
    return m


def janak():
    return {"PeacockStep": seat(), "CourtDiya": diya(), "SouthDoor":grand_door()}


SAFFRON = ("ff9519", 0)
YELLOW = ("ffbc26", 0)
JASMINE = ("ffe7c6", 0)
LEAF = ("49732e", 0)
POMEGRANATE = ("c62f22", 0)


def bloom(m, x, y, z, r, k):
    # Stacked whorls of petals compressed around the garland cord.
    colour = [YELLOW, SAFFRON, YELLOW, SAFFRON, YELLOW, SAFFRON, POMEGRANATE,
              JASMINE, JASMINE, JASMINE, POMEGRANATE][k % 11]
    def petal(j, i):
        a = tau*(i%14)/14+k*2.327+j*.063
        b = (j/6-.5)*pi*.974
        edge = .5+.5*sin(a*7.+.59*j)
        span = r*(.83+.255*edge)
        lift = b+.094*sin(a*4.+j*.6)
        norm = (sin(a)*cos(lift), sin(lift), cos(a)*cos(lift))
        point = (x+sin(a)*cos(b)*span, y+sin(b)*span, z+cos(a)*cos(b)*span)
        return point, norm, (.85+.15*edge)*(.91+.09*sin(b))
    rings = [[petal(j, i) for i in range(14)] for j in range(7)]
    for low, high in zip(rings, rings[1:]):
        for i in range(14):
            j = (i+1)%14
            points, normals, relief = zip(low[i], low[j], high[j], high[i])
            m.face(colour, points, normals=normals, shade=relief, uv=[(.25,.25)]*4)


def garland():
    # Each unit occupies a quarter span. The valance and the lower cord
    # share a rhythm, with the centre bell below the deepest petal.
    m = Part()
    for i in range(23):
        # Every cord continues into the valance at its attachment points.
        t = i/22
        h = sin(pi*t)
        x = 1.259*(t-.5)
        y = 3.29-.436*h**.87
        bloom(m, x, y, .009, .061-.014*h+.008*cos(i*3.77), i+2)
        if i in (3, 8, 14, 19):
            for sign in (-1, 1):
                a = (x, y, 0.)
                b = (x+.046*sign, y-.13, .017)
                c = (x+.073*sign, y-.231, .06)
                d = (x+.039*sign, y-.112, .074)
                for reverse in (False, True):
                    m.face(LEAF, [a,b,c,d], reverse=reverse)
    drop(m, 0., 2.831, .01, .072, .067)
    return m


def tendril():
    m = Part()
    # A single turn around a silk-covered post. Repeat without joining
    # cylinders so light still passes between the flowers and the bronze.
    for i in range(18):
        a = tau*i/18
        bloom(m, .148*cos(a), i*.0281, .148*sin(a), .0457, i)
    return m


def canopy_medallion():
    # Concentric petals and bell ornaments on the underside of the canopy.
    m = Part()
    for r, y, hue in ((1.42, 3.438, COPPER), (1.389, 3.441, GOLD), (1.011, 3.445, GOLD)):
        m.profile(hue, 0, 0, [(y+.035, r-.048), (y, r-.026), (y, r+.011), (y+.034, r+.034)], 56)
    for j in range(16):
        with m.place(yaw=tau*j/16):
            for row in range(2):
                with m.place((0, -.04*row, .0), yaw=row*pi/16):
                    def petal(i):
                        x, z, h = [(0., .163, .0), (-.17, .746, .076), (-.161, .929, .052),
                                   (0., 1.378, 0.), (.161, .929, .052), (.17, .746, .076)][i]
                        return x*(1.-.27*row), 3.443-h, z*(1.-.31*row)
                    ridge = (0., 3.258, .727-.155*row)
                    for i in range(6):
                        m.face([GOLD, VERMILION, BRONZE, VERMILION][row*2+(i//3)],
                               [petal(i), petal((i+1)%6), ridge], reverse=True)
            drop(m, 0., 3.464, 1.572, .124+.067*(j%2), .082)
    m.profile(GOLD, 0, 0, [(3.168, .079), (3.215, .166), (3.33, .257), (3.471, .244)], 20, flutes=.147)
    drop(m, 0., 3.171, .0, .091, .124)
    return m


def mandapa():
    return {"FlowerSwag": garland(), "MarigoldTwist": tendril(), "LotusCeiling": canopy_medallion()}
