"""Twin oxbows caught between the deer track and the main river."""
from math import cos, sin, tau, pi
from random import Random

from mesh import Part, tint
from pampa import lotus, pad
from rivers import rush, stone, tuft
from watchwater import slab

SAND = ('aa8158',7)
PEAT = ('5a4231',7)
DARK = ('694738',7)
SEDGE = ('978b4b',7)
BED = ('897653',7)
LEAF = ('638232',8)


def bend(a,west):
    x,z = sin(a),cos(a)
    swell = 1.+.074*sin(7*a+.916)+.041*cos(11*a)
    if west:
        return -24.537+x*10.814,-52.784+1.831*z*swell+.887*sin(x*4.31+.611)-.349*x
    return 2.346+x*14.911,-51.923+2.131*z*swell+.781*sin(x*6.44+2.874)-.538*x


def rim(a,west):
    x,z = bend(a,west)
    # Find the outward horizontal normal on the winding margin.
    lo,hi = bend(a-.042,west),bend(a+.042,west)
    dx,dz = lo[1]-hi[1],hi[0]-lo[0]
    r = (dx*dx+dz*dz)**.5
    return x,z,dx/r,dz/r


def curve(m,pond,rng,west):
    n = 144
    last = None
    for i in range(n+1):
        a = (i%n)*tau/n
        x,z,u,v = rim(a,west)
        width = .937+.269*cos(23.*a)+.183*sin(13.*a)
        level = max(.179,.737+.441*sin(12.1*sin(a))-.282*cos(11.*a)+.183*sin(39.*a))
        row = []
        for k,(distance,h) in enumerate([(-.101,-.052),(.0,.037),(.149,.041),(.327,.117),(.521,.16),
                                         (.797,.038),(1.223,-.056)]):
            jitter = .217*sin(45.*a+k*.71)+.173*cos(7.*a)
            d = distance*width*(1.+jitter)
            y = h*level+.021*jitter if k>2 else h
            row.append((x+d*u,y,z+d*v))
        if last:
            for j,colour in enumerate([DARK,PEAT,SAND,SEDGE,SEDGE,BED]):
                ink = tint(colour,rng.uniform(.843,1.167))
                m.face(ink,[last[j],last[j+1],row[j+1],row[j]],shade=(.814,1.,1.,.816))
        last = row
        if sin(18.*a+.47)+.541*sin(31.*a)>-.13:
            d = rng.uniform(.419,.981)
            tuft(m,rng,(x+u*d,-.013,z+v*d),rng.uniform(.227,.697),6)
        if i%3==2:
            d = rng.uniform(-.17,.983)
            size = rng.uniform(.069,.274)
            stone(m,rng,(x+u*d,.0,z+v*d),(size,.721*size,.967*size),6)
    # The first and last segments narrow to a single tip. Their triangles
    # share that tip so the shader can interpolate right to the wet edge.
    old = None
    for i in range(n//2+1):
        a = -pi*.5+i*tau/n
        x,z = bend(a,west)
        _,back = bend(pi-a,west)
        row = []
        for j in range(5):
            t = j/4.
            y = .029+.003*cos(a*11.71)*sin(pi*t)
            if i in (0,n//2):y = .029
            row.append((x,y,z if i in (0,n//2) else z*(1.-t)+back*t))
        if old:
            for j in range(4):
                uv = [((i-1)*.413,j/4.),(i*.413,j/4.),(i*.413,(j+1)/4.),((i-1)*.413,(j+1)/4.)]
                pts = [old[j],row[j],row[j+1],old[j+1]]
                if i==1:pts.pop(-1);uv.pop(-1)
                if i==n//2:pts.pop(1);uv.pop(1)
                pond.face(BED,pts,uv,normals=[(.0,1.,.0)]*len(pts))
        old = row


def crag():
    m = Part()
    rng = Random(2911)
    for p in [(-.813,-.542,.69,.761,.927,1.124),(.179,.0,1.032,.917,1.364,-.163),
              (1.121,-.219,.417,.816,.943,.604),(-.586,.601,.819,.612,.646,.774),
              (.63,.667,.61,.651,.331,.032)]:slab(m,rng,p)
    for j in range(13):
        a = 2.41*j
        d = rng.uniform(1.117,1.571)
        x,z = sin(a)*d,cos(a)*d
        r = rng.uniform(.114,.364)
        stone(m,rng,(x,-.097,z),(r,.866*r,1.117*r),7)
        if j%3:tuft(m,rng,(x,.0,z),.477,7)
    return m


def meadow():
    m = Part()
    for j in range(3):
        a = 2.341*j
        rush(m,(.411*sin(a),-.147,.361*cos(a)),.913+.121*j,a,True)
    return m


def parts():
    border,pond = Part(),Part()
    rng = Random(1781)
    curve(border,pond,rng,True)
    curve(border,pond,rng,False)
    return {"OxbowShore":border,"OxbowWater":pond,"OxbowStack":crag(),
            "OxbowRush":meadow(),"OxbowFlower":lotus(('f5a29d',8)),"OxbowPad":pad(LEAF)}
