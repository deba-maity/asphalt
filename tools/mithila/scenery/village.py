"""Small, working houses on the potters' road and in Nandigrama.

The threshold faces +Z. All masonry sits inside the old round-house
footprint. The kiln awnings on the road belong to the workshop, so keep
the house eaves above them and put the pottery along the side walls.
"""
from math import sin, pi
from mesh import Part, tint
from rivers import thatch, creel, WOOD, OAK, CANE, binding

LIME = ('f2d5a1', 0)
ADOBE = ('d19b69', 0)
IRON = ('92392b', 0)
INDIGO = ('356368', 0)
CLAY = ('af5735', 0)
HOLE = ('271b15', 3)


def earthenware(m, p, size, pale=False):
    with m.place(p, scale=size):
        slip = ('cd8b53', 0) if pale else CLAY
        m.profile(slip, 0, 0, [(0, .127, .36), (.067, .173, .52), (.233, .242),
                  (.31, .227), (.409, .119), (.473, .106), (.494, .144), (.522, .142),
                  (.522, .112), (.466, .081, .37), (.408, .089, .22)], count=10)
        m.profile(IRON if pale else LIME, 0, 0, [(.27, .239), (.291, .235)], count=10)
        m.profile(HOLE, 0, 0, [(.368, .117), (.41, .1)], count=9, caps=True)


def window(m, trim, shutter):
    m.box(HOLE, (0, 1.49, .013), (.819, .803, .053))
    for y in (1.046, 1.932):
        m.box(trim, (0, y, .013), (1.143, .135, .254))
    for s in (-1, 1):
        m.box(WOOD, (s*.445, 1.49, .032), (.109, .811, .132))
        if shutter:
            with m.place((s*.502, 1.49, .094), yaw=-s*.18):
                for j in range(4):
                    m.box(tint(trim, 1+.093*sin(17*j)), (s*(j+.5)*.098, 0, 0), (.094, .77, .083))
                for y in (-.249, .249):
                    m.box(WOOD, (s*.195, y, .041), (.411, .067, .074))
    for i in range(5):
        m.branch(CANE, ((i-2)*.138, 1.103, .083), ((i-2)*.138, 1.881, .083), .021, sides=5)


def band(m, width, height, trim):
    # A rice-paste border painted across the sun-dried plinth.
    m.box(trim, (0, height, -.018), (width, .218, .077))
    for sign in (-1, 1):
        m.box(LIME, (0, height+sign*.084, .012), (width, .016, .027))
    for i in range(16):
        x = ((i+.5)/16-.5)*width
        m.face(LIME, [(x-.063, height, .024), (x, height-.049, .024),
                      (x+.063, height, .024), (x, height+.049, .024)])


def cottage(potter):
    m = Part()
    render, trim = (ADOBE, IRON) if potter else (LIME, INDIGO)
    w, d = (1.77, 1.41) if potter else (1.67, 1.48)
    m.box(tint(render, .76), (0, .119, 0), (2*w+.214, .337, 2*d+.214), bevel=.087, lower=.36)
    # Darker wash on the lower skirt and ambient occlusion under the roof.
    m.box(render, (0, .732, 0), (2*w, .924, 2*d), bevel=.055, lower=.68)
    m.box(render, (0, 1.961, 0), (2*w, 1.534, 2*d), bevel=.055, upper=.44, lower=1.)
    for s in (-1, 1):
        with m.place((s*w, 0, 0), s*pi/2):
            band(m, d*2-.08, .519, trim)
            window(m, trim, potter)
            if potter:
                m.box(WOOD, (.083, .776, .134), (1.872, .087, .356))
                for x in (-.706, .772):
                    m.branch(OAK, (x, .447, .012), (x, .738, .276), .044)
                for j in range(4):
                    earthenware(m, (-.579+j*.436, .821, .192), .667+.132*sin(2*j), j%2)
            else:
                creel(m, (-.736, 0, .417), .683)
                earthenware(m, (-.128, .006, .33), 1.11, True)
        with m.place((0, 0, s*d), 0 if s==1 else pi):
            band(m, w*2-.08, .519, trim)
            if s < 0:
                window(m, trim, False)
                continue
            m.box(trim, (0, 1.194, .052), (1.19, 1.943, .178))
            m.box(HOLE, (0, 1.203, .14), (.94, 1.822, .028))
            for j in range(7 if potter else 4):
                m.box(tint(OAK, .66+.133*sin(41*j)), ((j-3)*.131, 1.175, .157), (.124, 1.764, .047))
            for y in (.509, 1.761):
                m.box(WOOD, (0 if potter else -.188, y, .194), (.973 if potter else .554, .081, .044))
            m.box(trim, (0, 2.149, .106), (1.481, .181, .323))
            for j in range(2):
                m.box(tint(render, .87), (0, .069+j*.137, .424-.125*j), (1.658-.19*j, .141, .726-.249*j), bevel=.032)
            for side in (-1, 1):
                x = side*(w-.192)
                m.branch(OAK, (x, .0, .537), (x, 2.652, .537), .084, .066, 7)
                binding(m, x, .537, 2.29, .077, 2)
                m.branch(WOOD, (x, 1.88, .537), (x*.741, 2.47, .537), .048)
    for side in (-1, 1):
        m.box(tint(WOOD, .67), (0, 2.481, side*(d+.449)), (2*w+.715, .146, .221))
        m.box(WOOD, (side*(w+.19), 2.529, 0), (.163, .117, 2*d+1.153))
    with m.place((0, 2.713, .124)):
        thatch(m, w+.532, d+.637, 1.088 if potter else 1.464, 789 if potter else 187)
    return m


def parts():
    return {"PottersHouse": cottage(True), "PlasterHouse": cottage(False)}
