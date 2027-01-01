"""The cattle ford, pasture and western gully on the way to Mahendra."""
from math import sin, cos, pi, tau, hypot
from random import Random

from ashram import jar
from coast import spur
from mesh import Part, add, mul, sub, tint
from pampa import WARM, SLATE, MOSS, DARK, ledge as lip, sheet, basin, vines
from rivers import binding, stone, tuft
from woodland import fern, ginger, ledge

WALL = ('deb580',0)
TRIM = ('ac5033',0)
LIME = ('f2dab1',0)
WOOD = ('995435',3)
BARK = ('5f3626',3)
REED = ('dca954',3)
STRAW = ('bf813b',3)
BRICK = ('a55534',0)
ROPE = ('d5a665',0)
EARTH = ('976644',14)
STUBBLE = ('a39b49',8)


def dairy():
    """A whitewashed byre and working porch with a woven loft. Break
    the eaves into separate rows so their shadow stays deep at an angle.
    """
    m = Part()
    rng = Random(94356)
    m.box(EARTH,(.0,.032,.0),(3.711,.342,3.31),bevel=.188)
    m.box(BRICK,(.0,.197,.0),(3.619,.207,3.218),bevel=.126)
    m.box(WALL,(.0,1.316,-.277),(3.349,2.123,2.346),bevel=.147)
    m.box(TRIM,(.0,.594,-.277),(3.357,.537,2.354),bevel=.148)
    for y in (.427,.791,2.237):
        m.box(LIME,(.0,y,-.277),(3.391,.046,2.389),bevel=.161)
    for side in (-1,1):
        for z in (-1.332,.823,1.576):
            x = side*1.627
            m.branch(BARK,(x,.264,z),(x,2.421,z),.111,.084,7)
            m.profile(STRAW,x,z,[(.275,.148),(.462,.127)],8,caps=True)
            binding(m,x,z,1.931,.108,2)
        m.box(BARK,(side*.593,1.202,.932),(.137,1.851,.193))
        m.box(WOOD,(side*.283,1.19,.924),(.536,1.748,.089))
        for h in (.568,1.674):
            m.box(STRAW,(side*.277,h,.974),(.522,.074,.033))
        m.profile(ROPE,side*.071,1.001,[(1.082,.057),(1.154,.048)],7,caps=True)
        # Triangular woven ends behind open rafters.
        with m.place((side*1.664,2.251,.0),yaw=side*pi*.5):
            m.face(WOOD,[(-1.67,.0,.0),(1.62,.0,.0),(.0,1.461,.0)])
            for j in range(-5,6):
                x = j*.216
                m.branch(REED,(x,.0,.041),(x,1.413-.843*abs(x),.041),.034,.029,5)
        m.branch(WOOD,(-2.04,2.28,1.554*side),(2.04,2.28,1.554*side),.118,.123,7,caps=True)
        # Each row covers the broken top of the row below it.
        for row in range(5):
            u = row*.2
            section = []
            for j in range(26):
                x = (j-12.5)*.176
                sag = .104*(x*.5)**2+.046*sin(x*2.113)
                y = 2.125+1.47*u+sag+rng.uniform(-.069,.023)
                z = side*(2.026-2.04*u+.071*sin(x*2.461+row))
                heel = (x,y,z)
                toe = add(heel,(.0,.166,.018*side))
                ridge = (x,2.289+1.47*(u+.246)+sag,side*(2.061-2.04*(u+.246)))
                if section:
                    a,b,c = section[-1]
                    m.face(tint(REED,.816+rng.random()*.231),(b,toe,ridge,c),reverse=side<0,
                           shade=(.836,.947,1.,.813))
                    m.face(STRAW,(a,heel,toe,b),reverse=side<0,shade=(.43,.44,.877,.881))
                    if j in (1,25):
                        p,q,r = (a,b,c) if j==1 else (heel,toe,ridge)
                        m.face(STRAW,[p,q,r],reverse=(j==25)==(side>0))
                section.append((heel,toe,ridge))
    m.branch(STRAW,(-2.227,3.769,.0),(2.227,3.769,.0),.177,.167,9,caps=True)
    for j in range(9):
        x = (j-4)*.49
        m.branch(ROPE,(x-.041,3.773,.0),(x+.041,3.773,.0),.185,.183,8)
    m.box(BARK,(.0,2.136,.932),(1.373,.114,.276),bevel=.037)
    m.box(BRICK,(.0,.078,1.724),(1.379,.169,.523),bevel=.043)
    jar(m,(-1.114,.303,1.324),1.21,BRICK)
    jar(m,(.896,.303,1.369),.96,TRIM)
    return m


def fence():
    """A laced stock fence. Local X follows the fence, +Z is pasture."""
    m = Part()
    rng = Random(38146)
    for j in range(5):
        x = 1.181*j-2.362
        m.branch(BARK,(x,-.184,.0),(x,1.18+.096*sin(j*1.193),.0),.094,.079,7,caps=True)
        for h in (.299,.768):binding(m,x,.0,h,.097,2)
        if not j:continue
        for h in (.311,.788):
            m.branch(WOOD,(x-1.298,h,.107),(x+.117,h+.033,.107),.069,.051,6,caps=True)
        for i in range(4):
            t = x-1.03+i*.283
            a = rng.uniform(.031,.163)
            m.branch(STRAW,(t-a,.061,.0),(t+a,.908,.014),.024,.021,5)
            tuft(m,rng,(t,-.01,-.096),rng.uniform(.316,.512),7)
    return m


def hay():
    """Sun-dried straw bound in conical bundles under the tree line."""
    m = Part()
    rng = Random(98712)
    m.profile(STRAW,.0,.0,[(-.12,1.349,.546),(.347,1.394,.794),(1.216,1.117,.884),
                          (2.161,.834,1.),(2.617,.218,1.)],15,caps=True)
    for j in range(39):
        a = tau*j/39
        with m.place(yaw=a):
            low = (.0,rng.uniform(-.086,.167),1.439)
            mid = (.03,1.619,1.067)
            high = (.0,2.693,.139)
            colour = tint(REED,rng.uniform(.731,1.073))
            m.branch(colour,low,mid,.093,.073,4)
            m.branch(colour,mid,high,.074,.047,4)
    for h,r in [(.583,1.421),(1.671,1.115),(2.477,.457)]:
        m.profile(BARK,.0,.0,[(h,r),(h+.052,r-.021)],21)
    m.branch(WOOD,(.0,2.491,.0),(.0,3.144,.0),.063,.061,7,caps=True)
    return m


# Centreline samples (x,z,half width) with the current running +s.
COURSE = [(-12.716,5.087,.811),(-12.319,7.871,.941),(-11.948,10.312,2.128),
          (-10.941,13.264,1.271),(-10.87,15.221,1.246),(-11.871,17.091,1.19),
          (-14.819,19.891,1.871),(-18.316,20.67,1.42),(-22.439,20.291,1.577),
          (-26.742,21.376,1.361),(-29.671,24.268,1.831),(-34.137,26.549,1.314),
          (-37.99,28.867,1.187),(-40.53,30.889,1.31)]


def stream(t):
    j = min(len(COURSE)-4,int(t))
    u = t-j
    a,b,c,d = COURSE[j:j+4]
    out = []
    for p,q,r,s in zip(a,b,c,d):
        out.append(q+u*.5*(r-p+u*(2*p-5*q+4*r-s+u*(-p+3*q-3*r+s))))
    return tuple(out)


def bank(t,side):
    x,z,r = stream(t)
    a,b,_ = stream(t-.0001 if t>.0001 else t)
    c,d,_ = stream(t+.0001)
    k = side*(r+.083*cos(17.37*t)+.067*sin(11.08*t+side))/hypot(c-a,d-b)
    return x+(d-b)*k,.021+.003*sin(3.4*t+side),z-(c-a)*k


def crossable(x,z):
    # Keep the entire cattle path ankle-deep. The outer edge of the
    # company's turn around the north side must remain open as well.
    if -16.79<x<4.2 and 14.031<z<16.217:return True
    if x> -10.971 and z>15.33:return True
    if x> -14.01 and z>17.273:return True
    return False


def creek():
    water,shore = Part(),Part()
    rng = Random(54171)
    last = None
    for i in range(133):
        t = i/12
        x,z,r = stream(t)
        row = [bank(t,v) for v in (-1.,-.611,.0,.629,1.)]
        if last:
            d = offset+hypot(x-ox,z-oz)
            for j in range(4):
                water.face((1.,1.,1.,1.),(last[j],row[j],row[j+1],last[j+1]),
                           uv=[(offset,j*.25),(d,j*.25),(d,(j+1)*.25),(offset,(j+1)*.25)])
        else:d = .0
        last,offset,ox,oz = row,d,x,z
        for side in (-1,1):
            p = bank(t,side)
            if crossable(p[0],p[2]):continue
            size = rng.uniform(.137,.371)
            if i%3==1 or t>6:
                stone(shore,rng,p,(size,size*.774,size*.932),5)
            if t>6.3 and i%3:continue
            if i%7==3:
                ledge(shore,rng,bank(t,side*1.32),(.683,.384,.613),WARM,6,True)
            if i%3==1:
                tuft(shore,rng,bank(t,side*1.101),.477+.212*sin(1.683*i),7)
            if i%17==6 and t<6.2:
                ginger(shore,bank(t,side*1.399),.724,.817*i,True)
    return shore,water


def falls():
    """A spring comes out of a seam above the byres. Two sheets share
    the same lip, thicken across the arc and join at water level.
    """
    wall,water = Part(),Part()
    rng = Random(6271)
    with wall.place((-12.367,.0,7.511),yaw=pi):
        lip(wall,(.0,3.87,.0),(3.663,4.273,1.678),SLATE)
        for x,z,w,h in [(-3.41,.41,1.523,3.481),(3.049,.447,1.773,3.737),
                        (-2.32,2.417,1.941,6.641),(.46,2.918,2.427,5.258),
                        (3.136,2.179,1.741,4.228)]:
            spur(wall,rng,(x,-.411,z),(w,w*.847),h,DARK if h>4 else WARM,top=MOSS)
        for side in (-1,1):
            for j in range(3):
                x = side*(1.574+j*.776)
                ledge(wall,rng,(x,-.212,-1.48-.237*sin(j)),(.747,2.863-.623*j,1.512),
                      WARM if j%2 else SLATE,7)
                if j==0:vines(wall,rng,(x,3.914,.041),2.017,.511*side)
                fern(wall,(x,.617,-2.311),.913,.261*j,True)
                tuft(wall,rng,(x,.0,-2.417),.587,8)
    sheet(water,(-12.471,3.902,7.314),(-12.083,-.03,9.971),1.591,1.681,.593)
    sheet(water,(-11.489,3.902,7.281),(-10.856,-.06,9.568),.268,.496,.214,14,4)
    basin(water,(-12.393,3.908,6.72),(1.461,.814),'pool')
    basin(water,(-12.103,.041,9.816),(1.541,.881),'pool')
    basin(water,(-12.069,.092,10.023),(1.127,.416),'mist')
    return wall,water


def parts():
    bed,water = creek()
    crags,spray = falls()
    return {"Byre":dairy(),"StockFence":fence(),"StrawRick":hay(),
            "WildSpring":water,"FordShingle":bed,"FordHead":crags,"FordFall":spray}
