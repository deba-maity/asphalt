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
    # Anchor the fine chain on the circlet and turn it down to the
    # earring stud, keeping the ear and its pendant clear in profile.
    for side in [-1,1]:
        path=array([(.098*side,.118,.027),(.098*side,.101,.036),
                    (.094*side,.074,.041),(.086*side,.044,.028)])
        m.cable(path,.00133,'ca883c',6,2)
        for a,b in zip(path,path[1:]):
            for t in (.25,.75):m.bulb(a+(b-a)*t,(.00216,.00261,.00217),pearl,2,7,4)
        m.bulb(path[-1],(.003,.004,.003),garnet,2,9,6)


def matron(name,old):
    # The silk is closed across the crown. Release it at the parting and
    # lay the rear folds behind the bun as the hem reaches the shoulders.
    # Dimensions in millimetres from the shared head joint.
    from scipy.interpolate import PchipInterpolator
    m=Mesh(name)
    silk='554052' if old else 'a63823'
    border='ba8765' if old else 'e3a34a'
    guide=array([
        # y, half width, front, back, opening
        (207.,  .03, 27.,  26.97, .0),
        (204., 33., 67., -31., .0),
        (193., 53., 87., -56., .0),
        (178., 69., 95., -72., .0),
        (165., 78., 98., -80., .37),
        (141., 86., 99., -91., .87),
        (114., 91.,101.,-100.,1.14),
        ( 86., 94.,101.,-110.,1.29),
        ( 54., 93.,103.,-124.,1.38),
        ( 20., 91.,102.,-136.,1.45),
        ( -9., 91.,104.,-143.,1.53),
        (-42., 94.,104.,-146.,1.66),
        (-73.,103.,104.,-151.,1.83),
        (-115.,115.,107.,-153.,2.04),
        (-154.,126.,112.,-159.,2.22)])
    if old:
        guide[4:,4]+=.091
        guide[6:,1]-=2.
        guide[9:,0]+=np.linspace(0.,22.,6)
    section=PchipInterpolator(np.arange(len(guide)),guide)
    def vertex(t,a,lift=0.):
        y,w,front,back,gap=section(t)
        edge=min(1.,max(0.,(t-3.)*.28))
        loose=min(1.,max(.0,(t-5.)*.145))
        # The selvage is heavier than the middle of the silk. On either
        # side smaller flutes trail off towards a broad central pleat.
        f=a+.143*sin(.51*t+.35)*edge+.024*t
        fold=(2.75*cos(14.*f)+2.*cos(21.*a+.73*t)+.8*sin(34.*a-.5*t))*loose
        fold+=(1.-loose)*edge*1.3*sin(a*9.+t*.88)+lift
        x=(w+fold)*sin(a)+edge*(1.4*cos(.79*t)+loose*3.8)
        z=(front+back)*.5+((front-back)*.5+fold)*cos(a)
        y+=edge*(1.5*sin(a*5.+.34*t)+2.5*sin(a+.31))*abs(sin(a*.5))
        return array([x,y,z])*.001
    def boundary(t,side,offset=0.,lift=0.):
        gap=section(t)[-1]
        return vertex(t,side*(gap+offset),lift)
    rings=np.linspace(.0,14.,43)
    def row(t):
        alpha=section(t)[-1]
        return [vertex(t,a) for a in np.linspace(alpha,tau-alpha,83)]
    cloth=array([row(t) for t in rings])
    weight=.985-.163*np.clip((np.arange(43)[:,None]-22.)/18.,0.,1.)
    m.grid(cloth,silk,3,reverse=True,tint=weight)
    m.points[-1][:83,3:6]=up
    # At the pole dx and dy are almost parallel. Use the limiting crown
    # normal rather than the inward-facing fallback on the collapsed ring.
    edge=np.linspace(3.,14.,50)
    for side in (-1,1):
        # Each thin ornamental line follows the local normal of the silk.
        for band,rad,dye in [(0.,.00165,border),(.025,.00075,cream),(.084,.00116,border),(.109,.00056,cream)]:
            m.cable([boundary(t,side,band,1.) for t in edge],rad,dye,6,3 if old else 2)
        n=19 if old else 29
        for j,t in enumerate(np.linspace(3.13,13.81,n)):
            p=boundary(t,side,.055,1.2)
            m.bulb(p,(.00164,.00257,.00183),border if j%4 else cream,3 if old else 2,6,4)
        if not old:
            for j,t in enumerate(np.linspace(4.,13.89,14)):
                p=boundary(t,side,.149,1.42)
                m.bulb(p,(.0024,.00271,.00273),gold,2,6,4)
                m.bulb(p+side*east*.0012+along*.0006,(.0018,.00177,.002),jade if j%2 else garnet,2,6,4)
    if not old:
        for side in [1,-1]:
            path=[(0,.119,.106),(.021,.12,.103),(.048,.124,.094),(.068,.130,.068),(.075,.131,.047)]
            m.cable([(side*x,y,z) for x,y,z in path],.00155,gold,6,2)
            for i in range(4):
                for t in np.linspace(0.,1.,4,endpoint=False):
                    x,y,z=array(path[i])*(1.-t)+array(path[i+1])*t
                    m.bulb((x*side,y-.0024,z+.001),(.00235,.00268,.00241),pearl,2,7,5)
        setting(m,(0,.12,.108),.0071,jade)
        for t in np.linspace(.128,.172,9):
            m.bulb((0,t,.105-.102*(t-.128)),(.0021,.0028,.0024),gold,2,6,4)
        setting(m,(0,.165,.102),.0088,garnet)

def coiled(m,centre,radii,palette,wrap,locks=25,turn=.92):
    """Sweep narrow locks around an ellipsoidal core into a low crown."""
    rx,ry,rz=radii
    m.bulb(centre,(rx*.946,ry*.965,rz*.946),palette[0],7,24,12)
    for i in range(locks):
        def point(t):
            u=-1.12+2.61*t
            a=tau*i/locks+turn*(t+.046*sin(t*5.+i))
            r=cos(u)*(.971+.038*cos(i*2.13))
            return array(centre)+array((rx*sin(a)*r,ry*sin(u),rz*cos(a)*r))
        m.cable([point(t) for t in np.linspace(0,1,12)],.0054,palette[(i*7)%len(palette)],5,7)
    for row in range(2):
        dy=-.48+row*.114
        curve=[array(centre)+array(((rx+.007)*sin(a)*cos(dy),ry*dy+.0017*sin(3*a),
                                    (rz+.007)*cos(a)*cos(dy))) for a in np.linspace(0,tau,39)]
        m.cable(curve,.0035,wrap,6,1 if wrap!=gold else 2)


def hermits():
    # The tying cords sit on the existing head joint. The base of each
    # chignon covers the smaller knot under it as the performer looks up.
    for name,centre,radii,colours,band in [
        ('forest_knot',(-.006,.235,-.039),(.062,.074,.063),('76685b','b1a393','958778','71665e'),'8e4321'),
        ('court_knot',(0,.21,-.051),(.074,.048,.072),('b8aca0','bcb3a9','93877d','cfbfad'),cream),
        ('ash_knot',(.011,.216,-.042),(.06,.059,.059),('534b44','94887d','685b54','7c7068'),'b26027')]:
        m=Mesh(name)
        coiled(m,centre,radii,colours,band,24,1.61 if name=='forest_knot' else .83)
        if name=='forest_knot':
            for side in (-1,1):
                for j in range(8):
                    a=.23+j*.167
                    def lock(t):
                        f=.55+.47*sin(pi*t*.84)
                        return (side*(f*.092*sin(a)+.004*cos(9*t+j)),.152-.208*t+.012*sin(3*j)*t,
                                -.10*cos(a)-.025-.014*sin(7*t+j)-.038*t)
                    m.cable([lock(t) for t in np.linspace(0,1,12)],.0085,colours[j%4],6,7)
        if name=='ash_knot':
            for a in np.linspace(0,tau,24,endpoint=False):
                m.bulb((.011+.061*sin(a),.191+.003*sin(a),-.042+.061*cos(a)),
                       (.007,.007,.007),'78432b' if cos(5*a)>.0 else '934626',1,7,5)


def forest():
    m=Mesh('river_lord')
    # Guha's twisted cotton band is tied above one ear.
    for k,colour in enumerate(['9d5525','e79d46','2c8476','398e7d','216455','dfa653']):
        arc=[((.105+.003*k)*sin(a),.092+.011*k+.028*cos(a+.21*k),(.12+.001*k)*cos(a)-.005)
             for a in np.linspace(0,tau,55)]
        m.cable(arc,.008 if k in (1,5) else .011,colour,9,3)
    for a in np.linspace(-1.33,1.48,24):
        m.bulb((.117*sin(a),.103+.027*cos(a+.22),.131*cos(a)-.005),(.004,.004,.004),gold,2,7,5)
    start=array((.096,.131,.087))
    for i in [-1,0,1]:
        h=.106 if i else .151
        def shaft(t):
            return start+h*t*array((i*.34+.25*t,1.,.18-.49*t))
        for sign in [1,-1]:
            for j in range(16):
                def barb(t,u):
                    r=.015*math.sin(pi*t)**.73*(.92+.06*sin(j*.7))
                    return shaft(t)+array((r*sign*u,r*u*.66,-r*u*.45))
                c=('448776','378471','196972','327582')[j%4] if j<14 else 'c07734'
                m.grid([[barb(t,u) for u in [0.,.56,1.]] for t in [j/16,(j+.964)/16]],c,3,sign<0)
        m.cable([shaft(t) for t in np.linspace(0,1,13)],.0011,cream,5,2)
    m.bulb(start,(.022,.019,.013),'db9335',2,15,8)
    setting(m,start+.011*along,.012,jade)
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


def queen_chains(name):
    # Ridge lines in mm over the left pallu and the right blouse. Fit to
    # the 83rd percentile of 1,616 spine-relative samples. The jeweled
    # section bridges the small valleys where a chain would be under tension.
    from scipy.interpolate import PchipInterpolator
    m=Mesh(name)
    koshala=name=='pearls'
    bronze='a46325'
    wire='c18339' if koshala else 'be7830'
    pearl_tone='eddec0'
    profile=[
        [43,77,97,109,116,119,119,120,123,129,128,127,129,131,132,132,130,125,112,94,57],
        [41,85,108,119,121,121,128,141,143,145,144,142,143,143,141,138,137,130,119,104,64],
        [38,92,113,122,124,134,145,152,155,156,156,154,151,148,145,142,140,139,127,109,60]]
    for k in ([0,2] if koshala else [0,1]):
        depth=PchipInterpolator(np.linspace(-1,1,21),profile[k])
        def point(t):
            return array([(.09+k*.006)*sin(t*1.32),
                1.534-(.12,.163,.205)[k]*(1.-abs(t)**2.08),depth(t)*.001])
        path=[point(t) for t in np.linspace(-1.,1.,91)]
        m.cable(path,.0014,wire,7,2)
        for side in (-1,1):
            p=point(side)
            m.cable([p,(p[0]*.97,1.543,.02),(p[0]*.91,1.541,-.017),
                     (p[0]*.77,1.512,-.058)],.00142,wire,6,2)
        # Spacing is measured along the curved chain instead of by angle.
        lengths=np.r_[0.,np.cumsum(np.linalg.norm(np.diff(path,axis=0),axis=1))]
        spacing=.0085 if koshala else (.0104 if k else .0088)
        count=round(lengths[-1]/spacing)
        for i,u in enumerate(np.linspace(.0,lengths[-1],count)):
            t=np.interp(u,lengths,np.linspace(-1.,1.,len(path)))
            p=point(t)
            if koshala:
                r=.00348 if i%5 else .00392
                m.bulb(p,(r,r,r),pearl_tone if i%5 else wire,2,8,5)
            elif i%3==1:
                setting(m,p,.0051,garnet)
            else:
                m.bulb(p,(.003,.00365,.0032),wire,2,8,5)
        if k:
            centre=point(0.)-.011*up+.002*along
            setting(m,centre,.0137,jade if koshala else garnet)
            for i in range(11):
                a=tau*i/11.
                p=centre+.0129*east*sin(a)+.015*up*cos(a)
                m.bulb(p,(.0023,.00245,.0025),pearl_tone,2,7,5)
            m.bulb(centre-up*.022,(.0032,.005,.003),pearl_tone,2,8,6)


def garlands():
    for name,c1,c2,sex in [('river_beads','754122','edbc71',1),('prince_chain','e8b055','4b998c',1),
                      ('pearls',pearl,gold,0),('ruby_torque',gold,garnet,0)]:
        if not sex:
            queen_chains(name)
            continue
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
    goldband='e3a954'
    m.bulb((0,.148,-.009),(.099,.075,.118),ink,7,28,14)
    # Parted locks close the forehead triangle and follow the scalp.
    for side in (-1.,1.):
        for j in range(12):
            s=j/11.
            def crown(t):
                a=(s*.953+.19*t)*side
                b=.166+1.60*t
                return (.102*sin(a)*cos(b),.126+.105*sin(b)+.006*sin(6*t+s*2.),
                        -.012+.121*cos(a)*cos(b))
            m.cable([crown(t) for t in np.linspace(0.,1.,14)],.0071,
                    '2a201e' if j%3 else '372827',6,7)
    m.bulb((0,.082,-.078),(.092,.126,.061),ink,7,22,12)
    coiled(m,(0,.222,-.06),(.063,.056,.059),(ink,brown,'251c1d','3c2c2a'),
           '703f29' if exile else gold)
    for sign in [-1,1]:
        for j in range(13):
            a=j/12
            def sweep(t):
                theta=t*2.57+a*1.58*(1.-t)
                height=.14+.069*sin(1.61*t)-.027*a+.019*sin(3.9*t)-.022*sin(theta*1.32)**2
                r=1.-.52*t**1.85
                return (.103*sign*sin(theta)*r,height+.006*sin(6.97*t+2.*a),
                        -.008-.031*t+.123*cos(theta)*r)
            m.cable([sweep(t) for t in np.linspace(0.,1.,16)],.008 if j<8 else .0069,
                    ink if j%3 else brown,6,7)
        for j in range(10):
            a=j/9.
            x=sign*(.004+.088*a)
            z=-.134+.077*a*a
            y=.161-.027*a
            end=-.083+.047*a**3+.008*sin(j*5.)
            nodes=[(x*(.67+.43*sin(2.4*t))+.007*sign*sin(t*16+j),y*(1.-t)+end*t,
                    z+.033*(1.-t)**3-.015*sin(3.51*t)-.01*cos(8.*t+j)) for t in np.linspace(0,1,18)]
            m.cable(nodes,.0097,ink if j%4 else '35272a',7,7)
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



def pendants():
    # Mount at the working BellL/BellR pivots. One earring per mesh,
    # the stud stays on the head while only the pendant swings.
    m=Mesh('lotus_drop')
    m.cable([(0,.002,0),(0,-.007,.001)],.0015,gold,7,2)
    setting(m,(0,-.010,.001),.0052,garnet)
    m.turn((0,-.010,.001),[(-.014,.0003),(-.013,.010),(-.011,.011),
                            (-.008,.008),(-.005,.005),(-.003,.002)],gold,2,19)
    for i,a in enumerate(np.linspace(.0,tau,11,endpoint=False)):
        v=east*cos(a)+along*sin(a)
        m.bulb(.0096*v-.025*up+.001*along,(.0022,.0031,.0021),pearl,2,7,4)
        m.bulb(.0082*v-.0195*up+.001*along,(.0018,.0021,.0018),garnet,2,6,4)
    m.bulb((.0,-.028,.001),(.0036,.006,.0037),jade,2,9,5)
    m=Mesh('pearl_fan')
    m.cable([(0,.001,0),(0,-.007,0)],.00125,gold,7,2)
    for i in range(-3,4):
        a=i*.39
        d=.016*array([sin(a),-cos(a),.12])
        m.cable([-.006*up,-.006*up+d*.94],.00123,gold,5,2)
        m.bulb(-.006*up+d,(.00287,.00365,.00292),pearl,2,7,5)
    setting(m,(0,-.006,0),.0063,garnet)
    m=Mesh('bell_bud')
    m.cable([(0,.002,0),(0,-.006,.001)],.00125,copper,6,2)
    m.bulb((0,-.009,0),(.0057,.0067,.005),copper,2,11,6)
    m.bulb((0,-.009,.002),(.0035,.0047,.0044),garnet,2,9,6)
    m.bulb((0,-.016,0),(.0026,.0036,.0022),gold,2,8,5)
    m=Mesh('hammered_silver')
    for i in (0,1):
        m.cable([(.009*sin(a),-.010+.011*cos(a),.002*i)
                 for a in np.linspace(.0,tau,24)],.0013,'ccbda2',6,2)
    m.bulb((0,-.021,.001),(.00465,.0043,.004),brass,2,9,6)
    m=Mesh('hair_buds')
    # A small cluster tucked into Dipika's hair over one ear.
    for i in range(8):
        t=i/7.
        a=.23+t*1.12
        v=array([cos(a),.09,-sin(a)])
        p=.086*v+(.067-.039*t)*up+.021*along
        m.bulb(p,(.0067,.0067,.007),leaf,0,7,4)
        for k in range(6):
            d=.0058*(up*cos(k*1.047+i)+array([sin(a),0.,cos(a)])*sin(k*1.047+i))
            m.bulb(p+d+.0026*v,(.0044,.0043,.0047),'ffdba6' if i%3 else 'e85422',0,6,4)
        m.bulb(p+.006*v,(.0038,.0041,.004),gold,0,7,4)


def make():
    pendants()
    prince()
    prince(True)
    hermits()
    coronet()
    matron('koshala',False)
    matron('nurse',True)
    forest()
    elder()
    garlands()
    vessels()
