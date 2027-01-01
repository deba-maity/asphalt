"""Two routes up the snow pass. Positions are local to the summit stage."""
from math import cos, pi, sin, tau
from random import Random

from mesh import Part, add, mul, tint

SLATE = ('595665', 0)
GNEISS = ('827674', 0)
FIRN = ('e1e9e9', 0)
ICE = ('89b7c8', 0)
SNOW = ('f7f9f3', 0)
GOLD = ('edb353', 0)
OCHRE = ('a96036', 0)


def icicles(m, rng, start, end, size):
    """Frozen runoff hangs from the actual chipped edge of a cornice."""
    for k in range(5):
        u = .085+.197*k
        x, y, z = add(mul(start, 1-u), mul(end, u))
        width = size*rng.uniform(.034, .094)
        root = (x, y+.062, z)
        tip = (x-.033*size, y-size*rng.uniform(.41, 1.44), z+.036*size)
        m.branch(ICE if k % 2 else FIRN, root, tip, width, .005, 4)


def gorge():
    """The route rises from z=18 to z=-18.258. Cut two continuous faces.
    Strata follow the shear of the pass, with ice hanging over dark schist.
    """
    m = Part()
    rng = Random(4517)
    # Height along the section, setback from the foot and surface rock.
    strata = [(0, 0, SLATE), (.26, 1.3, SLATE), (.32, 2.9, GNEISS),
              (.43, 2.3, SLATE), (.457, 2.1, SLATE), (.489, 3.4, FIRN),
              (.55, 3.9, GNEISS), (.586, 3.36, SLATE), (.611, 4.61, FIRN),
              (.646, 4.24, SLATE), (.712, 4.64, GNEISS), (.733, 4.38, ICE),
              (.744, 4.26, FIRN), (.776, 5.71, SNOW), (.844, 6.62, GNEISS),
              (.862, 7.98, FIRN), (.937, 9.23, GNEISS), (.982, 9.47, ICE),
              (1, 9.29, FIRN), (1.019, 11.44, SNOW), (.84, 17, ICE)]
    for side in (-1, 1):
        last = []
        for i in range(68):
            z = 39-i*1.24+rng.uniform(-.31, .31)
            cut = z+.51*side
            # Broad cirques alternate with thin outcrops and hanging glaciers.
            crest = 13-.248*z+3.19*sin(.368*cut+side)+1.66*sin(.81*z+3.47*side)
            fold = 1.55*cos(.34*z+side)+.78*sin(.66*cut)+.49*sin(2.37*cut)
            fault = rng.uniform(-.33, .59)
            column = []
            for j, (h, depth, _) in enumerate(strata):
                drift = .71*sin(.41*z+6.32*h)+.49*sin(.986*z-.336*j)
                x = 10.4+depth+fold+drift+fault+rng.uniform(-.25, .19)
                # Keep bedding less steep than the jagged skyline itself.
                y = (-22+(35-.248*z)*h+(crest-13+.248*z)*h**3
                     +sin(pi*h)*(.53*fold+1.73*sin(.27*z+side)))
                column.append((side*max(9.45, x), y, z+2.81*sin(h*pi)+.984*h))
            if last:
                glacier = sin(.57*cut+side)+.44*cos(.86*cut)
                for j in range(1, len(strata)):
                    ink = strata[j][2]
                    if glacier > 1.24 and 7 <= j <= 15:
                        ink = ICE if ink in (GNEISS, SLATE) else SNOW
                    elif glacier < .24 and j in (5, 8, 11, 12, 15):
                        ink = GNEISS if j in (5, 8, 15) else SLATE
                    shadow = .53 if j in (4, 6, 9, 12, 14) else .81
                    pale = 1.05 if ink in (SNOW, FIRN) else .92
                    m.face(tint(ink, .97+.074*fold-.093*fault),
                           [last[j-1], column[j-1], column[j], last[j]],
                           shade=(shadow, shadow*.94, pale, pale*.96), reverse=side == 1)
                    if j in (8, 12, 18) and ink == FIRN and rng.random() < .35:
                        icicles(m, rng, last[j], column[j], rng.uniform(.44, 1.41))
            last = column
    # Close the far end of the cut behind the last jump with a col. A
    # shallow intervening ridge keeps the route distinct from the far snow.
    for x, z, height in ((-9.41, -43, 39.17), (7.18, -47.54, 44.41)):
        massif(m, (x, -13.34, z), 13.67, height, .75, 2, segments=21)
    return m


def massif(m, origin, width, height, scale, style, segments=48):
    # Outcrops in the moving pass, the carried stone and the end of the col.
    levels = [
        [1.54, 1.16, 1., .92, .86, .779, .69, .66, .521, .49, .447, .371, .27, .204, .11],
        [1.37, 1.23, 1., .85, .816, .755, .663, .576, .542, .492, .473, .431, .367, .273, .16],
        [1.23, 1.12, .96, .94, .776, .684, .627, .55, .478, .413, .374, .319, .232, .165, .081]
    ][style]
    heights = [0, .16, .278, .391, .421, .515, .578, .625, .663, .724, .767, .834, .874, .932, .976]
    seed = 5.68*style
    rng = Random(221+style)
    with m.place(origin):
        last = []
        for j, (radius, h) in enumerate(zip(levels, heights)):
            ring = []
            lift = sin(h*pi)
            for i in range(segments):
                a = tau*i/segments
                chop = .113*sin(5*a+seed)+.087*sin(11*a+seed+.838*h)+.063*cos(19*a+.41*seed)
                rib = .136*cos(3*a+seed)+.094*sin(9*a+.78*seed)
                tilt = .09*cos(2*a+.714*seed)*lift+.036*sin(7*a+seed)*lift
                u = a+.311*h*sin(seed+1.38)
                r = radius*(1+chop+rib+rng.uniform(-.063, .063))
                r *= 1+(.22*cos(a+.315*seed)+.148*sin(a*4+seed))*lift
                x = sin(u)*r+.18*lift*sin(seed-1.47)
                z = cos(u)*r*scale+.067*lift*cos(seed+2.64)
                y = h+tilt+lift*rng.uniform(-.009, .009)
                ring.append((x*width, y*height, z*width))
            if last:
                for i in range(segments):
                    k = (i+1) % segments
                    a = tau*i/segments
                    line = .62+.106*sin(5*a+seed)+.121*cos(11*a+.61*seed)
                    if style == 0:
                        colour = GOLD if h > line else OCHRE
                    elif h > line:
                        colour = FIRN if h > .879 or sin(a*6+seed) > .74 else ICE
                    else:
                        colour = SLATE if j in (3, 5, 7, 11) else GNEISS
                    facet = .87+.093*cos(8*a+seed)+.087*sin(17*a+.441*seed)
                    m.face(tint(colour, facet), [last[i], last[k], ring[k], ring[i]],
                           shade=(.67 if j in (3, 5, 9, 13) else .86, .85, .99, 1.06))
            last = ring
        for i in range(segments):
            m.face(GOLD if style == 0 else SNOW, [last[i], last[(i+1) % segments], (0, height, 0)])


def parts():
    from highmeadow import sill
    from alpine import flower
    from coast import spur
    from snowline import cirque, three, shelf, mist, moraines
    signs = Part()
    rng = Random(1482)
    # The glowing plants have an actual ledge. The surrounding face
    # recedes by as much as four metres behind the original bearings.
    spur(signs,rng,(-1.531,-5.133,-15.84),(3.803,2.416),7.671,GNEISS,
         count=21,top=ICE)
    for j in range(4):
        x,y = -3.642+1.41*j,4.631+cos(j*2.281)
        spur(signs,rng,(x,.173,-15.23),(1.121,.947),y-.754,SLATE,
             count=12,top=('78934a',5),flat=True)
        flower(signs,(x,y-.581,-15.23),1.574,j,.917*j)
    return {"SnowPass":gorge(),"ThreeSummits":three(),"SnowCircuit":cirque(),
            "HerbShelf":shelf(),"HighSpindrift":mist(),"FrostRun":moraines(),
            "HighLookout":sill(True),"FourSigns":signs}
