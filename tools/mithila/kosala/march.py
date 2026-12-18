"""Articulated caravan. Metres, looking down +Z. The joint locations
match the bind pose used in column.gd. No textures beyond the workshop set.
"""
from kiln import *

skin='726768'
pale='917c75'
mud='635554'
brown='894930'
ochre='ce762d'
wine='822636'
dark='362827'
cloth='225c65'


def tube(m,path,color,kind=1,count=11):
    """Smooth section following a taper, with a parallel-transport frame."""
    line=array([p[:3] for p in path])
    t=np.linspace(.0,tau,count+1)[:,None]
    last=None
    rings=[]
    for row,ray,c in zip(path,np.gradient(line,axis=0),line):
        d=unit(ray)
        x=unit(east-d*np.dot(d,east)) if last is None else unit(last-d*np.dot(d,last))
        z=np.cross(x,d)
        rings.append(c+x*row[3]*np.cos(t)+z*row[-1]*np.sin(t))
        last=x
    m.grid(rings,color,kind,True,True)


def torso():
    m=Mesh('gaja')
    # Rounded back, narrow neck where the mahout sits, broad shoulders.
    n=26
    rings=[]
    for z,y,radius,height in [(-1.51,2.012,.018,.017),(-1.466,2.0,.283,.302),
            (-1.34,1.91,.537,.571),(-1.07,1.878,.746,.797),(-.687,1.86,.823,.923),
            (-.19,1.852,.857,.993),(.15,1.851,.847,.981),(.643,1.891,.794,.866),
            (.987,1.952,.761,.742),(1.287,2.012,.58,.57),(1.423,2.04,.411,.472),
            (1.525,2.15,.202,.303),(1.609,2.18,.02,.107)]:
        rings.append([(radius*cos(a)*(1.-.088*sin(a)),y+height*sin(a),z) for a in np.linspace(.0,tau,n+1)])
    m.grid(rings,skin,1,False,True)
    # Quilted blanket with embroidered binding, a girth underneath it.
    def saddle(z,a,bump=0):
        x=.947-.081*z*z
        return ((x+bump)*sin(a),1.915+(1.015-.217*z*z+bump)*cos(a),z)
    for colour,top,bottom,width,bump,mat in [
          (wine,1.784,-1.004,1.543,.012,3),(brass,1.739,-.956,1.446,.021,2),
          ('224f58',1.659,-.887,1.314,.028,3),('dc9539',1.572,-.856,1.251,.033,2),
          (wine,1.538,-.819,1.171,.038,3)]:
        m.grid([[saddle(z,a,bump) for a in np.linspace(-top,top,22)] for z in np.linspace(bottom,bottom+width,9)],colour,mat,True)
    for s in [-1.,1.]:
        for j in range(11):
            root=saddle(-.906+j*.134,1.78*s,.023)
            x,y,z=root
            m.beam(root,(x,y-.135,z),.013,brass,.027,5,2,False)
            m.bulb((x,y-.139,z),(.032,.044,.031),ochre,3,6,4)
        for j in range(5):
            z=-.694+j*.225
            a=1.234*s
            m.panel(saddle(z-.104,a,.05),saddle(z,a-.218,.065),
                    saddle(z+.104,a,.05),saddle(z,a+.218,.065),gold,2)
    # The driver sits behind the two domes of the skull.
    driver(m,(0,2.698,.698))
    m.beam((.11,2.67,-.62),(.11,4.633,-.706),.032,umber,.024,7)
    m.bulb((.11,4.65,-.707),(.041,.089,.041),gold,2)
    m=Mesh('gaja_tail')
    tube(m,[(.0,.0,.0,.068),(.0,-.54,-.092,.045),(.0,-1.051,-.148,.027),(.0,-1.379,-.097,.022)],mud,1,7)
    for k in range(8):
        phi=k*2.4
        m.beam((.0,-1.29,-.096),(.061*cos(phi),-1.582,-.098+.07*sin(phi)),.023,dark,.001,4,0,False)
    m=Mesh('dhvaja')
    for j in range(6):
        m.grid([[((.044+.133*x)*sin(x*7.),-.085*k-.33*x*x-.035*x*sin(x*8.),
                  -x*(1.439-.404*sin(pi*k/6))) for x in np.linspace(.0,1.,15)]
                 for k in (j,j+1)],gold if j in (0,5) else 'a6282a',2 if j in (0,5) else 3)


def driver(m,p):
    base=array(p)
    for s in (-1.,1.):
        knee=base+(.383*s,-.143,.254)
        m.beam(base+(.09*s,.074,.0),knee,.122,cloth,.083,7,3)
        m.beam(knee,knee+(.155*s,-.32,.006),.078,brown,.042,7,0)
        shoulder=base+(.166*s,.499,.059)
        wrist=base+(.125*s,.261,.46)
        elbow=base+(.207*s,.27,.239)
        m.beam(shoulder,elbow,.065,brown,.059,7,0)
        m.beam(elbow,wrist,.059,brown,.041,7,0)
        m.bulb(wrist,(.049,.042,.064),brown,0,6,4)
    m.bulb(base+(.0,.1,.0),(.205,.156,.171),cloth,3,9,5)
    m.bulb(base+(.0,.329,.03),(.203,.302,.121),brown,0,10,6)
    m.beam(base+(.16,.535,.059),base+(-.17,.137,.051),.093,ochre,.059,7,3)
    m.beam(base+(.0,.549,.049),base+(.0,.666,.111),.065,brown,n=7,mat=0)
    m.bulb(base+(.0,.739,.112),(.099,.135,.103),brown,0,9,6)
    m.bulb(base+(.0,.823,.083),(.143,.089,.142),'b74429',3,9,6)
    m.bulb(base+(.0,.867,.076),(.118,.062,.129),ochre,3,9,5)
    m.beam(base+(.0,.744,.21),base+(.0,.701,.234),.021,brown,.01,6,0)


def skull():
    # Pivot at z=1.217 y=2.148. Eye below the domes, ears behind.
    m=Mesh('gaja_head')
    tube(m,[(0,-.491,.307,.032,.041),(0,-.419,.356,.292,.311),
        (0,-.171,.32,.456,.463),(0,.071,.284,.522,.571),
        (0,.239,.264,.502,.519),(0,.392,.246,.438,.391),
        (0,.49,.227,.36,.264),(0,.552,.21,.19,.148),
        (0,.566,.19,.015,.027)],skin,1,20)
    for side in [-1,1]:
        def p(x,y,z):return (x*side,y,z)
        m.bulb(p(.214,.421,.403),(.254,.248,.307),skin,1,15,8)
        angle=.671*side
        orient=[(cos(angle),.0,-sin(angle)),up,(sin(angle),.0,cos(angle))]
        m.bulb(p(.393,.108,.613),(.15,.096,.042),mud,1,14,7,orient)
        m.bulb(p(.417,.068,.639),(.052,.025,.027),'281b19',0,11,6,orient)
        m.bulb(p(.431,.078,.66),(.007,.007,.007),cream,2,6,3)
        m.cable([p(.331,.102,.697),p(.371,.127,.674),p(.432,.137,.633),
                 p(.478,.11,.536)],.023,pale,7,1)
        m.cable([p(.285,.511,.639),p(.367,.424,.649),p(.471,.327,.513),
                 p(.53,.212,.316),p(.483,-.111,.319),p(.394,-.286,.388)],.022,wine,7,3)
        m.bulb(p(.212,-.243,.65),(.164,.182,.232),skin,1,12,7)
        tube(m,[(*p(.211,-.219,.628),.114),(*p(.261,-.304,.806),.089),
                (*p(.318,-.421,1.084),.069),(*p(.37,-.477,1.361),.049),
                (*p(.388,-.425,1.64),.032),(*p(.366,-.334,1.865),.012),
                (*p(.347,-.25,1.955),.001)],'f2e3bf',0,10)
        m.beam(p(.264,-.307,.816),p(.287,-.347,.916),.098,gold,.087,10,2)
    # Red and yellow forehead paint.
    m.cable([(-.368,.451,.648),(-.172,.366,.708),(.0,.309,.77),(.172,.366,.708),(.368,.451,.648)],.031,wine,7,3)
    m.bulb((0,.309,.793),(.064,.089,.027),gold,2,8,6)
    m.cable([(.0,.26,.796),(.0,.195,.842),(.0,.086,.875)],.016,'bd4224',6,3)
    for s in [-1.,1.]:
        m.cable([(.097*s,.288,.785),(.092*s,.184,.828),(.079*s,.089,.869),(.01*s,.035,.873)],
                .013,cream,6,3)
    m=Mesh('gaja_ear')
    # Small, rounded ear with a folded point at the bottom.
    rim=[(.0,.191,.0),(.156,.318,-.03),(.345,.294,-.103),(.505,.214,-.192),
        (.62,.064,-.32),(.647,-.133,-.343),(.619,-.229,-.32),(.479,-.39,-.206),
        (.323,-.559,-.109),(.231,-.706,-.031),(.168,-.717,-.014),(.097,-.595,-.036),(.04,-.414,.0)]
    center=array((.206,-.164,.017))
    edge=array([*rim,rim[0]])
    for u,v,c in [(0.,.68,skin),(.68,.914,pale),(.914,1.,mud)]:
        m.grid([center+(edge-center)*max(k,.001)+along*.057*sin(pi*k) for k in np.linspace(u,v,4)],c,1,False,True)
    m.cable(rim[:6],.039,skin,6,1)
    # Short overlapping sections, axis -Y, uneven lateral folds.
    m=Mesh('gaja_trunk')
    m.turn((0,0,0),[(-.286,.779),(-.239,.944),(-.212,.966),(-.188,.917),(-.164,.985),
            (-.133,.971),(-.1,.944),(-.083,.983),(-.047,.991),(.036,.951),(.115,.74)],skin,1,14)
    m=Mesh('gaja_lip')
    m.turn((.0,.0,.0),[(-.133,.041),(-.105,.048),(-.069,.067),(.04,.083),(.105,.063)],pale,1,10)
    for s in (-1.,1.):
        m.bulb((.023*s,-.132,.0),(.023,.008,.031),dark,0,7,4)
    m.bulb((.0,-.127,.046),(.036,.061,.022),mud,1,8,5)


def limbs():
    for hind in [False,True]:
        m=Mesh('gaja_haunch' if hind else 'gaja_shoulder')
        # Shoulder / hip at 1.84. Hinge at .912.
        z=.148 if hind else -.074
        tube(m,[(.0,-1.062,z,.134),(.0,-.976,z,.243),(.0,-.842,z,.262),(.0,-.568,z*.87,.293,.349),
                (.0,-.284,z*.52,.344,.45 if hind else .373),(.0,.049,.0,.363,.447),
                (.0,.278,.0,.274,.341),(.0,.474,.0,.152),(.0,.512,.0,.019)],skin,1,12)
        m=Mesh('gaja_calf' if hind else 'gaja_arm')
        # Carpus and the broad weight-bearing pad, with individually raised nails.
        tube(m,[(.0,-.847,-z,.224,.209),(.0,-.736,-z,.196,.22),
                (.0,-.579,-z*.83,.203,.219),(.0,-.514,-z*.87,.207,.211),
                (.0,-.454,-z*.91,.201,.21),(.0,-.363,-z*.794,.205,.218),
                (.0,-.173,-z*.29,.233,.246),(.0,-.076,.0,.242),(.0,.094,.0,.214),
                (.0,.156,.0,.107)],skin,1,11)
        m.turn((0,-.912,-z+.052),[(0,.16),(.014,.233),(.075,.241),(.129,.217),(.183,.197),(.256,.117)],mud,1,13)
        for n in range(4 if hind else 5):
            a=(n-(1.5 if hind else 2.))*.493
            m.bulb((.211*sin(a),-.844,-z+.052+.214*cos(a)),(.058,.058,.044),'ab927b',0,7,4)


def footmen():
    for i in range(3):
        m=Mesh('footman'+str(i))
        skin_tone=['995334','804526','9b5d3b'][i]
        wrap=[wine,cloth,'b54a29'][i]
        robe=[ochre,cream,wine][i]
        m.turn((0,0,0),[(.751,.161),(.887,.186),(.94,.149),(1.093,.153),
                         (1.297,.219),(1.393,.226),(1.435,.103)],wrap,3,8)
        m.turn((0,0,0),[(.822,.199),(.911,.204),(.949,.179)],brass,2,8)
        m.beam((0,1.37,0),(0,1.5,.017),.067,skin_tone,n=6,mat=0,cap=False)
        m.bulb((0,1.571,.046),(.102,.123,.103),skin_tone,0,8,5)
        m.bulb((0,1.512,.071),(.091,.091,.091),dark,0,7,4)
        m.bulb((0,1.592,.083),(.092,.071,.077),skin_tone,0,7,4)
        m.bulb((0,1.673,.028),(.131,.089,.13),robe,3,8,5)
        m.bulb((0,1.713,.009),(.118,.078,.127),robe,3,7,4)
        for s in (-1.,1.):
            m.bulb((s*.201,1.357,0),(.083,.085,.096),brass,2,6,4)
            m.beam((s*.203,1.369,0),(s*.292,1.074,.061),.083,skin_tone,.047,6,0,False)
            m.beam((s*.292,1.074,.061),(s*.326,1.221,.248),.059,skin_tone,.044,6,0)
        # Round hide shield and a pole with an iron leaf.
        m.bulb((.29,1.146,.283),(.279,.292,.052),brass,2,9,5)
        m.bulb((.29,1.146,.295),(.251,.266,.062),dark,0,9,5)
        m.bulb((.29,1.146,.348),(.067,.067,.031),gold,2,6,4)
        m.beam((-.349,.334,.176),(-.355,2.463,.32),.019,umber,.017,5,1,False)
        m.beam((-.355,2.451,.32),(-.355,2.691,.342),.053,'d4c7b8',.002,5,2)
    m=Mesh('guard_thigh')
    m.turn((0,0,0),[(-.49,.072),(-.434,.086),(-.213,.123),(-.046,.124),(.051,.086)],'cc8846',3,7)
    m=Mesh('guard_calf')
    m.turn((0,0,0),[(-.421,.048),(-.284,.047),(-.143,.074),(.0,.069),(.061,.04)],brown,0,6)
    m.bulb((0,-.417,.054),(.061,.043,.129),umber,1,6,4)


def canvas():
    # Simple barrel-vaulted white canvas with wooden ribs and bells.
    m=Mesh('svasti')
    def hood(t,z,k=0):
        return ((1.076+k)*cos(t),2.04+(.617+k)*sin(t)-.017*cos(z*5.),z)
    for z in [-1.686,-.666,.473,1.589]:
        for side in [-1.,1.]:
            m.beam((side*.977,.244,z),(side*1.043,2.044,z),.036,'572a18',.041,7)
            m.bulb((side*1.048,2.069,z),(.061,.092,.061),gold,2,7,4)
        m.cable([hood(t,z,.019) for t in np.linspace(0,pi,17)],.031,brass,7,2)
    m.grid([[hood(t,z) for t in np.linspace(.0,pi,22)] for z in np.linspace(-1.719,1.609,33)],'fff6dd',3)
    for s in [-1.,1.]:
        for j in range(16):
            x=1.06*s
            z=-1.719+j*.208
            m.grid([[(x,2.051-.12*k-.094*k*sin(t*pi),z+t*.208) for t in np.linspace(.0,1.,6)] for k in [0,1]],
                   cream,3)
            if j%4==0:
                m.beam((x,1.96,z),(x,1.788,z),.01,brass,n=5,mat=2)
                m.turn((x,1.741,z),[(0,.053),(.021,.044),(.071,.036),(.093,.003)],gold,2,8)


def make():
    torso()
    skull()
    limbs()
    footmen()
    canvas()
