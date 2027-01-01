"""Red-clay workshops on the Ayodhya road and the outer village.

The firing door faces +Z at the original plume and ember pivot. The
houses fit the round collision footprints of the old mud dwellings.
The wheel, benches and shelves stay outside the player's travel lane.
"""
from math import sin, cos, pi, tau
from mesh import Part, tint
from rivers import CANE, WOOD, OAK, binding, creel
from village import ADOBE, LIME, INDIGO, CLAY, IRON, HOLE, earthenware, window

KILN = ("c47248", 0)
SOOT = ("452a25", 0)
TILE = ("9c4837", 0)
STRAW = ("dcb57d", 3)
COTTON = ("e3bc73", 6)
HEAT = ("f26a27", 9)


def segment(m, color, center, arc, low, high, radius, depth, taper=0):
    def point(side, level, outer):
        r = radius+(depth*.5 if outer else -depth*.5)-level*taper
        angle = center+arc*side
        return r*sin(angle), high if level else low, r*cos(angle)
    back = [point(s, h, False) for s, h in [(-.5, 0), (.5, 0), (.5, 1), (-.5, 1)]]
    face = [point(s, h, True) for s, h in [(-.5, 0), (.5, 0), (.5, 1), (-.5, 1)]]
    m.face(color, face, shade=(.77, .77, 1, 1))
    m.face(tint(color, .57), back, reverse=True)
    for i in range(4):
        j = (i+1) % 4
        m.face(color, (face[i], back[i], back[j], face[j]))


def kiln():
    m = Part()
    m.profile(SOOT, 0, 0, [(-.06, 1.25), (.062, 1.214), (.191, 1.16)], 24, caps=True)
    # The bricks above the stoking door bridge a recess with ash and fuel.
    m.profile(SOOT, 0, 0, [(.14, .872), (.718, .947), (.807, .851)], 24, caps=True)
    for i in range(30):
        a = i*tau/30
        if i in (0, 1, 29):
            continue
        segment(m, tint(KILN, .68+.15*sin(i*2.733)), a, .2092, .095, .786, 1.032, .31)
    for step in range(4):
        lower = .768+step*.158
        for i in range(20):
            a = tau*(i+.5*(step % 2))/20
            paint = tint(KILN, .789+.121*cos(i*3.68-step*4.07))
            segment(m, paint, a, .308, lower, lower+.154,
                    1.076-step*.034, .277, .034)
    m.profile(CLAY, 0, 0, [(1.36, 1.092), (1.471, 1.074), (1.74, .913),
              (1.951, .687), (2.123, .346)], 24, repeat=4)
    m.profile(SOOT, 0, 0, [(1.885, .788), (2.113, .478), (2.145, .337), (2.414, .337),
              (2.414, .229), (2.009, .211, .178)], 18, caps=True)
    for i in range(12):
        segment(m, tint(TILE, .73+.13*cos(i*2.21)), i*tau/12, .508, 2.317, 2.482, .318, .196)
    # Coils and burnt straw left in the clay reinforce the old dome.
    for k in range(3):
        y = 1.431+.251*k
        r = (1.101, .976, .739)[k]
        m.profile(tint(IRON, .66), 0, 0, [(y-.021, r), (y+.017, r-.017)], 32)
    for side in (-1, 1):
        for i in range(3):
            m.box(tint(TILE, .646+.178*cos(i*4.84+side)), (side*.431, .181+i*.115, 1.108),
                  (.19, .112, .357), bevel=.029)
    for i in range(9):
        a = pi*i/9+.014
        def pt(t, radius, z):
            return radius*cos(t), .451+radius*sin(t), z
        outline = [(a, .324), (a, .517), (a+.318, .517), (a+.318, .324)]
        front = [pt(t, r, 1.304-.034*sin(i)) for t, r in outline]
        rear = [pt(t, r, .967) for t, r in outline]
        paint = tint(KILN, 1.03+.19*sin(i*7.49))
        m.face(paint, front)
        for j in range(4):
            n = (j+1) % 4
            m.face(paint, [front[j], rear[j], rear[n], front[n]])
    for j in range(9):
        x = (j-4)*.072
        y = .138+.063*cos(2.92*j)
        m.branch(SOOT, (x*.719, .22, .841), (x, y, 1.36+.161*sin(j*1.974)), .062, .047, 7, caps=True)
        m.branch(HEAT, (x-.012, .304, 1.047), (x, .202, 1.197), .039, .017, 6)
    for i in range(12):
        a = 1.173+i*.324
        earthenware(m, (1.258*sin(a), -.016, 1.258*cos(a)), .601+.093*cos(i*4.114), i%3==1)
    return m


def roof(m, offset, broad):
    # Layer separate courses. An uneven fringe follows the curve of each eave.
    for level in range(4):
        base = offset+.36*level
        width = broad-.472*level
        high = width-.643
        for i in range(32):
            a = i*tau/32
            col = tint(STRAW, .866+.141*cos(7.671*i+.36*level))
            def corners(index):
                t = index*tau/32
                dip = .037*sin(13.567*index+level)+.023*cos(2.317*index-level)
                r = width+.063*sin(3.163*index+level)
                return [(sin(t)*r, base+dip, cos(t)*r),
                        (sin(t)*high, base+.493, cos(t)*high)]
            f, h = corners(i)
            g, j = corners((i+1)%32)
            skirt = [(x*.992, y-.129, z*.992) for x, y, z in (f, g)]
            m.face(col, [f, g, j, h], ((0, 1), (.481, 1), (.481, 0), (0, 0)), shade=(1, 1, .53, .53))
            m.face(tint(col, .714), [*skirt, g, f], shade=(.49, .49, 1, 1))
            m.face(OAK, [*skirt, j, h], reverse=True)
            if level == 0:
                for k in range(3):
                    t = a+.046*(k+1)
                    y = base-.217+.047*cos(i*9.4+k)
                    m.branch(col, (width*sin(t), y, width*cos(t)),
                             (width*sin(t)*.936, base+.082, width*cos(t)*.936), .013, .027, 4)
    m.profile(OAK, 0, 0, [(offset+1.275, .433), (offset+1.69, .115), (offset+1.874, .081)], 16, caps=True)
    binding(m, 0, 0, offset+1.67, .131)


def roundhouse(pale):
    m = Part()
    base, trim = (LIME, INDIGO) if pale else (ADOBE, IRON)
    m.profile(tint(base, .571), 0, 0, [(-.063, 1.841), (.17, 1.81),
              (.239, 1.633), (.677, 1.608)], 24, caps=True)
    m.profile(base, 0, 0, [(.581, 1.615, .86), (1.96, 1.592), (2.423, 1.571, .46)], 24)
    m.profile(trim, 0, 0, [(.343, 1.643), (.726, 1.641)], 24)
    for y in (.381, .661, 1.986):
        m.profile(LIME if y < 1 else trim, 0, 0, [(y, 1.656 if y < 1 else 1.606),
                  (y+.033, 1.656 if y < 1 else 1.606)], 24)
    for i in range(32):
        if i<3 or i>29:
            continue
        with m.place(yaw=i*tau/32):
            m.face(LIME, [(-.099,.533,1.656), (0,.428,1.658), (.099,.533,1.656), (0,.624,1.658)])
    for side in (-1, 1):
        with m.place(yaw=side*1.682):
            with m.place((0, -.138, 1.608)):
                window(m, trim, side==-1)
        m.box(trim, (side*.584, 1.067, 1.551), (.143, 1.84, .226))
        m.box(LIME, (side*.581, 1.021, 1.676), (.043, 1.663, .036))
        m.box(OAK, (side*.479, 1.131, 1.691), (.087, 1.639, .111))
        earthenware(m, (side*1.161, .0, 1.625), 1.136 if side>0 else .811, side<0)
    m.box(tint(trim,.715), (0,2.008,1.649), (1.522,.174,.388), bevel=.048)
    m.box(HOLE, (0,1.059,1.611), (1.06,1.754,.113))
    for i in range(4):
        m.box(tint(WOOD,.85+.1*sin(i*1.64)), ((i-1.5)*.194-.055,1.047,1.679), (.187,1.713,.041))
    for y in (.639,1.442):
        m.box(OAK, (-.054,y,1.723), (.831,.071,.052))
    m.box(base, (0,.089,1.829), (1.48,.213,.531), bevel=.09)
    roof(m, 2.334, 2.216)
    return m

def wheel(m, center):
    with m.place(center):
        m.profile(OAK, 0, 0, [(-.031, .423), (.063, .411), (.107, .394),
                  (.107, .136), (.31, .118)], 20, caps=True)
        m.profile(WOOD, 0, 0, [(.286, .131), (.314, .516), (.417, .514), (.44, .47)], 24, caps=True)
        for i in range(16):
            a = i*tau/16
            m.branch(OAK, (sin(a)*.237, .444, cos(a)*.237),
                     (sin(a)*.461, .444, cos(a)*.461), .005, .007, 4)
        m.profile(ADOBE, 0, 0, [(.44, .153), (.514, .177), (.627, .251), (.741, .214),
                  (.79, .231), (.792, .214), (.73, .187), (.622, .205, .48), (.493, .119, .24)],
                  20, caps=True)
        for i in range(5):
            y = .614+i*.016
            r = .257-.004*i
            m.profile(tint(ADOBE,.918), 0, 0, [(y, r), (y+.006, r-.003)], 20)
        m.branch(CANE, (.26,.455,.217), (.461,.463,-.219), .014, .027, 6, caps=True)


def shelf(indigo):
    m = Part()
    dye = ("388187", 6) if indigo else ("bd4237", 6)
    for side in (-1, 1):
        for z in (-.49, .011):
            m.branch(OAK, (side*1.163, -.031, z), (side*1.163, .89, z), .056, .049)
            binding(m, side*1.163, z, .693, .067, 2)
        x = 1.374*side
        m.branch(WOOD, (x, -.048, .156), (x, 2.284, .146), .064, .047, 8)
        m.branch(OAK, (x, 1.917, .146), (x, 2.693, -1.266), .051, .066, 8)
        m.branch(CANE, (x, 2.069, .239), (x, 2.675, -1.364), .041, .05, 7)
        binding(m, x, .146, 2.053, .067)
        m.branch(WOOD, (x, 1.442, .131), (x*.741, 2.097, .131), .029, .038, 7)
    for z,y in [(.143, 2.097), (-1.299, 2.648)]:
        m.branch(WOOD, (-1.517,y,z), (1.517,y,z), .059, sides=8, caps=True)
    for j in range(12):
        x, x1 = (j-6)*.25, (j-5)*.25
        for i in range(6):
            def cover(f):
                u=f/6
                z = .241-1.65*u
                y = 2.174+u*.57-.181*sin(pi*u)
                return (x, y, z), (x1, y, z)
            a,b = cover(i)
            c,d = cover(i+1)
            color = COTTON if j%4 in (0,3) else dye
            m.face(color,[a,b,d,c])
            m.face(tint(color,.613),[a,b,d,c], reverse=True)
        m.face(color, [(x, 2.176, .241), (x, 2.018, .267), (x+.125, 1.937, .262),
                       (x1, 2.176, .241)])
        m.face(color, [(x+.125,1.937,.262), (x1,2.018,.267),(x1,2.176,.241)])
    for h in [.293, .815]:
        for j in range(4):
            m.box(tint(WOOD, .83+.043*j), (0,h, .037-.171*j), (2.611,.088,.163), bevel=.027)
        for j in range(6):
            scale = .666+.127*cos(j*1.872+h*4.42)
            earthenware(m, ((j-2.5)*.415,h+.048,-.226), scale, j%3==0)
    return m


def turntable():
    m = Part()
    wheel(m, (0,0,0))
    creel(m, (-.794,0,-.153), .683)
    for x in range(3):
        earthenware(m, ((x-1)*.413, 0, -.791-.127*cos(7.291*x)), .751, x==1)
    return m


def parts():
    return {"FiringKiln": kiln(), "LimeRound": roundhouse(True),
            "ClayRound": roundhouse(False), "PotterWheel": turntable()}


def stalls():
    return {"BlueWorkshop": shelf(True), "RedWorkshop": shelf(False)}
