"""Flood channels at the foot of the wall, seen in two separate encounters.

All coordinates are local to (0, 0, -12). The eastern lip bends away
from the walking route. The riverbed starts a few millimetres beneath
the district loam, and the standing water is ankle-deep at most.
"""
from math import cos, sin, tau
from random import Random

from contact import contact
from flight_earth import band
from mesh import Part, add, mul, sub, tint, unit
from pampa import LOTUS, lotus, pad
from rivers import OAK, WOOD, rush, stone, tuft
from suvela import slabs

SLATE = ('706556', 14)
GREY = ('a49785', 14)
CLAY = ('af8a68', 14)
GRIT = ('bf9d7e', 7)
IRON = ('493a31', 4)
GOLD = ('cd8e36', 4)
BARK = ('593a29', 3)
HONEY = ('dea352', 3)
MOSS = ('869533', 8)


def channel(z):
    """Width shrinks towards the watch posts. The river's easternmost
    bend passes below the two places where Agastya stops to look back."""
    lip = -10.631+2.361*band(z, 5.127, 10.47)-3.267*band(z, -5.377, -17.1)
    lip += .491*sin(.677*z+.761)+.223*cos(1.296*z)+.126*sin(2.371*z)
    bank = -17.481+1.224*sin(.234*z)+.581*cos(.639*z)+.317*sin(1.61*z)
    cap = band(z, -18.47, -15.391)*band(z, 21.734, 16.93)
    mid = .5*(lip+bank)
    span = .5*(lip-bank)*(.124+.876*cap)
    return mid, span, cap


def floodplain():
    """One connected water surface with two banks sharing every bend."""
    water, shore = Part(), Part()
    last = []
    soils = [[], []]
    for i in range(119):
        z = -18.77+40.91*i/118
        mid, span, cap = channel(z)
        width = span+.247
        line = []
        for j in range(15):
            u = 1.-j/7
            point = mid+u*width, .037, z
            # Carry the true distance to the nearest bank per vertex.
            lateral = width*(1.-abs(u))
            inland = min(z+18.77, 22.14-z)
            line.append((point, (u, min(lateral, inland))))
        if last:
            for a, b, c, d in zip(last, last[1:], line[1:], line):
                pts, uv = zip(a,b,c,d)
                water.face(('609da1', 0), pts, uv=uv)
        last = line
        for k, side in enumerate((-1., 1.)):
            x = mid+side*span
            wide = .83+.173*cos(.42*z)+.171*sin(1.33*z)
            rise = .216 if k==0 else .111
            row = []
            for j, (u,y) in enumerate([(-.497,-.124), (-.14,-.068), (.07,.012), (.391,.617),
                                       (.762,.883), (1.071,.539), (1.481,.31), (1.931,-.313)]):
                wave = .433*cos(3.47*z+.37*j)+.237*sin(2.15*z-1.29*j)
                p = x+side*wide*u, y*rise+.038*wave, z
                if i in (0,118):
                    p = p[0], -.07, z
                row.append(p)
            if soils[k]:
                for j, (a,b,c,d) in enumerate(zip(soils[k],soils[k][1:],row[1:],row)):
                    # The district shader reads the half-alpha channel as
                    # relief. Return to full light at the join with the plain.
                    ink = (1., 1., 1., .5)
                    shade = (.541,.576,.614,.799,.951,.949,.983,1.)
                    v, t = shade[j], shade[j+1]
                    shore.face(ink, [a,b,c,d], shade=(v,t,t,v), reverse=k==1)
            soils[k] = row
    return water, shore


def margin():
    """The offshore spurs have much larger stones than the footpath."""
    blocks, sedge = Part(), Part()
    rng = Random(598)
    for side in (-1, 1):
        for j in range(63):
            z = -18.231+.623*j+rng.uniform(-.161,.136)
            mid, span, cap = channel(z)
            x = mid+side*span
            bank = x+side*rng.uniform(.029,.846)
            if j%2==0 or rng.random()>.661:
                r = rng.uniform(.311,.847) if side<0 else rng.uniform(.103,.359)
                stone(blocks, rng, (bank, -.127, z), (1.247*r, r, .832*r), 7)
            if j%3:
                y = .017 if side<0 else -.06
                height = rng.uniform(.534,1.261) if side<0 else rng.uniform(.273,.543)
                tuft(sedge, rng, (x+side*.329,y,z), height, 12)
                if j%4==1:
                    rush(sedge,(x+side*.156,y,z+.274),height*.913,.61*j,True)
    # Stone fans close the narrow tips. Protect the lateral approach by
    # keeping everything tall on the farther side.
    for z in (-18.67,22.044):
        mid, span, cap = channel(z)
        for j in range(9):
            x = mid+1.713*sin(j*1.348)
            z1 = z+.361*cos(j*1.934)
            r = .527+.21*sin(2.41*j)
            stone(blocks, rng, (x, -.179, z1), (r, .644*r, 1.411*r), 7)
    return blocks, sedge


def spray(m, root, axis, length, width, lift, colour):
    """Small arched leaf sprays. The centre seam follows the weight
    of a real bough. The outer shoots nod in the district wind."""
    direction = sin(axis),0.,cos(axis)
    side = mul((cos(axis),.146*sin(2.51*axis),-sin(axis)), width)
    bottom = add(root, mul(direction, -.22*length))
    tip = add(add(root,mul(direction,length)),(0.,lift,0.))
    bend = add(mul(add(bottom,tip),.5),(0.,.236*length,0.))
    normal = unit((direction[0],.731,direction[2]))
    for i,(a,b) in enumerate([(bottom,bend),(bend,tip)]):
        w0,w1 = (.78,.964) if i==0 else (.964,1.)
        s,t = mul(side,w0),mul(side,w1)
        v0,v1 = (.981,.5) if i==0 else (.5,.019)
        m.face(colour,[sub(a,s),add(a,s),add(b,t),sub(b,t)],
               uv=[(.017,v0),(.983,v0),(.983,v1),(.017,v1)],
               normals=(normal,)*4,shade=(.53,.53,.79,.79) if i==0 else (.79,.79,1.,1.))


def fig(wood, leaves, at, size, seed):
    rng = Random(seed)
    yaw = rng.random()*tau
    with wood.place(at,yaw,size), leaves.place(at,yaw,size):
        foot = (-.146,-.238,.046)
        ankle = (.0,.211,.0)
        trunk = (.077,.541,-.036)
        fork = (.056,.97,.148)
        head = (.187,1.27,.152)
        for a,b,r,t in [(foot,ankle,.173,.112),(ankle,trunk,.136,.109),
                        (trunk,fork,.119,.083),(fork,head,.086,.046)]:
            wood.branch(BARK,a,b,r,t,8)
        for k in range(5):
            a = k*tau/5
            toe = (.381*sin(a),-.06,.324*cos(a))
            wood.branch(BARK,ankle,toe,.091,.066,5)
            wood.branch(BARK,toe,(.622*sin(a),-.53,.47*cos(a)),.067,.021,5)
        colour = (.673,.591,.81,(32+seed%2)/255.)
        for k in range(9):
            a = k*2.401
            height = rng.uniform(.073,.257)
            origin = (trunk,fork,head)[k//3]
            joint = add(origin,(.386*sin(a),height,.421*cos(a)))
            arc = a+rng.uniform(-.416,.418)
            tip = add(joint,(.317*sin(arc),.347-.04*k,.364*cos(arc)))
            wood.branch(BARK,origin,joint,.061,.033,6)
            wood.branch(BARK,joint,tip,.042,.016,5)
            if k%3==0:
                p = joint
                for j in range(4):
                    q = add(p,(.034*cos(j),-.176,.031*sin(j)))
                    wood.branch(BARK,p,q,.016-.003*j,.014-.003*j,4)
                    p = q
            spray(leaves,joint,a,.497,.361,.11*k-.11,colour)
            for j in range(5):
                phase = a+(j-2)*1.137
                height = rng.uniform(-.391,.346) if j<4 else .416
                leaf = (.621+.12*cos(k),.671+.191*sin(k+j),.621,(32+(j+seed)%3)/255.)
                spray(leaves,tip,phase,rng.uniform(.351,.691),rng.uniform(.231,.496),height,leaf)


def bluff():
    """Hummocks below the stakes with gnarled woodland above the tide."""
    rng = Random(914)
    cliff, roots, leaves = Part(), Part(), Part()
    for j in range(48):
        z = -17.39+.737*j
        x = -19.618+.571*sin(.691*z)+.317*cos(z*.267)
        r = rng.uniform(1.137,1.917)
        h = .761+1.117*(.49+.51*cos(.647*z))+rng.uniform(.239,.889)
        top=slabs(cliff,rng,(x,-.249,z),r,h,1.219*r,.313*sin(z),
                  tint((SLATE,GREY,CLAY)[j%3],.83+.187*cos(1.671*j)))
        if j%4==1:
            fig(roots,leaves,add(top,(0.,-.067,.0)),rng.uniform(1.821,3.174), j+733)
        if j%4:
            p = x+1.161,-.193,z+.284
            stone(cliff,rng,p,(.911*r,.497*h,.861*r),7)
            tuft(cliff,rng,(p[0]+.724,.191,p[2]),.93,9)
    return cliff, roots, leaves


def step():
    """A split granite fin, with the long side pointing away from the path."""
    m = Part()
    rng = Random(741)
    slabs(m,rng,(-.124,-.067,.087),.718,.517,.487,.273,GREY)
    stone(m,rng,(.496,-.094,-.184),(.617,.387,.439),9)
    for i in range(6):
        z = -.49-.213*sin(i*1.641)
        stone(m,rng,(.243*i-.617,-.046,z),(.237,.211,.183),6)
    for i in range(3):
        tuft(m,rng,(.413*i-.711,-.071,-.439),.476+.143*i,15)
    return m


def shadow():
    m = Part()
    contact(m,(.0,.0,.0),(1.421, .967),.743,.43,solid=.298)
    contact(m,(.0,.413,.0),(1.183, .823),.486,.31)
    return m


def branch():
    m = Part()
    points = [(-.487,.063,.069),(.0,.106,.0),(.871,.112,-.031),
              (1.627,.239,.041),(2.166,.226,-.171)]
    for i,(a,b) in enumerate(zip(points,points[1:])):
        m.branch(OAK if i==0 else BARK,a,b,.109-.019*i,.081-.018*i,8,caps=True)
        if i==0:
            continue
        p = add(a,(.44,.084,.519 if i%2 else -.44))
        q = add(p,(.47,-.093,.108))
        m.branch(WOOD,a,p,.063,.031,sides=5)
        m.branch(BARK,p,q,.038,.011,sides=5,caps=True)
        for n in range(4):
            tip = add(q,(.217*cos(n),.103,.236*sin(n)))
            edge = (.057*sin(n),.021,-.057*cos(n))
            mid = mul(add(q,tip),.5)
            quad = [q,add(mid,edge),tip,add(mid,mul(edge,-1.))]
            for flip in (False,True):
                m.face(MOSS,quad,reverse=flip)
    for n in range(4):
        a = n*tau*.25
        q = add(points[0],(.0,.061*sin(a),.061*cos(a)))
        m.branch(HONEY,q,add(q,(-.126-.063*sin(a),.023,-.016)),.049,.016,6,caps=True)
    return m


def tyre():
    """A snapped wheel laid on the dry ground at the deep track."""
    m = Part()
    def hoop(i, r, h):
        a = tau*i/29
        return r*sin(a),h+.064*cos(a),r*cos(a)
    for i in range(29):
        if 7<=i<=9:
            continue
        a, b = hoop(i,.631,.123), hoop(i+1,.631,.123)
        m.branch(WOOD,a,b,.084,.086,sides=6,caps=i in (6,10))
        for r,h,paint in [(.697,.123,IRON),(.617,.193,GOLD)]:
            m.branch(paint,hoop(i,r,h),hoop(i+1,r,h),.023,sides=5)
        if i%3==0:
            m.branch(OAK,hoop(i,.113,.119),hoop(i,.611,.119),.047,.039,6)
            m.branch(GOLD,hoop(i,.397,.119),hoop(i,.458,.119),.057,sides=6)
    m.profile(IRON,0,0,[(-.041,.183),(.327,.183),(.432,.116)],11,caps=True)
    m.profile(GOLD,0,0,[(.286,.199),(.361,.197)],11)
    return m


def ruts(deep):
    """Flange ridges on both sides of the two wheel lines."""
    m = Part()
    for side in (-1,1):
        prev = None
        scale = 1. if deep else .547
        for i in range(37):
            z = -4.+7.*i/36
            t = i/36
            x = side*.712+.146*sin(1.103*z)+.023*sin(5.39*z)
            width = scale*(.353+.027*cos(1.063*i))
            row = []
            for u,y in [(-1.,.0),(-.611,.026),(-.319,.009),(0.,.0),(.463,.029),(1.,.0)]:
                row.append(((x+u*width,.003+scale*y,z),(u,z)))
            if prev:
                strength = min(1.,i*.23,(37-i)*.214)*scale
                for a,b,c,d in zip(prev,prev[1:],row[1:],row):
                    pts,uv = zip(a,b,c,d)
                    m.face((.71,.42,.19,strength),pts,uv=uv)
            prev = row
    return m


def cover(seed):
    """Uneven two-course defence. The game clips at ±1.452 m along the
    width and ±.762 m in depth. Leave a slim allowance for the bow arm."""
    m = Part()
    rng = Random(seed)
    left = rng.uniform(-.42,.42)
    # A long slab at the back, a smaller one stacked on the broken
    # footing and fragments below the nearer seam. Keep each profile
    # distinct, so the foreground shelter can be recognised from behind.
    slabs(m,rng,(left,-.118,-.027),1.337,1.386,.648,.128,CLAY)
    for j in (-1,1):
        x = .893*j
        z = rng.uniform(-.083,.051)
        slabs(m,rng,(x,-.093,z),.617,1.154-.341*left*j,.594,.241*j,GREY)
        slabs(m,rng,(x,.712,z),.514,.574+.419*left*j,.417,-.041*j,GRIT)
    for j in range(5):
        x = (j-2)*.563
        z = rng.uniform(.263,.467)
        slabs(m,rng,(x,-.061,z),.444,rng.uniform(.477,.872),.281,rng.uniform(-.21,.21),
              (GREY,SLATE,CLAY)[j%3])
    for j in range(15):
        x = rng.uniform(-1.31,1.31)
        z = rng.uniform(.469,.631)
        r = rng.uniform(.061,.188)
        stone(m,rng,(x,-.022,z),(1.17*r,r,r),6)
        if j%3==0:
            tuft(m,rng,(x,-.041,z),rng.uniform(.217,.463),7)
    # Fit the whole silhouette, including the leaning top course, to the
    # existing shelter extents so the fallen and standing states agree.
    size = [max(abs(p[j]) for p in m.vertices) for j in range(3)]
    scale = [a/b for a,b in zip((1.416,1.296,.641),size)]
    result = Part()
    for v in m.vertices:
        p = tuple(c*r for c,r in zip(v[:3],scale))
        n = unit(tuple(c/r for c,r in zip(v[3:6],scale)))
        result.vertices[(*p,*n,*v[6:])] = len(result.vertices)
    result.triangles.extend(m.triangles)
    return result


def parts():
    water, bank = floodplain()
    rock, sedge = margin()
    stones, stems, crowns = bluff()
    return {"DawnWater":water,"DawnBank":bank,"DawnReeds":sedge,
            "DawnRocks":rock,"DawnBluff":stones,"DawnRoots":stems,"DawnLeaves":crowns,
            "DawnWhite":lotus(LOTUS[3]),"DawnRose":lotus(LOTUS[1]),
            "DawnPads":pad(('577332',8)), "DawnStone":step(),"DawnShade":shadow(),
            "DawnSprig":branch(),"DawnWheel":tyre(),
            "DawnScuff":ruts(False),"DawnTrack":ruts(True),
            "DawnShelf":cover(167),"DawnShelfB":cover(219),"DawnShelfC":cover(417)}
