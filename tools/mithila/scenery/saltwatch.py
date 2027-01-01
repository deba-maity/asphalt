"""The mainland watch, its travelling shelters and the engineers' cord.

Space between the two rear poles of the reception tent is the mark used
by each pair of attendants. All interior furnishings stay behind them.
"""
from math import cos, pi, sin, tau
from random import Random

from armyline import pennant
from contact import contact, trunk
from fortress import CORD, GOLD, HEM, LIGHT, PLATE, WOOD, cloth, rectangle
from headland import ROCK, RUST, SALT, SHADE
from mesh import Part, add, tint, unit
from rivers import stone, tuft
from suvela import slabs
from trestles import loop

LINEN = ('e5d4bf',12)
REED = ('c99753',3)
COIR = ('99704c',3)
ROPE = ('cda473',3)
HEART = ('b76942',3)
DARK = ('532e24',3)
MAT = ('d6b471',11)
TEAL = ('23786f',11)
WIDTH = 1.925
DEPTH = 1.906
POST = .263


def lantern(m, x, y, z):
    """A narrow, openwork cage slung on two cords under the eaves."""
    m.profile(LIGHT,x,z,[(y-.116,.059),(y-.053,.096),(y+.086,.077),(y+.142,.024)],8)
    m.profile(PLATE,x,z,[(y-.167,.021),(y-.133,.081),(y-.099,.119)],8)
    m.profile(GOLD,x,z,[(y+.091,.096),(y+.124,.061),(y+.149,.022)],8)
    for i in range(6):
        a=i*tau/6
        p=sin(a)*.09,0,cos(a)*.09
        m.branch(PLATE,add((x,y-.104,z),p),add((x,y+.101,z),p),.011,.009,4)


def roof(u,v):
    x,z=(u-.5)*4.236,(v-.5)*4.412
    # Taut over each bent rib, hanging just a little between them.
    y=2.143+.542*sin(pi*u)-.052*sin(pi*v*4)**2+.013*sin(45.*u+v*2.7)
    y+=.431*max(.0,(v-.555)/.445)
    return x,y,z


def post(m,x,z):
    m.branch(HEART,(x,-.073,z),(x,2.279,z),.079,.056,8,caps=True)
    m.profile(PLATE,x,z,[(-.016,.123),(.077,.112),(.124,.087),(.342,.092),(.372,.071)],8)
    for y in (.412,1.823,2.036,2.094,2.179):
        m.profile(CORD,x,z,[(y,.078),(y+.02,.087),(y+.045,.072)],8)


def opening(m,sign):
    """Scalloped valance. The tips stay above the attendants' heads."""
    def scallop(u,v):
        x,y,z=roof(u,.5+.5*sign)
        return x,y-v*(.119+.079*sin(u*11*pi)**2),z+.067*sign*v
    cloth(m,LINEN,44,2,scallop)
    for i in range(11):
        p=scallop((i+.5)/11,1.)
        m.branch(GOLD,p,add(p,(.0,-.047,.0)),.023,.011,5,caps=True)
    for j in range(22):
        a,b=j/22,(j+1)/22
        m.branch(REED,add(scallop(a,0),(.0,.0,-.123*sign)),
                add(scallop(b,0),(.0,.0,-.123*sign)),.031,.032,6)
    y=2.133 if sign<0 else 2.511
    m.branch(DARK,(-2.086,y,sign*DEPTH),(2.086,y,sign*DEPTH),.06,.058,7,caps=True)
    m.branch(COIR,(0.,y,sign*DEPTH),(0.,y+.473,sign*DEPTH),.039,.031,6)


def bed(m,side):
    x=side*.789
    def rug(u,v):
        return x+(u-.5)*1.437,.016+.006*cos(u*24.+v*2.163),(v-.5)*2.973
    cloth(m,MAT,12,3,rug)
    for end in (-1,1):
        for y in (1.216,1.344):
            m.box(('94362a',3),(x,.024,end*y),(1.43,.007,.026))
        # A band of lozenges and a short, uneven fringe on each edge.
        for i in range(17):
            u=x+(i-8)*.081
            v=1.281*end
            m.face(('8c3626',4),[(u-.037,.027,v),(u,.027,v+.042),
                                 (u+.037,.027,v),(u,.027,v-.042)])
            tip=1.581+.018*sin(41.1*u)
            m.branch(REED,(u,.012,1.473*end),(u,-.003,tip*end),.017,.014,4)
    m.branch(TEAL,(side*1.572,.123,-1.682),(side*1.572,.123,-.541),.133,.136,10,caps=True)
    for a in (-.367,.367):
        m.branch(ROPE,(side*1.572,.123,a-1.145),(side*1.572,.123,a-1.077),.149,sides=9)


def tent():
    m=Part()
    cloth(m,LINEN,36,16,roof)
    # Narrow unbleached edging laid on top of the coloured panels.
    for u in (.066,.361,.614,.909):
        def seam(a,b):
            return add(roof(u+.025*a,b),(.0,.007,.0))
        cloth(m,MAT,2,16,seam)
    for s in (-1,1):
        opening(m,s)
        # Recess the forward poles and brace the deep porch overhead.
        # Hanuman approaches diagonally ahead of the two escorts.
        for z in (-DEPTH,POST):post(m,s*WIDTH,z)
        knee=(s*WIDTH,2.161,POST)
        m.branch(DARK,(s*WIDTH,2.161,-2.198),knee,.046,.051,8,caps=True)
        m.branch(DARK,knee,(s*WIDTH,2.576,2.198),.063,.042,8,caps=True)
        m.branch(HEART,(s*WIDTH,1.971,POST),(s*WIDTH,2.437,1.561),.052,.041,7)
        # The side curtains are tied behind each post. Nothing hangs into
        # the left or right entry lanes while the party walks in.
        def side(u,v):
            x,y,z=roof(.5+.5*s,u)
            tuck=sin(v*pi)
            return x-s*(.08*v+.201*tuck),y-1.97*v,z*(1.-.16*v)
        def panel(u,v):
            a,b,c=side(.486*u,v)
            return a+.061*sin(u*28.+v*1.37),b,c-.798*sin(v*pi)*u
        cloth(m,LINEN,14,7,panel)
        for j in range(5):
            a=1.573+.064*j
            m.branch(ROPE,(s*WIDTH,.969,-a),(s*WIDTH,.977,-a-.068),.061,.062,5)
        x=2.176*s
        m.branch(WOOD,(s*WIDTH,2.151,POST),(x+s*.068,2.151,POST),.031,.027,6)
        lantern(m,x,1.762,POST)
        m.branch(CORD,(x,1.897,POST),(x,2.151,POST),.013,.014,5)
    # Half-height woven back wall and two separately bound sleeping mats.
    for i in range(15):
        y=.109+i*.087
        m.branch(tint(REED,.81+.171*sin(i*1.313)),(-WIDTH,y,-1.902),(WIDTH,y,-1.902),.051,.052,6)
    for j in range(-5,6):
        x=j*.327
        m.branch(COIR,(x,.041,-1.839),(x,1.396,-1.849),.023,.027,5)
    for s in (-1,1):bed(m,s)
    return m


def tent_shadow():
    m=Part()
    rectangle(m,0.,0.,0.,1.846,1.916,.317,.446)
    rectangle(m,0.,2.219,0.,1.974,2.016,.391,.387)
    for s in (-1,1):
        for z in (-DEPTH,POST):
            p=(s*WIDTH,0.,z)
            contact(m,p,(.319,.319),.414)
            trunk(m,p,add(p,(0.,2.176,0.)),.143,.296)
    return m


def bell():
    """Two bents, ridge bracing and a bronze bell facing the strait."""
    m=Part()
    for x in (-1.124,1.124):
        for s in (-1,1):
            z=.919*s
            m.branch(WOOD,(x,-.144,z),(x,4.56,z*.218),.146,.098,9,caps=True)
            m.branch(REED,(x,.492,z*.96),(x,3.084,-z*.362),.076,.041,6)
            for y in (.421,.561,3.726,3.873):
                a=z*(1.-.782*y/4.56)
                m.branch(CORD,(x,y,a),(x,y+.113,a-.023*s),.159,.157,7)
        m.box(DARK,(x,.143,.0),(.529,.287,2.352),bevel=.063)
        m.branch(WOOD,(x,4.361,-1.412),(x,4.361,1.412),.12,.126,7,caps=True)
        lantern(m,x,3.481,1.196)
        m.branch(CORD,(x,3.616,1.196),(x,4.363,1.196),.019,.024,5)
    m.branch(WOOD,(-1.679,4.018,.0),(1.679,4.018,.0),.193,.184,10,caps=True)
    for s in (-1,1):
        m.branch(DARK,(-1.884,4.457,s*1.167),(1.884,4.457,s*1.167),.081,.084,7,caps=True)
        m.branch(HEART,(s*1.121,2.421,.0),(s*.486,4.044,.0),.068,.061,6)
        m.branch(WOOD,(s*1.124,4.166,0.),(s*1.124,5.176,0.),.092,.073,6)
        def panel(u,v):
            x=(u-.5)*3.876
            y=5.193-.641*v-.077*sin(pi*v)+.026*sin(18.*u+v)
            return x,y,s*v*1.457
        cloth(m,MAT,19,5,panel)
        for i in range(17):
            a=panel((i+.5)/17,1.)
            m.branch(REED,a,add(a,(.0,-.186-.088*sin(i*1.871),s*.081)),.087,.031,5)
    m.branch(WOOD,(-2.,5.164,.0),(2.,5.164,.0),.089,.096,8,caps=True)
    m.branch(DARK,(1.124,.0,-.346),(1.124,7.588,-.346),.088,.053,8,caps=True)
    pennant(m,(1.124,7.431,-.346))
    # Flared lip, separately cast bands and a free-hanging clapper.
    m.profile(PLATE,0.,0.,[(2.064,.647),(2.281,.576),(2.856,.479),(3.119,.338),
                           (3.187,.131),(3.464,.081)],24)
    for y,r in [(2.057,.674),(2.177,.624),(2.831,.49),(2.937,.449)]:
        m.profile(GOLD,0.,0.,[(y-.043,r),(y,r+.037),(y+.063,r-.023)],20)
    for i in range(16):
        with m.place(yaw=i*tau/16):
            # Chased lotus petals on the waist of the bell.
            point=(.0,2.427,.623)
            for s in (-1,1):
                m.face(GOLD,[(0.,2.177,.612),(.083*s,2.369,.566),point])
                m.face(PLATE,[point,(.083*s,2.369,.566),(0.,2.721,.514)])
    m.branch(PLATE,(0.,1.903,.0),(0.,3.924,.0),.046,.058,9)
    m.profile(GOLD,0.,0.,[(1.804,.021),(1.92,.127),(2.057,.034)],10,caps=True)
    for i in range(4):
        x=(i-1.5)*.061
        loop(m,ROPE,[(x,3.692+.59*cos(j*tau/12),.197*sin(j*tau/12)) for j in range(12)],.037)
    return m


def bell_shadow():
    m=Part()
    rectangle(m,0.,.0,0.,1.231,1.046,.279,.331)
    rectangle(m,0.,4.633,0.,1.824,1.171,.433,.537)
    contact(m,(0.,2.266,.0),(.817,.731),.384)
    for x in (-1.124,1.124):
        for z in (-.919,.919):trunk(m,(x,.0,z),(x,4.56,z*.218),.186,.418)
    return m


def measure():
    """Graduated poles, measuring line, laid timber and bundled rushes."""
    m=Part()
    for s in (-1,1):
        x=1.386*s
        m.branch(WOOD,(x,-.177,.0),(x,2.079,.0),.077,.046,8,caps=True)
        for i in range(12):
            y=.089+i*.151
            m.branch(CORD if i%2 else HEM,(x,y,.0),(x,y+.057,.0),.08,sides=8)
        for y in (1.192,1.287,1.381):
            m.branch(REED,(x,y,.0),(x,y+.078,.0),.089,sides=7)
    for j in range(16):
        def along(t):return (t-.5)*2.772,1.317-.158*sin(t*pi),.0
        m.branch(CORD,along(j/16),along((j+1)/16),.017,sides=5)
        if j%3==2:
            p=along(j/16)
            m.branch(TEAL,p,add(p,(.0,-.149,.03)),.031,.012,5)
    for i in range(4):
        a=(i-1.5)*.037
        loop(m,COIR,[(1.13+a,.973+.427*cos(j*tau/20),.294*sin(j*tau/20)) for j in range(20)],.022)
    for row in range(3):
        r=.156 if row!=2 else .052
        for i in range(4-row if row!=2 else 7):
            y=.149+.262*row
            z=-.387-.332*(i+.5*row) if row!=2 else -.815-.086*i
            m.branch(tint(WOOD,.797+.082*i) if row!=2 else REED,
                     (-1.858+.126*sin(i*1.731),y,z),(1.966+.273*cos(i*1.117),y+.031,z),
                     r,r*.931,8,caps=True)
    for x in (-1.22,.541):
        for dx in (-.073,.0,.071):
            ring=[(x+dx,y,z) for y,z in ((.0,-.313),(.157,-.197),(.591,-.443),
                  (.777,-.717),(.745,-1.491),(.195,-1.574),(.0,-1.474))]
            loop(m,ROPE,ring,.032,5)
    return m


def measure_shadow():
    m=Part()
    rectangle(m,0.,.0,-.871,1.817,.623,.622,.267)
    for x in (-1.386,1.386):trunk(m,(x,.0,.0),(x,2.079,.0),.146,.356)
    return m


def escarpment():
    """A natural saddle under the target. The arrow crosses the low bed
    at centre and the two high shoulders frame it without crossing it."""
    m=Part()
    rng=Random(71767)
    for row in range(3):
        scale=[1.,.736,.417][row]
        for j in range(-8,9):
            x=1.662*j+rng.uniform(-.423,.427)
            z=-.431*abs(x)-4.176+row*2.091+rng.uniform(-.614,.613)
            size=1.147+rng.uniform(-.276,.434)
            h=(1.871+min(7.52,abs(x)*.764)*(.864+.228*cos(x*.976)))*scale
            tinting=rng.choice((RUST,ROCK,SALT,SHADE))
            p=slabs(m,rng,(x,-.173,z),1.637*size,h,1.841*size,1.219*sin(x),tinting)
            if j%2 and abs(x)>3.6:tuft(m,rng,p,.807,8)
    return m


def saddle_shadow():
    m=Part()
    for j in range(-7,8):
        x=1.846*j
        z=-.431*abs(x)-1.497
        contact(m,(x,.0,z),(2.173,4.416),.611)
        contact(m,(x,.754+.23*abs(x),z),(2.658,4.317),.319)
    return m


def scallop(m,paint):
    """A shallow fluted shell, split lip visible even when almost buried."""
    ridge=[]
    for i in range(15):
        a=(i-7)*.156
        r=1.+.088*(i%2)
        left=cos(a)*r
        row=[(sin(a)*r*d,y*(1.+.29*(i%2)),left*d) for d,y in
             ((.03,-.01),(.461,.221),(.87,.141),(1.,.067),(1.,-.225))]
        if ridge:
            for j in range(4):
                value=.771 if j==3 else .811+.188*(i%2)
                m.face(tint(paint,value),(ridge[j],ridge[j+1],row[j+1],row[j]))
        ridge=row


def strand():
    m,shade=Part(),Part()
    rng=Random(76151)
    ivory=('ffe6b8',14)
    pink=('d69273',14)
    for j in range(13):
        u=rng.uniform(-2.363,2.363)
        v=.137*sin(3.*u)+rng.uniform(-.316,.316)
        for i in range(4):
            x=u+rng.uniform(-.135,.135)
            z=v+rng.uniform(-.19,.19)
            r=rng.uniform(.047,.146)*(1.21 if i==0 else .568)
            a=rng.uniform(-pi,pi)
            if (i+j)%3==1:
                with m.place((x,-.007,z),a,r):
                    scallop(m,ivory if i%2 else pink)
                contact(shade,(x+.471*r*sin(a),.0,z+.471*r*cos(a)),(r,r*.87),.549,a,count=7)
            else:
                stone(m,rng,(x,-.044*r-.01,z),(r*.772,r*.331,r*.623),count=5)
                contact(shade,(x,.0,z),(r*1.164,r*.912),.397,a,count=6)
    return m,shade


def spray():
    """Each spindrift particle owns its phase. The vertex shader applies
    one rise and fall to the entire droplet, keeping its silhouette."""
    m=Part()
    rng=Random(74564)
    for j in range(309):
        a=rng.random()*tau
        speed=rng.uniform(.437,1.)
        lifetime=rng.uniform(.49,.87)
        bias=rng.uniform(.0,.995)
        rad=rng.uniform(.007,.024)
        ring=[(rad*sin(i*tau/4),0.,rad*cos(i*tau/4)) for i in range(4)]
        for i,p in enumerate(ring):
            for s in (-1,1):
                points=[p,ring[(i+1)%4],(.0,s*rad*1.47,.0)]
                if s<0:points.reverse()
                m.face((bias,speed,lifetime,1.),points,uv=[(sin(a),cos(a))]*3,
                       normals=[unit(v) for v in points])
    return m


def parts():
    shells,shade=strand()
    return {"WatchAwning":tent(), "WatchAwningShade":tent_shadow(),
            "WatchBell":bell(), "WatchBellShade":bell_shadow(),
            "WatchMeasure":measure(), "WatchMeasureShade":measure_shadow(),
            "WatchShells":shells, "WatchShellsShade":shade, "WatchMist":spray(),
            "WatchNotch":escarpment(), "WatchNotchShade":saddle_shadow()}
