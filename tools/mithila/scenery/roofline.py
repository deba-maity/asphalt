"""Street-level and skyline details for the seven traversable roofs of Lanka.

All storefronts face +Z. Their origin is the lip of the playable rectangle;
only the shallow brass edging is laid on the walking surface.
"""
from math import sin, cos, pi, tau

from mesh import Part, tint
from palace import BRONZE, DARK, FRIEZE, GOLD, RED, WOOD, arch, flower, urn
from citadel import BASALT, BRICK, ROOF, WINDOW, WING, eaves, slit
from regalia import drop
from assembly import lamp_tongues

IRON = ("443444", 4)
COPPER = ("b66b45", 4)
JADE = ("18878f", 5)
PEPPER = ("8c2633", 6)
EMBER = ("ffc275", 9)


def lantern(m, x, y, z, scale, near=True):
    with m.place((x, y, z), scale=scale):
        m.branch(IRON, (0, -.156, 0), (0, .028, 0), .019, sides=5)
        m.profile(BRONZE, 0, 0, [(-.273, .242), (-.19, .151), (-.149, .061)], 6, caps=True)
        m.profile(EMBER, 0, 0, [(-.607, .119), (-.389, .187), (-.267, .128)], 6)
        m.profile(GOLD, 0, 0, [(-.682, .039), (-.601, .153), (-.578, .161)], 6, caps=True)
        if near:
            for i in range(6):
                with m.place(yaw=i*tau/6):
                    m.branch(IRON, (0, -.615, .125), (0, -.391, .193), .014, sides=4)
                    m.branch(IRON, (0, -.391, .193), (0, -.25, .128), .014, sides=4)
            m.profile(PEPPER, 0, 0, [(-.876, .067), (-.725, .031), (-.662, .039)], 6)


def bay():
    # The existing shutters and panes are set between an inner gilded
    # reveal, two blocked-out corbels and the shadow of a projecting hood.
    m = Part()
    for side in (-1, 1):
        x = side*.479
        m.profile(BRONZE, x, .105, [(-2.131, .062), (-2.006, .077), (-1.848, .045),
                                     (-1.137, .045), (-.949, .072), (-.804, .063)], 7)
        m.box(BRICK, (x, -2.216, .15), (.17, .227, .276), bevel=.021)
        m.branch(GOLD, (x, -2.47, -.072), (x, -2.203, .231), .038, .063, sides=5)
        m.branch(COPPER, (x, -.94, .081), (x, -.701, .438), .041, .066, sides=5)
    with m.place((0, 0, .116)):
        arch(m, .928, -1.173, .351, .111, WOOD, 3)
    m.box(FRIEZE, (0, -2.143, .167), (1.136, .132, .296), repeat=3, lower=.38)
    m.box(BRONZE, (0, -2.063, .174), (1.21, .038, .372))
    for i in range(6):
        a, b = i*.203-.609, (i+1)*.203-.609
        def point(x, t):
            return x, -.509-.196*t+.174*x*x, .067+.398*t
        m.face(WING if i % 2 else tint(WING, .71),
               [point(a, 1), point(b, 1), point(b, 0), point(a, 0)])
        m.face(GOLD, [(a, point(a, 1)[1]-.046, .465), (b, point(b, 1)[1]-.046, .465),
                      point(b, 1), point(a, 1)])
    return m


def balcony():
    m = Part()
    # Shared by drying rooms, the bell keeper's balcony and the blue court.
    # The two existing posts are 40 percent of the roof depth apart.
    m.box(DARK, (0, -1.146, -.177), (2.112, .136, .533))
    for h, depth, mat in [(-1.069, .12, COPPER), (-.996, .092, FRIEZE), (-.392, .14, GOLD)]:
        m.box(mat, (0, h, .0), (2.208, .063, depth), repeat=6)
    for i in range(-5, 6):
        x = i*.19
        m.profile(BRICK, x, 0, [(-.951, .064), (-.868, .067), (-.743, .038),
                                (-.611, .056), (-.435, .037)], 5)
    for i in (-1, 1):
        m.branch(WOOD, (i*.792, -1.832, -.831), (i*.792, -1.162, .037), .059, .098)
        m.box(GOLD, (i*.781, -1.238, -.023), (.243, .157, .231))
    return m


def frontage():
    m = Part()
    # Normalised width 1.0. Separate from the unscaled lanterns so the
    # same piece fits the copper awning and the broader bell terrace.
    m.box(BRONZE, (0, -.421, .034), (1., .058, .152))
    m.box(IRON, (0, -.268, .064), (.997, .187, .053))
    m.box(GOLD, (0, -.126, .083), (1., .029, .039))
    m.box(COPPER, (0, -.063, .063), (1., .038, .047))
    for i in range(-10, 11):
        x = i*.046
        for s in (-1, 1):
            m.face(BRONZE if i % 2 else GOLD,
                   [(x+s*.018, -.264, .092), (x, -.355, .098), (x, -.262, .162)], reverse=s > 0)
            m.face(COPPER, [(x+s*.018, -.264, .092), (x, -.262, .162), (x, -.183, .098)], reverse=s > 0)
    return m


def sill():
    # Thin fired inlays inset 6 mm above the tiles. One continuous pattern
    # marks each solid edge without extending the walkable roof.
    m = Part()
    m.box(IRON, (0, -.003, -.151), (1., .019, .184))
    for v in (-.249, -.063):
        m.box(GOLD, (0, .001, v), (1., .018, .024))
    for i in range(-8, 9):
        x = i*.058
        diamond = [(x-.022, .009, -.153), (x, .009, -.088),
                   (x+.022, .009, -.153), (x, .009, -.223)]
        m.face(COPPER if i % 2 else GOLD, diamond)
    return m


def bracket():
    m = Part()
    m.box(BRICK, (0, -.847, .061), (.122, .976, .198))
    m.branch(WOOD, (0, -1.143, -.063), (0, -.439, .616), .058, .045, 6)
    m.box(BRONZE, (0, -.427, .348), (.136, .114, .831))
    m.profile(BURNISHED, 0, .736, [(-.51, .074), (-.37, .065), (-.274, .012)], 7)
    lantern(m, 0, -.469, .624, .872)
    return m


BURNISHED = ("e49b42", 4)


def bell():
    m = Part()
    # The bronze bell sits on a projecting platform at the third landing.
    m.box(BRICK, (0, -.128, 0), (1.431, .21, .937), bevel=.079)
    m.box(FRIEZE, (0, -.146, 0), (1.489, .091, .991), repeat=6)
    for side in (-1, 1):
        x = side*.45
        m.profile(BRONZE, x, 0, [(-.051, .131), (.183, .116), (.246, .084), (1.171, .077),
                                   (1.266, .098), (1.423, .111)], 10)
        for y in (.106, .247, 1.233):
            m.profile(GOLD, x, 0, [(y, .118), (y+.057, .123)], 10)
        m.branch(WOOD, (x, -.161, 0), (.373, -1.134, .017*side), .096, .079)
    m.box(FRIEZE, (0, 1.434, 0), (1.219, .158, .281), repeat=4, bevel=.029)
    m.profile(GOLD, 0, 0, [(.582, .263), (.631, .281), (.661, .251), (.689, .231)], 24)
    m.profile(BRONZE, 0, 0, [(.689, .232), (.778, .199), (.846, .19), (.949, .147), (1.041, .079)], 24)
    for j in range(10):
        with m.place(yaw=j*tau/10):
            flower(m, (0, .794, .201), .054, 7, True)
    m.profile(GOLD, 0, 0, [(1.036, .073), (1.113, .104), (1.216, .017)], 10)
    with m.place((0, 1.494, 0)):
        eaves(m, 0, .721, .357, WING, False)
        m.box(BRICK, (0, .364, 0), (.797, .116, .797))
        urn(m, 0, .421, 0, .456)
    return m


def canopy():
    # A deep arc of outlined cloth and an embroidered fall suspended
    # under the eaves. This lives entirely below the jumping plane.
    m = Part()
    for i in range(16):
        def point(k, v):
            u = k/16.
            bow = sin(u*pi)
            return (u-.5)*1.847, -.341-.479*v-.089*bow-.063*v*sin(u*4*pi)**2, .147+.763*v-.059*bow
        for a, b in ((0, .13), (.13, .94), (.94, 1.)):
            colour = GOLD if a == .94 else (PEPPER if i//2 % 2 else RED)
            for rev in (False, True):
                m.face(colour, [point(i, b), point(i+1, b), point(i+1, a), point(i, a)], reverse=rev)
        for s in (-1, 1):
            x, y, z = point(i if s < 0 else i+1, 1.)
            if (i+(s+1)//2) % 4 == 0 and (s < 0 or i == 15):
                drop(m, x, y, z, .092, .073)
    for side in (-1, 1):
        m.branch(WOOD, (side*.831, -1.441, -.036), (side*.831, -.799, .882), .046, .037)
    return m


def lantern_palace():
    # A deep colonnade and a lantern chamber with a tiered metal roof
    # frame the end of the course. Its lower end disappears into the old city.
    m = Part()
    m.box(BASALT, (0, 3.84, 0), (8.5, 7.68, 7.4), bevel=.311, lower=.34)
    m.box(FRIEZE, (0, 7.43, 0), (9.41, .532, 8.32), repeat=15)
    m.box(COPPER, (0, 7.74, 0), (9.51, .176, 8.43))
    m.box(BRICK, (0, 9.662, -.968), (7.771, 3.972, 4.63), lower=.45)
    m.box(IRON, (0, 11.43, 0), (9.652, .479, 8.651))
    m.box(FRIEZE, (0, 11.716, 0), (9.9, .417, 8.761), repeat=17)
    for i in range(-2, 3):
        with m.place((i*1.706, 0, 3.734)):
            slit(m, 0, 4.371, .801, 2.217, i % 2)
            for side in (-1, 1):
                x = side*.768
                m.box(IRON, (x, 4.117, 0), (.183, 6.41, .307))
                m.branch(BRONZE, (x, 6.426, .128), (x, 7.27, .458), .096, .173)
            arch(m, 1.748, 10.209, .911, .417, BRICK, 3)
            lantern(m, 0, 10.913, -.603, 1.752, False)
        with m.place((i*1.707, 8.24, 1.373)):
            slit(m, 0, 0, .846, 2.622, True)
    for i in range(6):
        x = (i-2.5)*1.706
        m.profile(COPPER, x, 3.71, [(7.822, .367), (8.205, .324), (8.33, .199),
                                     (10.57, .179), (10.69, .33), (11.211, .379)], 8, flutes=.11)
        for y in (8.201, 10.713):
            m.profile(GOLD, x, 3.71, [(y, .337), (y+.11, .341)], 8)
    eaves(m, 11.852, 5.284, 1.714, WING)
    m.box(IRON, (0, 13.543, 0), (5.571, .476, 5.571))
    m.box(BRICK, (0, 14.87, 0), (5.149, 2.758, 5.149), bevel=.133)
    for side in range(4):
        with m.place(yaw=side*pi/2):
            with m.place((0, 13.93, 2.591)):
                for x in (-1.435, 0., 1.435):
                    slit(m, x, 0, .823, 1.911, True)
                for x in (-2.161, -.717, .717, 2.161):
                    m.box(BRONZE, (x, 1.121, .03), (.132, 2.548, .319))
            urn(m, 2.81, 13.471, 2.81, 1.61, True)
    m.box(FRIEZE, (0, 16.194, 0), (5.901, .36, 5.901), repeat=11)
    for y, r, h, mat in [(16.38, 3.78, 1.371, ROOF), (18.03, 2.946, 1.411, WING),
                          (19.891, 2.204, 1.364, ROOF)]:
        eaves(m, y, r, h, mat)
        m.box(BRONZE, (0, y+h, 0), (r*1.091, .512, r*1.091))
        m.box(BRICK, (0, y+h+.326, 0), (.96*r, .189, .96*r))
    urn(m, 0, 21.607, 0, 3.711)
    return m


def oriel():
    """Twin shutters open on a covered reading porch over the alley."""
    m = Part()
    m.box(WOOD, (0, -2.224, .39), (3., .187, 1.061), bevel=.037)
    m.box(FRIEZE, (0, -2.171, .901), (3.094, .181, .202), repeat=8)
    m.box(BRICK, (0, -2.35, .79), (2.94, .143, .237))
    for side in (-1, 1):
        x = side*1.259
        m.branch(WOOD, (x, -3.31, -.133), (x, -2.26, .816), .102, .067, 6)
        m.box(FRIEZE, (x, -2.944, -.034), (.264, 1.069, .236), repeat=1)
        m.profile(COPPER, x, .773, [(-2.153, .089), (-1.98, .113), (-1.886, .069),
                                      (-.849, .061), (-.713, .132), (-.63, .101)], 8)
        m.box(GOLD, (x, -1.461, .359), (.081, .073, .831))
        for j in range(3):
            m.box(JADE, (x, -1.807, .142+j*.213), (.051, .677, .106))
    for x in [-1.21, 0., 1.21]:
        m.branch(BRONZE, (x, -1.12, -.14), (x, -.486, .765), .049, .067, 5)
    m.box(IRON, (0, -1.982, .813), (2.52, .218, .089))
    m.box(GOLD, (0, -1.422, .831), (2.618, .089, .124))
    for i in range(-6, 7):
        m.profile(BRICK if i%2 else COPPER, .181*i, .811,
                  [(-1.902, .066), (-1.768, .034), (-1.653, .069), (-1.457, .045)], 5)
    for i in (-.63, .63):
        with m.place((i, 0, .811)):
            arch(m, 1.26, -1.039, .458, .109, BRONZE, 3)
    m.box(COPPER, (0, -.578, .75), (.104, .177, .169))
    lantern(m, 0., -.484, .727, .977)
    m.box(FRIEZE, (0, -.139, .051), (3.371, .283, .386), repeat=7)
    for j in range(14):
        def edge(i, t):
            u = (i-7)/7
            return u*1.644, -.167-.517*t+.206*u**6, -.056+1.157*t
        p, q, r, s = edge(j, 1), edge(j+1, 1), edge(j+1, 0), edge(j, 0)
        m.face(ROOF if j%2 else PEPPER, [p,q,r,s])
        m.branch(BRONZE, p,s, .031, .023, 5)
        m.face(GOLD, [(p[0], p[1]-.061, p[2]),(q[0],q[1]-.061,q[2]),q,p])
    return m


def reading_tower():
    """An open attic over the hip of a house at the side of the route."""
    m = Part()
    m.box(BASALT, (0,.473,0), (2.339,1.224,2.171), lower=.29)
    m.box(FRIEZE, (0,1.043,0), (2.784,.283,2.42), repeat=7)
    m.box(COPPER, (0,1.191,0), (2.862,.105,2.51))
    m.box(IRON, (0,2.083,-.544), (2.016,1.78,.594))
    for s in (-1,1):
        x = s*1.142
        for z in (-.848, .862):
            m.profile(BRONZE, x,z, [(1.19,.163),(1.32,.122),(1.5,.079),
                                      (2.544,.064),(2.765,.151),(2.871,.168)], 9)
            m.branch(GOLD, (x,2.48,z), (1.434*s,2.93,z*1.517), .069,.031,6)
        with m.place((s*.453,1.287,-.232)):
            slit(m, 0, 0, .552, 1.17, True)
        with m.place((x,0,0), s*pi/2):
            arch(m, 1.73,2.069,.763,.131,BRICK,4)
        m.branch(WOOD, (x,1.659,-.91),(x,1.659,.91),.041,sides=6)
        lantern(m, x*.82,2.843,1.177,.93,False)
    m.box(BRONZE, (0,2.881,0), (3.216,.211,2.887))
    with m.place((0,0,.937)):
        arch(m, 2.32,2.029,.77,.179,FRIEZE,5)
    m.box(GOLD, (0,1.624,.896), (2.326,.073,.095))
    for i in range(-5,6):
        m.box(COPPER, (.181*i,1.397,.904), (.057,.409,.086))
    # Curved barrel vault, ridge beam, gilded seams at each course.
    for j in range(16):
        def vault(i,z):
            a = pi*i/16
            return -1.695*cos(a), 2.904+1.063*sin(a), z
        a, b, c, d = vault(j,1.61), vault(j+1,1.61), vault(j+1,-1.61), vault(j,-1.61)
        m.face(tint(WING, .884 if j%2 else 1.), [a,b,c,d])
        if j%2==0:m.branch(BRONZE, a,d,.038,sides=5)
        for s in (-1,1):
            p,q = vault(j,1.541*s), vault(j+1,1.541*s)
            m.branch(GOLD,p,q,.061,sides=6)
            m.face(BRICK,[(0,2.799,1.541*s),q,p], reverse=s<0)
    for s in (-1,1):
        with m.place(yaw=pi if s<0 else 0.):
            flower(m,(0,3.383,1.601),.43,11,True)
    m.branch(GOLD,(0,3.98,-1.76),(0,3.98,1.76),.088,sides=7,caps=True)
    for z in (-1.31,0.,1.31):
        urn(m,0,3.956,z,.847,True)
    return m


def sky_lamps():
    """A lamp market in the cleft between buildings, below the ledge."""
    m = Part()
    for i in range(18):
        def drape(j):
            return (j-9)*.263, -.831*sin(j*pi/18), .037*cos(j*.844)
        m.branch(BRONZE, drape(i), drape(i+1), .022, sides=4)
        if i%4==1:
            x,y,z = drape(i)
            lantern(m, x,y,z, .721 if i%8==1 else 1.031, False)
    return m


def parts():
    return {"AlleyOriel": oriel(), "RoofLibrary": reading_tower(), "LightRope": sky_lamps(),
            "ClayWicks": lamp_tongues(),
            "LankaBay": bay(), "LankaBalcony": balcony(), "LankaFrieze": frontage(),
            "LankaRim": sill(), "LampHook": bracket(), "BellFrame": bell(),
            "SilkAwning": canopy(), "LanternPalace": lantern_palace()}
