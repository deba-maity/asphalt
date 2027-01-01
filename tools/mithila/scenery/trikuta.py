"""The seaward face of Trikuta.

The three points of gold and flowering walk visible to Sampati belong to
the same rising hill as the harbour watch and the trees over the wall.
All geometry is local to the moving island. The gate faces -Z, unlike the
inland siege. Leave a clear 6 m approach at the waterline for Nala's steps.
"""
from math import cos, sin, pi, tau
from random import Random

from citadel import eaves, slit
from fortress import (AGATE, BASALT, BLOOD, INDIGO, PATINA, PLATE,
                      RED, ROOF, SLATE, arch_band, sconce)
from mesh import Part, add, mul, sub, tint
from palace import BRONZE, DARK, FRIEZE, GOLD, WOOD, urn
from skerries import (BARK, FOLIAGE, GRANITE, LAVA, LITTER, SHALE, bush, footing,
                      outcrop, palm, sprig, vine)

RIVER = ('41505b', 0)
PEAK = ('736061', 0)
EVERGREEN = ('375338', 8)
FLOWERS = ('ffb64f', 12)
EMBER = ('e04e46', 12)


def blossom(m, point, radius, phase, hue):
    """One trumpet among a spray of flower buds. Face the outer air."""
    with m.place(point,-m.yaw+.396*sin(phase),radius):
        for j in range(7):
            a,b = phase+j*tau/7,phase+(j+1)*tau/7
            ring = [(sin(t),cos(t),-.54-.176*sin(3.171*t)) for t in (a,b)]
            m.face(hue,[(0,0,0),ring[0],ring[1]],shade=(.46,1.12,1.09))


def flowers(m, at, size, phase, hue):
    for i in range(3):
        x,y = .119*size*sin(phase+i*2.399),.106*size*cos(phase+i*2.399)
        blossom(m,add(at,(x,y,.043*sin(i)*size)),size*(.123-.018*i),phase+i,hue)


def canopy(m, p, size, phase, hue, flowering=False):
    for i in range(10):
        a = i*2.4+phase
        length = size*(.974+.113*cos(i*2.64))
        ray = sin(a), 0., cos(a)
        fall = .247*sin(i*2.93+phase)
        end = add(p, mul(add(ray, (0., .327+fall, 0.)), length))
        span = mul((.686*cos(a), .331*sin(i*1.79), -.686*sin(a)), size)
        tinting = hue if i%4 else FOLIAGE[(i//2)%4]
        sprig(m, sub(p, (0., .416*size, 0.)), end, span, tinting, i%2)
        if flowering and i%3:
            flowers(m, add(end, mul(ray, -size*.073)),size,a,FLOWERS if i%3==2 else EMBER)


def rain_tree(m, base, size, phase, *, flowers=False):
    """Tapered roots and limbs, with a bent crown above the parapet."""
    with m.place(base, phase, size):
        elbow = (.177, 1.17, .137)
        fork = (.489, 1.781, .427)
        m.branch(BARK, (0., -.38, 0.), elbow, .231, .147, 6)
        m.branch(BARK, elbow, fork, .157, .124, 6)
        for j in range(5):
            a = j*2.4
            m.branch(BARK, (0., .386, .02), (.489*sin(a), -.103, .461*cos(a)), .127, .047, 5)
        for j in range(5):
            a = j*2.4+phase
            origin = fork if j%2==0 else elbow
            reach = (sin(a), 0, cos(a))
            q = add(origin, add(mul(reach, .683), (0., .42+.113*cos(a), 0.)))
            tip = add(q, add(mul(reach, .688), (0., .551+.197*sin(3.17*a), 0.)))
            m.branch(BARK, origin, q, .118, .074, 5)
            m.branch(BARK, q, tip, .077, .041, 5)
            canopy(m, tip, 1.031+.163*cos(j*2.317), a, FOLIAGE[j%4], flowers)
        cap = add(fork, (.327, 1.689, .31))
        m.branch(BARK, fork, cap, .113, .049, 5)
        canopy(m, cap, 1.289, phase, FOLIAGE[1], flowers)


def reef():
    """Wave-cut footing of the central portal, outside the bridge lane."""
    m = Part()
    rng = Random(8302)
    # The sill and the final gate step meet at z=40.76.
    m.box(SHALE, (0, -.131, 43.146), (8.621, 2.197, 4.367), bevel=.431)
    for side in (-1, 1):
        for j in range(5):
            x = side*(5.918+1.351*j)
            z = 41.118+.519*sin(j*1.57)
            h = 2.671+.461*sin(j*1.737+side)
            outcrop(m, rng, (x, z), (1.884, 3.47), h, SHALE, GRANITE, 7, shelf=True)
        for j in range(8):
            x = side*(4.687+1.117*j)
            z = 36.771+1.093*cos(j*2.149+side)
            h = 1.722+.671*sin(j*1.591+side)
            outcrop(m, rng, (x, z), (.983, 1.738), h, LAVA,
                    LITTER if j%2==0 else GRANITE, 6)
            if j%2:
                bush(m, (x, z), (.634, .473, 1.09), FOLIAGE[j%4])
            for n in range(3):
                radius = rng.uniform(.272, .643)
                outcrop(m, rng, (x-.43+n*.392, z-1.581-.319*cos(j+n)),
                        (radius, .91*radius), rng.uniform(.231, 1.261), GRANITE, SHALE, 5)
    return m


def headland(side):
    m = Part()
    rng = Random(8302+side)
    for j in range(7):
        x = side*(13.211+3.701*j)
        z = 41.15+.66*cos(j*2.47)
        h = 2.681+.543*cos(j*1.17)+.451*sin(j*3.31+side)+.733*max(0, j-3)
        outcrop(m, rng, (x, z), (3.407, 3.38), h, SHALE, LITTER, 8, shelf=True)
        for k in range(-1, 2):
            q = x+k*1.168, z-3.881+rng.uniform(-.734, .733)
            top = h*(.599+.192*cos(5.474*j+side+k))
            outcrop(m, rng, q, (1.341, 1.639), top, GRANITE if k else LAVA,
                    LITTER if k==0 else SHALE, 6)
            if k==0 or (j+k)%3==0:
                bush(m, q, (1.109, .56, .878), FOLIAGE[(j+k)%4])
            if k==0 and j in (3, 6):
                palm(m, q, 1.017+.167*side, side*1.241)
                palm(m, (q[0]-.662, q[1]-.083), .816, -side*.82)
            elif j%2==1 and k==1:
                rain_tree(m, footing(m, q), 1.093, j*1.703)
            if k:
                r = rng.uniform(.561, 1.426)
                outcrop(m, rng, (q[0], q[1]-1.996), (r, r*1.074), rng.uniform(.489, 1.619),
                        LAVA, GRANITE, 5)
    return m


def stacks():
    """A cleft in the rock near the entrance to the channel."""
    m = Part()
    rng = Random(902)
    outcrop(m, rng, (0, 0), (5.094, 3.997), .817, SHALE, GRANITE, 14)
    for j in range(14):
        a = j*tau/14
        x, z = 3.728*sin(a), 3.265*cos(a)
        h = 1.376+.74*cos(a*1.72)+.263*cos(a*5.61)
        outcrop(m, rng, (x, z), (1.706, 1.601), h, GRANITE, SHALE, 6)
    for j in range(7):
        x, z = 2.991*cos(j*2.4), 1.93*sin(j*2.4)
        h = 2.821+.983*cos(j*3.141)
        outcrop(m, rng, (x, z), (1.122, .924), h, GRANITE, LITTER, 6)
        bush(m, (x, z), (.849, .631, .846), FOLIAGE[j%4])
    for j, (x, z, h, r) in enumerate([(-1., .3, 5.69, 1.854), (1.42, -1.07, 3.721, 1.218)]):
        outcrop(m, rng, (x, z), (r, r*.818), h, LAVA, LITTER, 8, shelf=True)
        palm(m, (x, z), .873+j*.183, .831+3.407*j)
        rain_tree(m, footing(m, (x-.39, z-.23)), .617, .59*j)
        if j==0:
            vine(m, (x+.051, z+.864), 1.626, 2.21)
    return m


# Fluted outcrop behind the tiers of the town. Keep the back edge of the
# ridge inside the sky, including the first, most distant flight frame.
PEAKS = ((-17.72, 20.48, 1.13), (-3.48, 23.83, .826), (15.39, 21.67, .926))


def ridge(x):
    h = max(y-abs(x-c)**1.091*fall for c,y,fall in PEAKS)
    flute = .576*sin(x*2.27)+.418*sin(x*4.683)-.263*cos(x*7.657)
    return max(3.917, h+flute+1.403*sin(x*.618))


def brow(x):
    return 56.835-.0043*x*x


def step(x, t):
    # Five ledges, with the deep cuts following the same dip as the flank.
    crack = .828*sin(x*2.16-t*.938)+.296*cos(x*5.317+t*3.846)
    z = brow(x)-3.716*(1.-t)**1.618-.591*crack
    z -= (1.-t)*1.337*sin(x*.774)
    h = ridge(x)
    y = -1.67+(h+1.67)*t
    y += sin(pi*t)*(.931*cos(x*2.56+3.9*t)+.383*sin(x*4.63))
    return x+.423*sin(t*4.83+x*.813), y, z


def mountain():
    m = Part()
    rng = Random(61532)
    low, high = -36., 36.
    count = 158
    last = []
    for j in range(count+1):
        x = low+(high-low)*j/count
        column = []
        crest = step(x, 1.)
        for k in range(15):
            shift = (0, -.334*((k%3)==1), -.355*((k%3)==2))
            column.append(add(step(x, k/14), shift))
        column.append(add(crest, (.0, -.183, .622)))
        column.append((crest[0], -1.671, brow(x)+1.271))
        if last:
            for k, (u,v) in enumerate(zip(column,column[1:])):
                moss = k==14 or (k%3==1 and rng.random()>.34)
                colour = LITTER if moss else PEAK if k>8 else RIVER
                pigment = tint(colour, .854+.17*sin(x*1.348+k*.681)+rng.random()*.207)
                m.face(pigment, (last[k], last[k+1], v, u), shade=(.87,1.,.941,.867))
        last = column
    # Woodland bands rooted in the saddle of each peak.
    for j in range(42):
        x = -32.11+1.537*j+rng.uniform(-.417,.417)
        t = [.57, .79, .96][j%3]
        root = add(step(x, t), (0., -.071, -.19))
        hue = EVERGREEN if j%2 else FOLIAGE[j%4]
        canopy(m, root, .962+rng.random()*.551, j*1.037, hue)
    return m


def arcade(m, width, height, depth, seed):
    """Masonry consoles tie the lower galleries to the exposed rock."""
    for side in (-1.,1.):
        x = side*width*.413
        stone = RED if seed%2 else BASALT
        m.box(stone,(x,-.464*height,depth*.457),
              (.347,height,.359),bevel=.039)
        m.box(PLATE,(x,-.769,depth*.457),(.49,.181,.536))
        m.box(AGATE,(x,-.497,depth*.457),(.56,.324,.643))
        m.branch(BRONZE,(x,-.972,depth*.457+.191),
                 (x,-.171,depth*.457+.836),.113,.083,5)
    arch_band(m,.0,-1.173,depth*.457+.139,width*.422,.787,.113,
              BRONZE,count=9,moulding=.123)


def terrace(m, center, width, height, depth, n, seed, ground=False):
    """A lit gallery tucked into a rock shelf."""
    paint = (BASALT, RED, SLATE, AGATE)[seed%4]
    with m.place(center, pi):
        # Each lowest balcony bears on a coursed arch. Its two piers carry
        # on down into the mountainside, even where the ridge falls away.
        if ground:
            rise = center[1]-2.716
            m.box(SLATE, (.0,-.5*rise-1.193,.0), (width*.932,rise,depth*.817),
                  bevel=.159, lower=.264, upper=.726)
            with m.place((.0,-height*.826,.0)):
                arcade(m,width,rise,depth,seed)
        m.box(tint(paint,1.111), (0, -.327*height, 0), (width, 1.346*height, depth),
              bevel=.093, lower=.413)
        m.box(FRIEZE, (0,-height*.821,0), (width+.238,.241,depth+.156), repeat=7)
        m.box(DARK,(0,-height*.933,.0),(width+.411,.117,depth+.32))
        for j in range(n):
            x = width*((j+.5)/n-.5)
            with m.place((x, 0., depth*.5)):
                slit(m, 0., -.459*height, .399*width/n, height*.693, (seed+j*7)%7 in (1,2,6))
                if j and seed%2:
                    m.branch(BRONZE,(-.5*width/n,-.77*height,.117),
                             (-.5*width/n,.261*height,.091),.068,.052,5)
        m.box(BRONZE, (0, .314*height, .0), (width+.224, .123, depth+.197))
        steep = .471+.177*(seed%3)
        roof = ROOF if seed%5<3 else INDIGO
        m.box(DARK, (0,.34*height+steep-.022,0), (width-1.139,.049,depth-1.139))
        for j in range(4):
            w,d = (width,depth) if j%2==0 else (depth,width)
            with m.place(yaw=j*pi*.5):
                h = height*.34
                a = (.5*w+.211, h+.147, .5*d+.211)
                b = (.5*w-.581, h+steep, .5*d-.581)
                c = (.0, h, .5*d+.117)
                p = (-a[0],a[1],a[2])
                m.face(roof, [p, c, b, (-b[0],b[1],b[2])])
                m.face(roof, [c, a, b])
                m.branch(BRONZE,p,c,.051,.039,4)
                m.branch(BRONZE,c,a,.039,.051,4)
                m.branch(GOLD if seed%4==0 else BRONZE,a,b,.05,.043,4)
        if seed%3==1:
            urn(m, .0, height*.34+steep-.019, .0, .547, True)


def shikhara(m, x, y, z, size):
    with m.place((x,y,z), scale=size):
        m.box(AGATE, (0,-.541,0), (2.261,2.785,2.261), bevel=.281, lower=.61)
        for j in range(4):
            with m.place(yaw=j*pi*.5):
                with m.place((0,.0,1.131)):
                    slit(m, .0, -.047, .533, .734, True)
                    slit(m, .634,.017,.28,.591,False)
                    slit(m,-.634,.017,.28,.591,False)
        eaves(m, .842, 1.479, .626, INDIGO, False)
        m.profile(BRONZE,0,0,[(1.452,.812),(1.654,.84),(2.069,.681),(2.758,.462)],10)
        for j in range(4):
            r = .936-j*.118
            h = 1.739+j*.331
            m.profile(GOLD,0,0,[(h-.11,r-.122),(h,r),(h+.149,r-.091)],10)
        m.profile(GOLD,0,0,[(2.937,.492),(3.289,.331),(3.526,.164)],10)
        urn(m,0,3.511,0,.817,True)


def wards():
    rng = Random(81)
    for j in range(19):
        x = -31.11+j*3.461
        h = ridge(x)
        width = rng.uniform(2.379, 3.761)
        depth = rng.uniform(2.287, 3.181)
        n = 1+(h>14.24 and j%3!=1)+(h>19.84 and j%2==1)
        for k in range(n):
            y = h-1.296-k*2.273+.373*sin(4.163*j)
            if y<5.1:
                continue
            z = brow(x)-.31-k*.798
            p = x+.378*sin(k*2.71+j), y, z
            yield p, width+.271*k, depth, j+k, k==n-1


def hilltown():
    m = Part()
    for p, width, depth, i, ground in wards():
        terrace(m,p,width,1.691,depth,3+i%2,i,ground)
    for i, (x,_,_) in enumerate(PEAKS):
        shikhara(m, x, ridge(x)-.31, brow(x)-.811, [1.177,1.371,1.095][i])
    return m


def high_gardens():
    m = Part()
    for p, width, depth, i, ground in wards():
        x,y,z = p
        if not ground:
            continue
        # Understorey rooted against the two projections of each bay.
        for j in range(3):
            stem = (x+width*.364*(j-1.),y-2.049-.163*j,z-.39*depth)
            tip = add(stem,(.763*sin(3.712*i+j),-.117-.49*sin(4.713*i),-.679))
            m.branch(BARK,stem,tip,.094,.061,5)
            canopy(m,tip,.817+.384*cos(j*3.6+i),3.17*j+i,FOLIAGE[(i+j)%4])
        if i%3==1:
            rain_tree(m,(x+width*.391,y-1.543,z-.537*depth),.741,i*1.837)
    return m


def tower(m, x, y, side):
    # The opening faces the scout's approach. The fire and the projecting
    # copper eaves are visible between the two tiers of harbour roofs.
    with m.place((x, y, 44.483), pi+.151*side):
        m.box(SLATE, (0,-y*.5-.56,0), (1.731,y-.246,1.71), bevel=.091)
        for j in range(4):
            with m.place(yaw=j*pi*.5):
                with m.place((0, -2.817, .865)):
                    slit(m,-.396, .0, .37, 1.382, side==-1)
                    slit(m, .396, .0, .37, 1.382, side==1)
                    m.box(FRIEZE, (0,-.38,.033), (1.692,.313,.139), repeat=4)
        for paint, height, r in [(DARK,-1.298,1.162), (PLATE,-1.078,1.374), (GOLD,-.934,1.576)]:
            m.box(paint, (0,height,0), (r*2,.141,r*2), bevel=.124)
        m.box(RED, (0,-.799,0), (3.192,.232,3.192), bevel=.172)
        sconce(m,.0,-.066,.323,1.315)
        m.profile(SLATE,.0,.323,[(-.741,.696),(-.532,.687),(-.351,.439)],10)
        for j in range(4):
            with m.place(yaw=j*pi*.5):
                x,z=1.156,1.156
                m.profile(WOOD,x,z,[(-.704,.152),(-.323,.131),(.727,.133),(1.295,.162)],8)
                for y in (-.6,.79,1.069):
                    m.profile(GOLD,x,z,[(y,.161),(y+.079,.176),(y+.139,.156)],8)
                m.box(FRIEZE, (0,1.164,z), (2.309,.218,.349), repeat=6)
                arch_band(m,.0,.688,z+.191,1.174,.527,.108,BRONZE,count=9)
                if j in [0,2]:
                    for k in (-1,1):
                        cloth(m, k*1.237, .816, z+.198, .322, 1.437)
        roof = ROOF if side==-1 else INDIGO
        eaves(m,1.216,1.739,1.072,roof,False)
        m.box(AGATE, (0,2.501,0), (1.716,.503,1.716), bevel=.141)
        m.profile(GOLD,0,0,[(2.747,1.036),(2.831,1.181),(2.948,.961),(3.497,.274)],12)
        urn(m,0,3.486,0,.873)


def cloth(m,x,y,z,w,h):
    def edge(i,j):
        v = i/4
        return (x+w*j*.5,y-h*v+.126*abs(j)*v**5,z+.115*sin(4.26*v+j*.74)*v)
    for i in range(4):
        for j in (-1,0):
            m.face(BLOOD, (edge(i,j),edge(i+1,j),edge(i+1,j+1),edge(i,j+1)),
                   [((j+1)*.5,i*.25), ((j+1)*.5,(i+1)*.25),
                    ((j+2)*.5,(i+1)*.25), ((j+2)*.5,i*.25)])


def harbour():
    m = Part()
    tower(m, -8.681, 12.013, -1)
    tower(m, 5.693, 12.962, 1)
    # Two planting beds on the roof above the gate. The spreading roots
    # should meet earth and stone, even from the high overflight.
    for side in (-1,1):
        x = side*2.293
        m.box(AGATE, (x,7.149,41.126), (2.776,.416,1.96), bevel=.243)
        m.box(FRIEZE, (x,7.274,41.126), (2.846,.208,2.051), repeat=7, bevel=.261)
        m.box(DARK, (x,7.381,41.126), (2.614,.061,1.831), bevel=.221)
    return m


def boughs():
    m = Part()
    for side in (-1,1):
        x, y, z = side*2.293, 7.398, 41.126
        foot = (x,y,z)
        fork = (x-.475*side, y+.496,z-.387)
        elbow = (x-.912*side,y+.847,z-1.04)
        m.branch(BARK, (x, y-.126, z), fork, .321, .268, 8)
        m.branch(BARK, fork, elbow, .28, .18, 7)
        for j in range(6):
            a = j*tau/6
            root = add(foot, (.73*cos(a), -.142, .75*sin(a)))
            m.branch(BARK, add(foot,(0,.14,.0)), root, .171,.061, 6)
        for j in range(5):
            a = j*2.4+side
            p = fork if j%3==0 else elbow
            q = add(p,(.667*sin(a),.28+.381*cos(3.94*a),.878*cos(a)-.346))
            r = add(q,(.696*sin(a),.541+.226*sin(3.171*a),.782*cos(a)))
            m.branch(BARK,p,q,.161,.091,6)
            m.branch(BARK,q,r,.099,.046,5)
            canopy(m, r, 1.027+.218*sin(1.63*a), a, FOLIAGE[j%4])
            if j%2==0:
                tip = add(r,(.325*sin(a),-.573,.419*cos(a)))
                m.branch(BARK,r,tip,.055,.026,5)
                canopy(m,tip,.691,a+.496,EVERGREEN)
        if side==-1:
            p = (x+.99, y+1.669,z-.542)
            q = (x+1.951,y+2.239,z-.799)
            m.branch(BARK,fork,p,.221,.163,7)
            m.branch(BARK,p,q,.193,.137,6)
            for j in range(6):
                tip = add(q,(.59*j-1.18,.61+.436*cos(j*2.174),.829*sin(j*2.4)))
                m.branch(BARK,q,tip,.131,.061,6)
                canopy(m,tip,1.036+.169*cos(4.374*j),j*2.419,FOLIAGE[j%4])
        if side==1:
            # Low limb easily distinguished from the roofs behind.
            p, q = (.947, 7.914, 39.792), (-.47, 7.468, 39.032)
            m.branch(BARK,elbow,p,.189,.138,7)
            m.branch(BARK,p,q,.151,.088,6)
            for j in range(5):
                tip = add(q,(.641*j-.476,.253*cos(j*2.174),.591*sin(j*2.4)))
                m.branch(BARK,p,tip,.083,.048,5)
                canopy(m, tip, .773, j*2.419, FOLIAGE[j%4])
    return m





def needles():
    """A triad of copper shrine lanterns above a sea-facing colonnade."""
    m = Part()
    for side in [-1,1,0]:
        x = 11.237+side*1.68
        z = 37.309-.861*abs(side)
        y = 9.324+.94*(side==0)
        with m.place((x, y, z), pi+side*.027):
            m.profile(RED,0,0,[(-11.,1.293),(-6.62,1.023),(-5.73,.827),
                              (-3.274,.79),(-2.701,.741),(-1.92,.759)],10)
            for offset,r in [(-5.832,1.06),(-4.278,.921),(-2.67,.842)]:
                m.profile(FRIEZE,0,0,[(offset-.098,r),(offset+.051,r*.97)],10, repeat=6)
            m.profile(GOLD,0,0,[(-2.018,.772),(-1.874,.931),(-1.706,.894)],10)
            m.profile(BASALT,0,0,[(-1.745,.68),(-.271,.714)],8, phase=pi/8)
            for j in range(8):
                with m.place(yaw=j*pi*.25):
                    with m.place((0.,-1.531,.661)):
                        slit(m,.0,.0,.352,1.087, j%3!=1)
                    m.branch(BRONZE,(.271,-1.753,.64),(.271,-.149,.64),.077,.045,5)
            m.profile(GOLD,0,0,[(-.341,.818),(-.241,.861),(-.142,.922),(.007,.943),
                                (.199,.843),(.62,.577),(.832,.231)],12, flutes=.043)
            m.profile(BRONZE,0,0,[(.166,.869),(.242,.86),(.309,.821)],12)
            urn(m,0,.807,0,.967)
    return m


def terrace_wall():
    m = Part()
    with m.place((5.806,.0,37.126),pi):
        m.box(AGATE, (0,1.118,0), (5.029,5.627,2.314), bevel=.27, lower=.499)
        for j in range(-2,3):
            with m.place((.917*j,1.796,1.156)):
                with m.place((.0,.0,.021)):
                    slit(m,0,.144,.541,1.443,j in (-1,2))
                arch_band(m,.0,1.236,.117,.407,.49,.079,BRONZE,count=8)
                for side in [-1.,1.]:
                    m.branch(RED,(side*.372,.0,.074),(side*.372,1.277,.074),.103,.087,6)
        m.box(FRIEZE, (0,3.724,0), (5.192,.287,2.442), repeat=11)
        m.box(GOLD, (0,3.89,0), (5.289,.117,2.516))
        m.box(PATINA, (0,3.988,0), (5.369,.119,2.527))
        for side in [-1,1]:
            x = 2.313*side
            m.box(AGATE, (x,4.081,.988), (.557,.534,.478), bevel=.057)
            urn(m,x,4.347,.988,.741)
    return m


def terrace_garden():
    m = Part()
    rng = Random(863)
    for j,x in enumerate([4.461,5.417,6.601,7.816]):
        rain_tree(m,(x,4.023,37.43+.373*sin(j*1.61)),.568+.143*sin(j*2.71),
                  j*2.14+.236,flowers=True)
    # A low branch frames the terrace, hanging over the parapet to the
    # centre of Sampati's view. It stays above the stair's headroom.
    fork = (4.084,5.411,37.023)
    m.branch(BARK,(4.617,4.943,37.648),fork,.11,.084,6)
    for j in range(4):
        q = (2.681+.421*j,5.627+.144*sin(j*2.16),36.891+.368*cos(j*1.71))
        m.branch(BARK,fork,q,.091,.047,5)
        canopy(m,q,.692,j*1.441,FOLIAGE[j],True)
    low = (2.892,5.407,36.5)
    m.branch(BARK,fork,low,.068,.049,5)
    flowers(m,low,.914,.71,FLOWERS)
    for j in range(12):
        x = 3.857+j*.381
        foot = (x,4.024,36.493+.413*sin(j*1.619))
        canopy(m,foot,rng.uniform(.41,.689),j*4.3,FOLIAGE[(j+3)%4],True)
        p = (x,4.01,35.871)
        for k in range(rng.randrange(2,8)):
            q = add(p,(.142*cos(k+j*1.53),-.157-.084*sin(j*.951),-.057))
            m.branch(BARK,p,q,.039,.031,3)
            tip = add(q,(-.093,-.218,-.216))
            sprig(m,p,tip,(.258,.084,.026),FOLIAGE[j%4],14)
            if (k+j)%3!=0:
                flowers(m,add(tip,(.091,.016,-.043)),.634,j+k,EMBER if k%2 else FLOWERS)
            p=q
    return m


def strand():
    return {"RampartReef": reef(), "SeaStacks": stacks(), "WesternHead": headland(-1),
            "EasternHead": headland(1), "Trikuta": mountain(), "Hilltown": hilltown(),
            "HangingWood": high_gardens()}


def beacons():
    return {"HarbourWatch": harbour(), "LeaningBranches": boughs(),
            "ThreeSpikes": needles(), "FlowerTerrace": terrace_wall(),
            "TerraceGarden": terrace_garden()}
