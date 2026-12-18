"""Moving craft, draught horses and the royal chariot."""
from kiln import *


def ferry():
    m=Mesh('riverboat')
    def hull(t,s):
        u=abs(t)**2.45
        # Carved prow, continuous bilge, and a rising stern.
        spread=(1.12+.24*s-.14*s*s)*(1.-.973*u)
        return spread,-.43+.93*s+.79*u+max(0.,t)**8*.46,t*4.7
    row=np.linspace(-1,1,39)
    for sign in [-1,1]:
        for k in range(6):
            planks=[]
            for s in np.linspace(k/6,(k+1)/6,4):
                y=[hull(t,s) for t in row]
                planks.append([(sign*(x+.007*sin(s*pi*6)),h,z) for x,h,z in y])
            m.grid(planks,['5c3826','75482c','8d5230','a76337','ae6732','ac6133'][k],1,sign>0)
        for s,r,c in [(1.,.055,'452620'),(.71,.029,red),(.66,.016,gold),(.52,.015,cream)]:
            edge=[hull(t,s) for t in row]
            m.cable([(sign*(x+.011),y,z) for x,y,z in edge],r,c,8)
    for k in range(-17,18):
        z=k*.242
        low=hull(z/4.7,.54)
        m.box((0,low[1],z),(2.*low[0]-.08,.087,.245),rng.choice([oak,'995834','b77348']),1)
        if k%4==0:
            for sign in [-1,1]:
                m.beam((sign*(low[0]-.058),low[1],z),(sign*(low[0]-.071),low[1]+.422,z),.043,'68422e')
    for z in [-3.15,-2.65,.482,.738,2.67,2.92]:
        x,y,_=hull(z/4.7,1)
        m.box((0,y-.09,z),(2*x,.087,.297),umber,1)
    for end in [-1,1]:
        x,y,z=hull(end,1)
        m.turn((0,y-.19,z),[(0,.115),(.32,.097),(.34,.14),(.47,.1),(.53,.014)],brass,2)
        for n in range(8):
            m.bulb((0,y+.16-.049*n,z-end*.089*n),(.078,.075,.074),gold if n%2 else 'ed6530',0,7,5)
    for sign in [-1,1]:
        for z in [.094]:
            m.beam((sign*1.22,.39,z),(sign*1.22,.824,z),.047,ebony)
            m.bulb((sign*1.22,.83,z),(.063,.078,.062),copper,2)
        m.beam((sign*1.198,.76,.094),(sign*1.198,.912,.094),.024,copper)
    m=Mesh('oar')
    m.beam((0,0,-.988),(0,0,1.93),.033,oak,n=12)
    m.beam((0,0,-.963),(0,0,-.406),.045,umber)
    m.bulb((0,0,1.96),(.16,.037,.53),oak,1,n=12,h=8)
    for z in [1.49,1.57,2.19,2.26]:
        m.box((0,0,z),(.22 if z>2 else .12,.07,.036),cream)
    from raft import fittings
    fittings()
    # Dry reeds and cane form a deck. Lash a low woven seat to it.
    m=Mesh('reeds')
    for i in range(39):
        x=1.271-i*.0671
        r=rng.uniform(.023,.039)
        m.beam((x,.139,-1.724),(x,.144,1.714),r,rng.choice(['d29e4d','d59b53','a77233','dea357']),r*.92,6)
    for j in range(5):
        z=-1.539+j*.77
        m.beam((-1.296,.164,z),(1.307,.17,z),.034,'8e5d38',.035,8)
        for k in [-1,1]:
            for i in range(3):
                x=(1.17-.033*i)*k
                m.cable([(x,.076+.135*cos(a),z+.071*sin(a)) for a in np.linspace(0,tau,11)],.013,cream,5)
    m=Mesh('river_seat')
    for x in [-.369,.369]:
        for z in [-.186,.196]:
            m.beam((x,0,z),(x,.445,z),.051,umber)
        m.beam((x,.412,-.239),(x,.42,.239),.045,oak)
    for j in range(14):
        z=-.2+.031*j
        m.beam((-.417,.428,z),(.417,.428,z),.024,cream if j%2 else 'ad853e',.021,6)
    for x in np.linspace(-.372,.372,19):
        m.cable([(x,.438+.016*(-1)**j,j*.042-.218) for j in range(12)],.012,'744729',4)
    # Folded robes, a basket and a short digging implement.
    m=Mesh('basket')
    m.turn((0,0,0),[(.0,.14),(.02,.146),(.189,.221),(.24,.237),(.25,.201)],oak,1,19)
    for j in range(11):
        h=.018+.01987*j
        r=.146+.00847*j
        m.cable([(r*cos(a),h,r*sin(a)) for a in np.linspace(0,tau,21)],.011,cream if j%3==0 else 'ab6638',6)
    for j in range(13):
        a=tau*j/13.
        m.beam((.145*cos(a),.005,.145*sin(a)),(.235*cos(a),.245,.235*sin(a)),.013,umber,n=5)
    m.cable([(.231*cos(a),.222+.392*sin(a),0.) for a in np.linspace(0,pi,15)],.021,oak,6)
    for colour,y in [(red,.245),(indigo,.301)]:
        m.bulb((0,y,0),(.18,.041,.161),colour,3,14,8)
        m.bulb((0,y,-.081),(.166,.044,.051),brass,3,14,8)
    m.beam((.339,.067,-.453),(.35,.074,.482),.026,oak)
    m.box((.35,.092,-.443),(.22,.053,.237),'4b4754',2)
    m=Mesh('paddle')
    m.beam((0,.0,0),(0,-1.62,0),.032,oak,.027,11)
    m.beam((-.135,.0,0),(.135,.0,0),.038,umber,n=9)
    m.bulb((0,-1.598,0),(.139,.386,.022),oak,1,13,9)
    for h in [-1.37,-1.39,-1.72]:
        m.box((0,h,0),(.223,.014,.036),cream)


def wheel():
    m=Mesh('wheel')
    ax=(up,east,-along)
    m.turn((0,0,0),[(-.085,.60),(-.085,.73),(-.062,.755),(.062,.755),(.085,.73),(.085,.6),(-.085,.60)],umber,1,36,ax)
    m.turn((0,0,0),[(-.068,.754),(-.066,.77),(.066,.77),(.068,.754)],ebony,2,36,ax)
    m.beam((-.23,0,0),(.23,0,0),.144,brass,n=14,mat=2)
    for side in [-1,1]:
        m.turn((side*.087,0,0),[(-.006,.612),(.006,.61),(.01,.664),(-.006,.669)],gold,2,36,ax)
    for i in range(14):
        a=i*tau/14
        v=array((0,sin(a),cos(a)))
        m.beam(v*.133,v*.626,.043,oak,.039)
        m.beam(v*.144,v*.21,.053,copper,n=8,mat=2)
        for side in (-1,1):m.bulb(v*.682+east*.091*side,(.015,.024,.024),gold,2,6,4)


def coach():
    wheel()
    m=Mesh('carriage')
    m.beam((-1.53,0,0),(1.53,0,0),.09,ebony)
    m.box((0,.14,0),(2.55,.185,3.31),umber,1)
    m.box((0,.248,0),(2.51,.04,3.29),'9d3b26',3)
    for z in (-1.56,1.56):m.box((0,.27,z),(2.42,.017,.07),gold,2)
    for sign in (-1,1):
        x=sign*1.23
        m.box((x,.62,0),(.087,.84,3.18),red,1)
        for h in [.27,.37,.79,.93,1.06]:
            m.beam((x,h,-1.65),(x,h,1.65),.067 if h>1 else .048,gold if h>.9 else brass,mat=2)
        for i in range(7):
            z=-1.32+i*.44
            m.bulb((x*1.036,.59,z),(.056,.145,.145),gold,2)
            m.bulb((x*1.069,.59,z),(.045,.078,.078),red,2)
        for z in [-1.6,1.54]:
            m.turn((x,.2,z),[(0,.102),(.22,.114),(.71,.078),(.92,.135),(1.07,.016)],gold,2,9)
        m.beam((sign*.43,-.05,1.06),(sign*.29,.23,4.27),.067,'714325')
        m.cable([(sign*1.21,1.06,1.62),(sign*1.23,1.54,1.55),(sign*1.27,2.,1.31)],.032,brass)
    m.beam((-1.76,.22,4.27),(1.76,.22,4.27),.062,oak)
    m.box((0,.57,1.58),(2.41,.67,.113),red)
    for i in range(3):
        m.box((0,.33+.26*i,1.65),(2.44,.054,.043),gold,2)
    # Two footholds below the rear beam for boarding.
    for sign in [-1,1]:
        m.beam((.95*sign,.105,-1.597),(.95*sign,-.308,-1.917),.044,brass)
        m.beam((.95*sign,-.31,-1.92),(.95*sign,-.304,-1.749),.036,brass)
    m.box((0,-.276,-1.856),(2.,.062,.35),oak,1)
    for z in [-2.02,-1.7]:m.box((0,-.256,z),(2.,.041,.024),brass,2)
    m=Mesh('canopy')
    for sign in [-1,1]:
        for z in [.9,-1.57]:
            m.beam((1.12*sign,.24,z),(1.12*sign,2.49,z),.052,brass,mat=2)
    for n in range(10):
        x1,x2=-1.44+.288*n,-1.44+.288*(n+1)
        m.grid([[(x,2.43+.37*cos(x/1.44*pi*.5),z) for x in np.linspace(x1,x2,4)] for z in [-1.86,1.34]],indigo if n%2 else '31496a',3)
        for z in [-1.86,1.34]:
            m.grid([[(x,2.43+.37*cos(x/1.44*pi*.5)-v*(.132+.084*sin(pi*(x-x1)/.288)),z) for x in np.linspace(x1,x2,7)] for v in [0,1]],'ddb057' if n%2 else red,3)
    for side in [-1,1]:
        m.beam((side*1.42,2.43,-1.89),(side*1.42,2.43,1.39),.033,gold,mat=2)

# Loft the back, rib cage and hindquarters from different cross sections.
# The fetlocks and hooves are separate from the muscles of the upper limbs.
def horse():
    m=Mesh('mare')
    coat='865033'
    muscle='73452d'
    lower='341f1b'
    black='251817'
    rows=[(-1.06,1.24,.045,.104),(-.96,1.23,.23,.304),(-.79,1.22,.343,.399),
        (-.63,1.23,.376,.424),(-.43,1.21,.353,.394),(-.13,1.18,.345,.415),
        (.17,1.182,.36,.466),(.46,1.229,.369,.463),(.62,1.223,.349,.485),
        (.78,1.25,.282,.418),(.92,1.27,.211,.337),(.993,1.33,.034,.15)]
    angles=np.linspace(0,tau,23)
    m.grid([[(w*cos(a),y+h*sin(a),z) for a in angles] for z,y,w,h in rows],coat,4,False,True)
    body=m
    m=Mesh('crest')
    # Rising neck.
    neck=[(1.16,.69,.298,.32),(1.43,.71,.318,.359),(1.56,.84,.222,.354),
          (1.73,1.,.198,.303),(1.95,1.124,.162,.252),(2.07,1.246,.134,.148),(2.15,1.29,.045,.079)]
    m.grid([[(w*cos(a),y,z+h*sin(a)) for a in angles] for y,z,w,h in neck],coat,4,True,True)
    for j in range(13):
        t=j/12
        x=(j%3-1)*.024
        m.cable([(x,.0+1.56+.59*t,.395+t*.835),
                 (x-.066-.017*sin(j),1.543+.593*t,.44+t*.84),
                 (x-.204+.062*t,1.39+.623*t,.44+t*.84)],.055,black,7)
    # Face and ears.
    m.bulb((0,1.958,1.4),(.193,.226,.254),coat,4,16,12)
    m.beam((0,2.018,1.468),(0,1.688,1.882),.161,coat,.114,16,4)
    m.bulb((0,1.679,1.864),(.14,.117,.132),'4b3027',4,14,8)
    m.cable([(0,2.144,1.506),(0,2.044,1.706),(0,1.78,1.95)],.025,'e7cdaf',7)
    for sign in (-1,1):
        m.bulb((sign*.124,1.867,1.422),(.096,.16,.142),muscle,4,13,10)
        # The two ear pinnae follow the bridle with their own flick.
        if sign>0:
            ear=Mesh('pinna')
            ear.beam((0.,0.,0.),(.062,.253,.006),.071,coat,.009,10,4)
            ear.bulb((.024,.105,.043),(.034,.071,.014),'522f24',4,8,5)
        m.bulb((sign*.165,2.032,1.537),(.032,.029,.04),black,2)
        m.bulb((sign*.18,2.041,1.564),(.009,.009,.012),cream,2,6,4)
        m.bulb((sign*.083,1.699,1.956),(.038,.029,.021),black,4)
        m.cable([(sign*.113,2.125,1.223),(sign*.21,1.933,1.419),(sign*.142,1.722,1.85)],.019,ebony,6)
        m.bulb((sign*.219,1.936,1.43),(.012,.05,.05),gold,2)
        # Shoulder blades, haunches and upper legs.
        body.bulb((.214*sign,1.14,.565),(.178,.413,.287),coat,4,14,11)
        body.bulb((.216*sign,1.17,-.694),(.174,.404,.293),coat,4,14,11)
    m.cable([(.146*cos(a),1.776+.112*sin(a),1.791+.093*sin(a)) for a in angles],.022,red,7)
    for sign in [-1,1]:
        m.bulb((sign*.144,1.777,1.789),(.015,.047,.049),brass,2,9,6)
        m.cable([(sign*.137,2.119,1.253),(sign*.132,2.126,1.48),(sign*.101,2.117,1.634),(0,2.133,1.61)],.016,red,7)
        for j in range(6):
            body.bulb((sign*(.318+.047*sin(j*.59)),1.417-.09*j,.324),(.046,.047,.041),gold,2,7,5)
    for points in m.points:points[:,:3]-=array((0.,1.31,.65))
    m=body
    for z in [.27,.37]:
        m.cable([(.372*cos(a),1.21+.472*sin(a),z) for a in angles],.043,red,7)
    for z in [.19,.46]:
        m.cable([(.378*cos(a),1.218+.482*sin(a),z) for a in angles],.023,brass,7,2)
    m=Mesh('switch')
    for i in range(10):
        x=rng.uniform(-.07,.07)
        m.cable([(x,1.48,-.916),(x,1.37,-1.118),(x,.84,-1.21),(x-.107,.42+rng.random()*.13,-1.27)],.041,black,6)
    for points in m.points:points[:,:3]-=array((0.,1.48,-.916))
    for rear in [False,True]:
        leg=Mesh('hind' if rear else 'fore')
        # Upper leg and shank pivot about the shoulder or hip.
        elbow=.17 if rear else -.065
        foot=-.083 if rear else -.012
        leg.beam((0,0,0),(0,-.325,elbow),.121,muscle,.095,12,4)
        leg.bulb((0,-.307,elbow),(.096,.139,.126),muscle,4,12,8)
        leg.beam((0,-.302,elbow),(0,-.593,foot),.091,lower,.051,10,4)
        leg.bulb((0,-.59,foot),(.063,.064,.076),lower,4)
        if rear:continue
        leg=Mesh('hoof')
        leg.beam((0,.0,0),(0,-.32,-.038),.04,lower,.033,9,4)
        leg.bulb((0,-.314,-.038),(.05,.065,.062),black,4)
        leg.beam((0,-.32,-.034),(0,-.43,.034),.043,'d6c5a8',.054,9,4)
        leg=Mesh('shoe')
        leg.turn((0,0,0),[(0,.084),(.013,.085),(.081,.059),(.094,.044)],'31201b',4,10)
