"""First woodland clearings, one compact set of shareable pieces.

The escarpment rises away from local +Z. Vary the scree, moisture and
broken skyline along it rather than scaling a regular border of trees.
Only the verge and the short thorn plants are placed close to the paths.
"""
from math import sin, cos, tau
from random import Random

from mesh import Part, add, mul, sub, tint
from rivers import WOOD

GRANITE = ("948375", 14)
OXIDE = ("875449", 14)
LATERITE = ("aa7353", 14)
MOSS = ("75783e", 14)
SAGE = ("6a8243", 8)
YELLOW = ("a5ad4d", 8)
OLIVE = ("51642c", 8)
FERN = ("54713b", 8)
CANE = ("859049", 3)


def joint(m, rng, center, r, height, depth, phi, hue, mossy=False, small=False):
    count = 7 if small else 10
    lean = rng.uniform(-.187,.196)
    rake = rng.uniform(-.207,.116)
    bump = [rng.uniform(.79,1.171) for i in range(count)]
    broken = [rng.uniform(-.089,.117) for i in range(count)]
    rings = []
    courses = [(0, .887), (.536, 1.), (.89,.893), (1.,.616)] if small else [
        (0,.961), (.303,1.), (.548,.91), (.616,.977), (.916,.804), (1.,.651)]
    with m.place(center,yaw=phi):
        for f,wide in courses:
            rim = []
            for i in range(count):
                a = tau*i/count
                u, v = sin(a), cos(a)
                d = wide*bump[i]*rng.uniform(.957,1.043)
                top = f*(1.+.119*u-.084*v+broken[i]*.72)
                rim.append((r*(u*d+lean*f), height*top, depth*(v*d+rake*f)))
            rings.append(rim)
        for k,(lower,upper) in enumerate(zip(rings,rings[1:])):
            for j in range(count):
                n = (j+1)%count
                mat = tint(hue,rng.uniform(.86,1.127))
                base, light = (courses[k][0],courses[k+1][0])
                if mossy and light>.95 and rng.random()>.291:
                    mat=tint(MOSS,rng.uniform(.81,1.026))
                if not small and k==2:
                    mat=tint(mat,.672)
                shade=(.485+.51*base,.422+.561*light)
                m.face(mat,[lower[j],lower[n],upper[n],upper[j]],
                       shade=(shade[0],shade[0],shade[1],shade[1]))
        top = (r*lean,height*1.016,depth*rake)
        for j in range(count):
            mat = MOSS if mossy else hue
            m.face(tint(mat,rng.uniform(.916,1.071)),[top,rim[j],rim[(j+1)%count]])


def blade(m, origin, direction, across, rise, hue):
    """Bent, tapered spear leaf with lit and shaded halves."""
    mid = add(add(origin,mul(direction,.429)), (0,rise,0))
    mid_rib = add(mid,(0,.301*abs(across[0])+.251*abs(across[2]),0))
    point = add(origin,direction)
    for s in (-1,1):
        edge = add(mid,mul(across,s))
        for rev in (False, True):
            col = hue if not rev else tint(hue,.612)
            m.face(col,[origin,edge,mid_rib],shade=(.361,.891,.931), reverse=rev==(s<0))
            m.face(col,[mid_rib,edge,point],shade=(.933,.953,1.096), reverse=rev==(s<0))


def sprout(m, rng, base, span, count=8):
    for j in range(count):
        a = j*2.39+base[0]
        ray = (cos(a),0,sin(a))
        wide = rng.uniform(.057,.094)*span
        direction = add(mul(ray,rng.uniform(.41,.823)*span),
                        (0, (.128+.566*(1.-j/count))*span, 0))
        blade(m, base, direction, (-wide*sin(a),0,wide*cos(a)),
              span*(.137+.167*j/count), rng.choice((FERN,OLIVE,YELLOW)))


def wall():
    rng = Random(190)
    m = Part()
    # A ragged broad socle conceals the view beneath adjacent boulders.
    joint(m,rng,(0,-1.49,-1.03),9.13,4.707,4.591,.18,OXIDE,True)
    for i in range(8):
        x = (i-3.5)*2.274
        y = 3.71+2.997*(.5+.5*cos(i*.831))+.31*cos(i*7.13)
        joint(m,rng,(x,-.863,-1.771+.482*cos(i)),1.69,y,2.77,i*1.38,
              rng.choice((GRANITE,LATERITE,OXIDE)), i%2==1)
        if i in (0,1,5,6):
            joint(m,rng,(x,y-2.691,-1.879),1.263,2.344,1.541,i,GRANITE,True)
        z = .614+.41*sin(i*1.176)
        h = 1.671+1.331*abs(cos(i*2.67))
        joint(m,rng,(x,-.671,z),1.836,h,1.471,i*1.279,
              rng.choice((GRANITE,LATERITE)),True)
        if i%2==0:
            sprout(m,rng,(x,h-.965,z+.435),1.82,8)
        for j in range(3):
            a=rng.uniform(.419,.931)
            joint(m,rng,(x+(j-1)*.844,-.46,z+1.369+.237*cos(i*3.67)),
                  a,rng.uniform(.714,1.563),a*.868,2.416*j,GRANITE,j==1,True)
    return m


def rill():
    m=Part()
    rng=Random(67)
    for j in range(6):
        x=(j-2.5)*.723
        s=rng.uniform(.51,.921)
        joint(m,rng,(x,-.271,.429*cos(1.231*j)),s,.937+.647*sin(.681*j),.77,j*1.736,
              rng.choice((GRANITE,LATERITE)),True,True)
        sprout(m,rng,(x,-.107,.871),1.13+rng.random()*.59,7)
    for i in range(12):
        p=(rng.uniform(-2.21,2.16),-.087,rng.uniform(.86,1.412))
        a=rng.uniform(.083,.217)
        joint(m,rng,p,a,a*1.213,a*1.31,2.189*i,LATERITE,small=True)
    return m

def bamboo():
    m=Part()
    rng=Random(570)
    for i in range(7):
        direction=rng.uniform(-.161,.174)
        length=rng.uniform(4.217,7.563)
        x=(i-3)*.273
        z=rng.uniform(-.716,.636)
        n=rng.randint(6,9)
        def joint_at(f):
            return x+direction*length*f+.318*f*f, -.124+length*f, z+.213*sin(f*3.57+i)
        for j in range(n):
            t=j/n
            a=joint_at(t)
            b=joint_at(t+.931/n)
            r=.067-.037*t
            m.branch(tint(CANE, .858+.2*sin(j*8.944+i)),a,b,r,r-.003,6)
            m.branch(tint(WOOD,1.27),b,joint_at((j+1)/n),r+.005,r+.003,6)
            if j < n*.46:
                continue
            side=-1 if (j+i)%2 else 1
            mid=add(b,(side*.567,.415,.238*cos(j+i)))
            end=add(mid,(side*.47,.217,rng.uniform(-.35,.39)))
            m.branch(CANE,b,mid,.021,.014,4)
            m.branch(OLIVE,mid,end,.016,.006,4)
            for k in range(7):
                p=add(mid,mul(sub(end,mid),k/6))
                dy=.183-.056*k
                dz=(.371-.014*k)*(1 if k%2 else -1)
                blade(m,p,(side*rng.uniform(.211,.481),dy,dz),
                      (.029,-.016,(-.057 if dz>0 else .057)*side),.094,
                      rng.choice((FERN,OLIVE,SAGE)))
    return m


def fronds():
    m=Part()
    rng=Random(981)
    for i in range(4):
        a=1.789*i
        p=(.71*sin(a),-.047,.526*cos(a))
        sprout(m, rng, p, .617+.419*rng.random())
    for i in range(10):
        a=2.412*i
        d=(sin(a),0,cos(a))
        left=(cos(a),0,-sin(a))
        reach=.71+.414*rng.random()
        def branch(t):
            return add(mul(d,t*reach),(0,.836*sin(t*1.941)-.39*t**3-.016,0))
        for k in range(8):
            t=k*.125
            point=branch(t)
            m.branch(SAGE,point,branch(t+.125),.013-.007*t,sides=4)
            if k:
                for side in (-1,1):
                    v=mul(left,side*(.177-.139*t*t))
                    blade(m,point,add(add(v,mul(d,.182)),(0,.151-.236*t,0)),
                          mul(left,.041),.048,SAGE if k>4 else OLIVE)
    return m


def parts():
    return {"SalRidge":wall(),"SalFoot":rill(),"CaneBrake":bamboo(),"WildFronds":fronds()}
