"""Nala's sled, in the same local axes as the bridge haul animation."""
from math import sin, cos
from mesh import Part, tint

GRANITE = ('716a67', 11)
HEART = ('c28b4e', 3)
SAL = ('7c4330', 3)
FIBRE = ('c99052', 3)
BINDING = ('7e3921', 3)


def boulder():
    # The unbroken faces at front and back carry the straps. Cut the
    # sides back in steps, with dark seams at old fracture planes.
    m = Part()
    courses = [(-1.049,.89,.786,.49), (-.944,1.037,.984,.714),
               (-.546,1.233,1.151,.87), (-.21,1.297,1.232,.91),
               (-.148,1.254,1.196,.68), (-.109,1.269,1.221,.873),
               (.527,1.219,1.124,1.), (.842,1.061,.977,.93), (1.062,.773,.691,1.)]
    shape = [(-.683,1.),(.684,1.),(.882,.798),(.917,.121),(1.,-.284),
             (.719,-.937),(.631,-1.),(-.702,-1.),(-.823,-.742),
             (-1.,-.182),(-.927,.435),(-.836,.795)]
    n = len(shape)
    last = []
    for j,(h,width,depth,gain) in enumerate(courses):
        rim = []
        for i,(u,v) in enumerate(shape):
            raw = abs(v)<.99 and j not in (0,len(courses)-1)
            x = u*width+.093*sin(7.6*i+1.573*j) if raw else u*width
            y = h+.079*sin(i*4.77)+.009*cos(j*1.62) if raw else h
            rim.append((x,y,v*depth))
        for i in range(n):
            k = (i+1)%n
            paint = tint(GRANITE,.939+.088*sin(i*4.21+.329*j))
            if last:
                m.face(paint,[last[i],last[k],rim[k],rim[i]],shade=(value,value,gain,gain))
            if j in (0,len(courses)-1):
                m.face(paint,[(0,h,0),rim[i],rim[k]],reverse=j==0)
        last,value = rim,gain
    for sign in (-1,1):
        for strand in range(3):
            x = sign*(.387+.059*strand)
            cord = FIBRE if strand!=1 else BINDING
            for side in (-1,1):
                path = [(x,-1.143,side*1.071)]
                path.extend((x,y,side*(depth+.023)) for y,_,depth,_ in courses[1:])
                path.append((x,1.086,0))
                for a,b in zip(path,path[1:]):
                    m.branch(cord,a,b,.035,.035,7,caps=True)
        for side in (-1,1):
            for j in range(5):
                y = .106+.047*j
                z = side*(1.244-.15*(y+.11))
                m.branch(BINDING,(.337*sign,y,z),(.559*sign,y,z),.056,.054,7)
    return m


def carriage():
    sled = Part()
    for s in (-1,1):
        sled.branch(SAL,(1.073*s,0,1.286),(1.073*s,0,-1.295),.119,.118,10,caps=True)
    for i in range(5):
        z = 1.045-i*.516
        sled.branch(HEART,(-1.217,0,z),(1.217,0,z),.085,.085,9,caps=True)
        for s in (-1,1):
            for j in range(3):
                y = .022+.049*j
                sled.branch(FIBRE,(1.038*s,y,z-.114),(1.117*s,y,z+.114),.029,.03,6)
    return sled


def roller():
    m = Part()
    m.branch(SAL,(-1.724,0,0),(1.724,0,0),.172,.172,14,caps=True)
    for s in (-1,1):
        m.branch(HEART,(1.715*s,0,0),(1.737*s,0,0),.155,.154,14,caps=True)
        for k in range(4):
            x = (1.491+k*.03)*s
            m.branch(FIBRE,(x,0,0),(x+.026*s,0,0),.182,.184,12,caps=True)
    return m


def lever():
    m = Part()
    m.profile(HEART,0,0,[(-1,1.17),(-.49,1.01),(.665,.931),(.986,.997),(1,.877)],11,caps=True)
    for j in range(9):
        base = .653+.037*j
        m.profile(FIBRE if j%4 else BINDING,0,0,[(base,.973),(base+.019,1.067),(base+.034,.982)],11)
    return m


def parts():
    return {"QuarryStone":boulder(), "Sledge":carriage(), "Roller":roller(), "Lever":lever()}
