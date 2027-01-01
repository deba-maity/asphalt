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


def aisle():
    return {"AislePost": rail(), "FlowerCord": garland(), "CopperLamp": standard()}
