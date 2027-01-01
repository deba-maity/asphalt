"""The carved basalt and hammered bronze fittings of Lanka's royal hall.

The dais steps, carpet, royal marks and the two gameplay floor levels stay
in court_hall.gd. Each repeatable piece here has its own local origin.
"""
from math import cos, pi, sin, sqrt, tau

import lookout
from mesh import Part, add
from metalwork import facets, sweep
from palace import BRONZE, DARK, GOLD, flower, urn
from regalia import arch_band, drop

BLACK = ("251b2a", 0)
STEEL = ("3c384b", 4)
COPPER = ("a85c37", 4)
BURNISH = ("da8838", 4)
STONE = ("553442", 0)
LACQUER = ("741f2d", 0)
TURQUOISE = ("125655", 0)
BLOOD = ("b92e29", 4)
IVORY = ("f7ce8b", 4)


def serpent(m, side):
    # The spine coils up from a carved plinth. The flared hood has a
    # convex interior, a second relief along the rim and a gilded keel.
    path = [(.0, .176, .0, .273), (.186, .42, .137, .237), (.279, .821, .241, .163),
            (.114, 1.208, .392, .142), (-.19, 1.454, .453, .161),
            (-.29, 1.764, .51, .164), (-.159, 2.191, .412, .183),
            (.028, 2.584, .307, .214), (.013, 3.071, .477, .236),
            (-.203, 3.287, .619, .212)]
    spine = [(side*x, y, z, r) for x, y, z, r in path]
    sweep(m, spine, COPPER, 16, True)
    for x, y, z, r in spine[1:-2]:
        facets(m, (x, y, z+r*.812), (r*.541, r*.756, .066), BURNISH, 8, 4)
    edges = [(.072, 2.064), (.32, 2.291), (.511, 2.534), (.634, 2.829),
             (.591, 3.126), (.447, 3.341), (.209, 3.476), (.003, 3.502)]
    for k in (-1, 1):
        border = [(k*w-.088*side, y, .415-.334*w, .037) for w, y in edges]
        sweep(m, border, GOLD, 7)
        for j, (a, b) in enumerate(zip(border, border[1:])):
            c, d = (-.077*side, a[1], .528), (-.077*side, b[1], .528)
            m.face(BLACK if j % 2 else STEEL, [c, a[:3], b[:3], d], reverse=k < 0)
            m.branch(BURNISH, (c[0], c[1], c[2]+.019), a[:3], .024, .037, sides=6)
        facets(m, (k*.392-side*.089, 2.944, .375), (.109, .203, .066), GOLD, 8, 6)
        facets(m, (k*.392-side*.089, 2.961, .419), (.065, .153, .047), LACQUER, 8, 6)
    # Cast head, brow and ivory fangs. The two eyes look into the aisle.
    with m.place((-.236*side, 3.174, .648), yaw=-side*.615):
        facets(m, (0, .028, .054), (.264, .191, .312), BURNISH)
        facets(m, (0, -.073, .264), (.199, .092, .209), COPPER)
        facets(m, (0, -.132, .273), (.157, .042, .186), BLACK, 10, 5)
        facets(m, (0, -.174, .251), (.176, .049, .18), BRONZE, 10, 5)
        for k in (-1, 1):
            facets(m, (k*.166, .055, .234), (.089, .064, .068), DARK, 9, 5)
            facets(m, (k*.158, .061, .282), (.054, .037, .031), BLOOD, 8, 4)
            m.branch(GOLD, (k*.058, .073, .351), (k*.246, .157, .128), .038, .056)
            m.branch(IVORY, (k*.124, -.103, .386), (k*.099, -.246, .366), .027, .004)
        flower(m, (0, .133, .273), .079, 6, True)


def throne():
    m = Part()
    # The low and high seats share the same back and arch.
    # All dimensions here are measured from the centre of its top step.
    for side in (-1, 1):
        with m.place((side*2.431, 0, 0)):
            m.box(BLACK, (0, .093, 0), (.689, .185, .742), bevel=.081)
            m.profile(GOLD, 0, 0, [(.161, .37), (.226, .358), (.29, .219)], 12)
            serpent(m, side)
        with m.place((side*2.48, .0, -.83)):
            m.box(STONE, (0, 2.206, 0), (.556, 4.413, .422), bevel=.071)
            for k in (-1, 1):
                m.box(BRONZE, (k*.31, 2.069, .137), (.065, 4.132, .211))
            for i in range(6):
                flower(m, (0, .591+.589*i, .261), .239, 8, i % 2 == 0)
            urn(m, 0, 4.391, 0, .746)
    with m.place((0, 0, -.754)):
        curve = [(2.608*i/26, 3.849+1.158*sqrt(max(0, 1-(i/26)**2))+.413*(1-abs(i/26))**4)
                 for i in range(-26, 27)]
        arch_band(m, curve, .33, .198, BLACK)
        for j in range(-9, 10):
            i = 26+int(j*2.716)
            x, y = curve[i]
            flower(m, (x, y+.171, .226), .139 if j else .267, 8, True)
    # Lamellar inner band around the seat's original rays. The gilded
    # leaves catch the light of the two lamps on either side of the king.
    facets(m, (0, 1.724, -.667), (1.554, 1.76, .179), BLACK, 32, 16)
    facets(m, (0, 1.721, -.588), (1.389, 1.542, .19), ("372238", 0), 40, 20)
    for i in range(48):
        def rim(j, r, z):
            a = tau*(i+j)/48
            return 1.618*r*cos(a), 1.758+1.749*r*sin(a), z
        for r, rr, z, zz, colour in [(.82, .85, -.526, -.463, GOLD),
                                       (.85, .89, -.463, -.478, COPPER),
                                       (.89, .991, -.478, -.541, BLACK),
                                       (.991, 1.01, -.541, -.444, BURNISH),
                                       (1.01, 1.082, -.444, -.681, BRONZE)]:
            m.face(colour, [rim(0, r, z), rim(0, rr, zz), rim(1, rr, zz), rim(1, r, z)])
        facets(m, rim(.5, .94, -.472), (.063, .063, .041), BURNISH, 6, 4)
    # Pressed velvet buttons follow the curvature of the oval cushion.
    for i in range(-4, 5):
        y = i*.272
        for j in range(-4, 5):
            x = (j+.5*(i % 2))*.332
            radius = (x/1.389)**2+(y/1.542)**2
            if radius > .809:
                continue
            z = -.588+.19*sqrt(1-radius)
            facets(m, (x, 1.721+y, z+.002), (.031, .033, .021), BRONZE, 6, 4)
    for i in range(22):
        def point(j, r, z):
            a = pi*(i+j)/22
            return 1.703*r*cos(a), 1.725+1.956*r*sin(a), z
        for r, rr, z, zz, colour in [(.947, 1.12, -.641, -.547, BURNISH),
                                       (1.12, 1.287, -.547, -.65, STEEL),
                                       (1.287, 1.328, -.65, -.532, GOLD)]:
            m.face(colour, [point(0, r, z), point(0, rr, zz), point(1, rr, zz), point(1, r, z)])
        tip = point(.5, 1.451 if i % 2 else 1.527, -.433)
        ridge = point(.5, 1.348, -.337)
        m.face(BURNISH, [point(0, 1.298, -.578), tip, ridge])
        m.face(GOLD, [ridge, tip, point(1, 1.298, -.578)])
    return m


def seat(low):
    # Preserve the exact seat height, front edge, post positions and
    # arm clearance of the two performances in front of the throne.
    m = Part()
    r, h = (.821, .344) if low else (.936, .651)
    cloth = TURQUOISE if low else LACQUER
    m.profile(BLACK, 0, 0, [(0, r+.06), (.091, r+.069), (h-.076, r), (h, r+.013)], 36, caps=True)
    for y in (.023, h-.088):
        m.profile(GOLD, 0, 0, [(y, r+.082), (y+.047, r+.092), (y+.068, r+.068)], 36)
    for i in range(22):
        with m.place(yaw=tau*i/22):
            x = .091 if low else .124
            m.box(COPPER, (0, h*.501, r+.027), (x*1.831, h-.125, .097), bevel=.019)
            flower(m, (0, h*.501, r+.081), x*.804, 7)
    facets(m, (0, h+.003, 0), (r, .124, .727), cloth, 32, 12)
    for i in range(32):
        a, b = tau*i/32, tau*(i+1)/32
        m.branch(BURNISH, (cos(a)*r, h+.046, sin(a)*.709),
                 (cos(b)*r, h+.046, sin(b)*.709), .016, sides=5)
    for s in (-1, 1):
        with m.place((.894*s, 0, -.018 if low else .328)):
            m.profile(STONE, 0, 0, [(0, .174), (.09, .187), (.243, .128), (.641, .145),
                                     (.844, .202), (.923, .165)], 16, flutes=.093)
            for y, w in [(.063, .194), (.193, .169), (.632, .164), (.807, .205)]:
                m.profile(GOLD, 0, 0, [(y, w), (y+.037, w+.012)], 12)
            facets(m, (0, .937, -.039), (.211, .204, .316), BRONZE)
            facets(m, (0, .964, .238), (.171, .171, .099), STEEL)
            flower(m, (0, .948, .331), .171, 10, True)
            for k in (-1, 1):
                sweep(m, [(k*.134, .854, .157, .027), (k*.16, .937, .203, .031),
                          (k*.121, 1.083, .203, .036), (.01*k, 1.154, .13, .016)], BURNISH, 6)
    return m


def bay():
    m = Part()
    # A half-bay of stepped stone ribs on each side of the hall.
    bend = [(i*2.371/22, 4.45+1.38*max(0, cos(i*pi/44))**.624+.352*(1-abs(i/22))**4)
            for i in range(-22, 23)]
    arch_band(m, bend, .282, .322, COPPER)
    for x, y in bend[2:-1:4]:
        facets(m, (x, y+.131, .351), (.081, .097, .039), GOLD, 7, 4)
    for sign in (-1, 1):
        x = sign*1.946
        drop(m, x, 5.317, .218, .713, .163)
    m.box(BLACK, (0, 7.169, .088), (4.72, .371, .856))
    for y, width in ((6.98, .914), (7.268, .932), (7.412, .993)):
        m.box(BURNISH, (0, y, .097), (4.74, .065, width))
    for i in range(-3, 4):
        flower(m, (i*.592, 7.135, .528), .133, 7)
    return m


def ceiling():
    # Mounted above the side aisles; leave the central opening clear for
    # Angada's leap, and avoid any geometry on the roof landing plane.
    m = Part()
    m.box(BLACK, (0, 0, 0), (3.646, .139, 3.607), bevel=.09)
    for i in range(4):
        with m.place(yaw=i*pi/2):
            m.box(BRONZE, (0, -.131, 1.653), (3.411, .169, .15))
            m.box(GOLD, (0, -.089, 1.476), (2.991, .056, .034))
    m.profile(BRONZE, 0, 0, [(-.311, .576), (-.18, 1.037), (-.141, 1.27), (-.06, 1.29)], 16)
    m.profile(GOLD, 0, 0, [(-.496, .084), (-.315, .592), (-.267, .656)], 16, caps=True)
    for i in range(8):
        with m.place(yaw=tau*i/8):
            pts = [(0, -.566, .371), (-.247, -.328, .762),
                   (0, -.207, 1.269), (.247, -.328, .762)]
            for j, p in enumerate(pts):
                m.face(BURNISH, [pts[j-1], p, (0, -.524, .83)], reverse=True)
    return m


def lamp_vessel():
    """Lobed copper cup. One unit equals the fixture's local wick radius."""
    m = Part()
    m.profile(STEEL,0,0,[(-1.17,.278),(-.941,.39),(-.811,.353),(-.722,.596),
                        (-.563,.729),(-.31,1.168),(-.223,1.174)],18,caps=True)
    m.profile(COPPER,0,0,[(-.876,.414),(-.649,.441),(-.44,.986),(-.218,1.371),
                         (-.104,1.312),(-.173,1.18),(-.293,.974)],24,flutes=.081)
    m.profile(BURNISH,0,0,[(-.919,.312),(-.872,.496),(-.807,.384)],16)
    m.profile(GOLD,0,0,[(-.314,1.168),(-.219,1.331),(-.166,1.327)],24,flutes=.033)
    m.profile(("462223",0),0,0,[(-.284,1.11),(-.16,1.166)],20,caps=True)
    for j in range(12):
        with m.place(yaw=j*tau/12):
            q = [(0,-.745,.51),(-.28,-.439,.99),(0,-.032,1.361),(.28,-.439,.99)]
            for k in range(4):
                m.face(BURNISH if k%2 else COPPER,[q[k],q[k-1],(0,-.458,1.122)])
            m.branch(BLACK,(0,-.219,.83),(0,.018,.918),.033,.041,5,caps=True)
    return m


def lamp_tongues():
    """Profile fragments flutter in world time in the palace light shader.
    UV.x is normalized height and UV.y tags a flame's position in the bowl.
    """
    m = Part()
    for j in range(13):
        a = j*tau/12
        big = j==12
        dx = .0 if big else .918
        h = 1.719 if big else .772+.19*cos(a*5.12)+.182*sin(a*2.271)
        width = .526 if big else .169+.042*sin(j*1.364)
        with m.place((dx*sin(a),-.165 if big else -.087,dx*cos(a)),a):
            for i, (t,r) in enumerate([(0.,.456),(.117,.967),(.257,1.),(.428,.824),
                                        (.641,.46),(.813,.24),(.958,.066),(1.,.007)]):
                ring = []
                for k in range(8):
                    f = tau*k/8
                    radius = r*width*(1+.137*sin(3*f+4*t))
                    ring.append((radius*sin(f)+.331*width*t*sin(7.831*t+a),
                                 h*t,radius*cos(f)-.35*dx*t*t))
                if i:
                    for k in range(8):
                        m.face(GOLD,[prev[k-1],prev[k],ring[k],ring[k-1]],
                               uv=[(u,j/12) for u in (low,low,t,t)])
                low,prev = t,ring
    return m


def opening():
    """A pierced copper window. The inner two panels are deliberately open
    so the stepped city remains visible from the two conversation positions.
    """
    m = Part()
    # The screen is 3.112 m across. The cusps and the arch soffit stand
    # proud of the masonry and cast separate bands onto the stone floor.
    bays = 40
    for j in range(bays+1):
        x = (2*j/bays-1)*1.577
        t = abs(x)/1.577
        y = 2.816+1.159*(1-t**1.476)**.654-.137*abs(sin(pi*j/8))
        if j:
            m.face(DARK,[(x0,y0,0),(x,y,0),(x,4.142,0),(x0,4.142,0)])
            for u,v,paint,front in [(0,.029,GOLD,.113),(.029,.119,COPPER,.087),(.119,.153,BURNISH,.098)]:
                m.face(paint,[(x0,y0+u,front),(x,y+u,front),(x,y+v,front),(x0,y0+v,front)])
            m.face(BRONZE,[(x0,y0,-.169),(x,y,-.169),(x,y,.113),(x0,y0,.113)])
        x0,y0=x,y
    for side in (-1,1):
        x = 1.073*side
        m.profile(BRONZE,x,0,[(.0,.094),(.11,.124),(.236,.084),(.383,.051),
                            (2.751,.047),(2.852,.089),(2.966,.063),(3.213,.127)],10)
        for h in (.094,.347,2.72,2.93):
            m.profile(GOLD,x,0,[(h,.079),(h+.039,.082)],10)
        # Diamond tracery at the two sides and a grille below elbow level.
        for i in range(6):
            y = .271+.493*i
            centre = (side*1.317,y,.0)
            rising = (x,y,0)
            for step in [(1.317*side,y+.247,0),(side*1.571,y,0),(1.317*side,y-.247,0),(x,y,0)]:
                m.branch(BURNISH,rising,step,.025,sides=4)
                rising=step
            m.branch(COPPER,add(centre,(0,-.244,0)),add(centre,(0,.246,0)),.013,sides=4)
            facets(m,centre,(.079,.111,.048),BURNISH,6,3)
        for k in range(5):
            x1 = (.114+k*.222)*side
            m.profile(BLACK,x1,.0,[(0,.051),(.138,.022),(.271,.043),(.42,.017),(.541,.037)],6)
            m.profile(BURNISH,x1,.0,[(.236,.063),(.311,.046)],6)
        flower(m,(side*1.291,3.63,.057),.163,8)
        drop(m,side*.716,3.734,.061,.536,.11)
    m.box(BRONZE,(0,.523,.0),(2.15,.081,.096),bevel=.019)
    m.box(GOLD,(0,.577,.0),(2.156,.019,.136))
    for k in (-1,0,1):
        m.branch(BURNISH,(k*.501,.588,0),(k*.501,3.943-.181*abs(k),0),.014,sides=5)
    return m


def parts():
    return {"Cusp": opening(), "WindowCity": lookout.view(), "Censer": lamp_vessel(), "OilTongues": lamp_tongues(),
            "SerpentDais": throne(), "BronzeArcade": bay(), "IronCoffer": ceiling(),
            "LionSeat": seat(False), "CrownSeat": seat(True)}
