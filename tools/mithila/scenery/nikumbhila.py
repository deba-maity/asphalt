"""The dark wood and Indrajit's unfinished offering.

The altar stays within the original 1.1 m square radius. A separate layer
of ash reaches the four vessels. Tree roots, bark and leaf sprays share a
local origin so that gaps in the wood are independent of the floor map.
"""
from math import pi, sin, cos, tau
from random import Random

from mesh import Part, add, sub, mul, tint
from palace import (BRONZE, GOLD, FRIEZE, SHADE, ROSE, DARK, CREAM,
                    bracket, flower, arch, urn)
from palace_garden import limb, smooth, spray
from woodland import fern, ginger
from regalia import drop
from forestpass import joint, sprout

BASALT = ("494343", 7)
SLATE = ("594e47", 7)
STONE = ("ac8460", 7)
BRICK = ("994833", 0)
CLAY = ("ba7450", 0)
LOG = ("51322b", 3)
CORD = ("ad3326", 6)
TEAK = ("67472c", 2)
ROOT = ("735036", 2)
INCENSE = ("f9c169", 4)
COAL = ("422a2b", 0)
EMBER = ("fb6033", 9)


def firepit():
    m = Part()
    rng = Random(66282)
    m.box(SHADE, (0,.038,0), (2.172,.088,2.172), bevel=.075)
    m.box(CLAY, (0,.108,0), (2.116,.091,2.116), bevel=.047)
    for i in range(4):
        with m.place(yaw=pi*.5*i):
            m.box(DARK,(0,.18,.867),(2.043,.207,.269))
            for j in range(6):
                x = (j-2.5)*.337
                m.box(tint(BRICK,.76+.25*rng.random()),(x,.196,.892),
                      (.333,.157,.319),bevel=.023)
                m.box(tint(CLAY,.72+.36*rng.random()),(x,.291,.887),
                      (.341,.053,.351),bevel=.019)
                m.box(tint(CREAM,.87+.11*rng.random()),(x,.22,1.056),(.057,.092,.011))
                m.box(CORD,(x,.211,1.064),(.019,.061,.008))
                for sign in (-1,1):
                    m.profile(INCENSE,x+sign*.031,.906,
                              [(.31,.037),(.346,.047),(.381,.013)],6,flutes=.133,caps=True)
            m.box(BRONZE,(0,.135,1.045),(2.12,.039,.054))
            for j in range(2):
                z = -.138-.287*j
                y = .171+.087*i
                m.branch(LOG,(-.71,y,z),(.746,.017+y,z+.032),.062,.074,8,caps=True)
                for k in (-1,1):
                    x = k*.372
                    m.branch(COAL,(x-.087,y+.021,z),(x+.141,y+.024,z),.06,.069,8)
    for i in range(69):
        a = i*2.392
        r = .723*rng.random()**.52
        x,z=r*cos(a),r*sin(a)
        s = .058+.069*rng.random()
        m.profile(COAL if i%4 else EMBER,x,z,[(.046,s),(.193,s*1.106),(.239+rng.random()*.041,s*.44)],6,flutes=.23,caps=True)
    return m


def vessel():
    m = Part()
    m.profile(BRONZE,0,0,[(-.013,.131),(.026,.147),(.048,.106),(.072,.086),
                           (.081,.125),(.164,.219),(.231,.251)],19,flutes=.087)
    m.profile(GOLD,0,0,[(.219,.24),(.235,.257),(.261,.249),(.271,.221)],22)
    m.profile(SHADE,0,0,[(.27,.228),(.139,.132),(.121,.071)],20)
    m.profile(INCENSE,0,0,[(.116,.111),(.189,.167),(.204,.154),(.215,.051)],22,caps=True)
    for i in range(9):
        with m.place(yaw=i*tau/9):
            m.branch(BRONZE,(0,.077,.105),(0,.224,.238),.014,.029,5)
            m.face(("78953e",8), [(-.065,.21,.121),(0,.291,.376),(.071,.212,.108),(0,.196,.009)])
            m.profile(CORD if i%4 else GOLD,0,.114,[(.193,.038),(.234,.046),(.264,.021)],7,caps=True)
    return m


def coals():
    m = Part()
    for i in range(11):
        a = i*2.394
        r = .397*(.227+.773*(i/10)**.5)
        h = .692+.274*cos(i*2.51)+(.41-r)*.724
        with m.place((r*cos(a),0,r*sin(a)),a):
            sections = [(.0,.073,.0),(.191,.127,.036),(.371,.113,-.019),
                        (.516,.079,-.066),(.729,.088,.023),(.864,.049,.047),(1.,.002,.017)]
            for low, high in zip(sections,sections[1:]):
                def knot(j, row):
                    phi = tau*(j%8)/8
                    t,width,d = row
                    return d+width*cos(phi),.137+t*h,width*.817*sin(phi)
                for k in range(8):
                    m.face(EMBER, [knot(k,low),knot(k,high),knot(k+1,high),knot(k+1,low)],
                           [(a,low[0]),(a,high[0]),(a,high[0]),(a,low[0])])
    return m


def cinders():
    m = Part()
    for i in range(33):
        radius = .009+.003*sin(i*1.563)
        height = .029+.017*cos(i*3.271)
        a = 2.384*i
        for side in range(4):
            b = a+pi*.5*side
            c = b+pi*.5
            p = (radius*cos(b),0,radius*sin(b))
            q = (radius*cos(c),0,radius*sin(c))
            for s in [-1,1]:
                m.face(EMBER,[p,q,(.003,height*s,0)],[(a,0)]*3)
    return m


def ledge():
    # Fractured stacked stone rather than a perfectly round collision marker.
    m = Part()
    rng = Random(84)
    for i in range(5):
        a = i*2.41
        r = .83 if i==0 else .368+.032*i
        x,z=(0,0) if i==0 else (.631*sin(a),.49*cos(a))
        h = (.896 if not i else .314+.078*i)
        terraces = [(-.31,.74),(.137,1.),(.57,.95),(.89,.691),(1.,.443)]
        outline = []
        for j in range(11):
            k = j*tau/11
            outline.append((r*sin(k)*rng.uniform(.811,1.1),r*.914*cos(k)*rng.uniform(.87,1.02)))
        def point(j, level):
            y,f = level
            p,q = outline[j%len(outline)]
            return x+p*f+.078*y, y*h+.067*sin(j%11*2.4+i), z+q*f-.14*y
        for j in range(11):
            for lo,hi in zip(terraces,terraces[1:]):
                mat = SLATE if hi[0]<.6 else STONE
                m.face(tint(mat,rng.uniform(.743,1.)),[point(j,lo),point(j+1,lo),point(j+1,hi),point(j,hi)],
                       shade=(.66,.66,.94,1.))
            m.face(STONE,[point(j,terraces[-1]),point(j+1,terraces[-1]),(x+.074,h,z-.124)])
    return m


def weathering(m, x, y, z, span, key):
    # Roots have caught in the seams. Lay the descending shoots along
    # the face, keeping the actual opening at the foot of the stair clear.
    rng = Random(key)
    for k in range(3):
        a = (x+.273*(k-1), y+.055, z-.241)
        b = (a[0], y+.042, z+.036)
        m.branch(ROOT, a, b, .042, .027, 6)
        for j in range(3+k):
            a = b
            b = (b[0]+rng.uniform(-.115, .098), b[1]-span*rng.uniform(.11, .236),
                 z+rng.uniform(.027, .086))
            m.branch(ROOT, a, b, .024, .016, 5)
            for side in (-1, 1):
                centre = add(b, (.094*side, -.09, .067))
                p = add(centre, (.067, .061*side, 0.))
                q = add(centre, (-.067, -.061*side, 0.))
                tip = add(centre, (.11*side, -.182, .023))
                rib = add(centre, (0, 0, .048))
                for ink, points in [(("78933f", 0), (b, p, tip, rib)),
                                    (("58713b", 0), (b, rib, tip, q))]:
                    m.face(ink, points, reverse=side<0)
                    m.face(ink, points, reverse=side>=0)


def broken_pinnacle(m, x, y, z, scale, broken):
    with m.place((x, y, z), scale=scale):
        m.box(STONE, (0, .086, 0), (.739, .241, .867), bevel=.056)
        m.profile(SLATE, 0, 0, [(.179, .418), (.31, .389), (.392, .298),
                                 (.492, .217), (.561, .154)], 12, flutes=.08)
        if not broken:
            m.profile(BRONZE, 0, 0, [(.49, .203), (.613, .208), (.652, .154)], 12)
            m.profile(GOLD, 0, 0, [(.642, .09), (.761, .119), (.952, .015)], 8, caps=True)


def stone_roof(m):
    # Three carved, receding courses. Recesses behind each small spire
    # catch a different amount of daylight from the high central finial.
    for k, (width, depth, count) in enumerate(((4.57, 1.769, 9), (3.289, 1.314, 7),
                                             (2.37, 1.113, 5), (1.204, .862, 3))):
        y = 4.726+k*.396
        m.box(BASALT, (0, y, 0), (width-.128, .417, depth-.131), bevel=.037)
        m.box(tint(FRIEZE, .76), (0, y-.133, 0), (width+.15, .121, depth+.072),
              bevel=.036, repeat=count)
        m.box(SLATE, (0, y+.147, 0), (width+.086, .089, depth+.115), bevel=.024)
        for j in range(count):
            x = (j-(count-1)*.5)*width/count
            m.box(STONE if j%3 else ROSE, (x, y+.012, depth*.471),
                  (width/count*.731, .252, .165), bevel=.034, lower=.56)
            if j%2==0:
                flower(m, (x, y+.011, depth*.5+.074), .126, 6)
    for side in (-1, 1):
        broken_pinnacle(m, side*2.612, 4.489, .0, .937, side<0)
        broken_pinnacle(m, side*1.801, 4.892, .328, .743, side>0)
        broken_pinnacle(m, side*1.312, 5.323, .224, .662, False)
        weathering(m, side*2.612, 4.541, 1.024, 1.311 if side<0 else .831, 22+side)
        for x in (1.118, 1.473, 1.838):
            drop(m, side*x, 4.124, .926, .439+.129*cos(x*5.5), .083)
    urn(m, 0, 6.193, 0, 1.053)


def columns():
    # One retaining wall and a ruined shrine at the back of the clearing.
    # The open sightline beneath the main lintel is the path into the trees.
    m=Part()
    for s in (-1,1):
        x = s*2.082
        m.box(SLATE,(x,1.917,0),(1.184,4.164,1.144),bevel=.142,lower=.34)
        m.box(STONE,(x,.431,0),(1.694,.913,1.513),bevel=.114)
        m.box(BASALT,(x,.917,0),(1.634,.198,1.422),bevel=.097)
        for k in (1.083,3.229,3.654):
            m.box(FRIEZE,(x,k,0),(1.39,.244,1.267),repeat=3,bevel=.043)
        for j in (-1,1):
            m.profile(ROSE,x+.428*j,.516,[(1.121,.184),(1.344,.131),(2.771,.113),(3.11,.171)],7)
            bracket(m,x+.367*j,3.246,.51,.741,.672,BRONZE)
        flower(m,(x,2.464,.574),.319,11)
        with m.place((x,0,.661)):
            drop(m,0,4.037,.469,.637,.176)
        for k in range(3):
            p = x+s*(1.43+k*1.462)
            h = 2.573-.55*k+sin(2.4*k+s)*.38
            m.box(BASALT,(p,h/2-.107,-.157),(1.543,h+.154,1.094),bevel=.153)
            m.box(SLATE,(p,h,-.157),(1.57,.196,1.249),bevel=.104)
            m.box(STONE,(p,h*.386,.27),(1.408,h*.57,.351),bevel=.136)
            fern(m,(p,h+.063,-.109),1.29,2.391*k+s,True)
            for i in range(3):
                u = p+s*(i-1)*.439
                m.box(tint(FRIEZE,.72),(u,h*.651,.452),(.438,.193,.133),repeat=1,bevel=.033)
                m.box(tint(STONE,.87+.094*((i+k)%3)),(u,h*.401,.461),
                      (.413,h*.317,.086),bevel=.044)
            m.box(ROSE,(p,h-.221,.371),(1.452,.13,.18),bevel=.04)
            if k!=1 or s>0:
                weathering(m,p+.167*s,h+.083,.529,.81+.177*k,91+7*k+s)
    arch(m,3.37,3.149,.747,.893,SLATE,5)
    for i in range(3):
        m.box([STONE,BRONZE,SLATE][i],(0,4.074+i*.183,0),(5.623+.229*i,.197,1.617+.13*i),repeat=7,bevel=.062)
    flower(m,(0,4.331,.961),.657,14)
    stone_roof(m)
    return m


def shrine_tree(great):
    """Root arch and vented crown, built around the central playable clearing."""
    rng=Random(4016 if great else 3367)
    wood,leaves=Part(),Part()
    v=.836 if great else .58
    thread=[(.0,-.209,.0,1.36*v),(-.199,.417,-.084,1.14*v),(.057,1.114,-.082,.97*v),
            (.021,2.283,.112,.913*v),(.184,3.789,-.091,.72*v),(.379,5.1,-.184,.57*v),
            (.732,6.381,-.358,.38*v),(.917,7.17,-.418,.231*v),(.813,7.946,-.389,.066*v)]
    limb(wood,smooth(thread,3),TEAK,28,ridges=.218,phase=1.427)
    for i in range(14):
        a=tau*i/14
        r=rng.uniform(1.79,3.11)
        def polar(d,y,turn,rad):
            return (d*sin(a+turn), y, d*cos(a+turn), rad*v)
        roots=[polar(.44,2.671,.0,.267),polar(.837,.881,.11,.206),
               polar(1.172,.361,.062,.246),polar(r*.731,.14,-.117,.178),polar(r,-.183,.083,.019)]
        limb(wood,smooth(roots,3),ROOT,8,flatten=True,phase=a)
        reach=rng.uniform(2.613,4.834)
        y=2.931+i*.231
        branch=[(.19+(y-2.8)*.132,y,-.083,.237*v),polar(1.149,y+.737,-.061,.226),
                polar(reach*.612,y+1.526,.163,.177),polar(reach*.827,y+1.899,.09,.102),
                polar(reach,y+2.311,-.041,.041)]
        limb(wood,smooth(branch,3),TEAK,8)
        for j in range(2):
            offset=(-1 if j==1 else 1)
            b=branch[3-j]
            t=polar(reach-.197*j,b[1]+.727,.31*offset,.039)
            limb(wood,[b,polar(reach*.817,b[1]+.616,.203*offset,.081),t],ROOT,5)
            for k in range(7):
                spray(leaves,t[:3],k*tau/7+a,rng.uniform(-1.732,.91),rng.uniform(.871,2.12),
                      rng.uniform(.736,1.417),k%4,rng.uniform(.47,.931))
        if i%3!=0 and not great:continue
        for k in range(3):
            ax,ay,az,_=branch[2+k%2]
            end=-.174 if k==0 else rng.uniform(1.47,3.87)
            points=[(ax+.117*sin(4.13*t+k),ay+(end-ay)*t,az+.146*t+.074*sin(t*5.4),(.093 if k==0 else .029)*(1.-.64*t))
                    for t in [0.,.199,.42,.676,.827,1.]]
            limb(wood,points,ROOT,7)
            if k>0:
                spray(leaves,points[-1][:3],a,-.56,.641,.427,3,.789)
    if great:
        # Ritual thread winds round the tree. It must not be a floating hoop.
        for j in range(4):
            cord=[]
            for i in range(42):
                u=i/41
                a=u*tau+.074*j
                h=1.271+.396*u+.074*j+.044*sin(3*a)
                cord.append((.04+.896*sin(a),h,.91*cos(a)-.024,.034))
            limb(wood,cord,("ae3325" if j else "d89d59",0),6)
    return wood,leaves


def verge():
    m=Part()
    for j in range(5):
        a=j*2.39
        p=(1.577*cos(a),.013,.92*sin(a))
        if j%2:fern(m,p,1.41,a,True)
        else:ginger(m,p,1.093,a,False)
    for j in range(4):
        with m.place((1.036*sin(j*2.4),-.016,1.081*cos(j*2.4)),j*2.371,scale=.511+.16*sin(j*1.5)):
            m.profile(SLATE,0,0,[(-.273,.937),(.136,1.021),(.483,.759),(.611,.23)],7,flutes=.139,caps=True)
    return m


# A distant layer seen through gaps in the banyans. The image from the
# other side of the field uses the same trees, at their real depth.
def rise():
    stone, leaf = Part(), Part()
    rng = Random(981784)
    rusty = ("804638", 14)
    slate = ("635046", 14)
    basalt = ("58433e", 14)
    for i in range(6):
        x = 2.446*(i-2.5)
        h = 2.77+1.416*sin(i*1.384)+.389*cos(1.17*i)
        z = -.419+.922*cos(i*2.183)
        joint(stone,rng,(x,-.57,z),2.24,h+1.334,2.293,.14*sin(i),
              basalt if i%3==1 else rusty,True)
        joint(stone,rng,(x-.771,-.453,z+1.277),1.736,1.336+.678*cos(i*1.644),
              1.451,.473*i,slate,True,True)
        for j in range(2):
            with stone.place((x+.714*j-.437,.0,z+1.847+.348*j),yaw=rng.uniform(-1.,1.)):
                sprout(stone,rng,(0,.0,0),rng.uniform(1.06,1.821),5)
    for i in range(5):
        x = (i-2)*2.643+.721*sin(i*2.167)
        z = -1.316+1.142*cos(i*1.469)
        h = rng.uniform(6.19,9.716)
        bark = tint(LOG,rng.uniform(.723,1.13))
        d = rng.uniform(-1.14,1.392)
        top = (x+d,h,z, .111)
        limb(stone,[(x,-.336,z,.577),(x+.411,h*.473,z-.214,.343),top],bark,7)
        for j in range(6):
            a = j*2.423+i
            r = rng.uniform(1.171,2.971)
            at = (x+d*r*.231+sin(a)*r,h+rng.uniform(-1.339,1.477),z+cos(a)*r)
            limb(stone,[(x+.411,h*.473,z-.214,.146),
                        ((at[0]+x)*.5,at[1]-.775,(at[2]+z)*.5,.126),
                        (*at,.043)],bark,5)
            for k in range(5):
                spray(leaf,at,a+tau*k/5,rng.uniform(-2.041,.911),rng.uniform(1.3,2.49),
                      rng.uniform(1.24,1.87),k%4,rng.uniform(.416,.817))
    return stone, leaf


def terrace():
    m = Part()
    rng = Random(71577)
    # A flight of irregular, broken steps is visible under the high gate.
    # Crushed stone and exposed roots conceal the sharp wall/soil joint.
    for i in range(18):
        h = i*.179
        z = -.437*i
        width = 3.463+2.936*i/18
        count = 5 if i%2 else 4
        step = width/count
        for j in range(count):
            x = (j-(count-1)*.5)*step
            mat = tint(STONE if j%3 else SLATE,rng.uniform(.79,1.079))
            m.box(mat,(x,h-.024,z+rng.uniform(-.031,.018)),
                  (step-.012,.294+rng.uniform(-.046,.01),.553),bevel=.066,lower=.392)
        for s in (-1,1):
            x = s*(width*.5+.314)
            m.box(SLATE,(x,h-.131,z),(.821,.828,.697),bevel=.061)
            m.box(tint(BRICK,.81),(x,h+.264,z),(.739,.13,.562),bevel=.039)
            if i%4==1:
                m.profile(SLATE,x,z,[(h+.31,.297),(h+.51,.216),(h+.815,.139),
                                      (h+.97,.317),(h+1.029,.363)],8)
                m.profile(BRONZE,x,z,[(h+1.009,.361),(h+1.113,.43)],12,caps=True)
                m.profile(EMBER,x,z,[(h+1.121,.261),(h+1.369,.137),(h+1.537,.001)],8,caps=True)
    for s in (-1,1):
        for i in range(9):
            x = s*(2.09+.91*i)
            z = .834+.29*sin(i*3.71)
            joint(m,rng,(x,-.129,z),.783,.42+.33*abs(sin(2.83*i)),.686,i,SLATE,True,True)
            if i%2==1:ginger(m,(x,.061,z+.53),.942+.37*sin(i),i*1.71,False)
        for i in range(6):
            z = -2.17*i
            joint(m,rng,(s*(4.762+.41*i),-.328,z),1.665+.288*i,1.99+.72*i,2.376,
                  float(i),BASALT,True)
    return m


def parts():
    great, crown=shrine_tree(True)
    small, fringe=shrine_tree(False)
    slope,treeline=rise()
    return {"Ghat":terrace(), "RidgeBark":slope, "RidgeSprays":treeline,
            "RitualBanyan":great, "RitualCrown":crown, "DarkWood":small, "DarkCrown":fringe,
            "DarkVerge":verge(),"RedCliff":ledge(),"OldLintel":columns(),
            "AltarBricks":firepit(), "AltarVessel":vessel(),"AltarEmbers":coals(),"SparksOfAsh":cinders()}
