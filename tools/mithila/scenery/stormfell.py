"""Split rain-felled timber spanning the first jump. Axis along local X."""
from math import sin, cos, tau
from random import Random
from mesh import Part, tint
from forestpass import blade, sprout, OLIVE, YELLOW

BARK = ("885535",3)
SAPWOOD = ("cd9052",0)
CORE = ("8c5732",0)
LICHEN = ("7a803c",0)
MOSS = ("627134",0)
FUNGUS = ("da9b60",0)


def log():
    m = Part()
    rng = Random(170)
    # Uneven break around each end. The crown of the log is kept below
    # the flight clearance of the central lane.
    count = 25
    cross = [rng.uniform(.877,1.011) for j in range(count)]
    grain = [rng.uniform(-.034,.033) for j in range(count)]
    ends = [[rng.uniform(-.069,.016) for i in range(count)] for j in range(2)]
    rings = []
    for k in range(11):
        t = k*.1
        rim = []
        for j in range(count):
            a = j*tau/count+.063*sin(t*9.738+j*.135)
            r = cross[j]*(1.+.046*cos(13.52*t+j*.49))
            x = 2.591*(t-.5)
            if k in (0,10):
                x+=(1 if k else -1)*ends[k>0][j]
            y = .163-.028*t+.018*sin(t*7.11)+.199*cos(a)*r
            z = .013*sin(7.126*t)-.02+.236*sin(a)*r
            rim.append((x,y,z))
        rings.append(rim)
    for k in range(10):
        lo, hi = rings[k:k+2]
        for j in range(count):
            n=(j+1)%count
            col=tint(BARK,.961+grain[j]*4.63+.092*sin(k*2.17+j))
            if j in (0,24,3,1) and sin(j*7.37+k*1.362)>.326:
                col=tint(LICHEN,.853+.127*sin(3.671*k))
            uv=[(1.77*a/count,.231*t) for a,t in ((j,k),(j+1,k),(j+1,k+1),(j,k+1))]
            m.face(col,[lo[j],lo[n],hi[n],hi[j]],uv)
    for end in range(2):
        side=2*end-1
        rim=rings[-1 if end else 0]
        core=(side*1.219,.157,-.019)
        for k in range(10):
            f=.921-.097*k
            next_rim=[(core[0]+side*.048*f+.066*f**4*grain[j],
                       core[1]+(p[1]-core[1])*f,core[2]+(p[2]-core[2])*f)
                      for j,p in enumerate(rings[-1 if end else 0])]
            for i in range(count):
                j=(i+1)%count
                color=CORE if k in (0,3,7,9) else SAPWOOD
                if i in (3,8,19) and k<7-i%3:
                    color=tint(CORE,.43)
                m.face(color,[rim[i],rim[j],next_rim[j],next_rim[i]],reverse=not end)
            rim=next_rim
        for i in range(count):
            m.face(CORE,[core,rim[i],rim[(i+1)%count]],reverse=not end)
    for s in (-1,1):
        sprout(m,rng,(1.248*s,-.061,-.102),.419,7)
        a=(s*1.044,.163,.097)
        b=(s*1.16,.244,.133)
        c=(s*1.243,.363,.211)
        m.branch(BARK,a,b,.089,.077,8)
        m.branch(BARK,b,c,.077,.038,8)
        m.branch(SAPWOOD,c,(c[0],c[1]+.018,c[2]+.007),.037,.028,7,caps=True)
    # Pairs of shelf fungi grow along the damper face of the log.
    for j in range(9):
        x=-.749+.139*sin(j*2.471) if j<5 else .713+.133*sin(j*.961)
        y=.137+.022*j if j<5 else .099+.028*(j-5)
        r=.059+.019*sin(j*5.318)
        m.profile(CORE,x,.168,[(y,r*.41),(y+.043,r)],9,caps=True)
        m.profile(FUNGUS,x,.168,[(y+.031,r),(y+.044,r*1.063),(y+.063,.016)],9,caps=True)
    return m


def litter():
    m=Part()
    rng=Random(37)
    for j in range(78):
        a=rng.random()*tau
        r=.914*rng.random()**.7
        x,z=r*cos(a),r*sin(a)*.697
        p=(x,.003+rng.uniform(-.003,.007),z)
        angle=rng.random()*tau
        size=rng.uniform(.086,.237)
        d=(sin(angle)*size,.011,cos(angle)*size)
        b=(cos(angle)*size*.173, .0, -sin(angle)*size*.173)
        tone=tint(rng.choice((SAPWOOD,CORE,MOSS,OLIVE,YELLOW)),rng.uniform(.63,.873))
        blade(m,p,d,b,.009+.018*rng.random(),tone)
    for j in range(7):
        x,z=rng.uniform(-.63,.63),rng.uniform(-.48,.48)
        m.branch(BARK,(x,.013,z),(x+.156,.021,z+.146*sin(j*4.43)),.009,.006,4)
    return m


def parts():
    return {"StormLog":log(),"DryLeaves":litter()}
