"""Janasthana across the rain channel and the damaged camp before it.

Use three silhouettes along the same route. A toothlike line on the far
cliff is visible from the initial charge, two watchtowers line the river
approach and carved field standards read from the short duel cameras.
"""
from math import sin, cos, pi, tau
from random import Random

from mesh import Part, add, sub, mul, tint
from palace import arch, flower, GOLD, BRONZE
from forestpass import joint, sprout
from woodland import ginger, fern
from palace_garden import limb, smooth

BASALT = ("5b4e54", 14)
LATERITE = ("9e5b41", 14)
TALUS = ("936e5b", 14)
STONE = ("93645b", 0)
BRICK = ("834437", 0)
BLACK = ("46323d", 0)
BEAM = ("825637", 3)
BARK = ("805d49", 3)
RAW = ("cc8558", 3)
IRON = ("574551", 5)
EMBER = ("ffaf3b", 9)
SCARLET = ("c72f18", 6)
CLOTH = ("811827", 6)
TUSK = ("dda972", 5)


def spire(m, x, y, z, radius, height):
    """Faceted tower with setbacks, curved bronze hoods and talon finials."""
    with m.place((x,y,z)):
        phase = pi/8
        high = height>8.
        for i in range(4):
            foot = radius*(1.-.123*i)
            rise = height*(.323-.044*i)
            base = height*.5*i*(.69-.044*i)
            eave = base+rise
            m.profile(tint(BRICK,1.12-.061*i),0,0,
                      [(base-.117,foot),(base+.121,foot*1.066),
                       (eave-.227,foot*.91),(eave-.137,foot*1.097)],
                      8,phase=phase)
            m.profile(BLACK,0,0,[(eave-.209,foot*1.107),(eave-.072,foot*1.161),
                                 (eave+.156,foot*1.123)],8,phase=phase,caps=True)
            m.profile(BRONZE,0,0,[(eave-.134,foot*1.182),(eave-.076,foot*1.197),
                                  (eave+.127,foot*1.10)],8,phase=phase)
            for j in range(8):
                with m.place(yaw=j*pi*.25):
                    # Tall recesses taper at the arch spring. The light
                    # sits behind narrow mullions at the outer two faces.
                    width = foot*.216
                    a,b,c = base+rise*.118, base+rise*.562, base+rise*.818
                    r = foot*.964
                    m.face(BLACK,[(-width,a,r),(width,a,r),(width,b,r),(-width,b,r)])
                    m.face(BLACK,[(-width,b,r),(width,b,r),(.0,c,r)])
                    if j>=4 and j<7:
                        continue
                    if j%2==i%2 or i==1:
                        for side in (-1,1):
                            x0,x1 = side*.037*foot,side*.143*foot
                            m.face(EMBER,[(x0,a+.079,r+.03),(x1,a+.079,r+.03),
                                          (x1,b,r+.03),(x0,c-.053,r+.03)],reverse=side<0)
                    if high:
                        m.box(STONE,(0,a,r),(.537*foot,.147,.281),bevel=.04)
                        for side in (-1,1):
                            m.branch(BRONZE,(side*width,b,r+.041),(0,c,r+.041),.067,.042,5)
                    if i==0 or i==2:
                        m.branch(IRON,(.303*foot,base,foot*.98),(.287*foot,eave-.162,foot*.921),
                                 .071*foot,.054*foot,6)
            if i==0 and high:
                for j in range(4):
                    with m.place(yaw=(j+.5)*pi*.5):
                        m.profile(STONE,0.,foot*.914,[(base-.22,foot*.276),
                                    (eave-.161,foot*.217),(eave+.114,foot*.279)],8,caps=True)
                        m.profile(IRON,0.,foot*.914,[(eave+.093,foot*.286),
                                    (eave+.389,foot*.22),(eave+.931,.096)],8)
        m.profile(IRON,0.,0.,[(height*.967,radius*.843),(height*1.023,radius*.794),
                             (height*1.114,radius*.454),(height*1.191,radius*.182)],12,caps=True)
        m.profile(GOLD,0.,0.,[(height*1.136,.396*radius),(height*1.154,.319*radius),
                             (height*1.192,.153*radius),(height*1.209,.237*radius),
                             (height*1.239,.164*radius),(height*1.327,.014)],10,caps=True)
        for side in range(4):
            with m.place(yaw=side*pi*.5+phase):
                p=(0.,height*.891,radius*.581)
                q=add(p,(0.,height*.073,radius*.32))
                v=add(q,(0.,height*.071,radius*.131))
                tip=add(v,(0.,height*.096,-radius*.029))
                m.branch(BRONZE,p,q,.166*radius,.131*radius,7)
                m.branch(TUSK,q,v,.131*radius,.077*radius,7)
                m.branch(TUSK,v,tip,.081*radius,.01,7)


def crest(m, centre, size):
    """Bronze guardian relief between the horned pinnacles."""
    from metalwork import facets, sweep
    with m.place(centre,scale=size):
        facets(m,(0,0,.0),(1.024,.879,.412),BRONZE,12,7)
        facets(m,(0,-.286,.37),(.811,.507,.243),BLACK,10,6)
        for side in (-1,1):
            with m.place((.716*side,.271,.0)):
                for j in range(8):
                    x,y = side*cos(j*.383-1.441),sin(j*.383-1.441)
                    base = (x*.212,y*.288,.068)
                    end = (x*.924,y*.874,.263)
                    mid = add(mul(add(base,end),.41),(.164*side,.14,.027))
                    m.face(BRONZE,[base,end,mid],reverse=side<0)
            path = [(.54*side,.381,.21,.29),(1.12*side,.56,.383,.211),
                    (1.479*side,.971,.39,.117),(1.497*side,1.527,.061,.013)]
            sweep(m,path,TUSK,8)
            facets(m,(side*.421,.091,.49),(.329,.248,.143),BLACK,9,5)
            facets(m,(side*.409,.073,.634),(.19,.109,.046),EMBER,8,5)
            facets(m,(side*.413,.064,.671),(.047,.097,.022),BLACK,7,4)
            brow = [(.016*side,.143,.713,.111),(.476*side,.369,.559,.127),
                    (.761*side,.403,.392,.131),(.993*side,.536,.264,.021)]
            sweep(m,brow,BRONZE,6)
            facets(m,(side*.174,-.207,.623),(.317,.183,.176),BRONZE,9,5)
            facets(m,(side*.141,-.181,.772),(.063,.058,.034),BLACK,6,4)
            sweep(m,[(side*.507,-.194,.616,.136),(side*.491,-.521,.733,.107),
                     (side*.372,-.833,.939,.013)],TUSK,7)
            for j in range(3):
                x = side*(.059+.132*j)
                m.branch(TUSK,(x,-.227,.564),(x,-.492+.036*j,.699),.077,.018,6)
        facets(m,(0,.617,.389),(.166,.23,.114),GOLD,7,5)
        facets(m,(0,-.748,.312),(.511,.123,.179),BRONZE,9,4)


def fortress():
    m = Part()
    rng = Random(16387)
    for i in range(-5,6):
        x = i*4.52
        z = -1.3-.176*abs(i*i)
        h = 9.764-.923*abs(i)+.371*sin(i*2.14)
        joint(m,rng,(x,-1.39,z),4.381,h+2.42,5.613,.126*i,BASALT)
        joint(m,rng,(x,-1.083,z+3.389),3.5,h*.883,3.162,.22*i,TALUS,True)
        m.box(BRICK,(x,h+1.327,z), (4.69,3.982,4.169),bevel=.13)
        m.box(BRONZE,(x,h+3.193,z),(4.76,.482,4.34),bevel=.19)
        for j in range(4):
            m.box(BLACK,(x+1.123*(j-1.5),h+3.757,z+1.473),(.813,.987,1.193),bevel=.131)
        if i%2==0:
            spire(m,x,h+2.26,z-.97,3.39-.33*abs(i),12.63-1.53*abs(i))
    for s in [-1,1]:
        with m.place((s*5.181,8.87,-1.377)):
            m.profile(STONE,0.,0.,[(0.,2.786),(5.62,2.162),(6.31,2.741),(6.772,2.622)],10,caps=True)
            spire(m,0.,6.77,0.,2.017,5.59)
            m.box(CLOTH,(0.,3.39,2.667),(2.11,4.87,.19))
            flower(m,(0.,4.128,2.901),.89,7)
            for i in range(7):
                with m.place(yaw=(i-3)*pi/5):
                    m.branch(BRONZE,(0.,.427,2.754),(0.,5.572,2.296),.113,.086,6)
                    m.box(BLACK,(0.,6.015,2.56),(.687,.793,.262),bevel=.078)
    # Copper hoods and suspended bells span the river-side balconies.
    for s in (-1,1):
        for j in range(7):
            x = s*(7.991+2.316*j)
            z = .771-.176*(x/4.52)**2
            y = 9.736-.424*j
            m.box(BLACK,(x,y,z),(2.389,.473,1.21),bevel=.147)
            m.box(BRONZE,(x,y+.231,z+.093),(2.417,.128,1.51))
            m.profile(BRICK,x,z+.284,[(y-2.415,.512),(y-1.998,.344),(y-.469,.323),(y-.11,.519)],8)
            m.branch(BRONZE,(x,y-.29,z+.71),(x,y-1.126,z+.71),.041,sides=4)
            m.profile(BRONZE,x,z+.71,[(y-1.324,.28),(y-1.187,.171),(y-1.047,.137)],7,caps=True)
    return m


def rivercliff():
    m = Part()
    rng = Random(927)
    for j in range(7):
        x,z = (j-3)*2.895,.847*sin(j*1.391)
        h = 3.23+3.12*abs(cos(.43+j*.98))
        joint(m,rng,(x,-.783,z),2.461,h,3.49,j*1.371,BASALT,j%2==0)
        for k in (0,1):
            p = (x+k*1.186-.646,-.66,z+2.378+.831*k)
            joint(m,rng,p,2.3-k,h*(.811-.387*k),1.853,j+k*.327,TALUS,True,True)
        if j%2==1:
            sprout(m,rng,(x,h*.631,z+1.354),2.29,10)
    return m


def water_gate():
    """Defended postern above the distant rock-cut river steps."""
    m = Part()
    rng = Random(81786)
    for i in range(18):
        h = .199*i
        depth = 6.913-.353*i
        m.box(tint(STONE,rng.uniform(.86,1.07)),(0.,h-.271,depth),(9.31-.115*i,.29,.374))
    m.box(BASALT,(0.,1.43,-1.26),(11.461,3.469,3.681),bevel=.181)
    m.box(BRICK,(0.,3.821,-2.946),(8.413,7.312,3.774),bevel=.293)
    m.box(BLACK,(0.,5.746,-.914),(5.236,5.27,.516),bevel=.131)
    with m.place((.0,3.187,.0)):
        arch(m,5.831,2.88,2.24,1.937,BRICK,7)
    m.box(STONE,(0.,8.721,-.286),(9.821,.564,3.537),bevel=.217)
    m.box(BRONZE,(0.,9.113,-.381),(10.128,.251,3.624),bevel=.286)
    for j in range(-4,5):
        m.box(BLACK,(1.071*j,9.426,.491),(.818,.676,1.371),bevel=.173)
    m.box(BEAM,(0.,8.371,.762),(7.77,.371,1.374))
    crest(m,(0.,8.927,1.517),1.298)
    for j in range(-5,6):
        if abs(j)<3:continue
        x = .846*j
        m.box(BRONZE,(x,8.511,1.474),(.431,.676,.393),bevel=.073)
        m.branch(IRON,(x,8.881,1.38),(x,9.314,1.29),.07,.056,6)
        m.profile(BRONZE,x,1.29,[(9.066,.281),(9.35,.11),(9.537,.28),(9.944,.013)],8)
    for s in (-1,1):
        with m.place((s*3.617,.0,.0)):
            m.box(BRICK,(0.,5.616,.0),(1.661,5.141,2.41),bevel=.19)
            m.box(IRON,(0.,8.16,.0),(1.827,.916,2.69),bevel=.311)
            m.box(BRONZE,(0.,6.163,.213),(1.792,.311,2.561),bevel=.213)
            flower(m,(.0,7.379,1.451),.617,6)
            for k in (-1,1):
                m.profile(BLACK,k*.683,1.163,[(3.21,.231),(3.826,.147),(7.931,.119),(8.113,.179)],8)
                for height in (3.624,4.272,5.897,7.818):
                    m.profile(BRONZE,k*.683,1.163,[(height,.193),(height+.119,.198)],8)
            for j in range(6):
                m.box(BLACK,(0,3.789+.353*j,1.271),(.931,.176,.251),bevel=.071)
                m.box(BRONZE,(0,3.811+.353*j,1.374),(.413,.071,.128))
        m.box(BEAM,(s*1.123,5.257,-.535),(2.191,4.173,.383),bevel=.172)
        for i in range(4):
            m.box(IRON,(s*1.121,3.441+i*1.126,-.324),(2.248,.224,.164))
        for x in (.317,1.803):
            m.box(BRONZE,(s*x,5.248,-.286),(.114,4.064,.136))
        flower(m,(s*.964,5.237,-.043),.432,8)
        for i in range(5):
            at=(s*(4.951-i*.2),-.72,6.773-1.481*i)
            height=1.667+i*.757
            m.box(BRICK,add(at,(.0,.5*height,.0)),(1.118,height,1.711),bevel=.188)
            m.box(STONE,add(at,(.0,height,.0)),(1.244,.361,1.819),bevel=.184)
        for j in range(6):
            x = s*(6.+2.326*j)
            z = -3.043+rng.uniform(-2.571,.611)
            height=rng.uniform(4.72,8.051)
            joint(m,rng,(x,-1.061,z),2.23,height,2.938,j*.811, BASALT,j%2==1)
            joint(m,rng,(x+.428,-.751,z+2.331),1.901,height*.439,1.716,j*.764,TALUS,True)
    return m


def pavilion():
    m = Part()
    # The lower courses continue below the water. A shadow band separates
    # them from the upper storey without a freestanding black backdrop.
    m.profile(BASALT,0.,0.,[(-1.18,4.32),(.381,4.113),(2.93,3.28),
                             (3.27,3.662),(3.564,3.548)],10,caps=True)
    m.profile(BRICK,0.,0.,[(3.533,3.251),(6.41,2.74),(6.76,3.033)],10,caps=True)
    for i in range(8):
        with m.place(yaw=i*pi/4.):
            m.box(BLACK,(0.,5.34,2.842),(.831,1.87,.543),bevel=.137)
            m.box(EMBER,(0.,5.34,3.103),(.298,1.071,.153))
            m.profile(BEAM,0.,2.49,[(6.57,.29),(9.714,.209)],7)
            m.profile(BRONZE,0.,2.49,[(6.721,.364),(6.986,.276),(9.47,.297),(9.714,.437)],8)
    for j in range(10):
        with m.place(yaw=j*tau/10.):
            m.box(BLACK,(.0,1.29,3.748),(.471,2.687,.623),bevel=.167)
            m.box(BRICK,(.0,2.977,3.553),(.683,.457,.773),bevel=.124)
            m.box(BRONZE,(.0,3.313,3.191),(.541,.217,.942),bevel=.109)
    for j in range(8):
        with m.place(yaw=j*pi*.25+pi*.125):
            m.box(BLACK,(.0,7.186,2.241),(1.947,.526,.417),bevel=.119)
            m.branch(BRONZE,(-.926,7.729,2.3),(.926,7.729,2.3),.054,.054,7)
            m.branch(BRONZE,(-.926,7.49,2.3),(.926,7.49,2.3),.038,.038,7)
            for s in (-1,1):
                m.branch(GOLD,(s*.456,7.146,2.3),(s*.456,7.727,2.3),.057,.057,6)
    m.profile(IRON,0.,0.,[(9.644,3.553),(9.891,3.614),(10.197,3.249),(11.93,1.231)],12,caps=True)
    m.profile(GOLD,0.,0.,[(9.817,3.71),(9.973,3.71)],12)
    for i in range(12):
        with m.place(yaw=i*tau/12.):
            p,q = (0.,9.819,3.613),(0.,10.894,2.617)
            m.branch(BRONZE,p,q,.146,.121,5)
            m.branch(BRONZE,q,(0.,12.,1.26),.121,.074,5)
            m.branch(BEAM,(0.,9.27,2.314),p,.131,.107,6)
            m.profile(BRONZE,0,3.271,[(8.919,.209),(9.197,.117),(9.519,.21)],7)
            m.branch(BRONZE,(0.,9.224,3.271),(0.,9.783,3.271),.043,sides=5)
    m.profile(BRONZE,0,0,[(3.257,3.669),(3.437,3.619),(3.594,3.473)],12)
    m.profile(BLACK,0,0,[(6.376,2.974),(6.597,3.38),(6.836,3.331)],12,caps=True)
    m.profile(BRONZE,0,0,[(6.664,3.419),(6.764,3.398)],12)
    spire(m,0.,11.84,0.,1.397,3.268)
    return m


def banner(m, base, width, drop, phase, cloth):
    for i in range(7):
        def point(u, section):
            w = section*drop
            ripple = (.053+.119*section)*sin(2.9*w+3.74*u+phase)
            drape = .087*sin(pi*u)+section*.872
            return add(base,((u-.5)*width+.11*w, -w, ripple+drape))
        for j in range(3):
            a,b = i/7, (i+1)/7
            p,q = j/3,(j+1)/3
            y = b-.03 if i==6 and j==1 else b
            corners = [point(p,a),point(p,y),point(q,y),point(q,a)]
            mat = cloth
            m.face(mat,corners,[(p,a),(p,y),(q,y),(q,a)])
            m.face(mat,corners,[(p,a),(p,y),(q,y),(q,a)],reverse=True)


def ensign():
    m = Part()
    m.profile(BEAM,0.,0.,[(-.18,.237),(.49,.194),(.641,.131),(5.037,.068)],10,caps=True)
    for h in (.471,.617,2.826,3.81,4.471):
        m.profile(BRONZE,0.,0.,[(h,.168),(h+.054,.169),(h+.073,.153)],9,caps=True)
    m.branch(IRON,(-.956,4.002,.0),(.956,4.002,.0),.073,.073,9,caps=True)
    for side in (-1,1):
        p = (side*.306,4.526,.0)
        q = (side*.637,4.694,.0)
        m.branch(BRONZE,(.0,4.371,.0),p,.169,.118,8)
        m.branch(TUSK,p,q,.115,.093,8)
        m.branch(TUSK,q,add(q,(side*.099,.44,.0)),.094,.004,8)
        banner(m,(side*.643,4.01,.0),.483,1.614,side*1.343,CLOTH)
    banner(m,(.0,4.,-.013),.641,2.716,1.17,SCARLET)
    flower(m,(0.,4.273,.141),.352,8)
    m.profile(BRONZE,0.,0.,[(4.866,.211),(5.144,.132),(5.737,.006)],8,caps=True)
    return m


def curtain():
    """Low arches join the flanking towers. Three levels of relief are
    enough to show the openings and the light under the parapet."""
    m = Part()
    for i in range(5):
        x = (i-2)*3.42
        with m.place((x,0.,0.)):
            arch(m,3.333,1.787,1.917,1.326,BRICK,3)
        m.box(BLACK,(x,4.161,.0),(3.42,.819,1.8))
        m.box(BRONZE,(x,4.561,.0),(3.42,.161,1.927))
        for k in range(3):
            m.box(BRICK,(x+(k-1)*1.14,4.994,.161),(.87,.789,1.177),bevel=.177)
    for i in range(6):
        x=(i-2.5)*3.42
        m.box(BASALT,(x,.776,.0),(.932,4.724,1.639),bevel=.162)
        m.box(STONE,(x,1.734,.0),(1.12,.418,1.871),bevel=.219)
    return m


def screen():
    """Timber barricade. Leave a visibly burned break through the middle."""
    m = Part()
    rng = Random(4119)
    for i in range(10):
        x = .424*(i-4.5)
        y = rng.uniform(1.68,2.18)*(.34 if i in (4,5) else 1.)
        tip = (x+.123*cos(i*3.411),y,-.318+.316*sin(i*1.347))
        post = (x,-.053,.0)
        m.branch(tint(BEAM,rng.uniform(.72,1.136)),post,tip,.217,.143,9,caps=True)
        m.branch(RAW if i not in (4,5) else BLACK,tip,add(tip,(.037,.381,-.116)),.144,.009,9)
    for s in (-1.,1.):
        for h in (.471,1.477):
            m.branch(BARK,(s*.641,h,.137),(s*2.28,h-.172,.067),.092,.124,8,caps=True)
            for x in (.879,1.72):
                for i in range(3):
                    m.branch(tint(TUSK,.71),(s*(x-.233),h-.231+.039*i,-.006),
                             (s*(x+.047),h+.054+.039*i,.294),.019,.021,6)
        for i in range(2):
            x = s*(.957+i*1.173)
            m.branch(BARK,(x,-.032,1.181),(x-.081*s,1.486,.163),.097,.137,8,caps=True)
    for i in range(8):
        s = 1 if i%2 else -1
        joint(m,rng,(s*rng.uniform(.64,2.2),-.138,rng.uniform(.399,1.132)),.432,.614,.417,i*1.765,LATERITE,False,True)
    return m


def torn_ground():
    # A lifted bank worn down at the ends. The red sandstone continues
    # into the war ditch, with broken shafts carried by the exposed roots.
    m = Part()
    rng = Random(34198)
    for i in range(-4,5):
        z = .346*sin(i*1.321)
        height = 1.167+.42*cos(i*.761)+.37*sin(i*2.73)
        joint(m,rng,(i*1.143,-.41,z),1.133,height,1.72,.253*i,LATERITE,i in (3,-2))
        for j in range(2):
            at = (i*1.143+.487*(j-.4),-.178,z+1.319+.538*j)
            r = rng.uniform(.259,.842)
            joint(m,rng,at,r,r*rng.uniform(.811,1.288),r*.913,1.128*i+j,TALUS,False,True)
        if i%2:
            fern(m,(i*1.137,.021,2.317),.92,z*3.)
        else:
            sprout(m,rng,(i*1.215,-.027,1.316),1.053,9)
        if i in (1,2,-4):
            ginger(m,(i*1.136,.34,1.186),1.131,i*1.322,True)
    for i in range(5):
        root = (1.126*i-2.427,.981+.16*cos(i),.0)
        knots=[(*root,.176),(*add(root,(.277,.0,.547)),.118),
               (*add(root,(.473,-.249,1.182)),.101),(*add(root,(.421,-.681,1.732)),.083),
               (*add(root,(.704,-1.268,2.013)),.016)]
        limb(m,smooth(knots,3),BARK,8)
    return m


def parts():
    return {"JanaHold":fortress(), "JanaStair":water_gate(), "JanaWatch":pavilion(), "JanaCliff":rivercliff(),
            "JanaRampart":curtain(), "JanaStandard":ensign(), "JanaTimber":screen(),
            "JanaScar":torn_ground()}
