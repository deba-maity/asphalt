"""The royal travelling chariot. Positions relative to the axle, +Z forward."""
from kiln import Mesh, np, array, unit, sin, cos, pi, tau, up, east, along

TIMBER, GOLD, ROOF, HEM, CURTAIN, PANEL, CARPET = 1, 2, 4, 5, 6, 7, 8
wood = '63341e'
iron = '382b29'
red = '972e25'
madder = '792334'
lapis = '1c3753'
jade = '215a5a'
copper = 'a75429'
bronze = 'be7537'
gold = 'f2b95e'


def rosette(m, p, normal, radius, center, petals=8):
    """A chased sun on the nave, the headboard and the canopy."""
    axes = (up, normal, np.cross(up,normal))
    rim = [(r*radius,w*radius) for r,w in [(0.,.9),(.024,1.),(.089,.942),(.093,.303)]]
    m.turn(p, rim, bronze, GOLD, petals*2, axes)
    for a in np.arange(petals)*tau/petals:
        u = up*cos(a)+axes[2]*sin(a)
        v = np.cross(u,normal)
        k = p+radius*(.564*u+.091*normal)
        tip = k+radius*.338*u
        foot = k-radius*.262*u
        spine = k+.103*radius*normal
        flank = radius*.127*v
        m.grid([[tip-.002*v,tip+.002*u,tip+.002*v],[k-flank,spine,k+flank],
                [foot-.002*v,foot-.002*u,foot+.002*v]],gold,GOLD,True)
    m.bulb(p+normal*.114*radius,(.317*radius,.14*radius,.317*radius),center,0,10,5,axes)


def wheel():
    m = Mesh('wheel')
    axes = (up,east,-along)
    # Shrunk iron tyre on a rounded timber felloe. The tyre's outer radius
    # and the shoulder of its hub are also used in coach.gd.
    m.turn((0,0,0),[(-.086,.627),(-.089,.649),(-.088,.714),(-.068,.751),
            (.068,.751),(.088,.714),(.089,.649),(.086,.627),(.069,.607),(-.069,.607),(-.086,.627)],
           wood,TIMBER,48,axes)
    m.turn((0,0,0),[(-.074,.734),(-.072,.76),(-.058,.77),(.058,.77),(.072,.76),(.074,.734)],
           iron,0,48,axes)
    profile = [(-.18,.136),(-.144,.158),(-.095,.157),(-.084,.127),
               (.084,.127),(.095,.157),(.144,.158),(.18,.136)]
    m.turn((0,0,0),profile,red,TIMBER,20,axes)
    for s in (-1.,1.):
        ax = (up,s*east,-s*along)
        m.turn((0,0,0),[(.077,.617),(.093,.622),(.093,.644),(.082,.649)],gold,GOLD,48,ax)
        m.turn((0,0,0),[(.084,.703),(.092,.709),(.089,.72),(.074,.732)],bronze,GOLD,48,ax)
        m.turn((0,0,0),[(.131,.15),(.139,.168),(.154,.168),(.178,.134)],gold,GOLD,20,ax)
        rosette(m,east*s*.17,east*s,.14,jade)
    for j in range(14):
        a = j*tau/14.
        v = up*cos(a)+along*sin(a)
        ax = (east,v,np.cross(east,v))
        m.turn((0,0,0),[(.115,.048),(.171,.056),(.226,.039),(.406,.029),(.562,.037),(.619,.051)],
               '9f482a',TIMBER,8,ax)
        m.turn((0,0,0),[(.144,.058),(.171,.059),(.191,.048),(.208,.05),(.218,.042)],
               gold,GOLD,8,ax)
        m.turn((0,0,0),[(.55,.037),(.578,.049),(.581,.054),(.616,.055)],bronze,GOLD,8,ax)
        for s in (-1.,1.):
            m.bulb(v*.676+s*.093*east,(.014,.023,.023),gold,GOLD,6,3)


def running_gear(m):
    m.beam((-1.548,0,0),(1.548,0,0),.089,iron,n=12,mat=0)
    # Twin braces under the deck converge into a single pole between the
    # horses. Hitch the breast straps to the short bars behind the team.
    for s in (-1.,1.):
        m.beam((s*.515,-.022,-.877),(s*.473,-.013,1.527),.073,wood,n=8)
        m.beam((s*.473,-.013,1.527),(.0,.196,2.821),.071,wood,.052,n=8)
        m.beam((s*.783,.257,1.53),(s*.783,.39,1.758),.061,copper,n=8,mat=GOLD)
        m.beam((s*.242,.39,1.758),(s*1.31,.39,1.758),.042,wood,n=9)
        for offset in (-.483,.0,.483):
            x = s*(.78+offset)
            m.turn((x,.39,1.758),[(-.038,.042),(-.03,.056),(.03,.056),(.038,.042)],
                   bronze,GOLD,8,(up,east,-along))
    shaft = array([[0.,-.025,.0],[.0,.005,1.524],[.0,.204,2.891],[.0,.367,4.684]])
    m.cable(shaft,.071,wood,10,TIMBER)
    for k in (1,2,3):
        axis = unit(shaft[k]-shaft[k-1])
        axes = (east,axis,np.cross(east,axis))
        m.turn(shaft[k],[(-.127,.07),(-.1,.082),(-.028,.082),(-.015,.093),(.0,.082)],gold,GOLD,10,axes)
    m.beam((-.143,.374,4.681),(.143,.374,4.681),.048,bronze,n=10,mat=GOLD)
    m.bulb((.0,.374,4.708),(.083,.086,.086),gold,GOLD,10,6)
    # Keep the original step height and tread for boarding.
    for s in (-1.,1.):
        m.beam((.934*s,.101,-1.47),(.934*s,-.31,-1.929),.046,bronze,n=8,mat=GOLD)
        m.beam((.934*s,-.313,-1.931),(.934*s,-.307,-1.734),.037,copper,n=8,mat=GOLD)
        m.beam((.934*s,-.299,-1.748),(.934*s,.083,-1.657),.029,copper,n=7,mat=GOLD)
    m.box((.0,-.277,-1.856),(2.036,.062,.35),wood,TIMBER)
    for z in (-2.024,-1.701):
        m.box((.0,-.27,z),(2.04,.063,.025),bronze,GOLD)
    for x in np.linspace(-.952,.952,15):
        m.box((x,-.24,-1.863),(.011,.013,.295),bronze,GOLD)


def railing(m, s):
    x = 1.21*s
    # Inset side boards below an open balustrade. The rising rails recur
    # at the headboard and the turned end posts.
    z = np.linspace(-1.59,1.59,22)
    base = .617+.178*(z/1.59)**4
    high = base+.279
    for dx in [-.044,.044]:
        rows = [[(x+s*dx,y,t) for t,y in zip(z,level)] for level in (base*0+.24,base)]
        m.grid(rows,red,PANEL,(dx>0)==(s>0))
    m.beam((x,.297,-1.603),(x,.297,1.594),.059,copper,n=9,mat=GOLD)
    for heights,r,c in [(base,.059,bronze),(base+.045,.034,gold),(high,.065,wood),
                        (high+.014,.057,copper),(high+.052,.036,gold)]:
        m.cable([(x,y,t) for y,t in zip(heights,z)],r,c,8,GOLD if c!=wood else TIMBER)
    for j in range(9):
        t = -1.405+.352*j
        h = .617+.178*(t/1.59)**4
        m.turn((x,h,t),[(.04,.052),(.066,.066),(.088,.05),(.132,.029),(.166,.033),(.219,.067),(.26,.041)],
               bronze,GOLD,7)
    for t in [-1.231,-.879,.879,1.231]:
        rosette(m,array((x+s*.045,.468,t)),east*s,.124,jade)
    for t in [-1.587,1.568]:
        m.turn((x,.21,t),[(.0,.086),(.095,.105),(.159,.09),(.596,.079),(.68,.087),(.745,.065),
               (.846,.093),(.891,.095),(.916,.079),(.964,.056),(1.013,.080),(1.079,.008)],bronze,GOLD,10)
        m.turn((x,.21,t),[(.148,.091),(.427,.077),(.594,.084)],red,TIMBER,10)
    for t in [-1.514,-1.462,1.459,1.513]:
        m.beam((x,.329,t),(x,.74,t),.02,gold,n=6,mat=GOLD,cap=False)


def coach():
    wheel()
    m = Mesh('carriage')
    running_gear(m)
    m.box((.0,.143,.0),(2.543,.187,3.304),wood,TIMBER)
    m.box((.0,.249,.0),(2.429,.041,3.239),madder,CARPET)
    for s in (-1.,1.):
        railing(m,s)
        m.box((s*1.25,.105,.0),(.05,.061,3.321),bronze,GOLD)
        m.box((.0,.162,s*1.641),(2.531,.052,.037),bronze,GOLD)
    # The open stern carries the carpet border under the passenger step.
    m.box((.0,.116,-1.663),(2.526,.133,.038),red,TIMBER)
    for y in (.064,.182,.246):
        m.box((.0,y,-1.673),(2.539,.033,.032),gold,GOLD)
    for j in range(-6,7):
        m.bulb((j*.181,.119,-1.688),(.038,.038,.013),bronze,GOLD,7,3)
    # A bowed prow with a framed sun rising between carved supporters.
    x = np.linspace(-1.214,1.214,25)
    z = 1.55+.075*np.cos(.5*pi*x/1.214)
    height = .843+.194*(x/1.214)**4+.123*np.exp(-(x/.414)**2)
    for face in [-1.,1.]:
        rows = [[(a,b,c+.041*face) for a,b,c in zip(x,row,z)] for row in (height*0+.234,height)]
        m.grid(rows,red,PANEL,face<0)
    for level,color,r in [(height*0+.293,copper,.058),(height-.104,bronze,.059),(height,gold,.062)]:
        m.cable([(a,b,c) for a,b,c in zip(x,level,z)],r,color,10,GOLD)
    rosette(m,array((.0,.604,1.67)),along,.252,jade,14)
    for s in [-1.,1.]:
        for j in range(3):
            p = array((s*(.41+j*.257),.539,1.668-.016*j))
            m.bulb(p,(.062,.123,.031),bronze,GOLD,8,5)
            m.bulb(p+.024*along,(.029,.054,.019),jade,0,6,4)
    canopy()

def roof(x,z):
    arch = 1.-(x/1.455)**2
    rise = ((z+.253)/1.596)**2
    return 2.412+.424*arch+.066*rise+.008*cos(23.747*x)*arch


def fringe(m, xz, outward, count):
    """Continuous gathered valance, gold hem and a drop on each scallop."""
    points = []
    for i, (x,z) in enumerate(xz):
        f = i/(len(xz)-1)
        scallop = .5-.5*cos(f*tau*count)
        drop = .104+.097*scallop+.087*abs(f*2.-1.)**6
        point = array((x,roof(x,z),z))
        lean = outward*(.017+.022*scallop+.009*cos(f*count*tau*3))
        points.append([point-.017*up,point+lean*.291-.46*drop*up,point+lean-drop*up])
    strips = array(points).swapaxes(0,1)
    flip = np.dot(np.cross(strips[0,1]-strips[0,0],strips[1,0]-strips[0,0]),outward)<0
    m.grid(strips,madder,HEM,flip)
    m.cable(strips[0],.032,bronze,6,GOLD)
    m.cable(strips[2],.011,gold,5,GOLD)
    for tip in strips[2,3::6]:
        m.turn(tip,[(-.076,.003),(-.041,.022),(-.024,.016),(.003,.008)],gold,GOLD,6)


def pillars(m,s):
    x = 1.12*s
    # The untouched grip at heights 1.536 and 1.627 is used by Sita
    # and Lakshmana in the departing chariot.
    for z in (.9,-1.57):
        h = roof(x,z)
        m.turn((x,.0,z),[(.234,.097),(.295,.105),(.341,.086),(.423,.055),
               (1.015,.077),(1.072,.086),(1.125,.068),(1.198,.052),
               (2.054,.052),(2.099,.073),(2.136,.061),(h-.278,.05),
               (h-.21,.079),(h-.161,.112),(h-.123,.124),(h-.096,.108),(h-.048,.073)],
               bronze,GOLD,10)
        for y in (1.173,2.011):
            m.turn((x,y,z),[(.0,.057),(.012,.069),(.039,.069),(.051,.056)],gold,GOLD,10)
        m.cable([(x,2.212,z),(x+.067*s,2.299,z),(x+.18*s,2.371,z),(x+.32*s,roof(s*1.44,z)-.023,z)],
                .036,wood,7,TIMBER)
    # Gathered silk at the rear, drawn out of the boarding aisle.
    def fold(u,v):
        width = .125+.654*(v-.423)**2
        z = -1.476+width*(u-.4)+.241*v**3
        x = 1.253+.115*v*v+.034*cos(u*8.*pi+v*1.419)+.023*cos(u*4.*pi+v*.442)
        y = .869+1.591*v+.043*(1.-v)**4*sin(u*5.*pi)
        return x*s,y,z
    pleats = [[fold(u,v) for u in np.linspace(-1.,1.,33)] for v in np.linspace(0.,1.,13)]
    m.grid(pleats,madder,CURTAIN,s>0)
    for edge in (0,-1):
        m.cable([row[edge] for row in pleats],.012,gold,5,GOLD)
    m.cable(pleats[0],.011,gold,5,GOLD)
    y = 1.492
    m.cable([(s*(1.239+.115*cos(a)),y+.025*sin(a),-1.517+.152*sin(a))
             for a in np.linspace(.0,tau,17)],.025,bronze,7,GOLD)
    rosette(m,array((1.362*s,y,-1.512)),s*east,.08,jade,6)


def canopy():
    m = Mesh('canopy')
    # Indigo silk stretched over curved hoops. Gold piping, folded
    # curtains and a lotus bud are independent of the travelling deck.
    end = (-1.849,1.343)
    m.grid([[(x,roof(x,z),z) for x in np.linspace(-1.455,1.455,49)]
            for z in np.linspace(*end,17)],lapis,ROOF,True)
    for s,z in zip((-1.,1.),end):
        pillars(m,s)
        fringe(m,[(x,z) for x in np.linspace(-1.455,1.455,49)],s*along,8)
        fringe(m,[(s*1.455,t) for t in np.linspace(*end,55)],s*east,9)
        for t in end:
            p = (s*1.455,roof(1.455,t)-.054,t)
            m.turn(p,[(-.104,.023),(-.074,.04),(.015,.057),(.044,.069),(.071,.049),
                      (.116,.037),(.178,.003)],gold,GOLD,9)
        for offset in (.0,.211):
            zp = z-offset*s
            ring = [(x,roof(x,zp)-(.006 if not offset else .045),zp) for x in np.linspace(-1.455,1.455,29)]
            m.cable(ring,.038,bronze if not offset else wood,7,GOLD if not offset else TIMBER)
    m.turn((.0,roof(.0,-.253)-.022,-.253),[(.0,.224),(.047,.207),(.056,.135),(.082,.093),
           (.109,.104),(.147,.089),(.223,.044),(.266,.009)],gold,GOLD,16)
