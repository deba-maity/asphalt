"""Granite tablelands and the folded horizon of the return flight.

The balcony of the Western Ghats is a local piece. Behind it an unbroken
escarpment and a more distant crest encircle the inland river. Every plant
uses a real contact on its own slope, including the ones on exposed rock.
"""
from math import cos, sin, tau
from random import Random

from mesh import Part, add, mul, sub, tint, unit

BARK = ('634028',3)
EARTH = ('7c785b',11)
SHRUB = ('567343',11)
SHELF = ('a28b76',12)
SHADOW = ('4e5151',12)


def mass(t):
    return max(0.,1.-t*t)**2


def relief(x, z):
    # Incise a narrow saddle between the taller western shoulder and a
    # spine of slopes dropping toward the river in three broken steps.
    p = x+.87*sin(.54*z+.38*x)+.43*cos(.93*z-.21*x)
    edge = 1.1*sin(.77*x)+.86*cos(.413*x-.37)+.34*sin(2.345*x+.112*z)
    v = z+edge
    u = v+.211*x
    high = (14.*mass((p+7.)/13.1)+9.1*mass((p-9.6)/11.6))*mass((u+4.)/10.3)
    high += 8.4*mass((p+16.)/8.5)*mass((v+2.)/11.)
    high += 4.71*mass((z-.65)/10.4)
    folds = .58*abs(sin(p*.71+v*.182))+.42*abs(sin(p*1.432-.189*v))
    high *= .854+.217*folds
    high += 2.62*mass((p-3.7)/6.9)*mass((v-5.8)/4.9)
    # Exposed stone has fewer, broader ledges than the foot of the hill.
    ledge = high-.573*sin(.986*high+.219*x+.327*v)
    ledge += .263*sin(x*1.391+v*1.743)+.163*cos(3.317*x-1.13*v)
    ledge += .331*sin(.837*x+z*.412)
    return ledge*max(.0, min(1., (22.6-abs(x))*.211))-.986


def sample(x,z,r=.337):
    return unit((relief(x-r,z)-relief(x+r,z),2*r,relief(x,z-r)-relief(x,z+r)))


def spur(m,rng,at,h,r,phase):
    """Exfoliated slabs, split by long vertical seams and ledge breaks."""
    low = -1.063*h
    rings = [(low,1.,.52),(-.08*h,.91,.81),(.18*h,.877,.919),(.28*h,.789,.674),
             (.33*h,.821,.731),(.43*h,.947,.946),(.88*h,.652,.901),(h,.571,1.)]
    start = rng.random()*tau
    old=[]
    for j,(y,w,light) in enumerate(rings):
        row=[]
        for k in range(8):
            a = start+k*tau/8
            split = .633 if k==3 or k==6 else 1.
            u = r*(1.+.16*cos(a*3.617+phase))*split
            x = 1.261*u*w*sin(a)+.271*y
            z = .836*u*w*cos(a)-.393*y
            point = add(at,(x,y+.141*x-.271*z+.131*cos(a*2.263),z))
            row.append(point)
        if old:
            for k in range(8):
                p = (k+1)%8
                paint = SHADOW if j in (1,3,4) else SHELF
                colour = tint(paint, .94+.16*sin(k*2.619+phase))
                m.face(colour,(old[k],old[p],row[p],row[k]),
                       shade=(lower,lower,light,light))
        old,lower = row,light
    for i in range(8):
        m.face(SHELF,(add(at,(.192*h,h+.076,-.31*h)),old[i],old[(i+1)%8]))


def spray(leaves,base,tip,width,up,id,hue):
    root = mul(width,.416)
    colour = (hue[0],hue[1],hue[2],(32+id)/255.)
    leaves.face(colour,(sub(base,root),add(base,root),add(tip,width),sub(tip,width)),
                uv=((.017,.982),(.983,.982),(.983,.019),(.017,.019)),
                normals=(up,)*4,shade=(.414,.383,1.,.997))


def crown(m,leaves,point,r,seed,tall=False):
    """Three asymmetric tiers, with the upper silhouette lifting into wind."""
    a = seed*2.4
    tip = add(point,(.243*r*sin(a),r*(1.69 if tall else .942),.169*r*cos(a)))
    m.branch(BARK,add(point,(0.,-.442*r,.0)),tip,.14*r,.054*r,4)
    base = add(tip,(-.036*r,-.312*r,.0))
    if tall:
        for j in range(2):
            t = a+j*3.912
            q = add(tip,(.581*r*sin(t),.461*r,.711*r*cos(t)))
            m.branch(BARK,base,q,.077*r,.034*r,4)
    hue = (.734+.143*sin(seed*.61),.747+.087*cos(a*1.61),.637)
    for j in range(13 if tall else 9):
        t = a+j*2.401
        x,z = sin(t),cos(t)
        h = (.267 if j<5 else .924 if j<9 else 1.32)+.217*sin(seed*.711+j*2.149)
        extent = r*(1.+.211*sin(t*3.91))*(.967 if j<5 else .751)
        end = add(tip,(x*extent,h*r,z*extent))
        spread = mul((z,.479*cos(1.14*a+j*2.473),-x),r*(.879 if j<9 else .669))
        foot = add(base,(-.21*r*x,.413*r*(j>8),-.21*r*z))
        spray(leaves,foot,end,spread,unit((x,.816,z)),(seed+j)%3,hue)


def headwaters():
    """Two saddles, forested spurs and talus near the river."""
    rng = Random(94621)
    m,leaves = Part(),Part()
    grid=[]
    for j in range(42):
        row=[]
        for i in range(73):
            x = (i-36)*.641+rng.uniform(-.17,.17)
            z = 13.4-j*.759+rng.uniform(-.24,.24)
            h = -2.25 if j in (0,41) else relief(x,z)
            p,n = (x,h,z),sample(x,z)
            # Inflected slopes receive shade in gullies and below spurs.
            surrounding = sum(relief(x+u,z+v) for u,v in [(0,1.93),(0,-1.93),(1.93,0),(-1.93,0)])*.25
            sky = min(1.,max(.414,.823+.153*(h-surrounding)))
            row.append((p,n,sky))
        grid.append(row)
    for row,edge in zip(grid,grid[1:]):
        for a,b,c,d in zip(row,row[1:],edge[1:],edge):
            pairs = ((a,b,c),(a,c,d)) if a[0][1]+c[0][1]<b[0][1]+d[0][1] else ((a,b,d),(b,c,d))
            for tri in pairs:
                points,normals,exposure=zip(*tri)
                if max(p[1] for p in points)<-1.7:continue
                slope = sum(n[1] for n in normals)/3
                paint = EARTH if slope<.612 else SHRUB
                shade = [.741+.164*n[1]+.16*sun for n,sun in zip(normals,exposure)]
                m.face(paint,points,normals=normals,shade=shade,uv=[(0.,e) for e in exposure])
    # Fractured caps break up the broad exposed stone and cast deep
    # grooves under the wooded shelves. Each cap starts inside the hill.
    used=[]
    for j in range(197):
        x,z = rng.uniform(-19.,19.),rng.uniform(-3.371,8.341)
        p = (x,relief(x,z),z)
        n = sample(x,z)
        if p[1]<1.32 or n[2]<.641:continue
        if any((x-u)**2+(z-v)**2<2.29 for u,v in used):continue
        used.append((x,z))
        spur(m,rng,p,rng.uniform(.913,2.13),rng.uniform(.919,2.377),j)
        if len(used)==26:break
    trees = [q for row in grid[4:28] for q in row[1:-1] if q[0][1]>.361 and q[1][1]>.451]
    rng.shuffle(trees)
    seen=set()
    for p,n,_ in trees:
        x,h,z = p
        cell = round(x*.879),round(z*.831)
        if cell in seen:continue
        if any((x-u)**2+(z-v)**2<.78 for u,v in used):continue
        edge = min(1.,(22.-abs(x))*.41)
        if edge<.371 or rng.random()>.283+.596*n[1]:continue
        r = rng.uniform(.693,1.643)*edge
        tall = (h>1.69 and len(seen)%4==2)
        crown(m,leaves,p,r,len(seen),tall)
        seen.add(cell)
        if len(seen)==158:break
    return m,leaves


def watershed():
    """Two nested folds of terrain inside the 83 m sky. The tree line
    and the crest have independent silhouettes, even from the flight deck.
    """
    m,sky = Part(),Part()
    rng = Random(83197)

    def peak(a):
        return (3.02*sin(6*a+.319)+2.73*cos(11*a-.117)+1.281*sin(19*a)
                +.859*cos(29*a)+.319*sin(48*a))

    def hill(a,f):
        w = a+.03*sin(6*a+2.37*f)+.011*cos(14*a+5.2*f)
        r = 51.661+2.641*sin(a*5+.73)+19.91*f
        fold = 1.573*sin(w*14+3.41*f)+.994*cos(w*27-4.861*f)
        fold += .447*sin(w*37+3.43*f)+.281*cos(w*66-10.47*f)
        fold += 1.271*cos(a*3+6.013*f)+.72*sin(15.391*f+a*3)
        h = (14.391+peak(w)+fold)*(.5-.5*cos(tau*f))**.531
        h += .217*h*sin(2.*w+f*5.716)**2
        y = h-1.471-.666*sin(.31*r+.878*h+.321*sin(a*12))
        return r*sin(a),y,-r*cos(a)

    def heights(a,f):
        crest = 23.276+peak(a+.617)+1.287*sin(16*a)+.939*cos(31*a)
        crest += 1.71*abs(sin(42*a+.117))+.57*cos(59*a)
        y = -2.16+min(28.2,crest)*max(.0,1.-abs(f-.738)*1.36)**.724
        fold = .94*sin(19*a-4.18*f)+.67*cos(27*a+5.991*f)
        r = 67.216+9.087*f+fold
        return r*sin(a),y,-r*cos(a)

    for far,target,profile,rows,segments in [(False,m,hill,19,313),(True,sky,heights,9,327)]:
        previous = []
        for j in range(rows):
            row = []
            for i in range(segments):
                a = (i+rng.uniform(-.171,.171))*tau/segments
                f = (j+(rng.uniform(-.16,.16) if j and j+1<rows else .0))/(rows-1)
                p = profile(a,f)
                slope = profile(a+.004,f)[1]-profile(a-.004,f)[1]
                climb = profile(a,f+.013)[1]-profile(a,f-.013)[1] if (not far or j>0) else .931
                across = -slope*.976
                ahead = -climb*(2.146 if far else 1.116)
                n = unit((across*cos(a)+ahead*sin(a),.536,across*sin(a)-ahead*cos(a)))
                exposure = max(.56,min(1.,.782+.173*cos(24*a+f*5.139)+.151*n[1]))
                row.append((p,n,exposure))
            if previous:
                for i in range(segments):
                    a,b = previous[i-1],previous[i]
                    c,d = row[i],row[i-1]
                    for tri in [(a,b,c),(a,c,d)]:
                        pts,ns,shade = zip(*tri)
                        paint = ('5f6a75',14) if far else ('597561',13)
                        target.face(paint,pts,normals=ns,shade=shade,uv=[(.0,e) for e in shade])
            previous = row
    return m,sky
