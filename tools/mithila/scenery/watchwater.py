"""A breaking reach and a wetland island on Jatayu's two patrols.

Encode the distances to the actual outcrops and downstream eddies in
two low patches, so spray follows the rock faces at walking and flight
height without spawning spray particles or sampling a depth texture.
"""
from math import cos, exp, sin, tau
from random import Random

from mesh import Part, tint
from rivers import rush, stone, tuft
from streambed import smooth

# x,z tangential radii, crown height and yaw. Local y=0 is 6 cm above
# the water on the west shoal and 5 cm above it among the reeds.
LEDGES = [
    (-4.918,-.777,.877,.594,.466,.503), (-4.157,-1.31,.931,.783,.714,.484),
    (-3.483,-1.93,.816,.731,.397,.67), (-2.937,-.941,1.345,1.017,1.116,.541),
    (-2.241,-1.582,.937,.862,.714,.417),(-1.553,-1.94,.984,.717,.378,.276),
    (-1.237,.651,.516,.392,.353,.58),(-1.321,1.147,.854,.621,.546,.374),
    (-.718,1.177,1.234,.637,.897,.167),(.31,.859,1.36,1.081,1.317,.394),
    (1.302,.346,.961,.703,.846,.441),(1.936,.359,.954,.559,.479,.403),
    (1.376,1.454,.713,.331,.381,.497),(-.109,2.319,.737,.361,.304,.41),
    (2.871,-1.109,.753,.594,.612,.641),(3.389,-1.603,1.007,.742,.824,.34),
    (4.207,-1.551,.838,.654,.552,.388),(4.008,-2.48,.786,.646,.317,.256),
    (4.893,1.679,.853,.466,.415,.58),(5.611,1.256,.617,.421,.339,.243)]
SHORE = [
    (-4.923,-.287,.666,.513,.236,.68),(-4.773,.537,.839,.636,.311,.037),
    (-3.396,1.438,.761,.41,.264,.093),(-1.417,1.652,.546,.482,.337,.317),
    (.872,2.132,.638,.51,.296,.274),(3.768,1.34,.916,.437,.318,.221),
    (4.871,.71,.896,.643,.461,.323),(4.328,-.533,.647,.683,.262,.31),
    (3.14,-1.371,.931,.481,.296,.353),(2.091,-2.099,.793,.341,.39,.366),
    (.132,-1.716,.731,.479,.247,.251),(-2.399,-1.047,.927,.517,.19,.297)]
BEDROCK = [('665c54',7),('796756',7),('595553',7),('8a755f',7)]
WASH = ('ba9c75',7)
MOSS = ('828340',7)
LOAM = ('867f4f',7)


def slab(m,rng,shape):
    x,z,rx,rz,h,yaw = shape
    ink = rng.choice(BEDROCK)
    rings = [(-.69,.981,.571),(-.031,1.,.731),(.237,.96,.88),
             (.461,.881,.911),(.526,.82,.778),(.588,.864,.864),
             (.849,.71,.97),(.953,.531,1.041)]
    n = 9 if h>.74 else 7
    shell = []
    for i in range(n):
        a = tau*(i+rng.uniform(-.073,.148))/n
        r = rng.uniform(.869,1.121)
        shell.append((r*sin(a),r*cos(a)))
    with m.place((x,.0,z),yaw=yaw):
        last = None
        for j,(t,scale,brightness) in enumerate(rings):
            row = []
            for a,b in shell:
                k = scale*(1.+.047*sin(3*a+5*b+t*7.))
                dx = rx*(k*a+.237*t)
                dz = rz*(k*b+.073*t)
                dy = h*(t-.154*a+.096*b+.066*cos(a*2.+b*4.37+t*2.131))
                row.append((dx,dy,dz))
            if last:
                for i in range(n):
                    k = (i+1)%n
                    dye = WASH if j==5 else ink
                    m.face(tint(dye,.92+.137*cos(1.457*i+x)),[last[i],last[k],row[k],row[i]],
                           shade=(lower,lower,brightness,brightness))
            last,lower = row,brightness
        for i in range(n):
            m.face(ink,[(.271*rx,h,.073*rz),last[i],last[(i+1)%n]],shade=(1.17,1.,.927))


def white():
    m = Part()
    rng = Random(928)
    for shape in LEDGES:
        slab(m,rng,shape)
        cx,cz,w,d,_,a = shape
        for j in range(3):
            k = a+j*2.379
            p = (cx+1.057*w*sin(k),-.144,cz+d*cos(k))
            r = rng.uniform(.141,.394)
            stone(m,rng,p,(r,.691*r,.823*r),6)
    return m


def sandbar(a):
    shape = 1.+.083*sin(5*a)+.066*cos(7*a)+.071*sin(3*a)
    return 4.077*shape*sin(a),1.71*shape*cos(a)-.317*sin(1.81*sin(a))


def island():
    """A tapered bank over a submerged shelf with a low crown of sedges."""
    m = Part()
    rng = Random(57446)
    n = 53
    old = None
    shell = [sandbar(tau*i/n) for i in range(n)]
    for width,y,ink in [(1.198,-.402,LOAM),(1.112,-.079,LOAM),(1.,.078,WASH),
                        (.879,.128,WASH),(.729,.172,LOAM),(.473,.201,MOSS)]:
        ring = []
        for i,(x,z) in enumerate(shell):
            height = y+.021*sin(1.59*i+y)+.061*cos(.81*i+.727)
            ring.append((x*width,height,z*width))
        if old:
            for j in range(n):
                k = (j+1)%n
                m.face(tint(ink,.921+.096*sin(j*2.176)),
                       [old[j],old[k],ring[k],ring[j]],shade=(.74,.767,1.,1.))
        old = ring
    for i in range(n):
        m.face(MOSS,[(.0,.294,.0),ring[i],ring[(i+1)%n]],shade=(.781,.913,.942))
    for x,z,dx,dz,h,a in SHORE:
        stone(m,rng,(x,-.129,z),(dx,h+.086,dz))
        for i in range(3):
            k = a+i*2.411
            r = rng.uniform(.093,.257)
            stone(m,rng,(x+dx*sin(k),-.105,z+dz*cos(k)),(r,.614*r,.873*r),6)
    for i in range(34):
        a = i*2.451
        x,z = sandbar(a)
        r = rng.uniform(.161,1.013)
        tuft(m,rng,(x*r,.118-r*.176,z*r),rng.uniform(.543,1.021),9)
    return m


def sedges():
    m = Part()
    rng = Random(17736)
    for i in range(7):
        a = 2.41*i
        u = .622*i/7.
        rush(m,(u*sin(a),-.214,u*cos(a)),rng.uniform(.798,1.109),a,i>1)
    return m


def depths(x,z,stone):
    """Nearest lip and length of a stream-aligned lee behind it."""
    shelf = 4.
    lee = .0
    if not stone:
        shelf = 1.681*(((x/4.517)**2+((z+.34*sin(x*.327))/1.893)**2)**.5-1.)
        lee = .51*exp(-((x-4.061)*.481)**2-.743*z*z)
    for cx,cz,w,d,h,a in LEDGES if stone else SHORE:
        u,v = x-cx,z-cz
        if abs(v)>d+2.:continue
        dx = u*cos(a)-v*sin(a)
        dz = u*sin(a)+v*cos(a)
        gap = (((dx/w)**2+(dz/d)**2)**.5-.916)*(.61*d+.39*w)
        shelf = min(gap,shelf)
        if -.13<u<3.938:
            wake = (v+.14*sin(1.43*u+cx)) / (d+.223*u)
            shadow = exp(-.253*u*u/(h+.38)-wake*wake*1.051)
            lee = max(lee,shadow)
    return shelf,lee


def eddies(stone):
    """A continuous surface with a transparent rim beyond the last wake."""
    m = Part()
    width,depth = (52,32) if stone else (43,26)
    rows = []
    for j in range(depth+1):
        row = []
        z = (j/depth-.5)*10.927
        for i in range(width+1):
            x = (i/width-.5)*17.224+.75
            lip,lee = depths(x,z,stone)
            fade = smooth(.0,1.171,min(x+7.862,9.362-x,5.463-abs(z)))
            row.append(((x,-.032 if stone else -.022,z),(lip,lee),fade))
        if rows:
            for i in range(width):
                xyz,uv,alpha=zip(rows[-1][i],row[i],row[i+1],rows[-1][i+1])
                m.face((1. if stone else .22,1.,.91,1.),xyz,uv=uv,shade=alpha)
        rows.append(row)
    return m


def parts():
    return {'FoamingRidge':white(),'ReedIsland':island(),'IslandRush':sedges(),
            'WhiteWater':eddies(True),'SedgeWake':eddies(False)}
