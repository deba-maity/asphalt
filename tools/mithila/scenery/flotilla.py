"""Ferry hamlet. Hulls lie across the flow, pointing along local X.

Place the large docks on the outer reaches of the river. The shallow
landing equipment fits between the standing water and the pilot's limit.
"""
from math import cos, sin, tau, pi

from mesh import Part, add, tint
from rivers import pile, creel, line, thatch, binding, WOOD, OAK, CANE, ROPE, FIBRE, RED
from ashram import jar

INDIGO = ("2f5d76",0)
VARNISH = ("7c4223",3)
TEAK = ("582f20",3)
LAC = ("c35326",0)
RICE = ("efd8a2",0)
WEFT = ("cca76a",3)


def bucket(m,x,z,h):
    m.profile(TEAK,x,z,[(h,.161),(h+.32,.227),(h+.32,.201),(h+.054,.15)],
              count=11,caps=True)
    for y,r in ((.082,.188),(.254,.221)):
        m.profile(ROPE,x,z,[(h+y-.01,r),(h+y+.02,r)],11)
    for i in range(10):
        a,b = (i*pi*.1,(i+1)*pi*.1)
        m.branch(WOOD,(x+.22*cos(a),h+.315+.221*sin(a),z),
                 (x+.22*cos(b),h+.315+.221*sin(b),z),.011,sides=4)


def skiff():
    """Keel, lapstrake planks, rubbed prow and two tied thwarts."""
    m = Part()
    def point(t,r,f):
        return (3.18*t, -.382+.479*f+(.193+.083*f)*t**4,
                r*(.361+.327*f)*(.068+.932*(1.-t*t)**.773))
    for side in (-1,1):
        for i in range(18):
            u,v = i/9-1.,(i+1)/9-1.
            for row in range(5):
                t = row/5
                cap = t+.202 if row<4 else 1.
                a,b,c,d = point(u,side,t),point(v,side,t),point(v,side,cap),point(u,side,cap)
                hue = tint((TEAK,VARNISH,WOOD,INDIGO,LAC)[row],.943+.117*cos(i*.721+row))
                m.face(hue,[a,b,c,d],reverse=side<0)
                m.face(tint(hue,.723),[a,b,c,d],reverse=side>0)
            m.branch(CANE,point(u,side,1.),point(v,side,1.),.042,sides=5)
            m.branch(RICE,point(u,side,.727),point(v,side,.727),.014,sides=4)
        x = 3.18*side
        m.branch(TEAK,(x*.941,-.314,0),(x,.619,.0),.086,.059,6,caps=True)
        binding(m,x,0,.492,.073)
        line(m,(x*.593,-.025,.0),(x,.514,.0),.06,.016)
    for i in range(18):
        u,v = i/9-1.,(i+1)/9-1.
        points = [point(u,-1,0.),point(u,1,0.),point(v,1,0.),point(v,-1,0.)]
        m.face(TEAK,points)
        m.face(TEAK,points,reverse=True)
    for u in (-.591,.137,.548):
        edge = point(u,1,.861)
        m.box(OAK,(edge[0],edge[1],0),(.249,.076,1.983*edge[2]),bevel=.031)
    m.box(WOOD,(0,-.149,0),(4.023,.051,.71),bevel=.064)
    creel(m,(-.707,-.126,-.064),.758)
    bucket(m,1.143,.093,-.125)
    m.branch(CANE,(-1.142,.29,-.347),(2.041,.061,.319),.027,sides=7,caps=True)
    with m.place((-1.246,.301,-.379),-.203):
        m.box(LAC,(0,0,0),(.568,.052,.147),bevel=.057)
    pile(m,3.478,.41,.884,.071)
    line(m,(3.178,.533,.0),(3.474,.737,.411),.242,.018)
    return m


def woven_screen(m,width,y0,y1):
    count = round(width/.134)
    for j in range(count):
        x = width*((j+.5)/count-.5)
        m.branch(tint(WEFT,.971+.089*cos(j*4.175)),
                 (x,y0,0),(x,y1+.038*cos(j*3.165),0),.072,.066,6)
    for t in (.083,.396,.862):
        m.box(TEAK,(0,y0+(y1-y0)*t,0),(width,.069,.171))
    m.box(CANE,(0,y1,0),(width,.148,.151))


def shelter(m,day):
    # The walls stand on deep joists. Keep individual pegs, cross-braces
    # and the spaces between the vertical screens visible from the shore.
    for j in range(16):
        m.box(tint(OAK,.91+.133*sin(.983*j)),(0,.54,-2.085+j*.278),
              (5.57,.139,.266),bevel=.012)
    for side in (-1,1):
        z = 1.917*side
        m.branch(TEAK,(-2.774,.394,z),(2.774,.394,z),.138,sides=7,caps=True)
        m.branch(CANE,(-2.816,3.26,z),(2.816,3.26,z),.121,sides=8,caps=True)
        for x in (-2.452,0.,2.452):
            pile(m,x,z,3.51,.129)
            binding(m,x,z,.711,.142)
            binding(m,x,z,2.94,.14)
            m.branch(TEAK,(x,2.501,z),(x*.693,3.27,z),.094,.064,6)
        x = 2.452*side
        with m.place((x,0,-.283),side*pi*.5):
            woven_screen(m,2.941,.602,2.364)
        for k in range(3):
            m.branch(TEAK,(x,.837+k*.31,.637),(x,.837+k*.31,2.149),.043,sides=6)
        m.branch(OAK,(x,.521,1.92),(x,-.293,.311),.091,.076,7)
        m.branch(OAK,(x,.521,.311),(x,-.293,1.92),.093,.07,7)
    with m.place((0,0,-1.904)):
        woven_screen(m,4.792,.613,2.853)
    with m.place((0,3.423,.0)):
        thatch(m,3.079,2.631,1.883,1633)
    with m.place((-.95,.631,.57),yaw=.37):
        creel(m,(0,0,0),1.187)
        creel(m,(-.487,0,.772),.844)
    jar(m,(.533,.617,1.561),1.277,LAC)
    jar(m,(1.037,.617,1.386),1.831,WOOD)
    bucket(m,1.17,1.893,.613)
    if day:
        line(m,(-2.413,3.04,1.943),(-.016,3.04,1.941),.129,.033)
        for j in range(14):
            x = -2.272+j*.163
            y = 2.94+.092*(x+1.2)**2
            m.branch(LAC if j%3 else FIBRE,(x,y,1.946),(x,y-.167,1.942),.012,.052,5)


def boathouse():
    m = Part()
    shelter(m,True)
    return m


def boom():
    """Counterweight in a fork of timber, cane spokes and a hanging net."""
    m = Part()
    for x in (-.49,.49):
        pile(m,x,0,2.51,.117)
        for side in (-1,1):
            m.branch(OAK,(x,1.73,0),(x,0.,side*.84),.056,.074)
    m.branch(TEAK,(-.781,2.31,0),(.781,2.31,0),.114,sides=9,caps=True)
    pivot = (0,3.29,3.901)
    m.branch(CANE,(0,1.926,-2.142),pivot,.163,.069,sides=8,caps=True)
    m.branch(RED,(0,1.911,-2.153),(0,1.184,-2.153),.037,sides=6)
    for i in range(3):
        m.profile((("70665e",7),WOOD,("85725f",7))[i],0,-2.153,
                  [(1.031+i*.27,.147),(1.167+i*.27,.291),(1.291+i*.27,.157)],7,caps=True)
    for side in [-1,1]:
        line(m,(side*.643,2.343,.0),pivot,.164,.019)
        line(m,(side*.568,2.346,.0),(0,1.945,-2.136),.103,.027)
    def knot(x,z):
        return (x*1.681,.117+.512*(x*x+z*z)+.076*x,3.913+1.681*z)
    for i in [-1,1]:
        for j in [-1,1]:
            elbow = (.96*i,2.927,3.914+.96*j)
            m.branch(ROPE,pivot,elbow,.069,.048)
            m.branch(CANE,elbow,knot(i,j),.048,.032)
            m.branch(RED,knot(i,j),add(knot(i,j),(0,-.134,0)),.066,.021)
    # Two families of catenary cords. Crossings share the same vertices.
    for a in range(-5,6):
        for b in range(-5,5):
            r = .027 if abs(a)==5 else .011
            paint = CANE if abs(a)==5 else FIBRE
            m.branch(paint,knot(a/5,b/5),knot(a/5,(b+1)/5),r,sides=4)
            m.branch(paint,knot(b/5,a/5),knot((b+1)/5,a/5),r,sides=4)
    return m


def net_rack():
    m = Part()
    # Curved woven sheets hanging from two gnarled wet mooring posts.
    for side in [-1,1]:
        x = side*1.607
        pile(m,x,0,1.891,.074)
        m.branch(OAK,(x,1.432,0),(x*1.207,-.363,.152),.054,.086,6)
    def wet(t,h):
        x = 1.599*t
        z = .033*cos(3.187*x)+.109*sin(2.413*h+2.97*x)*h
        return (x,1.267+.377*t*t-1.247*h,z)
    for i in range(15):
        t = i/7-1
        mark = wet(t,0.)
        m.branch(FIBRE,mark,add(mark,(0,-.154,0)),.041,.057,5,caps=True)
        for j in range(6):
            m.branch(ROPE,wet(t,j/6),wet(t,(j+1)/6),.012,sides=4)
        if i==14:
            continue
        for j in range(7):
            r = .023 if j in (0,6) else .009
            m.branch(CANE,wet(t,j/6),wet(t+1/7,j/6),r,sides=4)
    for i in range(3):
        x = (i-1)*.863
        pile(m,x,.017,.271,.031)
    return m


def landing():
    m = Part()
    for h in range(3):
        m.box(tint(OAK,1.057-.139*h),(.0,.224-h*.076,h*.321),
              (3.723,.276,.326),bevel=.014)
    for side in [-1,1]:
        pile(m,side*1.857,.443,1.106,.083)
        pile(m,side*1.67,-.319,1.26,.066)
        line(m,(side*1.857,1.,.443),(side*1.67,1.107,-.319),.178,.021)
    creel(m,(-1.19,.366,0),.675)
    creel(m,(-.559,.366,0),.561)
    bucket(m,1.347,.019,.373)
    return m


def landings():
    """Stone footings and steps for the three shelters on dry ground."""
    m = Part()
    for side in (-1,1):
        for i in (-1,0,1):
            x,z = 2.452*i, 1.917*side
            m.profile(("917962",7),x,z,[(-.13,.327),(.022,.286),(.16,.214),(.171,.154)],8,
                      phase=side*.372,caps=True)
    with m.place((-1.171,.0,2.097)):
        for i in range(3):
            y = .447-.147*i
            z = .046+i*.311
            m.box(("b67748",0),(0,y*.5-.05,z),(1.456,y+.104,.411),bevel=.061)
            m.box(tint(OAK,.836+i*.101),(0,y,z+.026),(1.492,.061,.427),bevel=.073)
            m.box(FIBRE,(0,y+.009,z+.248),(1.282,.021,.023))
        for x in (-.711,.711):
            pile(m,x,.746,.66,.062)
            m.branch(OAK,(x,.58,.741),(x,1.071,-.184),.049,sides=6,caps=True)
            m.branch(TEAK,(x,.391,-.173),(x,1.121,-.173),.059,sides=6,caps=True)
    return m


def parts():
    return {"HamletStair":landings(),"RiverSkiff":skiff(),"ReedHouse":boathouse(),
            "LiftNet":boom(),"DryingCord":net_rack(),"BasketSteps":landing()}
