"""Lanka's lower court, between the palace causeway and the households."""
from math import pi, sin, cos, tau

from artisans import BRICK, PANEL, ROOF, TILE, door, hip
from citadel import slit
from fortress import (BASALT, COAL, LIGHT, PATINA, PLATE,
                      SLATE, arch_band, sconce)
from mesh import Part, tint
from palace import BRONZE, FRIEZE, GOLD, SHADE, WOOD, arch, bracket, flower, urn
from regalia import drop

LACQUER = ("712623", 3)
CINNABAR = ("b14729", 0)
JADE = ("307475", 4)


def joint(m, x, y, z, width, depth, paint):
    m.box(paint, (x, y, z), (width, .149, depth), bevel=.031)
    m.box(FRIEZE, (x, y+.147, z), (width-.12, .157, depth-.12),
          repeat=max(1, round(width/.73)))


def pillar(m, x, z, height, diameter):
    with m.place((x, 0, z), scale=diameter):
        h = height/diameter
        m.box(BASALT, (0, .218, 0), (1.53, .469, 1.385), bevel=.083)
        m.profile(PLATE, 0, 0, [(.42, .76), (.557, .734), (.621, .61),
                                (.928, .519), (1.075, .62)], 12)
        m.profile(LACQUER, 0, 0, [(.941, .53), (1.118, .563), (1.319, .441),
                                  (h-1.237, .354), (h-.936, .481)], 12, flutes=.049)
        for y, r in ((1.161, .58), (1.38, .464), (h-1.147, .47), (h-1.012, .528)):
            m.profile(GOLD, 0, 0, [(y, r), (y+.086, r), (y+.123, r-.061)], 10)
        m.profile(JADE, 0, 0, [(h-.954, .446), (h-.731, .723), (h-.572, .749)], 12)
        m.box(BRONZE, (0, h-.279, 0), (1.54, .607, 1.214), bevel=.084)
        flower(m, (0, h-.298, .619), .279, 8)
        bracket(m, 0, h-.813, .454, .813, .62, WOOD)


def crest(m, height, radius):
    # The bronze seam at each change of pitch catches the sun even
    # from the opposite end of the parade route.
    m.profile(PATINA, 0, 0, [(height, radius*.88), (height+.26, radius),
                            (height+.532, radius*.933), (height+.984, radius*.597),
                            (height+1.318, radius*.36)], 24, flutes=.077)
    for y, r in ((.215, 1.03), (.52, .994), (1.238, .438)):
        m.profile(GOLD, 0, 0, [(height+y, r*radius), (height+y+.095, r*radius)], 20)
    urn(m, 0, height+1.311, 0, .772)


def threshold():
    # The order of the posts preserves a walkable opening into a second
    # court. The risers and sill run behind the last playable metre.
    m = Part()
    for j in range(4):
        m.box(BASALT if j%2 == 0 else SLATE, (0., .091*j-.047, -.242*j),
              (11.694-j*.24, .21, 4.143-.207*j), bevel=.044, lower=.614)
    for side in (-1, 1):
        x = 4.557*side
        m.box(BRICK, (x, 2.685, -.48), (3.156, 5.079, 3.916), bevel=.092)
        m.box(SLATE, (x, .586, -.48), (3.271, .581, 4.137), bevel=.07)
        for y in (1.062, 4.579, 5.124):
            joint(m, x, y, -.407, 3.296, 4.086, BRONZE)
        with m.place((x, .368, 1.521), scale=1.163):
            door(m, WOOD)
        arch_band(m, x, 3.267, 1.686, 1.291, .938, .115, PATINA, count=13)
        flower(m, (x, 3.76, 1.61), .341, 9, True)
        for dx in (1.164, -1.164):
            sconce(m, x+dx, 2.412, 1.708, .48)
        for z in (1.584, -1.725):
            with m.place((2.715*side, .34, z)):
                pillar(m, 0, 0, 4.783, .757)
        # Narrow, slatted upper loggia carried by the stone gate.
        hip_at = (4.315*side, 0., -.369)
        with m.place(hip_at):
            hip(m, 2.152, 2.603, 5.393, 1.376, TILE)
        for x0 in (2.916, 5.737):
            urn(m, side*x0, 5.581, 2.107, .562, True)
    with m.place((0, .013, 1.582)):
        arch(m, 5.402, 3.413, 1.516, .59, PLATE, 9)
        arch_band(m, 0, 3.549, .345, 2.728, 1.513, .087, GOLD, count=21)
    with m.place((0, .013, -1.745)):
        arch(m, 5.402, 3.413, 1.516, .433, BRICK, 7)
    m.box(SHADE, (0, 5.128, -.069), (6.232, .351, 4.013))
    joint(m, 0, 5.28, -.069, 6.582, 4.613, BRONZE)
    for j in range(-4, 5):
        drop(m, .621*j, 5.297, 2.117, .316+.043*j*j, .151 if j else .226)
    hip(m, 3.58, 2.734, 5.781, 1.652, ROOF)
    with m.place((0, 6.529, 0)):
        m.box(LACQUER, (0, .753, 0), (3.64, 1.717, 2.147), bevel=.077)
        with m.place((0., 0., 1.087)):
            for j in range(-1, 2):
                slit(m, j*1.06, .421, .649, 1.124, True)
        for side in (-1, 1):
            m.profile(PLATE, side*1.721, 1.073, [(.37, .126), (1.52, .14)], 9)
        joint(m, 0, 1.662, 0, 4.044, 2.531, BRONZE)
        hip(m, 2.328, 1.684, 2.018, 1.206, TILE)
        crest(m, 3.016, .57)
    return m


def cloister():
    # Open frontage along the back of the square, linking three households.
    m = Part()
    m.box(BASALT, (0, .143, -.177), (11.754, .496, 4.433), bevel=.081)
    for i in range(3):
        x = (i-1)*3.77
        m.box(tint(BRICK, .93+.095*i), (x, 2.587, -1.856), (3.791, 4.747, .426))
        with m.place((x, .368, -1.619)):
            door(m, PANEL)
        with m.place((x, .0, 1.155)):
            arch(m, 3.771, 3.454, .872, .366, LACQUER, 5)
            drop(m, 0, 4.39, .19, .937, .21)
        with m.place((x, .0, 1.51)):
            m.box(FRIEZE, (0, 4.521, 0), (3.771, .351, .187), repeat=5)
        for side in (-1, 1):
            sconce(m, x+1.366*side, 2.397, -1.437, .561)
    for j in range(4):
        with m.place(((j-1.5)*3.77, .372, 0)):
            pillar(m, 0, 1.155, 4.017, .562)
    m.box(WOOD, (0, 4.791, -.106), (11.937, .307, 4.312))
    hip(m, 6.129, 2.51, 5.109, 1.647, ROOF)
    return m


def turret():
    # The octagonal upper lantern and its two balconies are fully in the
    # round for the cross-axis and over-the-shoulder views.
    m = Part()
    m.profile(SLATE, 0, 0, [(-.287, 3.881), (1.446, 3.441), (9.288, 2.632)],
              8, phase=pi/8)
    m.profile(CINNABAR, 0, 0, [(8.175, 2.816), (10.977, 2.773)], 8, phase=pi/8)
    for j in range(8):
        with m.place(yaw=j*pi/4):
            with m.place((0, 8.883, 2.652)):
                slit(m, 0, 0, 1.177, 1.811, j%3 != 0)
            m.branch(LACQUER, (0, 11.061, 2.17), (0, 13.712, 2.17), .183, .141, 7)
            m.branch(GOLD, (0, 13.355, 2.17), (0, 13.741, 2.17), .181, .32, 7)
    m.profile(BRONZE, 0, 0, [(7.923, 2.712), (8.382, 3.378), (8.557, 3.33)], 8, phase=pi/8)
    m.profile(PLATE, 0, 0, [(10.97, 2.619), (11.332, 3.36)], 8, phase=pi/8, caps=True)
    m.profile(PATINA, 0, 0, [(11.16, 2.021), (11.91, 1.183), (13.63, .816)], 8)
    m.profile(TILE, 0, 0, [(13.404, 3.413), (13.68, 3.442), (14.488, 2.341),
                            (15.112, 1.629), (15.69, .841)], 16, flutes=.062, caps=True)
    m.profile(GOLD, 0, 0, [(13.32, 3.394), (13.513, 3.472)], 16)
    crest(m, 15.527, .811)
    return m


def parts():
    return {"SquareGate": threshold(), "TileCloister": cloister(), "HarbourTower": turret()}


def rail():
    m = Part()
    m.box(BASALT, (0, .037, 0), (.483, .139, .483), bevel=.044)
    m.profile(PLATE, 0, 0, [(.089, .226), (.153, .241), (.206, .214), (.238, .164),
                             (.481, .116), (.506, .187), (.614, .174)], 10)
    m.profile(LACQUER, 0, 0, [(.573, .136), (1.023, .103), (3.414, .082),
                               (3.731, .093), (3.824, .132)], 12)
    for h in (.651, 1.162, 3.451, 3.64):
        r = .151 if h<2 else .117
        m.profile(GOLD, 0, 0, [(h, r), (h+.031, r+.016), (h+.071, r)], 12)
        m.profile(JADE, 0, 0, [(h+.071, r*.96), (h+.116, r*.88)], 12)
    for j in range(6):
        a = tau*j/6
        m.branch(BRONZE, (.109*sin(a), .692, .109*cos(a)),
                 (.095*sin(a), 1.142, .095*cos(a)), .019, .013, 5)
    m.profile(BRONZE, 0, 0, [(3.745, .107), (3.817, .186), (3.912, .181), (3.975, .121)], 12)
    urn(m, 0., 3.916, 0., .617)
    return m


def garland():
    # Pairs of tightly strung flowers follow the drooping cord. The last
    # fold on each side is tied around the neck of one brass finial.
    m = Part()

    def cord(t, rise):
        return (0., 3.869-rise*sin(t*pi), t*3.341)

    for i in range(12):
        m.branch(BRONZE, cord(i/12, .267), cord((i+1)/12, .267), .027, sides=5)
        m.branch(WOOD, cord(i/12, .622), cord((i+1)/12, .622), .019, sides=5)
    for j in range(23):
        t = (j+.5)/23
        mat = (("cb3414", 5), ("f09921", 5), ("fff3c0", 5), ("e56516", 5))[int(j/3)%4]
        x, y, z = cord(t, .622)
        r = .118+.028*cos(2.7*j)
        m.profile(mat, x, z, [(y-r, r*.32), (y-r*.53, r*.811), (y+.021, r),
                              (y+r*.77, r*.747), (y+r, r*.341)], 8,
                  phase=.813*j, flutes=.133, caps=True)
        if j%2==0:
            leaf = (x-.011, y+.037, z)
            for sign in (-1, 1):
                a = (sign*.143, y-.103, z-.03)
                b = (sign*.157, y-.117, z+.123)
                c = (sign*.218, y-.323-.086*cos(j), z+.03)
                shape = [leaf, a, c, b]
                for back in [False, True]:
                    m.face(("657539", 5), shape, reverse=back, shade=(.391, .89, .933, 1.))
        if j%4==3:
            x, y, z = cord(t, .267)
            drop(m, x, y, z, .116, .059)
    for j in (1, 3, 5):
        x, y, z = cord(j/6., .622)
        drop(m, x, y, z, .273 if j==3 else .181, .122)
    return m


def standard():
    m = Part()
    m.profile(BASALT, 0, 0, [(-.023, .253), (.08, .296), (.14, .267)], 12, caps=True)
    m.profile(GOLD, 0, 0, [(.114, .243), (.159, .247), (.213, .139),
                            (.41, .079), (.528, .139), (.569, .093)], 12)
    m.profile(JADE, 0, 0, [(.491, .136), (.568, .134), (.719, .241)], 14, flutes=.117)
    m.profile(BRONZE, 0, 0, [(.667, .194), (.773, .33), (.833, .346), (.834, .29)], 16, caps=True)
    m.profile(COAL, 0, 0, [(.834, .281), (.847, .261)], 16, caps=True)
    for j in range(7):
        a = tau*j/7.
        x, z = .27*sin(a), .27*cos(a)
        m.profile(GOLD, x, z, [(.817, .061), (.857, .073)], 7, caps=True)
        m.profile(LIGHT, x, z, [(.854, .037), (.898, .053), (.991+.046*cos(a), .004)], 6)
    return m


def palanquin():
    """The covered seat, in the same coordinates as the four carrying grips."""
    m = Part()
    ruby = ('862341', 5)
    cord = ('f0c287', 4)
    silk = ('bd4338', 5)
    dark = ('411b29', 3)
    for side in (-1,1):
        x = .576*side
        m.branch(WOOD,(x,0,-2.234),(x,0,2.234),.047,sides=12)
        for d in (-1,1):
            for a, b, r in [(1.098,1.259,.063),(1.92,1.978,.056),(2.137,2.211,.074)]:
                m.branch(BRONZE,(x,0,d*a),(x,0,d*b),r,sides=12)
                m.branch(GOLD,(x,0,d*b),(x,0,d*(b+.019)),r+.006,sides=12)
            m.branch(GOLD,(x,0,d*2.225),(x,0,d*2.314),.071,.016,12)
            z = d*.953
            m.profile(BRONZE,x,z,[(.09,.058),(.596,.082),(.724,.033),
                                   (1.511,.024),(1.666,.078),(1.727,.074)],10)
            for y, r in [(.693,.059),(.753,.041),(1.447,.036),(1.53,.048)]:
                m.profile(GOLD,x,z,[(y,r),(y+.027,r+.007),(y+.054,r)],10)
            m.profile(JADE,x,z,[(.74,.041),(.941,.029),(1.086,.037),(1.452,.031)],8)
    # Seat rises behind the knees. Neither the hem nor the calves have to
    # pass through a solid platform to fit the seated pose.
    m.box(dark,(0,.093,0),(1.201,.172,1.982),bevel=.047)
    m.box(BRONZE,(0,.186,0),(1.247,.057,2.037))
    m.box(ruby,(0,.256,0),(1.138,.11,1.868),bevel=.039)
    m.box(LACQUER,(0,.458,.38),(1.036,.363,.948),bevel=.113)
    m.box(GOLD,(0,.642,.38),(1.093,.023,.913),bevel=.074)
    m.box(silk,(0,.709,.38),(1.093,.136,.965),bevel=.123)
    m.branch(ruby,(-.52,.93,.708),(.52,.93,.708),.156,sides=14,caps=True)
    for side in (-1,1):
        with m.place((.592*side,0,0),yaw=side*pi/2):
            m.box(ruby,(0,.42,0),(1.88,.417,.036))
            m.box(FRIEZE,(0,.321,.021),(1.89,.134,.026),repeat=5)
            for y in (.23,.39,.557,.639):
                m.branch(GOLD,(-.96,y,.029),(.96,y,.029),.016,sides=7)
            for j in range(-4,5):
                flower(m,(j*.202,.473,.024),.074,6)
                if j<4:
                    m.branch(cord,(j*.202+.071,.473,.034),(j*.202+.131,.473,.034),.012,sides=5)
        m.box(ruby,(0,.384,side*.953),(1.162,.358,.057))
        m.box(FRIEZE,(0,.424,side*.981),(1.168,.154,.023),repeat=4)
        m.box(GOLD,(0,.584,side*.953),(1.192,.037,.078))
    # Rear curtain drawn into two tied pleats. Leave the sides open to
    # the procession camera, with only the posts in front of the passenger.
    for side in (-1,1):
        def pleat(u, v):
            wave = sin(6*pi*u)
            width = .164+.323*(2*v-1)**2
            return (side*(.512-u*width), .544+1.184*v, .894+.035*wave-.056*sin(pi*v))
        for j in range(16):
            for k in range(10):
                p = [pleat(u/16,v/10) for u,v in ((j,k),(j+1,k),(j+1,k+1),(j,k+1))]
                m.face(cord if j in (0,15) or k==0 else ruby,p)
        m.box(BRONZE,(.431*side,1.081,.883),(.237,.078,.134),bevel=.031)
        drop(m,.369*side,1.069,.788,.186,.037)
    # Padded canopy with gilded ribs, a scalloped edge and pendant bells.
    m.box(SHADE,(0,1.748,0),(1.342,.081,2.16),bevel=.085)
    m.box(GOLD,(0,1.803,0),(1.417,.044,2.22),bevel=.083)
    for j in range(4):
        with m.place(yaw=pi*j/2):
            w, d = (1.121,.709) if j%2 else (.709,1.121)
            m.face(silk,[(-w,1.82,d),(w,1.82,d),(.137,2.173,.139),(-.137,2.173,.139)])
            m.branch(BRONZE,(-w,1.828,d),(-.132,2.18,.14),.018,sides=6)
            n = 12 if j%2 else 8
            for k in range(n):
                a = w*(2*k/n-1)
                b = a+2*w/n
                y = 1.647+.031*cos(pi*k)
                mid = ((a+b)/2,y,d)
                m.face(ruby,[(a,1.788,d),(a,1.694,d),mid,(b,1.694,d)])
                m.face(ruby,[(a,1.788,d),(b,1.694,d),(b,1.788,d)])
                for x in (a,b):
                    m.branch(GOLD,(x,1.694,d),mid,.01,sides=5)
                drop(m,mid[0],y,d,.111,.037)
    urn(m,0,2.138,0,.32,True)
    return m


def aisle():
    return {"AislePost": rail(), "FlowerCord": garland(), "CopperLamp": standard(),
            "Palanquin": palanquin()}
