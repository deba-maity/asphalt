"""Mala's seed trial. One clump per existing moving MultiMesh instance."""
from math import sin, cos, tau
from random import Random

from ashram import DARK, FIBRE, WOOD, CORD
from contact import contact
from mesh import Part, add, mul, sub

HUSK = ('ffe195', 0)
GRAIN = ('f5ae41', 0)
REED = ('a6804a', 3)
RED = ('9f3219', 6)
LEAF = ('9dba3f', 0)
STEM = ('97a843', 0)


def ear(m,a,p,paint):
    """Widened base and tapered awns. UVs wrap three seed rows around each ear."""
    paint = (paint[0],6)
    ray = (sin(a),0.,cos(a))
    side = (cos(a),0.,-sin(a))
    lean = (.059,.041,-.012)
    rows = []
    rays = [add(mul(side,cos(tau*i/3.)),mul(ray,sin(tau*i/3.))) for i in range(3)]
    for f,r in [(.213,.053),(.734,.041)]:
        mid = add(add(p,(.0,.221*f,.0)),mul(lean,f))
        rows.append([add(mid,mul(n,r)) for n in rays])
    tip = add(add(p,(.0,.241,.0)),mul(lean,1.793))
    lo,hi = rows
    for i in range(3):
        u,v = i/3.,(i+1)/3.
        left,right = rays[i-1],rays[i]
        m.face(paint,[p,lo[i-1],lo[i]],[(u,.0),(u,.213),(v,.213)],
               normals=[(0,-1,0),left,right],shade=(.73,.94,.89))
        m.face(paint,[lo[i-1],hi[i-1],hi[i],lo[i]],
               [(u,.213),(u,.734),(v,.734),(v,.213)],normals=[left,left,right,right],shade=(.94,1.08,1.,.89))
        m.face(paint,[hi[i-1],tip,hi[i]],[(u,.734),(v,1.),(v,.734)],
               normals=[left,(0,1,0),right],shade=(1.08,1.14,1.))


def blade(m,a,root,size):
    ray = (sin(a),0.,cos(a))
    side = (cos(a),0.,-sin(a))
    mid = add(add(root,(.0,.304*size,.0)),mul(ray,.133*size))
    tip = add(add(root,(.0,.168*size,.0)),mul(ray,.367*size))
    width = mul(side,.039*size)
    left,right = sub(mid,width),add(mid,width)
    rib = add(mid,(.0,.023,.0))
    for edge in (left,right):
        m.face(LEAF,[edge,root,rib,tip],[(1.,.5),(.0,.0),(.0,.5),(.0,1.)],
               shade=(.88,.496,1.097,.77))


def millet():
    """130 triangles match the old five sets of 4/5/4-sided rods."""
    m = Part()
    for j in range(5):
        a = 2.51*j
        top = (.19*cos(a),1.357+.237*sin(j*2.797),.119*sin(j*4.93))
        m.branch(STEM,(.0,-.003,.0),top,.016,.008,3)
        ear(m,a,top,HUSK if j%2 else GRAIN)
        blade(m,a,mul(top,.613),1.09-.107*sin(j))
        blade(m,a+2.973,mul(top,.439),.847+.123*cos(j))
    assert len(m.triangles)//3==130
    return m


def tie(m,p,r,paint):
    x,y,z = p
    m.profile(paint,x,z,[(y-.047,r*.94),(y-.037,r),(y+.038,r),(y+.048,r*.946)],10)
    for sign in (-1.,1.):
        m.profile(CORD,x,z,[(y+.021*sign,r),(y+.021*sign+.012,r*1.091)],10)


def trellis():
    m = Part()
    for x in [-4.795,-1.779,1.779,4.795]:
        m.profile(DARK,x,.14,[(-.063,.091),(.096,.092),(.846,.071),
                  (1.253,.064),(1.314,.078),(1.378,.023)],8,caps=True)
        tie(m,(x,1.166,.14),.083,RED)
        tie(m,(x,.229,.14),.094,REED)
    for i in range(4):
        p = (-1.762,.261+i*.227,.14)
        m.branch(FIBRE if i%3 else WOOD,p,add(p,(3.527,0,0)),.045,.041,7,caps=True)
    for side in (-1.,1.):
        for j in range(5):
            x = (.264*j+.259)*side
            m.branch(REED,(x,.157,.111),(x,.986,.111),.024,.019,6,caps=True)
            for h in (.261,.949):
                m.branch(CORD,(x-.043,h+.038,.166),(x+.037,h-.029,.194),.013,.013,5)
    return m


def gate():
    """The pivot remains at x = 0 and the latch at x = 2.963 m."""
    m = Part()
    for j in range(3):
        p = (.0,.331+.276*j,.0)
        q = add(p,(2.963,.0,.0))
        m.branch(WOOD if j==1 else FIBRE,p,q,.057,.062,8,caps=True)
        for k in range(4):
            x = .367+.679*k
            m.branch(DARK,add(p,(x,0,0)),add(p,(x+.027,0,0)),.059,.066,8)
    for j in range(7):
        x = j*.459+.086
        m.branch(DARK,(x,.217,.049),(x,1.071,.049),.029,.024,7,caps=True)
        for y in (.331,.883):
            for side in (-1,1):
                p = (x-.054,y+.052*side,.023)
                mid = (x,y,.094)
                m.branch(CORD,p,mid,.012,.016,5)
                m.branch(CORD,mid,(x+.049,y-.057*side,.023),.016,.012,5)
    for y in (.331,.883):
        m.profile(CORD,.0,.0,[(y-.051,.086),(y-.032,.093),(y+.051,.086)],12)
    m.branch(WOOD,(.065,.295,-.071),(2.841,.918,-.071),.039,.033,6,caps=True)
    return m


def tray(m,rng,h):
    # Rice packed into a coiled reed vessel below the tip of the high shelf.
    m.profile(DARK,.0,.0,[(h,.253),(h+.044,.331),(h+.209,.416),
              (h+.227,.391),(h+.137,.362)],24,caps=True)
    for j in range(5):
        r = .353+.016*j
        t = h+.056+.038*j
        m.profile(FIBRE if j%2 else REED,0,0,[(t-.017,r-.026),(t+.004,r+.007),
                  (t+.026,r)],24)
    for j in range(14):
        a = j*tau/14.
        m.branch(CORD,(.311*sin(a),h+.023,.311*cos(a)),
                 (.429*sin(a),h+.219,.429*cos(a)),.011,.017,5)
    m.profile(GRAIN,0,0,[(h+.203,.371),(h+.253,.247),(h+.296,.112),(h+.308,.013)],22,caps=True)
    for j in range(81):
        a = 2.371*j
        r = .354*(j/81.)**.5
        p = (r*sin(a),h+.314-r*.266,r*cos(a))
        b = rng.uniform(.0,tau)
        u = (.008*sin(b),.0,.008*cos(b))
        v = (.019*cos(b),.0,-.019*sin(b))
        m.face(rng.choice([GRAIN,HUSK,CORD]),[add(p,u),add(p,v),sub(p,u),sub(p,v)],
               shade=(.883,1.1,.903,.721))


def shelf(shade):
    h = .496 if shade else .849
    m = Part()
    rng = Random(274 if shade else 281)
    for side in (-1.,1.):
        x = .48*side
        m.branch(DARK,(x,-.081,.0),(x,2.091 if shade else h+.317,.0),.064,.047,8,caps=True)
        for sz in (-1.,1.):
            m.branch(REED,(x,.171,.0),(x,h-.051,.429*sz),.031,.029,6,caps=True)
        m.branch(DARK,(x,h-.099,-.551),(x,h-.099,.548),.043,.052,7,caps=True)
        tie(m,(x,h+.126,.0),.069,RED if shade else REED)
    for j in range(9):
        z = -.468+j*.117
        m.branch(WOOD if j%3 else FIBRE,(-.541,h,z),(.546,h,z),.066,.062,8,caps=True)
    tray(m,rng,h+.062)
    if shade:
        for x in [-.486,.486]:
            m.branch(DARK,(x,1.853,-.951),(x,1.853,.863),.067,.073,8,caps=True)
            tie(m,(x,1.761,.0),.068,REED)
        for i in range(19):
            x = (i-9)*.089
            reach = rng.uniform(.816,.942)
            y = 2.093+.034*cos(i*1.031)
            paint = rng.choice([FIBRE,REED,WOOD])
            m.branch(paint,(x,1.916,-.923),(x,y,.0),.064,.058,6,caps=True)
            m.branch(paint,(x,y,.0),(x,1.917,reach),.058,.047,6,caps=True)
        for j in range(3):
            z = j*.701-.718
            h = 2.16 if j==1 else 2.001
            m.branch(CORD,(-.853,h,z),(.841,h,z),.013,.009,5)
    return m


def shade():
    # The baskets only appear in the harvest, so they have no baked ground imprint.
    m = Part()
    for x,h in [(-4.81,.849),(4.81,.496)]:
        for dx in (-.48,.48):
            contact(m,(x+dx,.0,-1.397),(.214,.179),.74)
        contact(m,(x,.0,-1.397),(.86,.837),.38)
        contact(m,(x,h,-1.397),(.831,.784),.47,solid=.534)
    contact(m,(4.81,1.987,-1.397),(1.31,1.341),.46,count=8,solid=.513)
    return m


def parts():
    return {"MilletStand":millet(),"MilletLatch":gate(),"MilletFence":trellis(),
            "SeedShelf":shelf(False),"SeedShadeRoof":shelf(True),"MilletShade":shade()}
