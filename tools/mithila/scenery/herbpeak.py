"""The same medicine-bearing summit at the root, in flight and in camp.

Hanuman's palm tracks ray 2 on the underside, using summit_range.ridge.
Sushena plucks his sprig from (2.148, 1.424, .96) relative to the base.
Keep both supports exact even when the ledge is enlarged for the lift.
"""
from math import cos, sin, tau
from random import Random

from alpine import BARK, cedar, flower, rosette
from himalayan import GNEISS, SLATE, massif
from mesh import Part, add, mul, tint, cross, unit
from medicinals import blossom

LOAM = ('707447', 5)
SOIL = ('775038', 5)
SCHIST = ('614545', 0)
QUARTZ = ('a28b77', 0)
IRON = ('544452', 0)
GOLD = ('e7a657', 4)
ROOT = ('a6774b', 1)
N = 84


def curve(a,b,t):
    return add(mul(a,1.-t),mul(b,t))


def ridge(i):
    """Exactly the coarse fracture the palm traces during summit_rise."""
    a = tau*i/28.
    grain = cos(1.317*i)+.53*sin(3.167*i)
    ledge = sin(2.*a)+.56*sin(5.*a)+.43*grain
    rim = 2.379+.155*ledge
    profile = [(0.,0.),(.091,0.),(.413+.051*grain,.183+.044*ledge),
               (1.234+.154*ledge,.463+.101*grain),
               (rim-.246+.073*grain,.864+.157*ledge),
               (rim+.039*grain,1.187+.091*grain),(rim,1.424)]
    return [(r*cos(a),h,r*sin(a)) for r,h in profile]


def fracture(m):
    """Eroded underside, broken bedding and a level lip around the herb."""
    strips = []
    for k in range(N):
        a = tau*k/N
        a0,a1 = ridge(k//3),ridge((k//3+1)%28)
        line = [curve(p,q,k%3/3) for p,q in zip(a0,a1)]
        # 23 cm of clearance either side of the protected palm course.
        margin = min(1.,max(.0,(abs(k-6)-1.)/3.))
        ray = (cos(a),0,sin(a))
        row = [line[1]]
        for j in range(1,6):
            for t in [.318,.738,1.]:
                raw = curve(line[j],line[j+1],t)
                tooth = .49*sin(19*a+j*1.346)+.416*cos(31*a-t*4.314)+.28*cos(a*7+t)
                fault = .317*sin(17*a+2.41*j)+.561*sin(12*a-.734*j+.718*t)
                width = (.041+.116*min(1.,(j+t)*.37))*margin
                run = width*tooth*(.136 if j==1 else .836)
                rise = width*fault*(.289 if j==1 else 1.)
                if j==5:
                    rise *= 1.-t
                    run *= .714
                row.append(add(raw,add(mul(ray,run),(.0,rise,.0))))
        strips.append(row)
    for i in range(N):
        a = i*tau/N
        here,following = strips[i],strips[(i+1)%N]
        m.face(SCHIST,[(0.,0.,0.),here[0],following[0]],shade=(.773,.887,.887))
        for j in range(1,len(here)):
            stain = .413*cos(7*a+.67*j)+.317*sin(11*a-.717*j)+.227*cos(23*a)
            dye = [SCHIST,SCHIST,GNEISS,IRON,SLATE,SCHIST,GNEISS,SCHIST,IRON,
                   GNEISS,SCHIST,SLATE,GNEISS,SOIL,LOAM][j-1]
            if j in [4,8,12] and stain>.434:
                dye = GOLD if j==12 else QUARTZ
            dark = .59 if j in [5,9,13] else .767
            m.face(tint(dye,.959+.219*stain),[here[j-1],here[j],following[j],following[j-1]],
                   shade=(dark,.963,.913,.953*dark))
        c,d = here[-1],following[-1]
        # Flat outer lip protects the doctor's sprig. The centre lies
        # under three rocky tors and receives less indirect light.
        r = add(mul(c,.721),(0,1.424*.279,0))
        s = add(mul(d,.721),(0,1.424*.279,0))
        m.face(LOAM,[c,r,s,d],shade=(.967,.798,.811,.988))
        m.face(LOAM,[r,(0,1.424,0),s],shade=(.78,.431,.837))
    return strips


def dent(m,rng,foot,direction,depth,radius,paint):
    """A fractured sliver of stone tapering to a broken, angular edge."""
    axis = unit(direction)
    u = unit(cross(axis,(1.,0.,0.)))
    v = cross(axis,u)
    ring = []
    for i in range(5):
        a = (i+rng.uniform(-.216,.216))*tau/5
        edge = add(mul(u,cos(a)),mul(v,.643*sin(a)))
        ring.append(mul(edge,radius*rng.uniform(.719,1.317)))
    last = []
    for t,span in [(-.68,.913),(.414,1.),(.784,.539),(1.,.336)]:
        row = []
        for radial in ring:
            point = add(mul(axis,depth*(t+rng.uniform(-.133,.119))),mul(radial,span))
            row.append(add(foot,point))
        if last:
            for j in range(5):
                shade = (.467,.561,.876,.797) if t<.5 else (.719,.574,.97,.934)
                m.face(tint(paint,rng.uniform(.876,1.124)),
                       [last[j-1],last[j],row[j],row[j-1]],shade=shade)
        last = row
    for j in range(2,5):
        m.face(paint,[row[0],row[j-1],row[j]])


def crags(m,strips):
    # Chipped pillars splay outward where earth and stone came away.
    rng = Random(21367)
    for i in range(N):
        if 1<=i<=11:continue
        a = tau*i/N
        d = (cos(a),0.,sin(a))
        for k in range(rng.choice([0,1,1,2,3])):
            j = rng.randint(6,13)
            p = strips[i][j]
            direction = add(mul(d,rng.uniform(.214,.836)),(.0,-1.,.0))
            h = (.514+.486*cos(a*5+1.476))*rng.uniform(.239,.514)+.079
            h = min(h,p[1]-.156)
            if h<.083:continue
            r = rng.uniform(.124,.329)
            paint = rng.choice([IRON,SCHIST,GNEISS,SLATE])
            dent(m,rng,p,direction,h,r,paint)
        if i%3==0 or sin(a*4.17)<-.652:
            # Cascades of frost-marked stone interrupt the flat lip.
            p = add(strips[i][-1],mul(d,-.096))
            direction = add(mul(d,rng.uniform(.187,.798)),(.0,1.,.0))
            h = rng.uniform(.126,.438)
            dent(m,rng,p,direction,h,rng.uniform(.076,.24),GNEISS)
            for _ in range(2):
                p = add(p,(-.138*sin(a),-.046,.138*cos(a)))
                dent(m,rng,p,direction,.77*h,rng.uniform(.074,.183),SLATE)
        if rng.random()<.713:
            r = rng.uniform(.674,1.11)
            p = (cos(a)*r,1.389,sin(a)*r)
            axis = add(mul(d,rng.uniform(.263,.862)),(.0,1.,.0))
            paint = GNEISS if i%2 else SLATE
            dent(m,rng,p,axis,rng.uniform(.276,.711),rng.uniform(.201,.461),paint)


def trailing_leaves(m,strips):
    rng = Random(713)
    for i in range(N):
        if 4<=i<=8:continue
        a = tau*i/N
        rim = strips[i][-1]
        d = (cos(a),0.,sin(a))
        crosswise = (-sin(a),0.,cos(a))
        if rng.random()<.64:
            tip = add(rim,mul(d,-.042))
            rosette(m,tip,rng.uniform(.397,.883),a*13.49,leaves=7)
        if rng.random()>.431:continue
        for j in range(5):
            p = add(rim,mul(crosswise,.031*j))
            root = add(p,mul(d,-.087))
            start = add(p,add(mul(d,.076),(.0,rng.uniform(.03,.076),.0)))
            fall = .286+.172*sin(a*7.138)+rng.uniform(.0,.334)
            end = add(p,add(mul(d,.147),(.0,-fall,.0)))
            edge = mul(crosswise,.063)
            dye = tint(LOAM,rng.uniform(.72,1.25))
            m.face(dye,[root,add(start,edge),start])
            for n in range(5):
                mid = curve(start,end,(n+.42)/5.)
                left = add(mid,mul(edge,-.836+.134*n))
                right = add(mid,mul(edge,1.496-.17*n))
                point = add(mid,add(mul(d,.087),(.0,-.27*fall,.0)))
                top = curve(start,end,n/5.)
                m.face(dye,[top,left,point,right],shade=(.476,.797,1.,.717))


def torn_roots(m,strips):
    """Wrapped roots break at different depths and expose warm sapwood."""
    rng = Random(71316)
    for i in (0,13,16,22,27,31,39,44,51,62,65,71,78):
        a = tau*i/N
        ray = (cos(a),0,sin(a))
        side = (-sin(a),0,cos(a))
        root = add(strips[i][-1],mul(ray,-.411))
        last = root
        depth = rng.uniform(.32,.751)
        radius = rng.uniform(.014,.041)
        for k in range(8):
            t = k/7.
            if k<3:
                tip = add(root,add(mul(ray,.218*k),(.0,.032*sin(1.53*k),.0)))
            else:
                tip = add(strips[i][-1],add(mul(ray,.138+.042*cos(i+5.84*t)),
                                            (.0,-depth*(t-.274),.0)))
            tip = add(tip,mul(side,.083*sin(9*t+.162*i)))
            if k:
                m.branch(BARK if k<7 else ROOT,last,tip,radius*(1.14-t),radius*(1.07-t),5)
                if k in [4,6]:
                    twig = add(tip,add(mul(side,rng.uniform(-.117,.133)),
                                       (rng.uniform(-.037,.033),-.131,.037)))
                    end = add(twig,add(mul(side,.071),(.0,-.153,.0)))
                    m.branch(ROOT,tip,twig,radius*.414,radius*.191,4)
                    m.branch(BARK,twig,end,radius*.191,.002,4)
            last = tip
        # Tapered stone spurs beneath the clumps of earth.
        p = strips[(i+1)%N][10]
        v = add(p,add(mul(ray,-.131),(.0,-.167-.113*cos(3*a),.0)))
        m.branch(SLATE,p,v,.113,.016,5)


def crown(m):
    # The three bearings Hanuman found from the lookout, in miniature.
    massif(m,(.086,1.308,.257),1.051,1.367,.803,2,segments=21)
    massif(m,(-.862,1.32,-.334),.871,1.132,.713,1,segments=19)
    massif(m,(.934,1.284,-.216),.794,1.041,.679,0,segments=18)
    rng = Random(1519)
    for i in range(33):
        a = tau*i/33+.136
        r = 1.716+.146*cos(5.142*i)
        p = (r*cos(a),1.417,r*sin(a))
        if i in (4,12,15,18,26):
            cedar(m,p,rng.uniform(.561,1.184),a,snow=True,tiers=7)
        elif i%3==2:
            flower(m,p,rng.uniform(.639,.993),i%4,a*1.414)
        else:
            rosette(m,p,rng.uniform(.543,.799),a+.818)
        for j in range(2):
            v = a+.054*j+.067
            q = (1.961*cos(v),1.414,1.961*sin(v))
            rosette(m,q,rng.uniform(.236,.511),v,leaves=5)


def parts():
    m = Part()
    strips = fracture(m)
    torn_roots(m,strips)
    crags(m,strips)
    trailing_leaves(m,strips)
    crown(m)
    sprig = Part()
    blossom(sprig,(0,0,0),.628,1,.816,large=True)
    return {"HerbCrest":m,"RecoveryStem":sprig}
