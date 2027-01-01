"""The southern crossing below the audience hall of Lanka.

The plank and stone surfaces share Angada's actual landing coordinates.
The hoist's carriage and cable are separate so the pulley can travel along
a rigid lintel while the basket pays out rope below it.
"""
from math import cos, pi, sin, tau

from artisans import hip
from citadel import eaves, slit
from fortress import (AGATE, BASALT, CORD, INDIGO, IRON, PATINA, PLATE, RED,
                      ROOF, SLATE, arch_band, boss, curl, guardian, sconce)
from mesh import Part, add, tint
from palace import BRONZE, DARK, FRIEZE, GOLD, SHADE, WOOD, bracket, flower, urn

WEST = ('da8023', 12)
EAST = ('278773', 12)
RUBY = ('792333', 4)
SAND = ('dda877', 0)
OAK = ('8b4e2a', 3)
STAIR = ('a87654', 0)


def mosaic(m, at, width, depth, colour):
    """Moulded edge and inset sun face, kept within 9 mm of the roof."""
    with m.place(at):
        w,d=width*.5,depth*.5
        for side in (0,pi):
            with m.place(yaw=side):
                m.box(BRONZE,(0,.002,d-.1),(width,.005,.193))
                m.box(FRIEZE,(0,.002,d-.346),(width-.393,.007,.312),repeat=10)
                m.box(FRIEZE,(w-.346,.002,0),(.312,.007,depth-1.061),repeat=1)
                m.box(BRONZE,(w-.1,.002,0),(.193,.005,depth-.398))
        n=32
        for j in range(n):
            def sample(k,r):
                return (r*cos(tau*k/n),.008,r*sin(tau*k/n))
            m.face(BRONZE,[sample(j,1.328),sample(j+1,1.328),sample(j+1,1.23),sample(j,1.23)])
            r=.947 if j%2==0 else 1.121
            m.face(tint(colour,1. if j%2 else .783),[sample(j,.457),sample(j+1,.457),sample(j+.5,r)])
            m.face(SAND,[sample(j,.304),sample(j+1,.304),sample(j+1,.411),sample(j,.411)])
            m.face(colour,[sample(0,0),sample(j,.304),sample(j+1,.304)])


def terrace(end):
    m=Part()
    h=8.27 if end else 11.1
    d=5.7 if end else 2.38
    # Both landing faces are 6.36 m wide. Their longitudinal spans differ.
    m.box(SLATE,(0,h*.5-.229,0),(6.18,h-.148,2*d-.135),lower=.41,bevel=.109)
    for y,w,b,rise,paint in (
            (.293,6.714,2*d+.314,.717,BASALT),(.719,6.49,2*d+.131,.178,PLATE),
            (1.187,6.419,2*d+.121,.552,AGATE),(1.54,6.483,2*d+.147,.201,FRIEZE),
            (h-2.324,6.39,2*d+.096,.219,FRIEZE),(h-2.142,6.448,2*d+.187,.144,BRONZE),
            (h-.627,6.66,2*d+.331,.234,BASALT),(h-.452,6.711,2*d+.349,.118,GOLD),
            (h-.342,6.593,2*d+.21,.124,PLATE),(h-.144,6.36,2*d,.288,STAIR)):
        m.box(paint,(0,y,0),(w,rise,b),repeat=10 if paint==FRIEZE else None)
    for side in (0,pi):
        with m.place((0,0,0),side):
            with m.place((0,0,d-.059)):
                for x in (-2.416,-1.259,1.259,2.416):
                    slit(m,x,2.471,.493,2.48,abs(x)<2.)
                    bracket(m,x,h-1.627,0,.936,.361,PLATE)
                arch_band(m,0,2.365,.063,.999,3.131,.113,AGATE,count=10)
                flower(m,(0,3.641,.111),.531,8,True)
                for j in range(7):
                    x=(j-3)*.646
                    slit(m,x,h-1.939,.343,.919,j%3==1)
            with m.place((3.049,0,0),pi/2):
                n=9 if end else 4
                for j in range(n):
                    x=(j-(n-1)*.5)*1.066
                    slit(m,x,2.741,.419,2.161,j%3!=2)
                    m.branch(AGATE,(x-.426,1.683,.029),(x-.426,h-2.342,.029),.086,.064,5)
                    bracket(m,x,h-1.947,.021,1.341,.358,WOOD)
    mosaic(m,(0,h,2.627 if end else 0),6.31,4.74,ROOF if end else PATINA)
    if end:
        m.box(RED,(0,h+.003,-1.947),(2.669,.007,4.112))
        for x in (-1.348,1.348):
            m.box(BRONZE,(x,h+.004,-1.936),(.086,.007,4.073))
    return m


def jib():
    """Build for the east pair. A half turn puts the jib over the west deck.

    The pivot is the tower head. Beams and the centre of the trolley pass
    48 cm below it. Each wheel runs above its beam.
    """
    m=Part()
    m.box(BASALT,(0,-8.067,0),(2.677,16.17,3.669),bevel=.172,lower=.36)
    for y in (-13.5,-9.87,-6.32,-3.11,-.69):
        m.box(FRIEZE,(0,y,0),(2.849,.269,3.861),repeat=5)
        m.box(PLATE,(0,y-.192,0),(2.937,.117,3.972))
        if y> -1:continue
        with m.place((-1.348,y+.356,0),yaw=-pi/2):
            for x in (-.87,.87):
                slit(m,x,0,.614,1.649,y< -3.)
        for sign in (-1,1):
            with m.place((0,y+.351,1.844*sign),yaw=0 if sign>0 else pi):
                slit(m,0,0,.693,1.789,y> -12.)
    for side in (-1,1):
        z=side*1.33
        bracket(m,side*.879,-.896,side*1.657,.822,side*.42,BRONZE)
        m.box(OAK,(-4.331,-.478,z),(6.491,.277,.211))
        m.box(IRON,(-4.311,-.344,z),(6.437,.059,.239))
        m.branch(BRONZE,(-1.291,-2.976,z),(-3.461,-.554,z),.122,.108,7)
        # Diagonal stays are above the runner, with clearance for the wheel.
        m.branch(CORD,(-.788,1.873,z),(-7.097,-.112,z),.038,.036,6)
        for x in (-7.321,-1.571):
            m.box(BRONZE,(x,-.406,z),(.296,.486,.366))
            m.branch(GOLD,(x,-.378,z-.239),(x,-.378,z+.239),.198,sides=9,caps=True)
        for x in (-.828,.828):
            m.profile(AGATE,x,z,[(0,.199),(.366,.149),(1.897,.103),(2.173,.226)],7)
            m.profile(GOLD,x,z,[(1.814,.119),(1.886,.174),(2.011,.158)],7)
    m.box(SLATE,(0,.073,0),(3.064,.263,4.062))
    m.box(ROOF,(0,2.143,0),(3.041,.291,3.91))
    eaves(m,2.185,2.128,1.316,INDIGO,False)
    m.box(AGATE,(0,3.627,0),(2.381,.246,2.381))
    m.profile(ROOF,0,0,[(3.716,1.121),(4.321,.534),(4.653,.211)],8)
    urn(m,0,4.631,0,.929,True)
    sconce(m,0,.917,0,.846)
    return m


def slider():
    m=Part()
    for z in (-1.33,1.33):
        m.branch(IRON,(0,.319,z-.242),(0,.319,z+.242),.157,sides=12,caps=True)
        for sign in (-1,1):
            end=z+sign*.231
            m.branch(BRONZE,(0,.319,end),(0,.319,end+.066*sign),.187,.166,12,caps=True)
            m.branch(GOLD,(0,.319,end+.061*sign),(0,.319,end+.101*sign),.082,.076,8,caps=True)
            m.box(PLATE,(0,.037,z+sign*.177),(.112,.737,.065))
        m.branch(BRONZE,(0,-.263,z-.234),(0,-.263,z+.234),.066,sides=8,caps=True)
        m.branch(CORD,(0,-.243,z),(0,-.367,z),.093,.068,8)
    return m


def cables():
    m=Part()
    for z in (-1.33,1.33):
        m.branch(CORD,(0,0,z),(0,1.,z),.037,.037,8)
    return m


def basket(west):
    m=Part()
    half=(1.42 if west else .98)+.174
    sign=-1 if west else 1
    hook=.743*sign*half
    woven=WEST if west else EAST
    for i in range(9):
        z=(i-4)*.32
        m.box(tint(OAK,.902+.089*sin(i*4.734)),(0,-.093,z),(half*2,.184,.306),bevel=.025)
    for side in (-1,1):
        x=half*side
        z=1.33*side
        m.box(BRONZE,(x,-.068,0),(.128,.264,2.914))
        m.box(GOLD,(x,.052,0),(.088,.027,2.897))
        m.box(IRON,(0,-.197,1.022*side),(half*2.,.128,.102))
        top=(hook,1.64,z)
        for direction in (-1,1):
            foot=(half*direction,.017,z)
            m.branch(CORD,foot,top,.037,.037,7)
            m.profile(PLATE,foot[0],foot[2],[(-.134,.107),(.123,.104),(.189,.071)],8)
            m.profile(GOLD,foot[0],foot[2],[(.126,.099),(.156,.084)],8)
        m.profile(BRONZE,hook,z,[(1.483,.157),(1.615,.094),(1.768,.064)],8)
        for i in range(4):
            y=1.56+i*.047
            m.profile(CORD,hook,z,[(y,.133-i*.014),(y+.034,.128-i*.014)],8)
        m.box(BRONZE,(0,-.071,1.411*side),(half*2,.171,.063))
        for j in range(5):
            m.branch(GOLD,((j-2)*.463,-.103,1.411*side),((j-2)*.463,-.103,1.496*side),
                     .047,.029,5,caps=True)
    # Broad saffron or narrow green marker retained for the route choice.
    m.box(SHADE,(0,.014,0),(1.21,.032,1.941))
    m.face(woven,[(-.605,.036,-.97),(-.605,.036,.97),(.605,.036,.97),(.605,.036,-.97)],
           [(0,0),(0,1),(1,1),(1,0)])
    for edge in (-1,1):
        m.box(GOLD,(edge*.564,.037,0),(.052,.008,1.921))
        m.box(BRONZE,(0,.037,edge*.891),(1.109,.007,.071))
    for k in range(8):
        a=k*tau/8
        def p(t,r):
            return (r*sin(t),.041,r*cos(t))
        m.face(SAND,[p(a-.32,.179),p(a,.428),p(a+.32,.179)])
    return m


def cistern():
    """The two lifts carry the envoy over a stepped water court."""
    m=Part()
    m.box(BASALT,(0,.179,0),(26.142,.553,22.148))
    m.box(('247774',15),(0,.471,0),(24.472,.117,20.841))
    # Walks along the gallery have a narrow inlet on their inner face.
    for side in (-1,1):
        for j in range(8):
            x=11.743+.278*j
            h=.679+.199*j
            m.box(AGATE if j in (1,6) else SLATE,(side*x,h*.5,0),(.301,h,21.433))
        m.box(FRIEZE,(side*13.843,2.226,0),(.388,.238,21.264),repeat=1)
        for j in range(6):
            z=side*(9.117+.306*j)
            h=.583+.211*j
            m.box(AGATE if j in (0,4) else BASALT,(0,h*.5,z),(23.326,h,.324))
        m.box(FRIEZE,(0,1.622,10.769*side),(24.388,.209,.346),repeat=27)
        for col in (-1,1):
            x=10.08*side
            z=6.32*col
            # Slightly larger plinths carry the crane towers into the pool.
            m.box(SLATE,(x,.481,z),(3.751,1.062,4.692),bevel=.201)
            m.box(AGATE,(x,1.097,z),(3.392,.171,4.391),bevel=.162)
            m.box(BRONZE,(x,1.211,z),(3.281,.112,4.324))
            for k in range(4):
                m.box(BASALT,(side*(6.572+.453*k),.318+.089*k,z),(.471,.559+.189*k,2.771))
            sconce(m,side*10.211,2.371,col*10.148,.84)
            m.profile(BRONZE,side*10.211,col*10.148,[(1.103,.316),(1.83,.151),(2.187,.083)],8)
        # An openwork walkway tying the lower arcades together.
        with m.place((10.198*side,0,0)):
            for j in range(-2,3):
                z=1.887*j
                m.profile(RED,0,z,[(.483,.392),(.741,.327),(.919,.193),(3.435,.211),(3.764,.318)],7)
                m.profile(GOLD,0,z,[(3.493,.241),(3.583,.263)],6)
            m.box(SLATE,(0,3.938,0),(1.963,.386,9.134))
            m.box(FRIEZE,(0,4.179,0),(2.198,.162,9.249),repeat=3)
            for z in (-3.79,-1.89,0,1.89,3.79):
                m.box(PLATE,(-.961*side,4.528,z),(.206,.627,.201))
            m.box(BRONZE,(-.961*side,4.784,0),(.161,.136,7.91))
    # The alternating row of stone basins stops short of the lift piers.
    for x in (-5.711,5.711):
        m.profile(SLATE,x,0,[(.381,1.612),(.735,1.454),(.868,1.438),
                             (1.071,1.521),(1.146,1.427),(1.143,1.291),(.579,1.136)],16)
        m.profile(AGATE,x,0,[(.917,1.53),(1.001,1.551)],16)
        m.profile(('327f78',15),x,0,[(.882,1.41),(.923,1.373)],16,caps=True)
        m.profile(BRONZE,x,0,[(.852,.451),(1.027,.39),(1.517,.221),(1.732,.464)],9)
        m.profile(GOLD,x,0,[(1.498,.227),(1.654,.419),(1.741,.546)],9)
        urn(m,x,1.74,0,.67,True)
    return m


def portico():
    """The gate slides apart to reveal a lit hall, not a solid wall."""
    m=Part()
    # All coordinates relative to the centre of the doorway at height 8.27.
    m.box(SLATE,(0,-4.257,-4.33),(13.092,8.486,6.078),lower=.276)
    m.box(AGATE,(0,-.158,-4.35),(13.218,.306,6.271))
    m.box(BRONZE,(0,-.37,-4.311),(13.179,.14,6.286))
    m.box(FRIEZE,(0,-.56,-4.311),(13.331,.243,6.434),repeat=24)
    m.box(RED,(0,.006,-3.731),(3.742,.018,5.862))
    m.box(SHADE,(0,2.728,-7.281),(13.187,5.568,.239))
    m.box(BASALT,(0,4.815,-3.939),(13.197,.288,6.618))
    for i in range(5):
        x=(i-2)*1.9
        with m.place((x,0,-7.144)):
            slit(m,0,.617,1.118,3.46,True)
    for sign in (-1,1):
        x=sign*4.309
        m.box(RED,(x,2.712,-.411),(4.771,5.467,.414))
        m.box(INDIGO,(x,2.659,-.169),(4.541,4.353,.062))
        m.box(FRIEZE,(x,.428,-.111),(4.687,.308,.159),repeat=7)
        m.box(FRIEZE,(x,4.793,-.021),(4.719,.381,.257),repeat=7)
        for j in range(3):
            with m.place((x+(j-1)*1.193,0,-.126)):
                slit(m,0,1.227,.711,2.901,j%2==0)
        m.box(AGATE,(sign*6.399,2.666,-3.874),(.411,5.453,6.772))
        for j in range(3):
            z=-1.795-j*1.913
            m.profile(BRONZE,sign*1.689,z,[(-.031,.246),(.421,.191),(.617,.137),
                                          (4.077,.126),(4.324,.218),(4.671,.243)],9)
            m.profile(GOLD,sign*1.689,z,[(4.198,.182),(4.298,.233)],10)
        sconce(m,sign*1.187,1.284,-5.001,.629)
        m.profile(PLATE,sign*1.187,-5.001,[(0,.239),(.195,.17),(.887,.081),(1.213,.146)],8)
        # Outer jambs cross in front of the folded doors, with a separate
        # cavity behind them so handles can slide clear without flashing.
        for dx in (2.219,6.079):
            shaft=sign*dx
            m.profile(BASALT,shaft,.546,[(-8.416,.551),(-7.54,.518),(-7.071,.368),
                                        (-1.103,.332),(-.418,.49),(.031,.516)],10)
            m.profile(AGATE,shaft,.546,[(.0,.391),(.422,.317),(.573,.247),
                                       (3.934,.179),(4.24,.271),(4.67,.362)],10,flutes=.072)
            for h,r in ((.39,.326),(.633,.267),(3.831,.233),(4.251,.332)):
                m.profile(GOLD,shaft,.546,[(h-.061,r),(h,r+.033),(h+.063,r)],10)
            m.box(BRONZE,(shaft,4.723,.546),(.766,.233,.731))
            bracket(m,shaft,4.791,.541,.504,.673,PLATE)
        m.profile(SLATE,x,.147,[(-8.413,.694),(-7.932,.626),(-.71,.55),(-.292,.656)],9)
        for j in range(4):
            y=-1.376-j*1.749
            m.profile(AGATE,x,.147,[(y-.132,.604),(y,.721),(y+.146,.613)],9)
        # Outer shrine panels.
        with m.place((x,0,-.033)):
            arch_band(m,0,3.046,.177,1.871,1.418,.148,BRONZE,count=12)
            for u in (-1.721,1.721):
                m.branch(GOLD,(u,.616,.146),(u,3.08,.146),.077,.056,7)
    m.box(BASALT,(0,4.822,.167),(4.24,.847,.513))
    m.box(FRIEZE,(0,4.529,.433),(4.3,.24,.091),repeat=8)
    m.box(SLATE,(0,5.293,-3.209),(13.572,.591,8.062))
    m.box(GOLD,(0,5.453,-3.169),(13.744,.138,8.261))
    with m.place((0,0,-3.169)):
        hip(m,7.109,4.941,5.63,2.161,ROOF)
    arch_band(m,0,4.711,.741,2.218,1.061,.182,GOLD,count=16)
    guardian(m,(0,5.196,.893),.648)
    return m


def leaf():
    m=Part()
    m.box(WOOD,(.956,2.171,0),(1.912,4.34,.158))
    for i in range(6):
        x=.177+.312*i
        m.box(tint(OAK,.819+.069*sin(4.023*i)),(x,2.17,.079),(.297,4.281,.047))
        for y in (.562,1.126,3.69):
            boss(m,PLATE,(x,y,.108),(.078,.078,.062),6)
    for y in (.267,1.82,3.99):
        m.box(BRONZE,(.956,y,.101),(1.912,.147,.112))
        m.box(GOLD,(.956,y+.037,.162),(1.912,.041,.037))
    for x in (.091,1.768):
        m.box(PLATE,(x,2.167,.154),(.127,4.284,.073))
    flower(m,(.912,2.738,.198),.584,12,True)
    m.branch(BRONZE,(.416,1.499,.107),(.416,1.499,.234),.098,.069,8,caps=True)
    for k in range(12):
        def ring(j):
            a=j*tau/12
            return (.416+.156*cos(a),1.346+.166*sin(a),.211)
        m.branch(GOLD,ring(k),ring(k+1),.031,sides=6)
    return m


def vault(m,x,y,z,width,rise,depth):
    """Tall recess beneath the eaves of the reception hall."""
    with m.place((x,y,z)):
        m.box(DARK,(0,rise*.351,0),(width*1.641,rise*.739,depth))
        m.box(RED,(0,.283,depth*.51),(width*1.892,.581,depth*.21))
        arch_band(m,0,rise*.517,depth*.721,width,rise*.338,.121,AGATE,count=12)
        for sign in (-1,1):
            m.profile(PLATE,sign*(width-.058),depth*.623,
                      [(.157,.16),(.368,.168),(.521,.118),(rise*.52,.084),(rise*.554,.151)],7)
        for j in (-1,0,1):
            with m.place((j*.48*width,.762,depth*.524)):
                slit(m,0,0,width*.278,rise*(.441-.122*abs(j)),j==0)
        m.box(FRIEZE,(0,rise*.841,depth*.533),(width*2.146,.218,.142),repeat=5)


def tiled_roof():
    """A low crown of round ridge tiles under Angada's breaking rafters.

    Leave the centre exactly where the existing leap ends. Corner urns and
    the curved corners below them are entirely outside both return paths.
    """
    m=Part()
    m.box(BASALT,(0,3.341,0),(19.561,6.816,17.03),lower=.331,upper=.817,bevel=.217)
    m.box(INDIGO,(0,7.191,0),(20.218,1.142,17.843))
    m.box(PLATE,(0,7.741,0),(20.671,.217,18.02))
    m.box(FRIEZE,(0,7.381,0),(20.349,.431,17.952),repeat=17)
    m.box(SLATE,(0,.467,0),(20.215,1.112,17.307),bevel=.149)
    m.box(AGATE,(0,1.029,0),(20.299,.157,17.458))
    for i in range(4):
        with m.place(yaw=pi*i/2):
            z=9.779 if i%2 else 8.514
            for k in range(-2,3):
                with m.place((3.269*k,1.158,z)):
                    vault(m,0,0,.018,1.351,5.704,.223)
                    for x in (-1.391,1.391):
                        bracket(m,x,4.741,.018,.822,.491,PATINA)
    for j in range(-20,21):
        # A compound curve along each tile. Spread the variation by tile,
        # while all crests meet the feet at 7.976 m after the plunge.
        x=j*.503
        paint=tint(('a84c37',14),.942+.069*sin(j*4.618))
        for k in range(5):
            def point(u,z):
                return x+.503*(u-.5),7.849+.127*sin(pi*u)**.6,z
            a,b=k/5,(k+1)/5
            p,q,r,s=point(a,-8.986),point(b,-8.986),point(b,8.986),point(a,8.986)
            m.face(paint,[p,q,r,s],shade=(.854,.973,.976,.827))
            for u,v in ((p,q),(r,s)):
                m.face(RED,[u,v,add(v,(0,-.135,0)),add(u,(0,-.135,0))])
        if j%2==0:
            boss(m,BRONZE,(x,7.831,8.992),(.128,.101,.069),6)
    for sx in (-1,1):
        for sz in (-1,1):
            x,z=sx*9.431,sz*7.771
            m.profile(PLATE,x,z,[(7.877,.319),(8.213,.266),(8.433,.152),(9.014,.116)],9)
            m.profile(GOLD,x,z,[(8.993,.176),(9.147,.251),(9.296,.198),(9.562,.036)],10)
            curl(m,BRONZE,[(x-sx*1.436,7.83,z+sz*.939),(x-sx*.426,7.991,z+sz*.957),
                           (x,8.22,z+sz*.973),(x+sx*.39,8.59,z+sz*.983)],.135,.048,7)
    return m


def rafter():
    m=Part()
    m.box(OAK,(0,.054,0),(3.72,.621,.646),bevel=.086)
    for j in range(10):
        x=(j-4.5)*.383
        m.branch(BRONZE,(x,.416,-.514),(x,.416,.52),.164,.159,8,caps=True)
        m.branch(GOLD,(x,.416,.448),(x,.416,.511),.182,.174,8)
        boss(m,PLATE,(x,.416,.503),(.112,.112,.082),8)
    for x in (-1.241,1.241):
        m.box(IRON,(x,.054,0),(.174,.65,.719))
        boss(m,GOLD,(x,.174,.358),(.058,.058,.028),7)
    return m


def splinter(copper):
    m=Part()
    if copper:
        m.branch(BRONZE,(-.013,0,-.229),(.016,0,.197),.149,.126,8,caps=True)
        m.branch(GOLD,(0,0,-.044),(0,0,.016),.171,.157,8)
    else:
        rim=[(-.172,-.094),(.061,-.096),(.171,-.03),(.114,.077),(-.115,.104)]
        for j in range(len(rim)):
            x,y=rim[j]
            u,v=rim[(j+1)%len(rim)]
            a,b=(x,y,-.146),(u,v,-.146)
            c,d=(u,v,.103+.075*sin(j*2.187)),(x,y,.103+.075*sin(((j-1)%len(rim))*2.187))
            m.face(OAK,[a,b,c,d])
            m.face(WOOD,[a,b,(.068,.084,-.326)])
            m.face(AGATE,[d,c,(-.103,-.044,.289)])
    return m


def ledge():
    """One landing, reused at each of the three stepped roofs."""
    m=Part()
    m.box(SLATE,(0,-1.144,0),(8.971,1.963,1.741),lower=.456)
    m.box(BRONZE,(0,-.131,0),(9.211,.262,1.886))
    m.box(FRIEZE,(0,-.358,0),(9.147,.194,1.809),repeat=15)
    m.box(AGATE,(0,-.081,0),(8.884,.174,1.622))
    for j in range(-4,5):
        x=j*.911
        with m.place((x,-1.791,.873)):
            slit(m,0,0,.537,1.238,j%2==0)
    for x in (-2.491,0,2.491):
        with m.place((x,0,0)):
            m.profile(RED,0,0,[(.007,.663),(.015,.662)],12,caps=True)
            for j in range(8):
                a=tau*j/8
                def point(t,r):
                    return (r*cos(t),.018,r*sin(t))
                m.face(GOLD,[point(a-.28,.261),point(a,.582),point(a+.28,.261)])
    for side in (-1,1):
        x=side*4.261
        m.profile(AGATE,x,0,[(-1.983,.383),(-.696,.264),(-.524,.472),(-.222,.487)],9)
        m.profile(BRONZE,x,0,[(-.126,.237),(.113,.241),(.211,.167)],8)
        urn(m,x,.196,0,.537,True)
    return m


def pier():
    m=Part()
    m.box(BASALT,(0,-1.041,0),(8.927,2.062,1.609))
    m.box(AGATE,(0,-.148,0),(9.071,.277,1.702))
    m.box(FRIEZE,(0,-.371,0),(9.152,.221,1.781),repeat=13)
    for j in range(-3,4):
        x=j*1.238
        m.branch(AGATE,(x,-2.1,.799),(x,-.485,.799),.151,.099,7)
        m.branch(GOLD,(x,-.688,.799),(x,-.563,.799),.101,.131,7)
    return m


def forecourt():
    """Stone court and modelled drains catching runoff from the steps."""
    m=Part()
    m.box(BASALT,(0,-.064,0),(19.017,.124,20.41))
    for side in (-1,1):
        for i in range(3):
            x=side*(5.084+i*1.944)
            m.box(AGATE,(x,.074,0),(.144,.148,20.714))
            m.box(PLATE,(x,.138,0),(.178,.037,20.771))
        canal=side*6.089
        m.box(('317369',15),(canal,.024,-.427),(1.708,.062,19.141))
        for j in range(3):
            # The three transverse balconies extend away from the player.
            z=-6.765+j*4.665
            m.box(AGATE,(7.719*side,.298,z),(6.357,.647,1.741))
            m.box(FRIEZE,(7.726*side,.632,z),(6.397,.119,1.813),repeat=12)
            m.box(SLATE,(7.719*side,.731,z),(6.393,.136,1.737))
            for k in range(2):
                x=(5.311+2.878*k)*side
                m.profile(AGATE,x,z,[(.732,.421),(.878,.36),(1.041,.231),
                                     (1.413,.159),(1.627,.193)],10)
                m.profile(GOLD,x,z,[(1.26,.198),(1.341,.227),(1.401,.19)],8)
                sconce(m,x,1.927,z,.884)
        for j in range(3):
            m.box(AGATE,(8.115*side,.109*(j+1),5.631-.291*j),
                  (1.917,.224*(j+1),.32))
    return m


def parts():
    return {"HoistTerrace":terrace(False), "HoistLanding":terrace(True), "HoistCistern":cistern(),
            "HoistJib":jib(), "HoistTrolley":slider(), "HoistCables":cables(),
            "HoistBroad":basket(True), "HoistNarrow":basket(False),
            "HoistPortico":portico(), "HoistLeaf":leaf(),
            "EnvoyRoof":tiled_roof(), "EnvoyRafter":rafter(), "EnvoyStep":ledge(),
            "EnvoyPier":pier(), "EnvoyCourt":forecourt(),
            "EnvoyWood":splinter(False), "EnvoyCopper":splinter(True)}
