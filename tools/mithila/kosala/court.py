"""Carved stone, bronze lamps and the queen's apartments.

The apartments use the same column spacing as the audience hall. Panels,
screens and drapes have separate draw calls so the dressing can change.
"""
from kiln import *

saffron='cb6530'
teak='643129'
sand='c37f50'
honey='bf8448'
saffron_gold='e7af62'
vermilion='922734'
dyed='254649'
bronze='885129'
gilt='cd944a'


def lotus(m,place,normal,radius,petals=10):
    centre=array(place)
    x,n,z=frame(normal)
    for j in range(petals):
        a=tau*j/petals
        d=x*cos(a)+z*sin(a)
        r=x*sin(a)-z*cos(a)
        rows=[]
        for t in [0.,.51,.81,1.]:
            p=centre+d*((.141+.84*t)*radius)
            width=sin(t*pi)**.62*radius*2.57/petals+.0005
            rows.append([p+width*r*u+n*(1.-abs(u))*.121*radius for u in [-1,0,1]])
        m.grid(rows,saffron_gold if j%2 else gilt,2)
    m.beam(centre,centre+n*.105*radius,.245*radius,gilt,.16*radius,9,2)


def shaft(m):
    # Slender fluted shafts between the projecting balconies.
    m.turn((.0,.015,.0),[(0,.278),(.069,.281),(.093,.236),(.122,.257),(.185,.248),
        (.216,.218),(.364,.191),(.409,.23),(.468,.264),(.51,.23),(.526,.18),
        (2.427,.138),(2.466,.144),(2.55,.18),(2.622,.163),(2.752,.215),
        (2.799,.275),(2.844,.29),(2.926,.329),(3.00,.312),(3.02,.0)],sand,1,16)
    for level,rad in [(.113,.275),(.229,.246),(.536,.216),(.598,.204),(2.408,.167),(2.587,.215),(2.96,.361)]:
        m.turn((.0,level,.0),[(0,rad*.947),(.027,rad),(.051,rad*.943)],bronze,2,12)
    for j in range(12):
        d=east*cos(j*tau/12)+along*sin(j*tau/12)
        m.beam(d*.175+up*.619,d*.139+up*2.422,.021,'eda36a',.015,5,1,False)
        m.bulb(d*.232+up*.476,(.038,.081,.044),gilt,2,6,4)
        m.bulb(d*.237+up*2.822,(.061,.158,.064),copper,2,6,4)
    for h,s,y in [(3.07,.622,.107),(3.159,.769,.081),(3.241,.897,.119)]:
        m.box((0,h,0),(s,y,s),teak if s<.8 else honey,1)
    for d in [east,-east,along,-along]:
        e=np.cross(up,d)
        m.grid([[(d*(.248+.587*t*t)+up*(2.811+.421*t)+e*.106*j) for j in [-1,1]]
                for t in np.linspace(.0,1.,9)],honey,1)
        for j in [-1.,1.]:
            m.cable([d*(.245+.588*t*t)+up*(2.802+.431*t)+e*j*.103 for t in np.linspace(0,1,9)],.022,gilt,5,2)


def lattice():
    m=Mesh('stone_screen')
    # A translucent-looking marble lattice carved between two panels.
    # True gaps reveal the changing colours of the distant court.
    for x in [-.892,.892]:
        m.box((x,1.87,.0),(.103,3.68,.183),sand,1)
        m.box((x,1.87,.11),(.026,3.67,.029),honey,2)
    for y,depth,h in [(.21,.18,.394),(.446,.214,.078),(.534,.203,.044),(3.07,.197,.121),(3.568,.3,.117)]:
        m.box((0,y,.0),(1.803,h,depth),teak,1)
    for y in [.427,.52,3.14,3.48]:
        m.box((0,y,.106),(1.8,.037,.077),gilt,2)
    for j in range(5):lotus(m,(-.652+.326*j,.218,.115),along,.129,8)
    for ix in range(6):
        for iy in range(9):
            o=array([-.69+ix*.276,.687+iy*.274,.0])
            # Eight-point pierced surround in honey sandstone.
            outer=[o+.138*(cos(t)*east+sin(t)*up)/max(abs(cos(t)),abs(sin(t))) for t in np.linspace(0,tau,17)]
            inner=[o+(.128 if i%2==0 else .082)*(cos(t)*east+sin(t)*up) for i,t in enumerate(np.linspace(0,tau,17))]
            m.grid([inner,outer],honey if (ix+iy)%2 else sand,1)
            m.grid([[p-along*.048 for p in inner],inner],teak,1)
    for i in range(8):
        y=3.083
        x=-.74+.211*i
        m.bulb((x,y,.132),(.012,.025,.016),gold,2,6,4)


def room():
    m=Mesh('chamber')
    m.box((0,-.138,.0),(19.,.267,19.),'a66441',1)
    m.box((0,3.297,.0),(17.3,.168,16.),'502326',1)
    # Recessed casings around the back and side colonnades. Dark reveals
    # leave a visible layer of air between the furniture and exteriors.
    for x in [-6.17,6.17]:
        m.box((x,.19,.14),(.26,.365,15.13),teak,1)
        m.box((x,3.127,.0),(.29,.67,14.99),teak,1)
        for y in [.36,2.88,3.03]:
            m.box((x,y,.0),(.333,.041,15.27),honey,2)
        for z in [-5.18,-2.07,1.04,4.15]:
            m.box((x,1.63,z),(.29,3.37,.938),sand,1)
    m.box((0,3.123,-5.32),(12.46,.613,.31),teak,1)
    m.box((0,.141,-5.32),(12.46,.245,.31),teak,1)
    for y in [.306,2.841,3.007,3.183]:
        m.box((0,y,-5.29),(12.451,.052,.478),gilt if y<3.1 else bronze,2)
    for x in [-5.52,-3.68,-1.84,0,1.84,3.68,5.52]:
        m.box((x,1.57,-5.37),(.226,3.06,.252),teak,1)
    # Night/day skylight through the stone screens.
    for side in [-1,1]:
        m.box((side*8.96,2.49,.0),(.416,6.87,16.),'edce9f',8)
    m.box((.0,2.59,-8.22),(18.,6.67,.37),'edce9f',8)
    m=Mesh('court_pillar')
    shaft(m)
    m=Mesh('court_drape')
    # Cascading silk with bronze borders and braided ties.
    for side in [-1,1]:
        def cloth(t,q):
            w=.248+.776*(t-.428)**2*3.22
            w+=.439*smooth_fall(t)
            foot=.053+.063*cos(q*19.+t*3.1)
            return array([side*(1.841+w*q+.132*cos(t*5.2)),foot+3.252*t,.123*sin(19.51*q+.516*t)+.103*t])
        def smooth_fall(t):
            u=min(1.,max(.0,(t-.51)/.49))
            return u*u*(3.-2.*u)
        for lo,hi,c,a,n in [(0,.048,gilt,2,2),(.048,.082,bronze,2,2),(.082,.923,vermilion,3,28),(.923,.95,gilt,2,2),(.95,1.,teak,3,2)]:
            m.grid([[cloth(t,q) for q in np.linspace(lo,hi,n)] for t in np.linspace(.0,1.,18)],c,a,side<0)
        for y in [1.24,1.3,1.336]:
            m.cable([(side*(2.143+.36*cos(t)),y+.043*cos(t),.18*sin(t)) for t in np.linspace(0,tau,20)],.019,gilt,7,2)
        m.cable([(side*(1.981+.099*t),1.293-.19*t,.22+.05*sin(t*4)) for t in np.linspace(0,1,12)],.012,gilt,5,2)
        m.turn((side*2.08,.874,.179),[(0,.049),(.119,.033),(.171,.017),(.199,.044),(.23,.024)],gilt,2,9)
    m.grid([[(3.92*(u-.5),3.371-(.474-t)*sin(pi*u)+.016*cos(u*69),.105*math.cos(u*71)) for u in np.linspace(.0,1.,61)]
            for t in np.linspace(.0,.367,5)],vermilion,3)
    m.cable([(3.92*(u-.5),3.366-.474*sin(pi*u),.105*math.cos(u*71)) for u in np.linspace(.0,1.,61)],.021,gilt,7,2)


def cushion(m,x,shade,index):
    """A filled case with a pinched centre and a corded outer seam."""
    angle=np.linspace(0,tau,33)
    a=np.cos(angle)
    b=np.sin(angle)
    b[-1]=b[0]
    def power(q,n):
        return np.sign(q)*np.abs(q)**n
    lean=.037*sin(2.13+index*1.982)
    def outline(radius,depth):
        bow=.018*np.sin(4*angle+3.781*index)
        width=.282*radius*(1.+bow)
        h=.236*radius
        xx=power(a,.713)*width
        yy=power(b,.731)*h
        seam=.008*(.43+.57*radius)*np.sin(5.*angle+1.117*index)
        return np.column_stack((x+xx+lean*yy,.749+yy-lean*xx,
                                -.322+depth-.113*yy+seam))
    rings=[]
    tone=[]
    # A few unequal gathers run out from the button, then vanish at
    # the seam. Leave space for the embroidery between them.
    for arc in np.linspace(-1.554,1.554,17):
        radius=max(.004,cos(arc))**.8
        depth=.174*power(sin(arc),.79)
        fold=np.sin(angle*10.+index*.73+radius*1.5)+.57*np.sin(angle*17.31-radius*5.4)
        fold[-1]=fold[0]
        tuft=np.exp(-radius**2*17.)*max(.0,sin(arc))
        pull=.0063*fold*(1.-radius)**.568*max(.0,sin(arc))
        rings.append(outline(radius,depth-.048*tuft+pull))
        tone.append(.823+.154*b*radius+.053*fold*(1.-radius)-.257*tuft)
    m.grid(rings,shade,3,closed=True,tint=array(tone))
    m.cable(outline(.999,.005),.0063,'b47534',6,2)
    # Two concentric strands and chased brass on the fastening.
    m.cable(outline(.872,.114),.0038,'e9aa58',5,2)
    p=array([x,.749,-.188])
    m.bulb(p,(.034,.035,.024),brass,2,12,6)
    m.bulb(p+.021*along,(.017,.018,.01),saffron_gold,2,10,4)


def daybed(m):
    # The fitted seat retains the original support plane at .526.
    xz=np.linspace(.0,tau,49)
    rim=np.column_stack((np.sign(np.cos(xz))*np.abs(np.cos(xz))**.24,np.zeros(49),
                         np.sign(np.sin(xz))*np.abs(np.sin(xz))**.24))
    rim[-1]=rim[0]
    def contour(y,r):
        return rim*array([1.18,.0,.553])*r+up*y
    frame=[(.336,.938),(.341,.975),(.361,.997),(.394,1.003),(.438,.998),
           (.469,1.004),(.506,.997),(.522,.954),(.526,.883),(.526,.004)]
    m.grid([contour(y,r) for y,r in frame],'96332a',3,True,True)
    for y,r in [(.385,1.004),(.493,1.004)]:
        m.cable(contour(y,r),.0059,'d4943e',6,2)
    for i in range(4):
        cushion(m,-.822+.55*i,vermilion if i%2 else dyed,i)
    # Soft cylindrical armrests with folded ends and gold piping.
    for s in [-1.,1.]:
        x=.999*s
        base=array((x,.66,.0))
        profile=[(-.243,.103),(-.211,.134),(-.16,.137),(-.12,.131),
                 (-.097,.139),(.1,.142),(.243,.141),(.311,.136),(.34,.142),
                 (.369,.138),(.395,.14),(.424,.142),(.451,.134),(.468,.112),
                 (.478,.089),(.483,.061),(.487,.015)]
        m.turn(base,profile,'b95232',3,24,axes=array((east,along,-up)))
        for j,z in enumerate([-.122,-.087,.317,.352,.416,.47]):
            m.beam(base+z*along,base+(z+.01)*along,[.14,.144,.143,.147,.146,.112][j],gilt,n=24,mat=2,cap=False)
        # Fold the silk in toward a small round finial.
        m.bulb(base+.487*along,(.041,.041,.018),gold,2,16,6)
        m.bulb(base+.503*along,(.024,.024,.014),teak,2,12,5)


def furniture():
    m=Mesh('courtyard_lamp')
    m.turn((.0,0,.0),[(0,.226),(.046,.23),(.061,.186),(.088,.211),(.11,.212),(.143,.131),
        (.191,.153),(.295,.049),(.53,.031),(.569,.069),(.581,.062),(.6,.093),
        (.687,.055),(.72,.059),(.966,.039),(1.,.108),(1.051,.096),(1.088,.057),
        (1.111,.117),(1.147,.172),(1.193,.205),(1.2,.243),(1.227,.247),
        (1.232,.237),(1.193,.201),(1.135,.059)],bronze,2,18)
    m.turn((.0,1.201,.0),[(0,.216),(.008,.21),(.01,.0)],teak,0,16)
    for j in range(5):
        a=tau*j/5
        d=east*cos(a)+along*sin(a)
        p=d*.198+up*1.228
        m.bulb(p,(.037,.021,.048),gilt,2,7,4)
        m.cable([p+.021*up,p+.048*up+d*.016],.009,teak,6)
        m.turn(p+.027*up,[(0,.009),(.016,.026),(.036,.021),(.066,.013),(.106,.0)],'ffc573',6,8)
    m.turn((0.,1.211,.0),[(0,.048),(.047,.069),(.077,.029),(.166,.073),(.193,.033),(.27,.0)],gilt,2,12)
    m=Mesh('repose')
    for x in [-1.17,1.17]:
        for z in [-.523,.523]:
            m.turn((x,.0,z),[(0,.073),(.059,.095),(.144,.066),(.292,.082),(.324,.109),
                (.44,.082),(.491,.055),(.782,.046),(.819,.068),(.909,.047)],teak,1,12)
            for y in [.131,.51,.754,.899]:
                m.beam((x,y,z),(x,y+.044,z),.073,gilt,n=9,mat=2)
            m.bulb((x,.967,z),(.063,.099,.063),gold,2,8,6)
        m.beam((x,.788,.531),(x,.788,-.531),.048,brass,n=10,mat=2)
    m.box((0,.308,0),(2.54,.134,1.219),teak,1)
    daybed(m)
    m.box((0,.323,.623),(2.429,.049,.036),brass,2)
    m.box((0,.657,-.542),(2.36,.481,.075),teak,1)
    m=Mesh('flower_bowl')
    m.turn((.0,.0,.0),[(0,.23),(.02,.261),(.037,.179),(.122,.093),(.167,.151),
        (.18,.201),(.196,.19),(.341,.442),(.382,.472),(.394,.472),(.387,.419),(.364,.0)],bronze,2,16)
    for k in range(21):
        a=k*2.399
        d=(k/21)**.57*.414
        p=array((d*cos(a),.459-.188*d,d*sin(a)))
        m.bulb(p,(.095,.061,.092),['c13a22','f9a433','ae3531','d0762b'][k%4],0,8,5)
        m.bulb(p+up*.039,(.051,.041,.051),'e9af4d',2,8,4)
    m=Mesh('canopy_fan')
    for s in [-1,1]:
        m.cable([(s*.49*sin(t),.0,.46*cos(t)) for t in np.linspace(.0,pi,15)],.019,copper,6,2)
    m.turn((.0,-.227,.0),[(0,.02),(.15,.058),(.188,.119),(.239,.039)],gilt,2,10)
    m.beam((0,.0,0),(0,1.26,0),.011,teak)
    m.bulb((0,-.17,0),(.076,.079,.076),gold,2,10,7)
    for j in range(9):
        p=east*.45*cos(j*tau/9)+along*.459*sin(j*tau/9)
        m.beam((.0,.0,.0),p,.013,gilt,n=6,mat=2)
        m.beam(p,p-up*.08,.014,gilt,n=6,mat=2)
        m.bulb(p-.071*up,(.039,.069,.039),gilt,2,8,5)
        m.bulb(p+.073*up,(.026,.064,.026),'ffdc7b',6,7,5)


def make():
    room()
    lattice()
    furniture()
