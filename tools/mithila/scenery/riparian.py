"""Landing slips and eroded river bends. The active bank lies at Z=0.

Positive Z is dry. Low slipways never extend far enough to foul a boat
turning against a bank. The tall parts of the bends sit outside the water
playfield. One pair of silhouettes can meet the opposite banks at any angle.
"""
from math import cos, sin, tau
from random import Random
from mesh import Part, add, mul, tint
from rivers import WOOD, OAK, CANE, FIBRE, ROPE, MUD, binding, tuft, stone, pile, line, rush
from streambed import spray


def rail(m, p, q, sag):
    """Hand-laid rope and the short lashings hanging from the knots."""
    line(m, p, q, sag, .029)
    for point in (p, q):
        a = add(point, (.113, .031, -.074))
        b = add(a, (.04, -.176, -.014))
        m.branch(FIBRE, point, a, .031, sides=5)
        m.branch(ROPE, a, b, .021, .015, 4)
        for i in range(3):
            v = (sin(i*2.3)*.037, -.066, cos(i*2.3)*.033)
            m.branch(FIBRE, b, add(b, v), .009, .003, 3)


def skids():
    """Sal timber set flush in the mud. Room between posts for the crew."""
    m = Part()
    r = Random(6823)
    # The aft edge of a loaded return barge can be just a few centimetres
    # from the bank. Face the dry path with a worn, shallow apron.
    for side in (-1, 1):
        m.branch(WOOD, (side*.942, -.105, 1.264), (side*.942, -.122, -.038), .109, sides=7)
        for j in range(3):
            x = side*(2.12+.631*j)
            slab = tint(MUD, .83+.171*r.random())
            m.box(slab, (x, -.063, .137), (.624, .166, .521), bevel=.067)
            m.box(tint(MUD, .71), (x, -.235, -.272), (.607, .316, .324), bevel=.061)
        pile(m, 3.08*side, .128, 1.023+.113*side)
        pile(m, 3.88*side, -.013, .638)
        rail(m, (3.08*side, .876+.113*side, .128), (3.88*side, .519, -.013), .104)
        # Woven willow tied along the bottom of the retaining boards.
        for k in range(3):
            x = side*(3.471+.403*k)
            height = .341+.073*sin(k*2.4+side)
            m.branch(OAK, (x, -.421, -.032), (x, height, -.032), .043, .036, 6, caps=True)
            if k:
                for n in range(6):
                    y = -.074+n*.057
                    for j in range(2):
                        dx = .193*side
                        bend = .09*(-1)**(k+n)
                        m.branch(tint(CANE, .844+.114*sin(2.51*n)),
                                 (x-(j+1)*dx, y, -.032-j*bend),
                                 (x-j*dx, y, -.032-(1-j)*bend), .031, sides=4)
        for j in range(5):
            stone(m, r, ((4.048+.228*j)*side, -.122, r.uniform(.04, .154)),
                  (.26, .227+.159*r.random(), .324), 6)
        rush(m, (4.54*side, -.073, .13), 1.29-.21*side, -side*.711, True)
        tuft(m, r, (4.185*side, -.076, .364), .863+.126*side, 11)
    for j in range(5):
        with m.place((r.uniform(-.04, .04), .0, .061+.242*j), yaw=.0051*cos(3.64*j)):
            length = 3.72-.116*j
            # Board grain runs along the skid, parallel to the shore.
            shade = tint(('83705e', 3), r.uniform(.871, 1.21))
            x = length*.5
            points = [(-x+.009,.011,.108), (x-.009,.011,.108),
                      (x-.009,.011,-.108), (-x+.009,.011,-.108)]
            lower = [(a*x, -.127, b*.119) for a,b in [(-1,1),(1,1),(1,-1),(-1,-1)]]
            for k in range(4):
                m.face(shade,[lower[k-1],lower[k],points[k],points[k-1]],shade=(.42,.42,.96,.96))
            v = .283*j
            m.face(shade, points, uv=[(.084,v),(.084,v+1.681),(.249,v+1.681),(.249,v)])
            for sign in (-1, 1):
                m.profile(('735336', 0), .942*sign, .0, [(.01, .022), (.015, .02)], 6, caps=True)
    # A coiled hawser on the right ledge, with the loose end tied to a pile.
    p = (2.416, .039, .136)
    for j in range(49):
        a = tau*j/16
        d = .041+.0031*j
        loop = add(p, (d*cos(a), .0, d*sin(a)))
        if j:m.branch(FIBRE, previous, loop, .024, sides=5)
        previous = loop
    line(m, loop, (3.077, .429, .109), .082, .023)
    binding(m, 3.08, .128, .381, .139, 2)
    return m


def slip():
    """The unworked Yamuna landing. Two fans of rubble and a mat of roots."""
    m = Part()
    r = Random(1793)
    for side in (-1, 1):
        for j in range(10):
            x = side*(2.377+.294*j)
            lift = j/10
            size = (.338+.49*lift)*r.uniform(.78, 1.11)
            p = (x, -.193+.048*j/9, .029+.176*sin(2.473*j))
            stone(m, r, p, (size, size*(.537+.54*lift), size*.581), 7)
            if j%3 == 2:
                tuft(m, r, (x, -.079, .341), size*1.41, 13)
            if j in (5, 8):
                rush(m, (x, -.167, -.173), size*1.846, j*side*.53, True)
        for j in range(8):
            p = (side*(1.261+r.random()*1.1), -.061, r.random()*.49-.216)
            stone(m, r, p, (.189, .114, .123), 6)
    for k in range(4):
        p = (5.11, .094, .533)
        radius = .129-k*.013
        for j in range(5):
            q = (4.671-.42*j-.163*k, .331*(1-j*.246)+.062*cos(k*2.4+j),
                 .31+.133*k+.173*sin(k*2.1+j)-j*.11)
            m.branch(OAK, p, q, radius, radius*.831, 6)
            if j == 2:
                m.branch(WOOD, p, add(p, (-.44, -.41, -.363)), radius*.74, .018, 5)
            p = q
            radius *= .831
        m.branch(WOOD, p, add(p, (-.612, -.49, -.17)), radius, .019, 5)
    return m


def ford():
    """Tamasa narrows. Keep the marker stones on the existing ford edge.

    The visible ledges lean away from the line of the wheels. The two
    upstream stones split the current near the figures on the approach.
    """
    m = Part()
    r = Random(3581)
    for side in (-1,1):
        for i in range(15):
            z = (i-7)*.729
            offset = .993+.326*cos(i*2.183+side)
            x = z*.25+side*(5.147+offset)
            height = .046+.234*sin(i*1.68)*side
            stone(m,r,(x,height-.187,z),(.546,.49+.121*cos(i),.631),7)
            if i%3:
                stone(m,r,(x+.413*side,-.136,z+.29),(.403,.234,.26),6)
            if i%5==2 or i in (0,14):
                rush(m,(x+.669*side,-.183,z),.824+.25*cos(i*1.26),i*.871,True)
                tuft(m,r,(x+.39*side,-.13,z+.397),.764,11)
        for index, (x,z) in enumerate([(27.,5.),(25.,0.),(24.,-6.)]):
            center = x-25.45+side*5.1
            edge = z*.25+side*5.884
            # Extend the outer shoulder without narrowing the chariot lane.
            stone(m,r,((center+edge*4.)*.2,-.158,z),(.371,.436+.136*cos(index),.442),8)
    return m


def head(m, shrubs, origin, width, depth, rise, seed):
    """A rounded alluvial spur with a darker undercut between two shelves."""
    r = Random(seed)
    count = 29
    outline = []
    for i in range(count):
        a = (i+r.uniform(-.24,.24))*tau/count
        d = .89+.113*sin(3*a+.22)+.067*cos(7*a+.6)
        ledge = .5+.5*sin(4*a+1.134)
        outline.append((d*sin(a), d*cos(a), .763+.233*cos(2*a-.4)+.163*sin(3*a), ledge))
    wall = ('98806a', 14)
    turf = ('646444', 14)
    courses = [(-.686, 1.064, .36, wall), (.13, 1., .67, wall),
               (.171, .917, .51, ('746456', 14)), (.265, .944, .693, wall),
               (.436, .847, .829, wall), (.477, .784, .716, ('786550',14)),
               (.523, .791, .888, ('a48b6d', 14)), (.687, .738, .914, wall),
               (.738, .757, .883, ('76694a',14)), (.812, .682, .967, turf),
               (.916, .523, .947, turf), (1.014, .247, .97, turf)]
    with m.place(origin):
        for j, (y, fraction, shade, paint) in enumerate(courses):
            ring = []
            for x, z, h, relief in outline:
                level = rise*y*(h+.044*sin(8*x+5*z+3*y))
                face = fraction+.056*relief*sin(11*y+5*z)+.036*cos(7*y+4*x)
                w = relief*.714+.049
                rad = fraction if not j else face*w+(1.-.71*y*y)*(1.-w)
                ring.append((width*(rad*x+.117*y), -.947 if not j else -.18+level,
                             depth*(rad*z+.176*y)))
            if j:
                lo = courses[j-1][2]
                for i in range(count):
                    a,b,c,d = previous[i-1], previous[i], ring[i], ring[i-1]
                    ground = tint(paint, .967+.173*outline[i][3])
                    m.face(ground, [a,b,c,d], shade=(lo,lo,shade,shade))
            if j==8 and rise>2.:
                # Bands of bare roots run down the eroded face from the
                # lip. Their upper ends are anchored to the same vertices.
                for i, point in enumerate(ring):
                    if i%4 in (1,2) or point[2]>1.76:continue
                    root = add(mul(point,.986),(0,.027,0))
                    q = (point[0]*1.148,point[1]*.812,point[2]*1.107)
                    p = (point[0]*1.232,point[1]*.581,point[2]*1.201)
                    end = (point[0]*1.344,-.36,point[2]*1.246)
                    bark = ('55422f',3)
                    m.branch(bark,root,q,.158,.127,5)
                    m.branch(bark,q,p,.135,.087,5)
                    m.branch(bark,p,end,.096,.036,5)
                    m.branch(bark,p,add(end,(.483,.213,-.136)),.064,.018,4)
                    tuft(m,r,root,.69+.226*sin(i),7)
                    for j in range(7):
                        a = j*2.383+i
                        h = .417+.83*cos(1.34*j)
                        base = m.transform(add(root,(.14*sin(a),-.087,.13*cos(a))))
                        spray(shrubs,base,a,.616+.21*cos(a),.526,h,(i+j)%4,.712)
            previous = ring
        for i in range(count):
            m.face(turf, [(.13*width, rise-.18, .117*depth), ring[i-1], ring[i]])
        for j in range(13):
            k = (j*11)%count
            x, z, _, _ = outline[k]
            p = (.772*width*x, -.28, depth*z)
            h = r.uniform(.24, .81)
            stone(m, r, p, (width*h*.197, rise*h*.314, depth*h*.253), 6)
            if j%3:
                tuft(m, r, (p[0], -.248, p[2]*.962), r.uniform(.76, 1.331), 7)


def bend():
    m, shrubs = Part(), Part()
    head(m, shrubs, (0,0,-.48), 9.741, 6.817, 3.918, 25031)
    head(m, shrubs, (-5.301,0,-1.73), 6.261, 4.978, 2.246, 49270)
    head(m, shrubs, (6.592,0,-3.021), 4.226, 3.311, 1.396, 2713)
    r = Random(82117)
    for j in range(13):
        x = (j-6)*1.518
        z = -4.231-1.21*cos(x*.43)
        tuft(m,r,(x,-.162,z),r.uniform(.713,1.74),9)
        if j%2:
            rush(m, (x+.462,-.162,z), 1.327+.472*sin(j), j*2.347, True)
            stone(m,r,(x,.038,z+.166),(.713,.632,.817),6)
    return m, shrubs


def runout(rushes=None):
    """Banks continue past x=79 to a wooded bend. In the source the
    half-channel width is 18 m, later scaled to the width of each river.
    """
    m = Part()
    bed = ('62523f', 14)
    clay = ('916d48', 14)
    sand = ('baa16c', 14)
    turf = ('607440', 14)
    brush = ('395431', 14)
    profile = [(-1.91, -.711, .31, bed), (0, -.093, .71, bed),
               (.82, .128, .96, sand), (1.67, .237, .78, clay),
               (1.89, .717, 1., clay), (2.81, .934, .74, turf),
               (5.03, 1.82, 1., turf), (8.2, 2.431, .764, brush),
               (13.7, 2.83, .89, turf), (23., 1.766, .78, brush),
               (32., -.531, .55, brush)]
    for side in (-1, 1):
        for i in range(37):
            x = 2.3*i
            # The north bank shields the mouth as the river turns, then
            # meets the opposite side beyond the last visible reflection.
            v = min(1., max(.0, x-17.)/57.)
            bend = v*v*(3.-2.*v)
            ridge = 1.29+.47*sin(.119*x+1.34*side)+.331*cos(.46*x)
            shrink = (30.4 if side == 1 else 12.5)*bend
            edge = min(17.29, 16.11+1.31*cos(.179*x+.41*side)+.71*sin(x*.62)-shrink)
            row = []
            for k, (depth, y, shade, paint) in enumerate(profile):
                a = x+.77*sin(k*2.23+.483*x)
                h = y*ridge+.086*sin(1.251*x-2.439*k)+max(0.,x-65.)*.073
                if i==0:h=-.99
                z = edge+depth*(1.+.072*sin(.315*x+.756*k))
                row.append((a, h, z*side))
                if k and i:
                    low = profile[k-1][2]
                    m.face(paint, [previous[k-1], row[k-1], row[k], previous[k]],
                           shade=(low, low, shade, shade), reverse=side>0)
            if rushes is not None and 1<i<35:
                # Anchor each stand on the same triangles as the eroded
                # bank. The bank and its foliage use the same river-width
                # transform, including on the narrow Tamasa.
                for layer in (3,5,7):
                    wave = sin(i*1.351+layer*3.149+side)
                    if wave<-.451 and layer!=5:
                        continue
                    height = (.863 if layer==3 else 1.649)+.527*wave
                    pivot = add(row[layer],(.0,-.119,.0))
                    for j in range(5):
                        angle = 2.398*j+wave*2.28+i*.213
                        width = .784+.361*sin(j*1.695+i*2.31)
                        lift = height*(.756+.336*sin(j*2.132+i*.427))
                        cell = (14,15,1,0,14)[j] if layer>3 else (14,14,15,1,14)[j]
                        spray(rushes,pivot,angle,.873*width,width,lift,cell,
                              .392+.283*cos(i*1.324+j*.422))
            previous = row
    return m


def grove():
    """Two weathered trunks with separate leaders and a tree-sized crown.

    The leaves are the same size at every distance. Carry smaller forked
    boughs down to the base of each spray instead of having a solid core
    blocking the sky under the canopy.
    """
    m, leaves, distant = Part(), Part(), Part()
    bark = ('52402e', 3)
    # Root coordinates also drive the two terrain contacts in riparian.gd.
    for i, (x,z,h) in enumerate(((-1.44,.54,4.411),(1.54,-.86,3.17))):
        base = (x,-.137,z)
        fork = (x+.171-.346*i,1.49-.173*i,z-.13)
        for tree in (m,distant):
            sides = 8 if tree is m else 5
            tree.branch(bark,(x,-1.48,z),base,.301,.236,sides)
            tree.branch(bark,base,fork,.239,.162,sides)
            for j in range(8 if tree is m else 4):
                angle = j*2.398+i
                root = add(base,(.561*sin(angle),-.46,.574*cos(angle)))
                stem = add(base,(.123*sin(angle),.69+.237*cos(3.*j),.118*cos(angle)))
                tree.branch(tint(bark,.883+.117*cos(2.731*j)),root,stem,.064,.134,5)
        for j in range(8):
            angle = i*1.873+j*2.397
            spray(leaves,base,angle,.884+.336*cos(angle),.733,
                  .989+.336*sin(2.183*angle),j%3,.578)
        for k in range(4):
            a = k*2.391+i*.827
            crown = k==3
            radius = 1.242+.196*cos(1.782*i+k)
            width = .477 if crown else 1.724+.218*sin(i+3.11*k)
            top = (x+width*sin(a),h+.518*cos(2.481*k+i)+1.142*crown,z+width*cos(a))
            elbow = add(mul(add(fork,top),.5),(.28*cos(a),.165*sin(a),-.263*sin(a)))
            for tree in (m,distant):
                sides = 6 if tree is m else 4
                tree.branch(bark,fork,elbow,.134,.099,sides)
                tree.branch(bark,elbow,top,.103,.049,sides)
                for j in range(6 if tree is m else 3):
                    angle = 2.401*j+a
                    bud = add(top,(.688*sin(angle),.344*cos(1.89*j+a),.728*cos(angle)))
                    split = add(mul(elbow,.391),mul(top,.609))
                    tree.branch(bark,split,bud,.054,.014,5 if tree is m else 4)
                    if tree is m:
                        shoot = add(bud,(.391*cos(angle),.236,-.217*sin(angle)))
                        tree.branch(bark,bud,shoot,.027,.011,4)
                        for side in (-1.,1.):
                            tip = add(shoot,(side*.141*cos(a),.218,.237*sin(angle)))
                            out = add(shoot,(side*.27,-.043,.11))
                            mid = add(shoot,(side*.163,.089,-.017))
                            tint_leaf = ('496632',8)
                            for reverse in (False,True):
                                tree.face(tint_leaf,(shoot,mid,tip,out),reverse=reverse)
            for j in range(16):
                angle = k*1.633+j*2.392+i
                reach = radius*(.387+.206*sin(2.312*j))
                anchor = add(top,(reach*sin(angle),.347*cos(2.314*j+.55*k),reach*cos(angle)))
                lift = radius*(.456+.77*sin(.78*j+1.13*k))
                if j%5==0:
                    anchor = add(top,(.0,-.111,.0))
                length = radius*(.591 if j%5==0 else 1.081)
                rise = radius*1.387 if j%5==0 else lift
                spray(leaves,anchor,angle,length,radius*.892,rise,
                      (0,1,1,2,0,3)[(k+3*j)%6],.631+.231*sin(2.31*j+k))
    return m, leaves, distant


def parts():
    trees, leaves, distant = grove()
    bank, shrubs = bend()
    rushes = Part()
    return dict(FerrySkids=skids(), RiverSlip=slip(), FordScour=ford(), RiverBend=bank, BendGarden=shrubs,
                RiverReachBanks=runout(rushes), RiverFringe=rushes, RiverGrove=trees,
                RiverPlumes=leaves, BendGrove=distant)
