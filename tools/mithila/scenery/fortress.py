"""Lanka's defence works seen from Suvela, the strait and the siege field.

+Z faces the approaching army. The gate is at z = -35 m on land. Its
8.8 x 4.7 m roof is the existing fighting platform exactly 9 m above the
field. Reuse the sides and watch houses at sea on a smaller scale.
"""
from math import cos, pi, sin, tau
from random import Random

from citadel import eaves, slit
from contact import contact, trunk
from mesh import Part, add, cross, sub, tint, unit
from palace import BRONZE, GOLD, DARK, FRIEZE, SHADE, WOOD, flower, urn

# Numbered paints are interpreted by the battlement shader.
BASALT = ('71616a', 0)
RED = ('924634', 0)
SLATE = ('4f4857', 0)
AGATE = ('966953', 0)
INDIGO = ('283d52', 5)
ROOF = ('8c3233', 5)
BLOOD = ('812930', 6)
LAMP = ('ffb252', 9)
LIGHT = ('ffdf91', 10)
PLATE = ('895631', 4)
PATINA = ('436961', 4)
IVORY = ('efcc96', 5)
COAL = ('291e20', 5)
IRON = ('3f3130', 4)
GRASS = ('7d7637', 8)


def curl(m, paint, path, width, end, sides=6):
    for j, (a,b) in enumerate(zip(path,path[1:])):
        delta=(end-width)/(len(path)-1)
        m.branch(paint,a,b,width+j*delta,width+(j+1)*delta,sides)


def boss(m, paint, base, radii, sides=10):
    """A chased, convex metal plate with silhouettes visible from the side."""
    rx, ry, rz = radii
    rings=[]
    for z, width in ((0,1.),(.629,.734),(.913,.337)):
        rings.append([add(base,(rx*cos(k*tau/sides)*width,ry*sin(k*tau/sides)*width,rz*z))
                      for k in range(sides)])
    for a,b in zip(rings,rings[1:]):
        for j in range(sides):
            k=(j+1)%sides
            m.face(paint,(a[j],a[k],b[k],b[j]),shade=(.741,.79,1.,1.))
    tip=add(base,(0,0,rz))
    for j in range(sides):
        m.face(paint,(rings[-1][j],rings[-1][(j+1)%sides],tip))


def guardian(m, at, scale):
    """Kirtimukha relief flanked by a pair of spiralling foliate tendrils."""
    with m.place(at,scale=scale):
        m.branch(PLATE,(0,0,-.173),(0,0,.079),1.031,.917,16,caps=True)
        m.branch(IRON,(0,0,.066),(0,0,.111),.798,.803,16,caps=True)
        for j in range(14):
            a=j*tau/14
            dx,dy=.904*cos(a),.904*sin(a)
            point=(dx,dy,.088)
            m.branch(GOLD,point,(dx*1.04,dy*1.04,.174),.054,.026,5)
        boss(m,BRONZE,(0,.069,.082),(.609,.69,.296))
        boss(m,COAL,(0,-.292,.332),(.417,.317,.06))
        for side in (-1,1):
            def p(x,y,z):
                return side*x,y,z
            curl(m,GOLD,[p(.317,.26,.22),p(.671,.623,.28),p(.862,.579,.263),
                         p(.968,.341,.217),p(.866,.196,.24),p(.753,.233,.231)],.121,.021)
            curl(m,BRONZE,[p(.36,.087,.262),p(.583,-.157,.224),p(.712,-.38,.213),
                           p(.627,-.587,.221),p(.494,-.535,.26)],.178,.048)
            curl(m,GOLD,[p(.003,.246,.37),p(.188,.353,.422),p(.476,.41,.327),p(.632,.519,.23)],.094,.036)
            boss(m,COAL,p(.24,.16,.339),(.177,.14,.047),8)
            boss(m,IVORY,p(.238,.139,.377),(.124,.082,.048),7)
            boss(m,COAL,p(.206,.137,.418),(.043,.052,.018),6)
            boss(m,GOLD,p(.161,-.104,.341),(.218,.161,.177),8)
            m.branch(IVORY,p(.203,-.201,.442),p(.249,-.561,.476),.084,.007,7)
            curl(m,BRONZE,[p(.01,-.557,.32),p(.29,-.524,.341),p(.491,-.341,.223)],.091,.058)
        boss(m,PLATE,(0,.018,.422),(.146,.135,.117),8)
        boss(m,GOLD,(0,.476,.278),(.096,.143,.087),7)
        curl(m,RED,[(0,-.391,.372),(0,-.639,.438),(0,-.821,.371)],.143,.041,7)


def knocker(m, x, y):
    with m.place((x,y,1.42)):
        boss(m,IRON,(0,.218,-.081),(.276,.21,.146))
        for k in range(16):
            a,b=tau*k/16,tau*(k+1)/16
            m.branch(BRONZE,(.251*cos(a),.249*sin(a),.169),
                     (.251*cos(b),.249*sin(b),.169),.046,sides=6)
        m.branch(GOLD,(0,.25,.044),(0,.25,.228),.107,.064,7,caps=True)


def arch_band(m, x, y, z, width, height, breadth, paint, *, count=14, moulding=.045):
    """A raised masonry ribbon. The inner rim follows a shallow cusp."""
    def section(j):
        a = pi*j/count
        u, v = cos(a), sin(a)
        h = height*(v*.871+.129*(1-abs(u)))
        low = (x+(width-breadth)*u, y+h-breadth*v, z)
        high = (x+width*u, y+h, z)
        return low, high
    for j in range(count):
        a, b = section(j)
        c, d = section(j+1)
        m.face(paint, (a, b, d, c), [(j/2, 1), (j/2, 0), ((j+1)/2, 0), ((j+1)/2, 1)])
        if moulding:
            behind = (0, 0, -moulding)
            m.face(tint(paint, .69), (a, c, add(c, behind), add(a, behind)))
            m.face(paint, (b, add(b, behind), add(d, behind), d))


def sconce(m, x, y, z, scale):
    with m.place((x, y, z), scale=scale):
        m.profile(PLATE, 0, 0, [(-.51, .111), (-.24, .091), (-.107, .366), (0, .416)], 8)
        m.profile(GOLD, 0, 0, [(-.128, .378), (-.068, .427), (.013, .396)], 8)
        m.profile(LAMP, 0, 0, [(-.035, .333), (.271, .233), (.801, .021)], 7)
        for j in range(3):
            a = j*tau/3
            toe = (.206*cos(a), 0, .206*sin(a))
            m.branch(LIGHT, toe, add(toe, (.147*cos(a), .492+.111*sin(1.31*a), .091*sin(a))),
                     .134, .009, 5)


def gate():
    """An ironwood double gate set back behind two gilded masonry reveals."""
    m = Part()
    # There is a fully modelled reverse, seen from the terrace.
    m.box(SLATE, (0, 3.203, -.267), (6.772, 6.664, 2.351), lower=.53)
    m.box(DARK, (0, 3.294, 1.031), (5.921, 6.678, .422))
    for side in (-1, 1):
        # Planks and bosses keep a single narrow, dark seam down the centre.
        for j in range(6):
            x = side*(.255+.481*j)
            m.box(tint(WOOD, .817+.152*cos(1.62*j+side)), (x, 3.248, 1.292),
                  (.466, 6.526, .139), bevel=.022)
            if j in (0, 5):
                m.box(PLATE, (x, 3.222, 1.377), (.228, 6.533, .108), bevel=.023)
            for k in range(5):
                y = .754+1.198*k
                if k in (1,2) and j in (2, 3):
                    continue
                z = 1.43 if j in (0, 5) else 1.361
                m.branch(BRONZE, (x, y, z-.019), (x, y, z+.065), .117, .112, 6)
                m.branch(GOLD, (x, y, z+.061), (x, y, z+.22), .108, .008, 6)
        for y in (.199, 1.369, 2.552, 3.757, 4.946, 6.163):
            m.box(PLATE, (side*1.47, y, 1.419), (2.873, .174, .091))
            m.box(GOLD, (side*1.47, y+.062, 1.471), (2.891, .036, .036))
        flower(m, (side*1.451, 3.172, 1.482), .572, 12, True)
        knocker(m,side*1.451,1.901)
        # Curved ribs on the face return to a black stone throat.
        for row in range(3):
            z = 1.481-1.312*row
            m.profile(AGATE, side*3.342, z,
                      [(-.064, .563), (.586, .581), (.921, .413), (5.923, .29),
                       (6.373, .509), (6.71, .511)], 10, flutes=.073)
            for y, r in [(.73,.517), (.982,.452), (5.785,.346), (6.18,.484)]:
                m.profile(BRONZE, side*3.342, z, [(y-.081,r), (y,r+.053), (y+.083,r)], 9)
        # Long streamers frame the door without crossing the entry line.
        for k in range(6):
            a = k/6-.5
            b = (k+1)/6-.5
            def edge(t):
                return (3.341*side+t*.568, 2.31+.548*abs(t), 2.149+.061*cos(17*t))
            def head(t):
                return (3.341*side+t*.568, 5.893, 2.001+.041*cos(17*t))
            m.face(BLOOD, (edge(a), edge(b), head(b), head(a)),
                   ((a+.5,1),(b+.5,1),(b+.5,0),(a+.5,0)), shade=(.817,.89,1.,.912))
        m.branch(BRONZE,(side*3.341-.45,5.92,2.047),(side*3.341+.45,5.92,2.047),.054,sides=6)
    m.box(RED, (0, 7.736, 0), (8.784, 2.491, 4.688), bevel=.219)
    for y, width, depth, rise, paint in [
            (6.537, 9.10, 4.813, .177, BRONZE), (6.671, 9.13, 4.908, .116, FRIEZE),
            (8.416, 8.923, 4.751, .209, FRIEZE), (8.639, 9.105, 5.004, .137, GOLD),
            (8.762, 9.121, 5.013, .128, PLATE), (8.91, 8.8, 4.7, .18, BASALT)]:
        m.box(paint, (0, y, 0), (width, rise, depth), repeat=21 if paint==FRIEZE else None)
    for yaw in (0, pi):
        with m.place(yaw=yaw):
            arch_band(m, 0, 6.758, 2.439, 3.739, 1.697, .352, FRIEZE)
            arch_band(m, 0, 6.758, 2.491, 3.457, 1.411, .076, GOLD)
            arch_band(m, 0, 6.758, 2.487, 3.79, 1.754, .088, BRONZE)
            for i in range(-5,6):
                x = 3.549*sin(.287*i)
                y = 6.758+1.473*cos(.287*i)
                if i:
                    m.branch(GOLD,(x,y,2.437),(x,y,2.628),.105,.024,6)
                elif yaw==0:
                    guardian(m,(x,y-.182,2.486),.677)
                else:
                    flower(m,(x,y,2.54),.317,10,True)
            for side in (-1,1):
                flower(m, (side*3.828,7.744,2.442), .429, 9, True)
                for i in range(3):
                    x = side*(1.173+.632*i)
                    with m.place((x, 6.927, 2.374)):
                        slit(m, 0, 0, .266, .626 if i<2 else .484, i!=1)
    return m


def wall():
    """One 6 m curtain. Mouldings align when the section is repeated."""
    m = Part()
    m.box(BASALT,(0,3.514,0),(6.,7.4,3.128),lower=.551,upper=.927)
    for y, d, h, paint in [(.152,4.55,.408,SLATE),(.398,4.082,.216,AGATE),
                           (.637,3.733,.27,SLATE),(.853,3.391,.159,BRONZE),
                           (5.921,3.376,.24,SLATE),(6.188,3.452,.298,FRIEZE),
                           (7.069,3.527,.233,AGATE),(7.253,3.71,.169,BRONZE),
                           (7.352,3.676,.076,GOLD)]:
        m.box(paint,(0,y,0),(6.,h,d),repeat=14 if paint==FRIEZE else None)
    for side in (0,pi):
        with m.place(yaw=side):
            # The recessed windows have sloping stone heads and deep sills.
            for x in ((-1.79,1.79) if side==0 else (-1.79,0,1.79)):
                with m.place((x, 3.411, 1.57)):
                    slit(m,0,0,.299,1.617,False)
                    arch_band(m,0,1.317,.092,.451,.617,.086,AGATE,count=6,moulding=.098)
                    for flank in (-1,1):
                        m.box(AGATE,(.395*flank,.608,.051),(.123,1.421,.137))
            for j in range(6):
                x = j-2.5
                m.box(AGATE,(x,6.688,1.658),(.331,.742,.473))
                m.branch(BRONZE,(x,6.167,1.812),(x,6.388,1.812),.059,.143,5)
            for j in range(4):
                x = 1.5*(j-1.5)
                m.box(BASALT,(x,7.761,1.186),(.837,.939,.963),bevel=.081)
                m.box(AGATE,(x,8.276,1.186),(.914,.148,1.019))
                m.profile(RED,x,1.186,[(8.329,.584),(8.513,.378),(8.796,.072)],4,phase=pi/4)
    m.profile(BASALT, 0, 1.571, [(-.117,1.096),(.61,.921),(1.408,.633),(5.93,.459),(6.337,.731)],8)
    m.profile(BRONZE,0,1.571,[(5.76,.511),(5.861,.639),(6.019,.623)],8)
    flower(m,(0,2.158,2.167),.472,8,True)
    # Imitate scree around the lower water table without lifting the road.
    rng = Random(1507)
    for _ in range(11):
        x, z = rng.uniform(-2.77,2.77),rng.uniform(2.25,2.762)
        r = rng.uniform(.048,.158)
        m.profile(tint(AGATE,rng.uniform(.67,1.16)),x,z,
                  [(-.084,1.36*r),(.65*r,r),(r,.073*r)],5,phase=x)
        if r<.11:
            for blade in range(6):
                a=blade*2.41
                base=(x+.151*cos(a),-.047,z+.102*sin(a))
                tip=add(base,(.11*cos(a),rng.uniform(.138,.352),.148*sin(a)))
                m.face(GRASS,(base,add(base,(.041,0,.037)),tip),shade=(.43,.53,1.))
    return m


def turret():
    """The archers stand at y=8.301 on the two nearest tower platforms."""
    m=Part()
    m.profile(SLATE,0,0,[(-.184,2.211),(.613,2.214),(.866,2.092),(6.514,1.837),
                         (7.843,1.921),(8.197,1.981)],16)
    for y, r, paint in [(.19,2.283,BASALT),(.705,2.188,BRONZE),(1.052,2.123,AGATE),
                         (6.22,2.076,AGATE),(6.571,2.116,FRIEZE),(7.854,2.157,BRONZE)]:
        m.profile(paint,0,0,[(y-.111,r-.053),(y,r+.047),(y+.112,r)],16,repeat=24)
    m.profile(AGATE,0,0,[(8.028,2.104),(8.301,2.124)],16,caps=True)
    for k in range(12):
        with m.place(yaw=k*pi/6):
            m.branch(PLATE,(0,6.686,1.866),(0,7.933,1.964),.131,.087,6)
            if k%3:
                with m.place((0,3.126,1.973)):
                    slit(m,0,0,.281,1.681,k%2==0)
            elif k==0:
                guardian(m,(0,4.105,1.941),.86)
            else:
                flower(m,(0,3.951,1.976),.71,10,True)
    for x in (-1,1):
        for z in (-1,1):
            m.profile(BRONZE,x,z,[(8.286,.176),(8.576,.178),(8.768,.13),
                                  (10.023,.11),(10.272,.219),(10.379,.229)],7)
    m.box(DARK,(0,10.399,0),(3.678,.219,3.678))
    eaves(m,10.492,2.067,1.393,ROOF)
    m.profile(PLATE,0,0,[(11.746,1.572),(12.047,.572),(12.457,.361)],8)
    urn(m,0,12.362,0,1.461)
    # Keep the crew's spot at the centre clear. The night lamp hangs behind.
    sconce(m,0,9.074,-1.097,.671)
    m.branch(BRONZE,(0,8.302,-1.097),(0,8.754,-1.097),.147,.071,6)
    return m


def watch():
    """One of the taller lantern turrets of the second ring of fortifications."""
    m=Part()
    m.profile(BASALT,0,0,[(-.286,3.474),(1.15,3.324),(10.861,2.676)],12)
    for y,r in [(1.,3.364),(5.281,3.167),(9.719,2.854)]:
        m.profile(AGATE,0,0,[(y-.28,r),(y-.017,r+.116),(y+.24,r+.074)],12)
    for k in range(12):
        with m.place(yaw=(k+.5)*pi/6):
            for j, (y, z) in enumerate([(2.13,3.316),(6.553,3.01)]):
                with m.place((0,y,z)):
                    slit(m,0,0,.487,1.857,(3*k+j)%7<3)
            m.branch(BRONZE,(0,1.151,3.232),(0,10.842,2.639),.118,.074,5)
    m.profile(PLATE,0,0,[(10.617,2.798),(10.911,3.498),(11.078,3.552)],12,caps=True)
    m.profile(GOLD,0,0,[(11.011,3.591),(11.171,3.594),(11.279,3.25)],12)
    for side in range(4):
        with m.place(yaw=side*pi/2):
            for x in (-1.736,0):
                m.branch(BRONZE,(x,11.08,1.736),(x,13.749,1.736),.194,.103,6)
    m.box(DARK,(0,13.766,0),(4.74,.288,4.74))
    sconce(m,0,11.821,0,1.611)
    eaves(m,13.89,3.132,1.941,ROOF,False)
    m.box(RED,(0,16.177,0),(3.438,1.128,3.438))
    eaves(m,16.647,2.324,1.722,INDIGO,False)
    m.box(BRONZE,(0,18.457,0),(2.466,.438,2.466))
    m.profile(ROOF,0,0,[(18.619,1.683),(19.587,.861),(19.912,.321)],8)
    urn(m,0,19.783,0,1.934,True)
    return m


def gallery():
    """A raised, roofed gallery between the towers of the inner ward."""
    m=Part()
    m.box(RED,(0,3.159,0),(12.,6.837,4.14),lower=.317)
    m.box(SLATE,(0,6.551,0),(12.,.571,4.611))
    m.box(FRIEZE,(0,6.896,0),(12.,.229,4.832),repeat=21)
    m.box(DARK,(0,8.112,0),(12.,2.27,2.984))
    for side in (0,pi):
        with m.place(yaw=side):
            for j in range(6):
                x=j*2-5.
                with m.place((x,7.266,1.537)):
                    slit(m,0,0,.65,1.674,j%3!=1)
                m.branch(AGATE,(x-1.,6.962,2.215),(x-1.,9.368,2.215),.161,.127,6)
                m.branch(GOLD,(x-1.,8.939,2.215),(x-1.,9.266,2.215),.13,.269,5)
                if j%2:
                    with m.place((x,3.127,2.076)):
                        slit(m,0,0,.364,2.057,False)
            m.face(ROOF,[(-6.,9.279,2.861),(6.,9.279,2.861),
                         (6.,10.884,0),(-6.,10.884,0)],shade=(.837,.817,1.,1.))
            m.face(RED,[(6.,9.238,2.861),(6.,9.238,-2.861),(6.,10.884,0)])
            for x in (-5.,-3.,-1.,1.,3.,5.):
                m.branch(BRONZE,(x,9.296,2.851),(x,10.87,0),.058,.062,5)
    m.box(BRONZE,(0,9.216,0),(12.,.244,5.801))
    m.box(GOLD,(0,10.911,0),(12.,.132,.296))
    return m


def parts():
    return {"SiegeGate":gate(), "SiegeCurtain":wall(), "SiegeTurret":turret(),
            "SiegeWatch":watch(), "SiegeGallery":gallery(), "SiegeGateShade":gate_shade()}


CANVAS = ('deb173', 11)
HEM = ('86302b', 12)
CORD = ('c5a482', 3)
LACQUER = ('822521', 5)
RUG = ('872424', 11)
HIDE = ('c38c60', 3)
CLAY = ('ad6c51', 14)
COILED = ('b8864d', 14)
FLAME = ('ffdf8b', 7)


def rectangle(m, x, y, z, rx, rz, opacity, feather=.65):
    """Soft ground contact for a rectangular wall or tent footprint."""
    def corners(w, d):
        return [(x-w,y,z-d), (x+w,y,z-d), (x+w,y,z+d), (x-w,y,z+d)]
    inside=corners(rx,rz)
    outside=corners(rx+feather,rz+feather)
    paint=(opacity,.0,.0,1.)
    m.face(paint,inside)
    for i in range(4):
        j=(i+1)%4
        m.face(paint,(inside[i],inside[j],outside[j],outside[i]),shade=(1.,1.,0.,0.))


def gate_shade():
    m=Part()
    rectangle(m,0,0,0,38.534,1.56,.411,1.14)
    rectangle(m,0,0,.11,4.331,2.24,.307,.941)
    for side in (-1,1):
        for x in (5.91,17.91,29.91):
            contact(m,(side*x,0,1.61),(3.54,2.818),.578,count=12,solid=.741)
    return m


def camp_shade():
    m=Part()
    rectangle(m,0,0,0,2.346,2.191,.481,.462)
    rectangle(m,0,1.48,0,2.236,2.044,.257,.614)
    for side in (-1,1):
        contact(m,(2.73*side,0,2.918),(.22,.213),.451,count=6)
        trunk(m,(2.73*side,.074,2.918),(2.272*side,1.568,2.078),.031,.184)
    return m


def small_shade():
    m=Part()
    contact(m,(0,0,0),(.691,.641),.489,count=10,solid=.436)
    contact(m,(0,.48,0),(.533,.521),.311,count=9,solid=.348)
    return m


def cloth(m, paint, across, along, shape, *, shade=(.85,1.,1.,.85)):
    """Linen panels follow the ropes. Keep UVs continuous across each sheet."""
    # Smooth the cloth across neighbouring cells while keeping sharp seams.
    def sample(i,j):
        u,v=i/across,j/along
        du=sub(shape(min(1,u+.5/across),v),shape(max(0,u-.5/across),v))
        dv=sub(shape(u,min(1,v+.5/along)),shape(u,max(0,v-.5/along)))
        tone=((1-u)*shade[0]+u*shade[1])*(1-v)+((1-u)*shade[3]+u*shade[2])*v
        return shape(u,v),(u,v),unit(cross(du,dv)),tone
    prev=[sample(i,0) for i in range(across+1)]
    for j in range(1,along+1):
        row=[sample(i,j) for i in range(across+1)]
        for i in range(across):
            m.face(paint,*zip(prev[i],prev[i+1],row[i+1],row[i]))
        prev=row


def hem(m, width, y, z, count):
    for k in range(count):
        x=width*(k/count-.5)
        d=width/count
        a,b=(x,y,z),(x+d,y,z)
        c,d1=(x+.5*d,y-.229,z+.061),(x,y-.157,z+.043)
        d2=(x+d,y-.157,z+.043)
        m.face(HEM,(d1,d2,b,a),[(0,1),(1,1),(1,0),(0,0)],shade=(.716,.803,1.,1.))
        m.face(HEM,(d1,c,d2),[(0,1),(.5,0),(1,1)])
        m.face(GOLD,(add(d1,(0,.052,.011)),add(d2,(0,.052,.011)),add(d2,(0,.079,.011)),add(d1,(0,.079,.011))))


def awning():
    m=Part()
    for edge in (-1,1):
        m.branch(WOOD,(0,-.067,2.063*edge),(0,2.971,2.063*edge),.071,.062,6)
        urn(m,0,2.931,2.063*edge,.539,True)
    m.branch(WOOD,(0,2.817,-2.32),(0,2.817,2.32),.066,.066,6)
    for side in (-1,1):
        # Along the ridge the fabric sags between the two high posts.
        # Across it the linen is taut only at the tied outer corners.
        def roof(u,v):
            sag=sin(pi*v)**2
            warp=.031*sin(9*pi*v)*sin(pi*u)
            return (side*2.34*u,2.898-1.347*u-.169*sag*(1.-u)+warp,-2.194+4.388*v)
        cloth(m,CANVAS,4,12,roof)
        for stripe in (0,.49,.97):
            def seam(u,v):
                return add(roof(u,stripe+.03*v),(0,.021,.0))
            cloth(m,HEM,4,1,seam)
        def side_sheet(u,v):
            folds=(.041*sin(11*pi*u)+.027*sin(17*pi*u+v)) * sin(pi*v)
            return (side*(2.293+folds),1.532-1.55*v,-2.128+4.256*u)
        cloth(m,CANVAS,14,4,side_sheet,shade=(.877,.964,.721,.632))
        with m.place(yaw=side*pi/2):
            hem(m,4.378,1.565,2.343,10)
        for end in (-1,1):
            post=(2.272*side,1.568,2.078*end)
            m.branch(WOOD,(2.272*side,-.046,2.078*end),post,.067,.051,6)
            m.branch(GOLD,post,add(post,(0,.197,0)),.099,.043,7)
            m.branch(WOOD,post,(0,2.817,2.063*end),.051,.043,6)
            if end>0:
                peg=(2.73*side,.074,2.918)
                m.branch(CORD,post,peg,.017,.017,4)
                m.branch(WOOD,add(peg,(-.056*side,-.17,.041)),add(peg,(.093*side,.214,-.047)),
                         .057,.047,5)
                m.branch(BRONZE,peg,add(peg,(.012*side,.052,0)),.066,.058,5)
        # Fold the curtain back around a short cord at the open side.
        def flap(u,v):
            y=(2.851-u*1.329)*(1.-v)
            x=u*2.309+(.663+.925*sin(v*pi))*(1.-u)*v**.357
            z=2.133+.062*sin(13*pi*u+1.3*v)+.106*v*(1.-v)
            return (side*x,y,z)
        cloth(m,CANVAS,13,8,flap)
        def edging(u,v):
            return add(flap(u*.061,v),(0,0,.014))
        cloth(m,HEM,1,8,edging)
        m.branch(CORD,(side*1.32,.962,2.221),(side*2.334,.831,2.183),.046,.042,5)
        m.branch(CORD,(side*1.622,.897,2.231),(side*1.513,.417,2.33),.018,.025,5)
        m.profile(GOLD,side*1.513,2.33,[(.259,.066),(.393,.037),(.45,.044)],6)
        # The back panel is in shade except for light leaking around the poles.
        m.face(tint(CANVAS,.609),[(0,-.043,-2.111),(2.29*side,-.043,-2.111),
                                 (2.29*side,1.503,-2.111),(0,2.849,-2.111)],
               [(0,1),(1,1),(1,.476),(0,0)])
    # Spatially separate frame, rug, sleeping roll and a low chest.
    m.box(RUG,(0,.019,.273),(2.214,.039,3.414),repeat=1)
    m.box(WOOD,(1.421,.263,-1.344),(1.133,.531,.674),bevel=.04)
    m.box(PLATE,(1.421,.531,-1.344),(1.189,.075,.706))
    for x in (1.091,1.753):
        m.box(BRONZE,(x,.285,-.996),(.108,.526,.033))
    m.branch(HIDE,(-1.618,.183,-1.498),(-.052,.183,-1.498),.182,sides=9,caps=True)
    for x in (-1.393,-.341):
        m.branch(CORD,(x,.183,-1.498),(x+.089,.183,-1.498),.194,sides=9)
    flower(m,(0,2.89,2.325),.264,8,True)
    return m


def arms():
    """A banded rack of individually angled, iron-tipped spears."""
    m=Part()
    m.profile(WOOD,0,0,[(-.061,.365),(.084,.381),(.45,.351),(.528,.361)],12,repeat=5)
    m.profile(SHADE,0,0,[(.507,.348),(.529,.321)],12,caps=True)
    for y in (.082,.423):
        m.profile(BRONZE,0,0,[(y,.377),(y+.049,.371)],12)
    for j in range(7):
        a=j*2.411
        r=.16+.081*cos(j*4.51)
        base=(r*cos(a),.474,r*sin(a))
        tip=((r+.168)*cos(a),1.896+.261*sin(j*1.798),(r+.168)*sin(a))
        m.branch(WOOD,base,tip,.023,.021,5)
        m.branch(LACQUER,add(tip,(0,-.137,0)),tip,.029,.031,6)
        m.branch(BRONZE,tip,add(tip,(0,.046,0)),.041,.042,6)
        with m.place(add(tip,(0,.031,0)),yaw=a):
            for side in (-1,1):
                p=(side*.078,.114,0)
                for edge in (-1,1):
                    q=(0,.097,.027*edge)
                    m.face(PATINA if side==edge else GOLD,[(0,0,0),p,(0,.371,0),q])
    return m


def light_stand():
    m=Part()
    m.profile(SLATE,0,0,[(-.056,.381),(.081,.34),(.179,.31),(.214,.28)],9)
    m.profile(PLATE,0,0,[(.196,.214),(.337,.148),(.461,.073),(.872,.071),(.966,.128)],9)
    # Sculpt separate wicks. Weight lateral movement by the height above
    # the oil bowl, so a gust never unseats the base of a flame.
    m.profile(PLATE,0,0,[(.847,.087),(1.091,.141),(1.163,.315),(1.223,.342)],12,caps=True)
    m.profile(GOLD,0,0,[(1.144,.311),(1.199,.367),(1.234,.347)],12)
    for j in range(5):
        a=j*tau/5
        with m.place((.159*cos(a),1.219,.159*sin(a)),yaw=a,scale=.712+.177*sin(a)):
            m.profile(FLAME,0,0,[(0,.084),(.084,.112),(.213,.073),(.431,.008)],6)
    m.profile(FLAME,0,0,[(1.217,.083),(1.327,.134),(1.445,.138),(1.603,.076),(1.845,.007)],7)
    for y in (.314,.807,.945):
        m.profile(GOLD,0,0,[(y,.171),(y+.055,.149)],8)
    return m


def quartermaster():
    """Water jars, tightly tied reed bundles and a bronze-faced shield."""
    m=Part()
    rng=Random(495)
    for j in range(3):
        with m.place((-.756+j*.726,0,.221*j-.161),scale=.79+.212*sin(2.01*j)):
            m.profile(CLAY,0,0,[(-.044,.21),(.179,.39),(.414,.401),(.553,.364),
                                 (.719,.173),(.77,.131),(.821,.163)],12)
            m.profile(PLATE,0,0,[(.789,.159),(.82,.183),(.863,.161)],10)
            m.profile(SHADE,0,0,[(.803,.119),(.821,.127)],10,caps=True)
            for y in (.36,.461):
                m.profile(COILED,0,0,[(y,.41),(y+.041,.406)],12)
    for y in (.128,.349):
        for index in range(4 if y<.3 else 3):
            z=-.832+.236*index+(.0 if y<.3 else .119)
            m.branch(HIDE,(-1.147,y,z),(.841+rng.uniform(-.08,.14),y,z),.135,.117,6,caps=True)
    for x in (-.751,.453):
        for j in range(10):
            a,b=j*tau/10,(j+1)*tau/10
            m.branch(CORD,(x,.201+.31*sin(a),-.48+.59*cos(a)),
                     (x,.201+.31*sin(b),-.48+.59*cos(b)),.026,sides=4)
    with m.place((1.172,.668,.551),yaw=.417):
        m.branch(IRON,(0,0,-.049),(0,0,.012),.687,.634,16,caps=True)
        m.branch(BRONZE,(0,0,.01),(0,0,.028),.647,.624,16)
        m.branch(LACQUER,(0,0,.02),(0,0,.065),.592,.517,16,caps=True)
        flower(m,(0,0,.086),.317,8,True)
        for k in range(12):
            a=k*tau/12
            m.branch(GOLD,(.454*cos(a),.454*sin(a),.063),(.454*cos(a),.454*sin(a),.121),.046,.026,5)
    return m


def camp():
    return {"SiegePavilion":awning(), "SiegeArms":arms(), "SiegeLamp":light_stand(),
            "SiegeStores":quartermaster(), "SiegeCampShade":camp_shade(),
            "SiegeSpotShade":small_shade()}
