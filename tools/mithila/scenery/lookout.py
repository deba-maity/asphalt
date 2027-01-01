"""The view from Lanka's throne hall. A second instance of the district
is turned through pi for the opposite windows. Local +X points outside.
"""
from math import sin, cos, pi, tau
from random import Random

from mesh import Part, tint, add

CLAY = ("ac6445", 0)
SAND = ("d08b56", 0)
TILE = ("644253", 1)
DARK = ("373142", 2)
GILD = ("ffca63", 3)
BRASS = ("ac6e37", 3)
LANTERN = ("ffb248", 4)
SKY = ("ffffff", 5)
SILK = ("b42e2c", 6)
PEAK = ("614752", 7)


def lanterns(m, y, radius, rng, n, phase, front):
    # Lit openings look toward the audience. They have a real projecting
    # sill even on the smaller, further towers.
    for j in range(n):
        a = (j+.5)*tau/n+phase
        if front and sin(a)>.36:
            continue
        lip = radius*cos(pi/n)
        w = .421*radius*sin(pi/n)
        h = min(.734,2.41*w)
        with m.place(yaw=a):
            body = tint(LANTERN,rng.uniform(.641,1.27)) if rng.random()>.31 else DARK
            m.box(body,(0,y,lip+.003),(w*1.56,h*1.63,.041))
            m.face(body,[(-w*.79,y+h*.813,lip+.0245),(w*.79,y+h*.813,lip+.0245),
                         (0,y+h*1.34,lip+.0245)])
            if radius>1.18:
                m.box(BRASS,(0,y-h*.83,lip+.014),(w*2.27,.089,.17))


def lookout(m,base,size,yaw,style,seed):
    r = Random(seed)
    plaster = tint(SAND if style==1 else CLAY,r.uniform(.71,1.16))
    with m.place(base,yaw,size):
        n = 8 if style!=2 else 6
        phase = pi/n
        m.profile(plaster,0,0,[(-7,1.41),(-1.21,1.41),(-1.1,1.52),(-.994,1.37),
                               (.96,1.37),(1.019,1.589),(1.219,1.59)],n,phase=phase)
        m.profile(BRASS,0,0,[(1.173,1.597),(1.223,1.609)],n,phase=phase)
        lanterns(m,-.13,1.37,r,n,phase,True)
        if style==0:
            m.profile(TILE,0,0,[(1.209,1.781),(1.32,1.608),(2.081,.69),(2.109,.634)],n)
            m.profile(SAND,0,0,[(2.08,.637),(2.861,.637)],n)
            lanterns(m,2.36,.637,r,n,0.,False)
            m.profile(GILD,0,0,[(2.816,.853),(2.997,.676),(3.581,.127)],n)
            cap = 3.524
        elif style==1:
            m.profile(CLAY,0,0,[(1.211,1.603),(1.374,1.13),(1.589,1.119)],12,caps=True)
            m.profile(TILE,0,0,[(1.491,1.152),(1.867,1.227),(2.292,1.014),
                                (2.669,.667),(2.873,.311),(3.086,.117)],12)
            for i in range(6):
                with m.place(yaw=i*tau/6):
                    m.branch(BRASS,(.0,1.593,1.181),(.0,2.284,1.031),.044,.031,4)
                    m.branch(BRASS,(.0,2.284,1.031),(.0,3.109,.111),.033,.023,4)
            cap = 3.031
        else:
            m.profile(TILE,0,0,[(1.191,1.609),(1.41,1.416),(1.823,1.081),
                                (1.924,1.208),(2.372,.879),(2.494,1.),
                                (2.933,.711),(3.019,.806),(3.753,.261)],n)
            cap = 3.64
        m.profile(GILD,0,0,[(cap,.204),(cap+.141,.273),(cap+.363,.147),
                             (cap+.544,.211),(cap+.892,.04)],8)
        if style==2:
            m.branch(BRASS,(0,cap+.87,0),(0,cap+2.137,0),.035,.019,5)
            for j in range(7):
                x = j*.262
                h = cap+2.109-.168*x+.048*cos(j*1.313)
                top = (.137*sin(j*1.466),h,x)
                lower = add(top,(.0,-.549*(1.-x*.447),.0))
                if j:
                    m.face(SILK,[a,b,lower,top],uv=[((j-1)/6,0),((j-1)/6,1),(j/6,1),(j/6,0)])
                a,b = top,lower


def view():
    m = Part()
    r = Random(3991)
    for layer, (distance, n, scale, step) in enumerate([(13.44,9,.83,4.68),
                                                       (21.77,10,1.21,6.16),
                                                       (32.11,11,1.68,8.932)]):
        for i in range(n):
            z = (i-(n-1)*.5)*step+r.uniform(-.49,.49)
            x = distance+r.uniform(-.862,1.224)
            h = r.uniform(-2.694,.261)+.168*layer
            width = scale*r.uniform(.817,1.26)
            if layer==1 and i in (2,6):
                width *= 1.417
            lookout(m,(x,h,z),width,.21*sin(i*3.814), (i+layer)%3, 33*i+218*layer)
            m.box(tint(CLAY,r.uniform(.611,.867)),(x,-4.271,z),(step,5.+.517*h,step*1.036))
    # A lower retaining wall beyond the balcony, broken by short merlons.
    m.box(CLAY,(11.271,-1.63,.0),(.291,4.991,48.))
    m.box(BRASS,(11.216,.881,.0),(.54,.127,48.))
    for i in range(-19,20):
        m.box(SAND,(11.216,1.106,i*1.267),(.421,.476,.813))
    # Back the sightlines at oblique angles. The gradient follows the
    # camera ray, while the foreground and far parapet have independent depth.
    for y in [-8.,33.]:
        m.face(SKY,[(x,y,z) for x,z in [(9.21,-61.),(9.21,61.),(49.,61.),(49.,-61.)]])
    for z in [-61.,61.]:
        m.face(SKY,[(x,y,z) for x,y in [(9.21,-8.),(9.21,33.),(49.,33.),(49.,-8.)]])
    m.face(SKY,[(49.,y,z) for y,z in [(-8.,-61.),(-8.,61.),(33.,61.),(33.,-61.)]])
    for j in range(37):
        z = j*3.21-58.
        h = 3.478+1.643*sin(j*.768)+1.174*cos(j*1.193)+r.random()*.594
        crest = (41.+r.random()*5,h,z)
        foot = (41.,-6.,z)
        if j:
            m.face(PEAK,[start,end,foot,crest])
        start,end=crest,foot
    return m
