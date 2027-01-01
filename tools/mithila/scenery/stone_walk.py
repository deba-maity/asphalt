"""The raised causeway beyond the river arch in Videha.

The playable path ends at -8.25. Beyond the gate, sandstone elephants
mark the outer landing. Inlaid stone walks carry the eye over the low
bank, between the two watch pavilions and up to the inner stairs.
"""
from math import cos, sin, pi
from random import Random

from mesh import Part, tint
from forestpass import sprout
from woodland import ginger
from metalwork import facets, sweep
from palace import BRONZE, CREAM, FRIEZE, GOLD, ROSE, SAND, SHADE, flower, urn

BASALT = ("705655", 0)
STONE = ("b68869", 0)
CARVED = ("ca956b", 1)
SLATE = ("246165", 0)
CLOTH = ("bf4832", 6)
IVORY = ("f2daac", 0)


def plinth(m):
    # The platform is just wider than the flared ears.
    m.box(BASALT, (0, -.034, .0), (1.68, .363, 2.11), bevel=.17)
    m.box(ROSE, (0, .201, .0), (1.741, .163, 2.17), bevel=.155)
    m.box(SHADE, (0, .285, .0), (1.51, .127, 1.94), bevel=.132)
    m.box(FRIEZE, (0, .423, .0), (1.514, .226, 1.948), bevel=.125, repeat=4)
    m.box(BASALT, (0, .557, .0), (1.628, .082, 2.096), bevel=.148)
    m.box(SAND, (0, .635, .0), (1.704, .114, 2.17), bevel=.161)
    m.box(CREAM, (0, .702, .0), (1.681, .045, 2.14), bevel=.141)


def head(m):
    facets(m, (0., .0, .0), (.45, .441, .461), STONE, 18, 12)
    for s in (-1, 1):
        # Paired crown lobes. Behind them the edge of the ear is carved
        # as a dish with an outturned rim and a narrow basal fold.
        facets(m, (s*.163, .221, .084), (.247, .243, .303), STONE)
        ring = [(.32, .221), (.481, .336), (.643, .321), (.735, .221),
                (.752, .034), (.709, -.167), (.569, -.357), (.412, -.237)]
        rim = [(s*x, y, .014+.44*(.734-x)+.071*y) for x, y in ring]
        root = (s*.516, .008, .035)
        back = (s*.516, .018, -.133)
        for i, a in enumerate(rim):
            b = rim[(i+1) % len(rim)]
            m.face(STONE, [root, a, b], reverse=s>0, shade=(.655, 1., 1.))
            m.face(STONE, [back, b, a], reverse=s>0)
            m.branch(SAND, a, b, .034, .035, 6)
        with m.place((s*.287, .046, .338), s*.697):
            facets(m, (.0, .0, .0), (.077, .045, .03), SHADE, 10, 5)
            facets(m, (s*.012, .007, .026), (.023, .024, .01), GOLD, 8, 4)
            sweep(m, [(-.084, -.007, .0, .016), (-.04, .041, .02, .022),
                      (.022, .054, .022, .024), (.094, .026, -.004, .009)], STONE, 6)
        facets(m, (s*.22, -.193, .308), (.137, .138, .154), STONE)
        sweep(m, [(s*.21, -.186, .343, .067), (s*.238, -.249, .431, .069),
                  (s*.297, -.284, .567, .052), (s*.354, -.256, .699, .033),
                  (s*.396, -.172, .784, .004)], IVORY, 9)
    # The trunk folds back towards the breast before lifting at the tip.
    trunk = [(0., .133, .303, .202), (0., -.085, .429, .157),
             (0., -.218, .482, .136), (0., -.384, .479, .115),
             (0., -.547, .416, .102), (.027, -.717, .382, .084),
             (.08, -.818, .439, .079), (.13, -.823, .567, .074),
             (.151, -.748, .664, .064), (.137, -.635, .72, .057),
             (.099, -.553, .706, .063)]
    sweep(m, trunk, STONE, 14)
    m.branch(BASALT, (.137, -.635, .72), (.099, -.551, .706), .043, .052, 9, caps=True)
    # A bronze plate and chains set into the head.
    flower(m, (.0, .202, .494), .151, 9, True)
    for s in (-1, 1):
        sweep(m, [(.0, .162, .505, .027), (s*.112, .217, .479, .024),
                  (s*.261, .274, .344, .023), (s*.364, .222, .214, .026),
                  (s*.401, .209, .027, .024)], BRONZE, 7)


def statue():
    m = Part()
    plinth(m)
    with m.place((0., .72, -.099)):
        facets(m, (.0, .883, -.074), (.56, .567, .779), STONE, 18, 10)
        for side in (-1, 1):
            for j, z in enumerate((-.473, .377)):
                x = side*(.28+.044*j)
                m.profile(STONE, x, z, [(.0, .179), (.082, .187), (.208, .166),
                                        (.355, .168), (.504, .176), (.791, .196),
                                        (.973, .169)], 12, caps=True)
                m.profile(BRONZE, x, z, [(.141, .18), (.168, .187), (.199, .174)], 12)
                for k in (-1, 0, 1):
                    with m.place((x, .034, z), k*.51):
                        facets(m, (0., .0, .176), (.037, .036, .013), CREAM, 7, 4)
        with m.place((0., 1.109, .558)):
            head(m)
        # A carved textile hugs the rounded back and carries a water jar.
        for side in (-1, 1):
            def edge(t, z):
                return (side*.585*sin(t), .906+.59*cos(t), z)
            for j in range(11):
                a, b = j*.172, (j+1)*.172
                for z0, z1, paint in ((-.541, -.467, BRONZE), (-.467, .179, CLOTH),
                                      (.179, .237, GOLD)):
                    m.face(paint, [edge(a, z0), edge(a, z1), edge(b, z1), edge(b, z0)],
                           reverse=side<0)
            with m.place((side*.579, .896, -.151), side*pi/2.):
                flower(m, (.0, .0, .015), .224, 8)
            sweep(m, [(side*.473, 1.141, .337, .037), (side*.489, .858, .456, .037),
                      (side*.338, .69, .591, .046), (.0, .588, .68, .038)], GOLD, 8)
        m.profile(BRONZE, 0., -.192, [(1.35, .271), (1.454, .33), (1.506, .298),
                  (1.548, .37), (1.589, .368)], 16, caps=True)
        urn(m, 0., 1.573, -.192, .528)
    return m


def basin():
    # Pair broad leaves and low flowering ginger with an engraved copper
    # trough. The entire trough sits on the dressed garden wall.
    m = Part()
    rng = Random(719)
    m.box(BASALT, (0, .039, 0), (.594, .093, 1.365), bevel=.069)
    m.box(ROSE, (0, .133, 0), (.627, .172, 1.343), bevel=.067)
    m.box(BRONZE, (0, .235, 0), (.68, .057, 1.418), bevel=.055)
    m.box(SHADE, (0, .256, 0), (.567, .039, 1.312), bevel=.096)
    for s in (-1, 1):
        m.box(CARVED, (s*.32, .147, 0), (.019, .13, 1.269), repeat=1)
    for j in range(5):
        z = (j-2)*.249
        ginger(m, ((-1)**j*.071, .226, z), rng.uniform(.587, .954), j*2.39, j%2==0)
        for side in (-1, 1):
            sprout(m, rng, (side*.177, .261, z), rng.uniform(.28, .513), 7)
    return m


def walk():
    m = Part()
    rng = Random(133)
    # The final stair in groves/videha.gd is rotated .025 radians and
    # rises to 3 cm above the river plain. Stop just below its nosing.
    m.box(BASALT, (.0, -.294, -26.894), (5.127, .586, 30.93))
    for j in range(33):
        z = -11.78-.934*j
        # Flush paving, with a break in the bond on alternate courses.
        keys = [-2.404, -1.202, .0, 1.202, 2.404] if j % 2 else [-2.404, -1.874, -.612, .612, 1.874, 2.404]
        for a, b in zip(keys, keys[1:]):
            paint = tint(SAND if j%8 not in (0, 7) else STONE, rng.uniform(.891, 1.077))
            m.box(paint, ((a+b)*.5, -.024, z), (b-a-.018, .087, .919), bevel=.039)
        for s in (-1, 1):
            m.box(SLATE, (2.486*s, -.002, z), (.141, .057, .926))
            m.box(CREAM, (2.372*s, .018, z), (.051, .014, .931))
    # Two inset courses return the tread to the dirt road.
    for j in range(2):
        m.box(STONE, (.0, -.043, -11.102+.36*j), (5.119+.297*j, .114-.013*j, .396), bevel=.049)
    for side in (-1, 1):
        # A cutwater to carry the inner towers over the western bend.
        m.box(BASALT, (side*5.151, -.231, -23.69), (4.942, .721, 4.846), bevel=.511)
        m.box(ROSE, (side*5.151, .163, -23.69), (5.006, .161, 4.952), bevel=.497)
        m.box(SAND, (side*5.151, .261, -23.69), (4.962, .103, 4.901), bevel=.489)
        # A balustrade around the inset garden beyond the inner tower.
        for j in range(6):
            z = -27.41-2.654*j
            x = 2.916*side
            m.box(ROSE, (x, -.053, z), (.591, .597, 2.666))
            m.box(CARVED, (x, .298, z), (.662, .158, 2.664), repeat=4)
            m.box(CREAM, (x, .398, z), (.707, .066, 2.659))
            m.box(ROSE, (x, .467, z+1.124), (.615, .94, .493), bevel=.073)
            m.box(BRONZE, (x, .974, z+1.124), (.72, .126, .581), bevel=.084)
            urn(m, x, 1.03, z+1.124, .533, simple=True)
        for j in range(3):
            z = -17.239-j*1.52
            m.box(ROSE, (side*2.933, .165, z), (.79, .44, 1.527))
            m.box(FRIEZE, (side*2.933, .437, z), (.827, .205, 1.523), repeat=3)
            m.box(STONE, (side*2.933, .556, z), (.876, .059, 1.512))
        for z in (-12.275, -23.604, -36.462):
            # A four-leaf brass key within a lozenge of green stone at
            # each threshold. Inlay is slightly proud of the red slabs.
            with m.place((side*1.949, .025, z), pi*.25):
                m.box(SLATE, (.0, .0, .0), (.557, .009, .557))
                m.box(CREAM, (.0, .007, .0), (.478, .007, .478))
                m.box(SLATE, (.0, .012, .0), (.431, .006, .431))
                for angle in range(4):
                    with m.place(yaw=angle*pi*.5):
                        m.face(GOLD, [(0., .017, .003), (-.05, .017, .065),
                                      (0., .017, .186), (.05, .017, .065)])
    return m
