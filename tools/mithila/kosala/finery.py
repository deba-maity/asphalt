"""Individual head fittings and ceremonial vessels in actor-local metres."""
from kiln import *

pearl='f7e1b1'
jade='178a72'
garnet='b31635'


def loop(m,c,r,h,d,y=0,z=0,w=.002,g=1.17,n=34):
    m.cable([(r*sin(a),h+y*cos(a),d*cos(a)+z) for a in np.linspace(-g,g,n)],w,c,6,2)


def setting(m,p,size,stone=garnet):
    m.bulb(p,(size*.89,size*1.11,size*.41),brass,2,9,5)
    m.bulb(array(p)+along*size*.285,(size*.64,size*.89,size*.36),stone,2,10,6)


def coronet():
    # Kaikeyi wears a curved leaf diadem and a band of seed pearls.
    m=Mesh("kekaya")
    for i in range(4):
        loop(m,[copper,gold,brass,pearl][i],.098+i*.0003,.11+.004*i,.108,.009,.009,.0022,2.73,55)
    for j in range(-9,10):
        a=.142*j
        p=array([.099*sin(a),.115+.008*cos(a),.109*cos(a)+.009])
        m.bulb(p+up*.003,(.0042,.0043,.0041),jade if j%2==0 else garnet,2,8,4)
        h=.024+.028*math.exp(-(a/.42)**2)+.008*cos(9*a)
        mid=p+up*(h*.52+.01)
        top=p+up*(h+.011)
        m.grid([[p+up*.004,p+up*.004+east*.0003],[mid-.009*east,mid+.009*east],[top,top+.0003*east]],'c28436',2)
        if j%2==0:setting(m,mid+along*.002,.0046,'9e132e')
        for side in [-1,1]:
            m.cable([p+up*.004,mid+.009*side*east,top],.00147,gold,5,2)
        m.bulb(top,(.0029,.003,.0031),pearl,2,6,4)
    for a in np.linspace(-1.52,1.52,48):
        m.bulb((.1*sin(a),.107+.008*cos(a),.11*cos(a)+.009),(.00335,.00272,.00347),pearl,2,7,5)
    setting(m,(0,.159,.122),.015,jade)
    setting(m,(0,.119,.119),.0093,garnet)
    for side in [-1,1]:
        for dy in [0.,.007]:
            m.cable([(.098*side,.1,.018),(.084*side,.071,.039),(.081*side,.05+dy,.015)],.00175,gold,6,2)
        for y in [.025,.034,.04]:
            m.turn((.088*side,y,.013),[(0,.01),(.003,.012),(.004,.008)],brass,2,10)
        m.bulb((.088*side,.020,.013),(.0067,.009,.0067),pearl,2,9,6)


def matron(name,old):
    # The elder queen's pallu and Manthara's weathered cotton are shaped
    # independently, with weighted stitched edges above the temples.
    m=Mesh(name)
    silk='584654' if old else 'b85f23'
    border='986a52' if old else 'd99638'
    r=.116 if old else .123
    def vertex(t,a):
        rad=.32+.68*min(1,math.sin(t*1.25)+.023)
        fold=(.0048*cos(a*12.+t*1.15)+.0026*cos(a*19.))*min(1,t*.52)
        d=r*rad+fold
        x=d*sin(a)
        z=(d+.011)*cos(a)-.011-.012*math.tanh(t-1.)
        y=.253-.071*t*t if t<=1.1 else .167-(t-1.1)*.186
        y+=.009*math.cos(a*3.+t)
        return (x,y,z)
    def opening(t):
        if t<.08:return .015
        return min(1.447,max(.011,(t-1.03)*1.88+.225))
    rings=np.linspace(.01,2.27,22)
    def row(t):
        alpha=opening(t)
        return [vertex(t,a) for a in np.linspace(alpha,tau-alpha,53)]
    m.grid([row(t) for t in rings],silk,3,reverse=True)
    m.bulb((0,.246,0),(.052,.014,.053),silk,3,14,7)
    for s in [-1,1]:
        for line in range(3):
            m.cable([vertex(t,s*(opening(t)+.026+.044*line)) for t in rings],
                    .002 if line==1 else .0021,border if line!=1 else cream,5,2)
    if not old:
        for side in [1,-1]:
            m.cable([(side*x,y,z) for x,y,z in [(0,.117,.112),(.041,.125,.109),(.072,.113,.08),(.091,.098,.052),(.092,.071,.01)]],.0026,gold,6,2)
        setting(m,(0,.126,.119),.0095,jade)
        for a in np.linspace(-1.1,1.1,31):
            m.bulb((.094*sin(a),.124-.012*sin(3*a)**2,.106*cos(a)+.014),(.0036,.0036,.0036),pearl,2,6,4)


def forest():
    m=Mesh('river_lord')
    # Guha's forest gear is a wound cotton headwrap, with kingfisher
    # colours and three narrow leaves above the knot.
    def ribbon(t,offset,width):
        return [(.123*sin(a),offset+width*t+.031*cos(a+.52),.123*cos(a)-.011) for a in np.linspace(0,tau,40)]
    for k in range(4):
        m.grid([ribbon(t,.091+.018*k,.022) for t in [0,.5,1]],['123633','885029','346957','543b2b'][k],3,True)
    for a in np.linspace(.22,5.9,33):
        m.bulb((.126*sin(a),.107+.031*cos(a+.52),.126*cos(a)-.011),(.0058,.0058,.0058),brass,2,6,4)
    m.bulb((.099,.125,.075),(.034,.029,.032),copper,3,8,6)
    for i in [-1,0,1]:
        start=array((.104,.124,.084))
        axis=unit(array([.26+.37*i,1.,-.12]))
        a=unit(np.cross(axis,along))
        h=.131 if i else .169
        for sign in [1,-1]:
            for part,color in [((0,.53),'38624b'),((.53,.88),'2e8488'),((.88,1.),'985736')]:
                m.grid([[start+h*t*axis+a*.019*sign*math.sin(math.pi*t)*u+along*(.003-.004*u)
                    for u in [0,1]] for t in np.linspace(*part,6)],color,3,sign<0)
        m.beam(start,start+h*axis,.0022,cream,.0009,5)
    m=Mesh('river_turban')
    for k in range(5):
        loop(m,['dda959','b53621','b74721','9d361b','cc6331'][k],.104+k*.003,.100+k*.013,.118,.028+.002*k,-.009,.012,tau/2,39)
    for side in [-1,1]:
        start=array((-.103,.157,-.025))
        m.grid([[start+array((side*t*.016,-.16*t,-.068*t+u*.031)) for u in [0,1]] for t in np.linspace(0,1,9)],red,3,side<0)


def elder():
    m=Mesh('driver')
    for k in range(6):
        m.cable([((.109+.002*k)*sin(a),.103+.016*k+.026*cos(a+.48*k),.123*cos(a)-.006)
            for a in np.linspace(0,tau,46)],.0132,['764231','c38a52','ebca86','e7bf71','b56d37','d19f63'][k],8,3)
    m.bulb((0,.178,-.017),(.122,.054,.121),cream,3,21,9)
    loop(m,brass,.121,.113,.129,.018,-.01,.0034,1.82,39)
    setting(m,(0,.143,.126),.014,'9b241a')


def garlands():
    for name,c1,c2,sex in [('river_beads','754122','edbc71',1),('prince_chain','e8b055','4b998c',1),
                      ('pearls',pearl,gold,0),('ruby_torque',gold,garnet,0)]:
        m=Mesh(name)
        # Bring both ends up across the shoulder and behind the neck.
        # These sections were measured on the rigged silk, including the
        # extra thickness where the pallu crosses the clavicle.
        radius=.119 if sex else .112
        strands=2 if name=='river_beads' else 3
        for k in range(strands):
            drop=.127+.036*k
            def point(t):
                u=abs(t)
                a=min(1.,u)
                y=1.503-drop*(1.-a*a)
                x=math.copysign(radius*(.89+.05*k)*math.sin(a*1.3),t)
                z=.159+.005*k-.005*a
                if name=='prince_chain':z-=.021
                if t<0 and not sex:z-=.004
                if u>.73:
                    q=min(1.,(u-.73)/.27)
                    z-=.097*q*q
                    y+=.022*q
                if u>1.:
                    x*=math.cos((u-1.)*pi)
                    z-=.135*math.sin((u-1.)*pi)
                return (x,y,z)
            m.cable([point(t) for t in np.linspace(-1.5,1.5,65)],.0029,c1,6,1 if name=='river_beads' else 2)
            for j,t in enumerate(np.linspace(-.911,.911,28+2*k)):
                size=.005 if j%3 else .0067
                m.bulb(point(t),(size,size,size),c2 if j%5==1 else c1,
                       1 if name=='river_beads' else 2,6,4)
        if name!='river_beads':
            setting(m,(0,1.299,.15 if name=='prince_chain' else .171),.021,c2)


def vessels():
    m=Mesh("kalasha")
    m.turn((0,0,0),[(0,.061),(.012,.087),(.026,.075),(.049,.11),(.095,.127),(.15,.128),
                     (.189,.111),(.222,.068),(.245,.066),(.251,.089),(.26,.089),(.26,.073),
                     (.246,.051),(.222,.052)],copper,2,24)
    for h,r in [(.028,.082),(.119,.131),(.141,.132),(.166,.126),(.233,.069),(.253,.091)]:
        m.turn((0,h,0),[(0,r),(.003,r+.002),(.008,r)],gold,2,20)
    for a in np.linspace(0,tau,15):
        m.bulb((.128*sin(a),.156,.128*cos(a)),(.006,.009,.006),green,2,6,4)
    for a in np.linspace(0,tau,9):
        start=up*.238
        d=array((sin(a),0,cos(a)))
        left=unit(np.cross(d,up))
        m.grid([[start+d*t*.169+up*(.062*sin(t*3)+.02*t)+s*left*.037*sin(math.pi*t) for s in (-1,0,1)]
                for t in np.linspace(0,1,8)],leaf,0)
    m.bulb((0,.314,0),(.067,.094,.064),'87502e',1,17,10)
    m=Mesh('archersbank')
    for j in range(7):
        for i in range(8):
            x=-3.17+.88*i+.083*(j%2)
            y=.198+j*.391
            m.box((x,y,0),(.872,.384,.942),['86602d','b68042','bc8d4c','a97132'][(i+j)%4],1)
            for off in [-.29,.29]:m.box((x+off,y,0),(.018,.398,.957),'68502d',1)
    for x in [-3.67,3.67]:
        m.beam((x,0,.39),(x,3.29,.39),.126,umber,.084,10)
        m.bulb((x,3.27,.39),(.116,.172,.122),brass,2,9,6)
        m.beam((x,1.43,.35),(x-.35,0,-.34),.081,copper,.068,7)
    m.box((0,2.872,.19),(7.71,.26,.59),'733421',1)
    for y in [2.788,2.947]:m.box((0,y,.491),(7.77,.053,.033),gold,2)
    m.box((0,3.1,-.11),(7.91,.171,1.31),oak,1)
    for x in np.linspace(-3.84,3.84,32):
        m.beam((x,3.171,-.75),(x,3.171,.53),.112,red,.117,6,1)


def prince(exile=False):
    # Locks follow the contour behind the ears. A low topknot and a
    # narrow brow thread distinguish the younger prince during mourning.
    m=Mesh('prince_matted' if exile else 'prince')
    ink='21191b'
    brown='332321'
    goldband='cc9642'
    m.bulb((0,.162,-.012),(.111,.078,.125),ink,7,23,13)
    m.bulb((0,.081,-.086),(.099,.134,.068),ink,7,22,12)
    m.bulb((0,.224,-.061),(.073,.062,.068),brown,7,20,11)
    m.turn((0,.201,-.061),[(0,.067),(.008,.076),(.017,.069)],brown if exile else goldband,7 if exile else 2,20)
    for k in range(21):
        a=k*tau/21.
        m.cable([(.067*sin(a+.56*t),.197+.077*t+.024*sin(pi*t),-.061+.076*cos(a+.56*t)*(.96-.54*t))
                for t in np.linspace(0,1,8)],.008,'362728' if k%4==0 else ink,6,7)
    for sign in [-1,1]:
        for j in range(13):
            a=j/12
            crest=.116+.054*a
            u=.018+.085*a
            # Parting swept from the temple back to the tied knot.
            path=[(.01*sign,crest+.024,.099-a*.068),(.058*sign,crest+.042,.086-.076*a),
                  (.091*sign,crest+.023,.061-.08*a),(.104*sign,crest-.011,.014-.071*a),
                  (.096*sign,crest-.015,-.056-.051*a),(.062*sign,.184,-.115),(.025*sign,.211,-.117)]
            m.cable(path,.012+.006*a,ink if j%3 else brown,6,7)
        for j in range(10):
            a=j/9.
            x=sign*(.035+.066*a)
            z=-.125+.071*a**4
            y=.064+.081*a*a
            end=.0-.091*(1.-abs(1.-a*1.26))
            nodes=[(x+.008*sign*sin(t*12+j),y*(1.-t)+end*t,z-.018*sin(3.51*t)-.014*cos(7.*t+j)) for t in np.linspace(0,1,13)]
            m.cable(nodes,.012,ink if j%4 else '35272a',7,7)
        for n in range(5):
            z=.056-n*.013
            x=sign*(.075+.006*n)
            m.cable([(x,.145,z+.01),(x*1.08,.123,z+.016),(x*1.07,.101,z),(x,.082,z-.019)],
                    .0067,'2a1b19',7,7)
    if exile:return
    # A small gilded knot above the tilak and a thread across the brow.
    for n in [-1,0,1]:
        loop(m,goldband if n else 'a33425',.117,.103+.003*n,.125,.019,-.006,.0022,1.94,48)
    for a in np.linspace(-1.44,1.44,37):
        m.bulb((.119*sin(a),.104+.019*cos(a),.126*cos(a)-.006),(.0027,.0029,.0026),pearl,2,6,4)
    setting(m,(0,.124,.122),.0074,garnet)


def make():
    prince()
    prince(True)
    coronet()
    matron('koshala',False)
    matron('nurse',True)
    forest()
    elder()
    garlands()
    vessels()
