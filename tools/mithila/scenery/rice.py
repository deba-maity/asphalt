"""Small irrigated plots between the four inland cooking fires.

Field coordinates are shared with the shaped terrain in home_delta. Banks,
water, shoots and ear tips bend around the same curved bund. Do not place
a tall stem on the public path through the middle of a plot.
"""
from math import cos, sin, tau
from random import Random

from mesh import Part, add, mul, sub, tint

CLAY = ('9c7042',0)
MUD = ('5e4731',0)
TURF = ('727f34',1)
WATER = ('476b69',2)
CANE = ('c89157',6)
TWINE = ('543d25',6)
RIPE = ('d59834','ccaf48','ceb94a','b98a2e')
YOUNG = ('749934','799346','537d38','a9b94f')


def boundary(u,v,k,width,depth,inset=0.):
    # Offset a rounded quadrangle by the valley's drainage line.
    x = u*(width*.5-inset-.619*v**4)
    x += .276*sin(1.947*v+1.41*k)+.493*(v*v-.653)
    if k==3:
        # The next terrace steps up behind this eastern bank.
        x-=.613*max(.0,u)**2
    z = v*(depth*.5-inset-.527*u**4)
    z += .481*cos(2.72*u+k*1.681)+.139*sin(5.617*u-.314*k)
    return x,z


def section(m, t, profile, rings, last, pitch):
    if not last:return
    for i in range(len(profile)-1):
        a,b = last[i:i+2]
        c,d = rings[i:i+2]
        paint = profile[i+1][2]
        colour = tint(paint,.957+.093*sin(t*2.991))
        shade = (profile[i][3],profile[i+1][3],profile[i+1][3],profile[i][3])
        m.face(colour,(a,b,d,c),uv=[(pitch-1.,0.),(pitch-1.,1.),(pitch,1.),(pitch,0.)],
               shade=shade)


def field(m,f,k):
    x,z,w,d,h,yaw = f
    edge = []
    for i in range(16):edge.append((-1.+i/8,-1.))
    for i in range(8):edge.append((1.,-1.+i/4))
    for i in range(16):edge.append((1.-i/8,1.))
    for i in range(8):edge.append((-1.,1.-i/4))
    profile = [(-.16,-.53,MUD,.31),(-.134,.031,CLAY,.613),
               (.009,.221,TURF,.871),(.216,.233,TURF,1.073),
               (.342,.124,CLAY,.814),(.413,.097,MUD,.569)]
    last=[]
    with m.place((x,h,z),yaw):
        for i,(u,v) in enumerate(edge+edge[:1]):
            t = tau*(i%len(edge))/len(edge)
            points=[]
            for j,(inset,y,_,_) in enumerate(profile):
                dx,dz=boundary(u,v,k,w,d,inset)
                delta=.037*sin(6*t+k)+.028*cos(11*t-k*.74) if j in (1,2,3) else 0.
                points.append((dx,y+delta,dz))
            if last:
                section(m,t,profile,points,last,i)
                foot,tip = last[-1],points[-1]
                m.face(WATER,(foot,tip,(.0,.097,.0)),shade=(.481,.511,.931))
            last=points
        # A narrow raised strip crosses the farm at the sluice.
        line = .239*sin(k*2.418)
        last=[]
        profile = [(-.166,.091,MUD,.473),(-.081,.18,CLAY,.914),
                   (.078,.179,TURF,1.026),(.164,.088,MUD,.619)]
        for j in range(11):
            v = j/5.-1.
            dx,dz=boundary(line,v,k,w,d,.164)
            points=[(dx+offset,y,dz) for offset,y,_,_ in profile]
            section(m,v,profile,points,last,j)
            last=points
        outlet = 1. if k%2==0 else -1.
        u,v=boundary(line,outlet,k,w,d,.114)
        for s in [-1.,1.]:
            with m.place((u+.274*s,.0,v)):
                m.branch(CANE,(0.,-.074,.0),(.027,.746,.0),.046,.039,5,caps=True)
                m.profile(TWINE,.027,.0,[(.558,.064),(.637,.071)],5)
        for j in range(2):
            m.box(CANE,(u,.284+j*.119,v),(.745,.126,.079))
        m.branch(CANE,(u-.369,.616,v),(u+.395,.616,v),.064,.049,5)


def blade(m,root,h,a,reach,width,hue):
    """A creased leaf with a wide heel and a fine, overhanging point."""
    out = sin(a),0.,cos(a)
    tangent = mul((cos(a),0.,-sin(a)),width)
    bend = add(root,add((0.,h*.687,0.),mul(out,.39*reach)))
    tip = add(root,add((0.,h,.0),mul(out,reach)))
    heel = mul(tangent,.329)
    m.face(hue,[sub(root,heel),add(root,heel),add(bend,tangent),sub(bend,tangent)],
           uv=[(0.,0.),(1.,0.),(1.,.687),(0.,.687)],shade=(.39,.47,.882,.913))
    m.face(hue,[sub(bend,tangent),add(bend,tangent),tip],
           uv=[(.0,.687),(1.,.687),(.5,1.)],shade=(.913,.882,1.179))


def grain(m,root,height,a):
    # A narrow stem carries a bowed head of hanging grain.
    out = (sin(a),0.,cos(a))
    stem = add(root,(0.,height,.0))
    tip = add(stem,mul(out,.311))
    tip = add(tip,(0.,-.186,.0))
    across = (.06*cos(a),.013,-.06*sin(a))
    heel = mul(across,.291)
    m.face(('d6b141',4),[sub(root,heel),add(root,heel),add(stem,heel),sub(stem,heel)],
           uv=[(0.,0.),(1.,0.),(1.,1.),(0.,1.)])
    m.face(('f7d16e',5),[sub(stem,across),add(stem,across),tip],
           uv=[(0.,1.),(1.,1.),(.5,.922)])


def harvest(m,f,k,rng):
    x,z,w,d,h,yaw=f
    ripe = k%3==0
    colours = RIPE if ripe else YOUNG
    count = 9 if k in (1,3,6) else 8
    with m.place((x,h,z),yaw):
        for j in range(count):
            v = (j+.5)*2./count-1.
            for i in range(19):
                u = (i+.419+.183*(j%2))*2./19.-1.
                if abs(u-.239*sin(k*2.418))<.083:continue
                px,pz=boundary(u,v,k,w,d,.493)
                root = px+rng.uniform(-.079,.079),.081,pz+rng.uniform(-.064,.064)
                hue = rng.choice(colours)
                height = .493+.082*sin(1.39*px+pz)+.067*cos(1.729*pz+k)
                height *= (.84 if k==1 else 1.131 if ripe else 1.)*rng.uniform(.867,1.234)
                for t in range(4):
                    a = .693*i+j*1.491+t*2.4
                    radius = .201+.081*cos(a)+.073*sin(i*1.94+t*2.31)
                    leaf = height+.093*sin(.753*i+1.141*t)
                    blade(m,root,leaf,a,radius,rng.uniform(.077,.119),(hue,3))
                if ripe and (i+j)%3!=0:
                    grain(m,root,height*1.099,1.321*i+2.4*j)


def parts(farms):
    ground,rice=Part(),Part()
    rng=Random(1213)
    for k,f in enumerate(farms):
        field(ground,f,k)
        harvest(rice,f,k,rng)
    return {"InlandFields":ground,"RiceHeads":rice}
