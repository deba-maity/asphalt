"""A flying palace, its gilded hamsas, and the towers seen on the way home."""
from math import sin, cos, tau
from mesh import Part, add, mul
from palace import GOLD, BRONZE, FRIEZE, CREAM, DARK, WOOD, canopy, molding, urn, shaft

TEAL = ('217473',5)
LAC = ('953539',5)
IVORY = ('fff0c8',0)
RAIL = ('b06236',4)


def hamsa(m, side):
    """A chased brass feather shaft between ivory vanes, a continuous
    curved neck, and a necklace under the paired black stone eyes."""
    m.profile(IVORY, 0, 0, [(-.36, .18), (-.143, .343), (.112, .296), (.283, .141)], 12, caps=True)
    m.branch(IVORY, (0, .084, -.471), (0, .04, .713), .241, .173, 9, caps=True)
    rings = []
    for j in range(15):
        t = j/14
        p = (0, .104+.984*t, -.49-.213*sin(t*tau))
        y, z = .984, -.213*tau*cos(t*tau)
        r = .163-.071*t+.021*cos(5.11*t)
        height = (y*y+z*z)**.5
        cross = (0, z/height, -y/height)
        row = []
        for i in range(9):
            a = i*tau/9
            n = (cos(a), cross[1]*sin(a), cross[2]*sin(a))
            row.append((add(p, mul(n, r)), n))
        if rings:
            for i in range(9):
                k = (i+1) % 9
                points, normals = zip(rings[-1][i], rings[-1][k], row[k], row[i])
                m.face(GOLD if j in (6, 8) else IVORY, points, normals=normals, shade=(.92, .92, 1., 1.))
        rings.append(row)
    with m.place(p):
        m.profile(IVORY, 0, 0, [(-.082, .083), (.022, .146), (.133, .092), (.157, .031)], 11, caps=True)
        m.branch(BRONZE, (0, .024, -.079), (0, -.068, -.437), .096, .021, 8)
        m.branch(GOLD, (-.15, .036, -.046), (.15, .036, -.046), .036, sides=8, caps=True)
        m.branch(DARK, (-.163, .036, -.046), (.163, .036, -.046), .023, sides=8, caps=True)
        urn(m, 0, .122, 0, .237, True)
    wing(m, side)


def wing(m, side):
    # Paired figureheads carry a single outstretched wing. The birds
    # carved in the garden below the landing have room for both.
    for hand in (-1, 1):
        for i in range(10):
            # Paired vanes turn outward and curl back at the tip.
            last = []
            for j in range(6):
                t = j*.2
                sweep = (.213+.168*i)*t+.065*sin(t*3.14)
                x = (.119+.776*t+.101*i*t+.167*sin(t*3.91))*side
                z = .321-.063*i+t*(.246+.236*i)-.124*sin(t*3.57)
                y = .026+sweep
                width = .017+.087*sin(.18+t*2.813)
                mid = (x, y+.031, z)
                row = [mid, (x-.052*t*side, y+hand*width, z-hand*width)]
                if last:
                    m.face(IVORY if hand > 0 else CREAM, (last[0], last[1], row[1], row[0]),
                           shade=(1., .715, .868, 1.))
                    if hand > 0:
                        m.branch(GOLD, last[0], row[0], .024-.011*t, .022-.011*t, 4)
                last = row


def inlay(m):
    for i in range(24):
        with m.place(yaw=i*tau/24):
            length = 1.432 if i % 2 == 0 else 1.163
            stem, ridge, point = (0, .041, .146), (0, .043, .736), (0, .04, length)
            for s in (-1, 1):
                fillet = (s*.084, .04, .693)
                m.face(GOLD if i % 2 == 0 else CREAM, (stem, fillet, ridge))
                m.face(CREAM if i % 2 == 0 else GOLD, (point, ridge, fillet))
                m.face(BRONZE, (fillet, (s*.12, .04, .674), point))
    for r, thickness, paint in ((.182, .039, GOLD), (1.497, .057, GOLD),
                                 (1.579, .016, CREAM), (1.939, .051, BRONZE)):
        for i in range(56):
            def radial(k, radius):
                a = tau*k/56
                return radius*sin(a), .039, radius*cos(a)
            m.face(paint, (radial(i, r), radial(i, r+thickness),
                           radial(i+1, r+thickness), radial(i+1, r)))
    m.profile(GOLD, 0, 0, [(.018, .192), (.042, .152)], 16, caps=True)
    for i in range(36):
        with m.place(yaw=tau*i/36):
            m.face(CREAM if i % 3 else GOLD, ((0, .039, 1.632), (.074, .041, 1.75),
                                             (0, .039, 1.899), (-.074, .041, 1.75)))


def deck():
    m = Part()
    molding(m,-.639,8.28,10.27,[(BRONZE,.114,-.886),(WOOD,.156,-.418),
            (FRIEZE,.192,-.106),(GOLD,.073,0),(LAC,.079,-.104),(GOLD,.025,0)])
    m.box(('883630',8),(0,.013,0),(7.845,.026,9.936),bevel=.012)
    for k in range(3):
        for side in (-1,1):
            r = 3.733-.123*k
            m.box(GOLD,(side*r,.032,0),(.047,.017,2*r+1.993))
            m.box(GOLD,(0,.032,side*(r+.983)),(r*2,.017,.048))
    inlay(m)
    for k in range(5):
        z = 5.231+.278*k
        y = -.084-.161*k
        m.box(FRIEZE,(0,y,z),(2.377,.163,.393),repeat=6)
        m.box(GOLD,(0,y+.078,z),(2.416,.023,.414))
        m.box(('984334',8),(0,y+.086,z),(1.793,.016,.321))
    for s in (-1,1):
        with m.place((3.973*s,.384,-4.271)):
            hamsa(m,s)
        for j in range(10):
            z = -4.721+j*1.047
            with m.place((3.96*s,0,z)):
                m.profile(RAIL,0,0,[(0,.127),(.116,.113),(.174,.066),(.428,.061),(.582,.112)],8)
                if j<9:
                    m.branch(GOLD,(0,.589,0),(0,.589,1.046),.054,.054,7)
                    m.box(FRIEZE,(0,.224,.523),(.083,.218,.947),repeat=4)
                if j%3:urn(m,0,.578,0,.291)
    return m


def pavilion():
    m = Part()
    for s in (-1,1):
        for j in range(4):
            z = -4.721+j*3.141
            with m.place((3.96*s,0,z)):
                shaft(m,0,0,2.731,.134)
                with m.place((0,2.731,0)):
                    canopy(m,.797,.679,TEAL,10)
                if j==3:
                    continue
                for k in range(12):
                    t,u = k/12,(k+1)/12
                    a = (0,2.629-.268*sin(t*3.142),3.141*t)
                    b = (0,2.629-.268*sin(u*3.142),3.141*u)
                    m.branch(GOLD,a,b,.034,.034,5)
                    m.branch(CREAM if k%2 else BRONZE,a,add(a,(0,-.142,0)),.018,.044,6)
        for x in (1.841,2.931):
            shaft(m,s*x,-3.671,3.168,.146)
        m.branch(GOLD,(s*2.979,0,-4.723),(s*2.979,4.432,-4.723),.057,.032)
        for k in range(5):
            a,b = k*.36,(k+1)*.36
            left = (s*2.979+.136*sin(a*4),4.38-a*.167,-4.723+a)
            right = (s*2.979+.136*sin(b*4),4.38-b*.167,-4.723+b)
            m.face(('b4362c',6),[left,add(left,(0,-.689+.237*a,0)),add(right,(0,-.689+.237*b,0)),right],
                   uv=((a/1.8,0),(a/1.8,1),(b/1.8,1),(b/1.8,0)))
    for k in range(3):
        with m.place((0,3.134+.886*k,-3.357)):
            r = 3.239-.811*k
            m.profile(BRONZE,0,0,[(-.08,r*.951),(.012,r)],28,caps=True)
            canopy(m,r,1.219-.112*k,LAC if k%2 else TEAL,18)
    return m


def bell(m, p, size):
    with m.place(p, scale=size):
        m.profile(BRONZE, 0, 0, [(-.221, .124), (-.176, .096), (-.095, .071), (-.072, .036), (0, .022)], 7)
        m.profile(GOLD, 0, 0, [(-.234, .131), (-.219, .132)], 7)
        m.branch(GOLD, (0, -.122, 0), (0, -.267, 0), .021, .036, 5, caps=True)


def lamp(m, p, size):
    with m.place(p, scale=size):
        m.profile(BRONZE, 0, 0, [(-.063, .136), (.036, .176), (.072, .086)], 8, caps=True)
        m.profile(('ffc55a', 9), 0, 0, [(.063, .116), (.194, .151), (.347, .096)], 8, caps=True)
        m.profile(GOLD, 0, 0, [(.329, .102), (.374, .163), (.471, .054), (.529, .019)], 8, caps=True)
        for i in range(5):
            with m.place(yaw=i*tau/5):
                m.branch(BRONZE, (0, .049, .147), (0, .356, .129), .014, sides=4)


def trim():
    m = Part()
    # The two open entrances remain clear for every traveller. The small
    # rear lanterns frame the stairs on both the floating and grounded set.
    for s in (-1, 1):
        for j in range(5):
            z = 5.231+.278*j
            y = .01-.161*j
            m.profile(BRONZE, 1.131*s, z, [(y-.116, .081), (y+.084, .064),
                      (y+.497, .039), (y+.571, .068)], 7)
            if j:
                m.branch(GOLD, (1.131*s, y+.553, z), (1.131*s, y+.714, z-.278), .047, sides=7)
            if j in (0, 4):
                lamp(m, (1.131*s, y+.579, z), .784)
        for i in range(3):
            centre = -3.15+3.141*i
            # Silk curtains drawn to the outside of the pillars. Wind can
            # move the folded lower hems without crossing the seating area.
            for side in (-1, 1):
                last = []
                for j in range(7):
                    t = j/6
                    z = centre+side*(1.469-.914*t)
                    x = s*(3.972+.073*sin(4.65*j))
                    toe = (s*(3.962+.052*sin(3.71*j)), .967+.303*t, centre+side*(1.458-.184*t))
                    row = [(x, 2.621-.129*t, z), (x, 2.066+.114*t, .5*(z+toe[2])),
                           (x, 1.413, centre+side*(1.423-.087*t)), toe]
                    if last:
                        for v in range(3):
                            m.face(('bf5331', 7), (last[v], row[v], row[v+1], last[v+1]),
                                   uv=((t-1/6, v/3), (t, v/3), (t, (v+1)/3), (t-1/6, (v+1)/3)))
                    last = row
                m.branch(GOLD, (s*3.962, 1.405, centre+side*1.293),
                         (s*3.962, 1.405, centre+side*1.514), .071, sides=6, caps=True)
            # The three scallops on each side use the existing eave pegs.
            bell(m, (s*3.961, 2.318, centre), .984)
            for q in (-.541, .541):
                bell(m, (s*3.961, 2.351, centre+q), .517)
        for k in range(4):
            z = -4.721+3.141*k
            for j in range(5):
                a = j*tau/5
                p = (s*3.96+.689*cos(a), 2.719, z+.689*sin(a))
                bell(m, p, .528)
        # A framed, enamelled stern outside the stair opening.
        for j in range(4):
            x = s*(1.559+j*.681)
            m.profile(RAIL, x, 4.872, ((.0, .089), (.217, .062), (.612, .071)), 8)
            if j:
                m.branch(GOLD, (x, .608, 4.872), (x-.69*s, .608, 4.872), .036, sides=7)
                m.box(FRIEZE, (x-.34*s, .232, 4.87), (.643, .226, .091), repeat=2)
            if j in (0, 3):
                lamp(m, (x, .626, 4.872), .939)
    # The overlapping inner roof is open underneath. A shallow polylobed
    # ceiling and an oil lamp hang above the central aisle.
    m.profile(('793626', 8), 0, -3.357, [(3.041, 3.009), (3.072, 3.121)], 36, caps=True)
    for i in range(18):
        a = i*tau/18
        x, z = 3.036*sin(a), -3.357+3.036*cos(a)
        bell(m, (x, 3.049, z), .934 if i % 2 == 0 else .593)
        m.branch(GOLD, (x, 3.041, z), (0, 3.026, -3.357), .017, .046, 4)
    lamp(m, (0, 2.37, -3.357), 1.257)
    return m


def parts():
    return {"PushpakaDeck":deck(), "PushpakaRoof":pavilion(), "PushpakaTrim":trim()}
