"""Forest homes. All parts share the origin of the existing bamboo frame.

Separate walls and roof let the work scenes raise the lintel and the last
thatch sheet independently. The door, window and paths remain clear.
"""
from math import cos, pi, sin, tau
from random import Random

from mesh import Part, add, mul, sub, tint

CHALK = ('ffdba0', 0)
CLAY = ('ba6b41', 0)
LATERITE = ('8e3c25', 0)
BRICK = ('784025', 0)
WOOD = ('a16635', 3)
DARK = ('703e20', 3)
FIBRE = ('ce954e', 3)
CORD = ('ebbd70', 0)
GOURD = ('bc7332', 0)
LEAF = ('829833', 8)
FERN = ('526d2f', 8)


def petal(m, at, angle, radius, width, colour):
    """Painted leaves on the face of the clay."""
    d = (sin(angle), cos(angle), 0)
    side = mul((d[1], -d[0], 0), width)
    mid = add(at, mul(d, radius*.56))
    tip = add(at, mul(d, radius))
    m.face(colour, [at, add(mid, side), tip, sub(mid, side)])


def foundation(m, span, face):
    # Wrap the chalk lines around the corner of the raised earthen curb.
    m.box(BRICK, (0, .05, 0), (span+.066, .211, .336), bevel=.071)
    m.box(CLAY, (0, .227, 0), (span, .271, .287), bevel=.066)
    m.box(LATERITE, (0, .246, 0), (span-.054, .174, .301), bevel=.041)
    for y in (.158, .331):
        m.box(CHALK, (0, y, 0), (span-.093, .016, .309))
    m.box(('cb8453', 0), (0, .362, 0), (span+.018, .056, .315), bevel=.041)
    # A continuous band of white rice-paste leaves.
    count = round((span-.19)/.216)
    pitch = (span-.19)/count
    for j in range(count):
        x = (j+.5-.5*count)*pitch
        point = (x, .186, .152)
        for side in (-1, 1):
            petal(m, point, .83*side, .104, .018, CHALK)
        if face:
            petal(m, point, 0, .126, .026, CHALK)


def jar(m, at, size, paint):
    """Hollow, rolled lip with two narrow slipped bands."""
    with m.place(at, scale=size):
        m.profile(paint, 0, 0, [(0, .094), (.081, .153), (.177, .161),
                  (.259, .118), (.297, .072), (.332, .077), (.345, .097),
                  (.369, .092), (.366, .063), (.296, .052), (.232, .086),
                  (.047, .018, .19)], count=12)
        m.profile(CHALK, 0, 0, [(.211, .149), (.227, .139)], count=12)
        m.profile(BRICK, 0, 0, [(.089, .157), (.114, .161)], count=12)


def threshold(m,rng,span):
    """A darker apron of packed earth tapering away from the mud sill."""
    # Each run is local to its wall. Stay behind the two doorposts so
    # the welcome mat and the standing marks stay at ground level.
    count = round(span/.185)
    last = None
    for i in range(count+1):
        x = (i/count-.5)*span
        spread = rng.uniform(.231,.374)
        row = [(x,.097,.142),(x,rng.uniform(.017,.049),.197),
               (x,.004,spread),(x,-.076,spread+.03)]
        if last is not None:
            for j,paint in enumerate((("321b10",0),("42281b",0),("6b4927",0))):
                m.face(tint(paint,rng.uniform(.911,1.073)),
                       [last[j],last[j+1],row[j+1],row[j]],
                       shade=[.716,1.,1.,.716])
        last = row
    for i in range(count//2):
        # Rounded fragments of stone line the edge in short runs.
        x = rng.uniform(-.453,.453)*span
        w = rng.uniform(.039,.104)
        z = rng.uniform(.194,.292)
        y = rng.uniform(.051,.099)
        with m.place((x,0,z),yaw=rng.uniform(-.4,.4)):
            paint = tint(("9f8361",0),rng.uniform(.77,1.268))
            m.profile(paint,0,0,[(-.091,w*.61,w*.41),(.029,w,w*.79),
                      (y,w*.731,w*.396),(y+.007,w*.362,w*.214)],6,
                      caps=True,phase=rng.random())


def reed_tray(m,at):
    # Coiled rushes bound to a flared frame, with betel leaves set inside.
    with m.place(at):
        m.profile(DARK,0,0,[(0,.143),(.024,.172),(.22,.207),(.227,.187),
                  (.064,.159),(.041,.019)],16,caps=True)
        for i in range(8):
            r = .175+.005*i
            h = .024+i*.0261
            m.profile(FIBRE if i%3 else WOOD,0,0,
                      [(h-.008,r-.007),(h+.003,r+.004),(h+.019,r-.004)],16)
        for i in range(16):
            with m.place(yaw=tau*i/16):
                m.branch(CORD,(0,.018,.174),(0,.224,.213),.006,.009,5)
        for i in range(13):
            angle = i*2.378
            rise = .132+.04*sin(i*2.17)
            with m.place((.06*cos(angle),.134,.068*sin(angle)),yaw=angle):
                middle = (0,rise,.06)
                q = (0,rise*.71,.173)
                for side in (-1,1):
                    edge = (side*.058,rise*.837,.069)
                    m.face(tint(("466426",0),1.+.17*sin(i)),
                           [(0,0,0),middle,q,edge],reverse=side>0)


def plinth():
    m = Part()
    rng = Random(37106)
    for side in (-1, 1):
        with m.place((1.818*side, 0, 1.899)):
            foundation(m, 1.729, True)
            threshold(m,rng,1.754)
        with m.place((2.571*side, 0, 0), yaw=side*pi*.5):
            foundation(m, 3.715, False)
            threshold(m,rng,3.794)
        # A low seat for a lamp or a jar in each rear corner.
        with m.place((2.53*side, 0, -1.81), yaw=.27*side):
            m.box(BRICK, (0, .088, 0), (.613, .243, .574), bevel=.112)
            m.box(CLAY, (0, .218, 0), (.621, .089, .629), bevel=.071)
            jar(m, (.046, .263, -.113), 1.39 if side==1 else 1., GOURD)
    with m.place((0, 0, -1.902), yaw=pi):
        foundation(m, 5.21, False)
        threshold(m,rng,5.286)
    reed_tray(m,(2.939,.002,1.339))
    jar(m,(2.924,.003,.849),.954,GOURD)
    jar(m,(3.032,.002,.614),.521,CLAY)
    # Side workbench, below the window line and clear of the steps.
    with m.place((-2.694, 0, .29), yaw=-pi*.5):
        for x in (-.526, .526):
            m.branch(DARK, (x, .346, 0), (x, .772, .39), .049, .044)
            m.branch(WOOD, (x, .742, -.077), (x, .742, .431), .038, .034)
        for i in range(5):
            m.branch(WOOD, (-.723, .794, i*.093), (.721, .794, i*.093), .052, .046, caps=True)
        jar(m, (-.407, .839, .172), 1.073, CLAY)
        jar(m, (-.066, .842, .203), .741, GOURD)
        jar(m, (.349, .842, .16), .914, LATERITE)
    return m


def gable(m, rear):
    # Cross-weave a herringbone fan over the upright gable canes.
    for side in (-1, 1):
        start = (0, 3.611, 2.091)
        end = (2.533*side, 2.293, 2.091)
        m.branch(DARK, start, end, .057, .069, caps=True)
        for i in range(17):
            x = .146*(i+.387)
            h = 3.577-.519*x
            high = (x*side, h, 2.052)
            low = (side*x*.358, 2.311, 2.052)
            m.branch(WOOD if i%3 else FIBRE, low, high, .024, .019, 5)
            if i%2:
                m.branch(CORD, (x*side, h+.066, 2.09), (x*side, h+.017, 2.09), .067, .068, 6)
        for i in range(4):
            y = 2.394+.194*i
            m.branch(FIBRE, (side*.034, y, 2.064), (side*(2.316-.382*i), y, 2.064),
                     .025, .021, 5)
    if rear:
        return
    # A woven sun disc on the fixed central post above the moving lintel.
    with m.place((0, 2.852, 2.171)):
        m.branch(BRICK, (0, 0, -.134), (0, 0, -.017), .334, .349, 20, caps=True)
        m.branch(CLAY, (0, 0, -.021), (0, 0, -.007), .317, .314, 20, caps=True)
        m.branch(LATERITE, (0, 0, -.012), (0, 0, .008), .127, .116, 14, caps=True)
        for i in range(16):
            a = tau*i/16
            petal(m, (.121*sin(a), .121*cos(a), 0), a, .166, .039,
                  CHALK if i%2 else ('ffc256', 0))
        for i in range(8):
            petal(m, (0, 0, .011), i*pi*.25, .084, .016, CHALK)


def frieze(m):
    # A garland sized to the stationary ridge, behind the projecting verge.
    for side in (-1, 1):
        last = (side*.116, 3.441, 2.136)
        for j in range(16):
            t = (j+1)/16
            root = (side*(.116+2.382*t), 3.441-1.106*t-.423*sin(pi*t), 2.136+.089*sin(pi*t))
            m.branch(CORD, last, root, .013, .013, 4)
            if j < 13:
                end = add(root, (.079*side, -.218+.047*cos(j*3.54), .114))
                knee = add(mul(add(root, end), .5), (0, -.033, .039))
                edge = (.053, .016*side, 0)
                for flip in (True, False):
                    m.face(LEAF if j%2 else FERN, [root, add(knee, edge), end, sub(knee, edge)],
                           shade=(.694, .82, .94, 1.14), reverse=flip)
            if j%3 == 1:
                m.branch(('da5324', 0), root, add(root, (0, -.078, 0)), .037, .062, 6)
                m.branch(('ffb227', 0), add(root, (0, -.071, 0)), add(root, (0, -.143, .013)),
                         .059, .013, 7, caps=True)
            last = root


def eaves():
    m = Part()
    rng = Random(6339)
    gable(m, False)
    with m.place((0, 0, .118), yaw=pi):
        gable(m, True)
    # Loose ends along both lower eaves. Leave the two last-leaf cells
    # open on the right side during the roof fitting animation.
    for side in (-1, 1):
        for i in range(52):
            z = -2.47+.096*i
            if side==1 and .62 < z < 1.96:
                continue
            x = side*(3.058+rng.uniform(.0, .062))
            start = (x, 2.194, z)
            knee = add(start, (side*.122, -.117, .024))
            tip = add(knee, (side*rng.uniform(.09, .25), -rng.uniform(.112, .328), rng.uniform(-.02, .082)))
            across = (0, 0, .073)
            ink = rng.choice([('b89747', 0), ('976e38', 0), ('947132', 0)])
            for flip in (True, False):
                m.face(ink, [sub(start, across), add(start, across), add(knee, across), sub(knee, across)],
                       shade=(.63, .69, 1.11, .96), reverse=flip)
                m.face(ink, [sub(knee, across), add(knee, across), tip], shade=(.96, 1.11, .69), reverse=flip)
    return m


def parts():
    flowers = Part()
    frieze(flowers)
    return {"ForestPlinth": plinth(), "WovenGables": eaves(), "LeafToran": flowers}
