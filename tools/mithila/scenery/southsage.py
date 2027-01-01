"""Agastya's gift stand and the two thresholds of the rain hermitage.

Coordinates for the five supports follow the weapons on display during
the teaching scene. They still make sense once the gifts have left.
"""
from math import cos, sin, tau, pi
from random import Random

from ashram import CHALK, CLAY, CORD, DARK, FIBRE, GOURD, WOOD, jar, petal, reed_tray
from mesh import Part, add, tint
from palace import GOLD, BRONZE, CREAM, flower
from rivers import tuft
from woodland import ginger, fern

LAC = ('9a311d', 0)
VARNISH = ('48201b', 3)
TEAK = ('774323', 3)
BRASS = ('d69144', 4)
VINE = ('55742e', 0)
EARTH = ('99623a', 0)
SILK = ('a63321', 6)
BORDER = ('efaf49', 6)
BLUE = ('224852', 6)
SCARLET = ('e15020', 0)
MARIGOLD = ('fdb12d', 0)


def rests(m):
    # The sword guard extends 13 cm below the grip. Leave a pocket under
    # it, then raise two notched supports under the curved blue scabbard.
    for x, y, z, r, gap in [
            (-.94,.307,.147,.073,.053),(-.597,.27,.202,.048,.031),
            (-.331,.25,.202,.044,.032),(.301,.363,.202,.049,.026),
            (.643,.303,.083,.071,.048)]:
        m.profile(BRONZE,x,z,[(.156,r),(.183,r*.937),(.196,r*.717),
                  (y-.017,r*.554),(y-.009,r*.747),(y,r*.829)],10,caps=True)
        for s in (-1,1):
            m.branch(GOLD,(x,y-.021,z+s*gap*.653),
                     (x,y+.041,z+s*(gap+.013)),.011,.007,7,caps=True)
    for x,z in [(-.208,.018),(.189,.006)]:
        m.profile(VARNISH,x,z,[(.156,.141),(.214,.137),(.23,.129),(.25,.134)],16,caps=True)
        m.profile(BRASS,x,z,[(.169,.142),(.194,.141),(.2,.138)],16)
        m.profile(BRASS,x,z,[(.218,.137),(.233,.136),(.251,.139),
                            (.277,.13),(.275,.116),(.249,.112)],16)
    # Rear uprights close in around the narrow shafts, well above the
    # broadened lower limb of the bow and the feathers on the arrow.
    for x,y,w in [(-.816,1.169,.057),(.59,.762,.025)]:
        m.profile(TEAK,x,-.209,[(.148,.071),(.204,.058),(.292,.039),
                  (y-.062,.027),(y+.042,.046),(y+.114,.027)],10,caps=True)
        m.profile(BRASS,x,-.209,[(y+.087,.037),(y+.11,.046),(y+.122,.023),
                  (y+.149,.037),(y+.166,.03),(y+.202,.004)],10,caps=True)
        for h in (.206,.272,y-.061,y+.057):
            radius = .064 if h<.311 else .043
            m.profile(BRASS,x,-.209,[(h-.017,radius),(h+.009,radius-.003)],10)
        z = .147 if x<0 else .083
        m.branch(BRONZE,(x,y,-.233),(x,y,z-w),.026,.011,8,caps=True)
        for side in [-1,1]:
            tip = (x+side*w,y+.007,z-w-.006)
            m.branch(BRASS,(x,y,z-w-.041),tip,.013,.009,7)
            m.branch(BRASS,tip,(tip[0],y+.042,z+w*.799),.009,.013,7,caps=True)


def casket():
    m = Part()
    for y,h,width,depth,col in [
            (.044,.139,2.16,.643,VARNISH),(.047,.019,2.161,.65,BRONZE),
            (.112,.021,2.139,.651,GOLD),(.13,.024,2.199,.664,TEAK),
            (.148,.009,2.201,.669,BRASS),(.156,.008,2.159,.643,SILK)]:
        m.box(col,(.0,y,.0),(width,h,depth),bevel=.037)
    for j in range(17):
        x,z = .119*(j-8),.323
        m.branch(GOLD,(x,.079,z-.014),(x,.079,z+.002),.026,.02,7,caps=True)
    rests(m)
    # Carved back with a lotus rosette and paired low relief leaf fans.
    for side in [-1,1]:
        m.branch(VARNISH,(0,.157,-.231),(side*.483,.589,-.226),.024,.043,7)
        for j in range(4):
            x = side*(.172*j+.092)
            m.branch(TEAK,(x,.161,-.209),(x,.63,-.209),.026,.034,8)
            for y in (.21,.51):
                m.profile(BRASS,x,-.209,[(y,.031),(y+.026,.035)],8)
    m.box(TEAK,(-.116,.618,-.213),(1.459,.223,.093),bevel=.026)
    m.box(LAC,(-.116,.618,-.163),(1.423,.161,.021),bevel=.011)
    for y in (.537,.704):
        m.box(BRASS,(-.116,y,-.158),(1.392,.013,.021))
    for i in range(-5,5):
        foot = (.128*i-.046,.563,-.152)
        petal(m,foot,.0,.115,.024,CREAM)
        for s in [-1,1]:petal(m,foot,s*.819,.083,.017,GOLD)
    flower(m,(-.115,.641,-.118),.114,12)
    return m


def shaft(m, x, top):
    """Oiled sal upright let into a painted earthen foot."""
    m.profile(EARTH,x,0,[(-.144,.209),(.093,.213),(.18,.163),(.24,.165)],9,caps=True)
    m.profile(CHALK,x,0,[(.105,.209),(.129,.194)],9)
    m.profile(VARNISH,x,0,[(.187,.11),(.381,.119),(.487,.084),(top-.418,.074),
               (top-.302,.116),(top-.264,.098),(top,.09)],10,caps=True)
    for h,r in [(.287,.122),(.358,.131),(.419,.126),(.61,.093),
                (top-.539,.091),(top-.461,.097),(top-.317,.131)]:
        m.profile(CORD if h<.5 else BRASS,x,0,[(h-.019,r),(h+.01,r+.004)],10)
    m.profile(LAC,x,0,[(.604,.09),(.947,.086)],10)
    for j in range(9):
        with m.place((x,.681,0),yaw=j*tau/9):
            petal(m,(0,.0,.092),.0,.186,.023,CHALK)
    m.profile(BRASS,x,0,[(.942,.092),(.974,.094)],10)


def strand(m, start, end, drop, blossoms=0):
    """A garland hangs from the bearer, with leaf midribs drawn down."""
    length = abs(end[0]-start[0])
    n = max(12,round(length*11.))
    prev = start
    for i in range(1,n+1):
        t = i/n
        x = start[0]*(1.-t)+end[0]*t
        y = start[1]*(1.-t)+end[1]*t-drop*4*t*(1-t)
        z = start[2]*(1.-t)+end[2]*t+.066*sin(pi*t)
        u = (x,y,z)
        m.branch(CORD,prev,u,.008,.008,4)
        prev = u
        if i==n:continue
        if blossoms and i%blossoms==0:
            for j,col in enumerate([SCARLET,MARIGOLD,CREAM,MARIGOLD]):
                h = y+.019-j*.041
                m.profile(col,x,z,[(h-.061,.016),(h-.033,.044),(h-.019,.042),(h,.013)],6)
        else:
            reach = .183+.044*cos(i*7.68)
            tip = (x+.071*sin(i),y-reach,z+.054)
            rib = (x+.027*sin(i),y-reach*.37,z+.031)
            for side in [-1,1]:
                edge = add(rib,(.038*side,.0,-.022))
                for back in (True,False):
                    m.face(tint(VINE,1.+.174*cos(i*4.71)),[u,rib,tip,edge],reverse=back,
                           shade=[.61,1.19,.91,.96])


def canopy():
    """A narrow awning outside the thatch, clear of the display and draw."""
    m = Part()
    rng = Random(51708)
    for side in (-1,1):
        x = 2.851*side
        shaft(m,x,3.239)
        m.branch(TEAK,(x,2.219,0),(side*2.243,2.901,0),.082,.061,8)
        m.branch(TEAK,(x,2.412,0),(x,2.942,.451),.057,.051)
        m.branch(TEAK,(x,2.526,0),(x,3.177,-.228),.054,.05)
        m.branch(VARNISH,(x,3.24,-.31),(x,2.831,.617),.083,.071,8,caps=True)
        # Bracket, bell and peacock blue plait below either end.
        m.branch(BRONZE,(x-side*.374,2.907,.082),(x-side*.374,2.348,.082),.009,sides=5)
        xb = x-side*.374
        m.profile(BRASS,xb,.082,[(2.231,.079),(2.249,.083),(2.271,.064),
                  (2.332,.038),(2.357,.018),(2.401,.011)],10)
        m.profile(BRONZE,xb,.082,[(2.182,.006),(2.204,.02),(2.239,.009)],7,caps=True)
        flower(m,(x,2.893,.14),.147,9)
        for j in range(5):
            h = 2.329-.129*j
            m.profile(BLUE if j!=2 else SILK,x,0,[(h-.129,.086),(h,.094)],8)
            m.profile(BORDER,x,0,[(h-.114,.092),(h-.098,.093)],8)
        jar(m,(x+.411*side,.008,-.062),1.524,CLAY)
        jar(m,(x+.64*side,.007,.198),1.156,GOURD)
    m.box(VARNISH,(0,2.892,.0),(6.394,.186,.193),bevel=.049)
    m.box(BRASS,(0,2.941,.091),(6.339,.021,.033))
    m.box(WOOD,(0,3.182,-.243),(6.447,.142,.127),bevel=.034)
    front = (0,2.753,.701)
    back = (0,3.294,-.296)
    m.branch(DARK,add(front,(-3.34,.016,0)),add(front,(3.34,.016,0)),.046,.054,9,caps=True)
    # A high rear edge lets the lean-to drain away from the hut.
    for i in range(82):
        x = (i-40.5)*.0795
        a = add(back,(x,.0,.0))
        b = add(front,(x,.056+rng.uniform(-.017,.019),rng.uniform(.031,.143)))
        m.branch(tint(FIBRE,rng.uniform(.753,1.227)),a,b,.048,.046,6,caps=True)
    for edge in (-1,1):
        x = 3.264*edge
        m.branch(VARNISH,add(back,(x,.0,.0)),add(front,(x,.036,.15)),.069,.063,8,caps=True)
    # Gently pleated silk over the fore beam. Alternate the depth of the
    # folds without relying on a normal map at extreme camera angle.
    last = None
    for i in range(109):
        x = (i-54)*.061
        z = .839+.023*cos(i*2.183)
        h = 2.641+.079*cos(i*pi/18.)
        row = [(x,2.851,z-.11),(x,2.793,z),(x,h+.051,z+.028),(x,h+.011,z+.041),
               (x,h,z+.043)]
        if last:
            for k,col in enumerate([SILK,SILK,BORDER,BLUE]):
                aa,bb = [0.,.179,.772,.943,1.][k:k+2]
                uv = [((i-1)/27,aa),((i-1)/27,bb),(i/27,bb),(i/27,aa)]
                m.face(col,[last[k],last[k+1],row[k+1],row[k]],uv=uv)
        last = row
    for j in range(4):
        x = (j-2)*1.574
        strand(m,(x,2.74,.851),(x+1.574,2.74,.851),.274,3)
    return m


def entry():
    """Split bamboo arch, a woven sun disk and two pots of marigolds."""
    m = Part()
    for side in (-1,1):
        x = 2.81*side
        shaft(m,x,3.484)
        m.branch(DARK,(x,2.036,0),(1.841*side,2.852,0),.066,.059,7)
        m.branch(DARK,(0,4.091,0),(3.436*side,2.919,0),.078,.071,8,caps=True)
        m.branch(WOOD,(0,3.821,.027),(3.291*side,2.744,.027),.054,.049,8,caps=True)
        for i in range(15):
            t = i/15.
            p = (2.985*t*side,4.067-1.009*t,.0)
            q = ((2.985*t+.157)*side,2.923,.012)
            m.branch(FIBRE if i%2 else WOOD,p,q,.026,.019,5)
            m.branch(CORD,add(p,(.0,-.052,.0)),add(p,(.0,.067,.0)),.089,.087,7)
        strand(m,(x,2.933,.11),(0,3.331,.22),.517,4)
        flower(m,(x,2.891,.123),.161,10)
        m.profile(LAC,x,0,[(3.313,.119),(3.479,.088),(3.585,.017)],9,caps=True)
        jar(m,(x+side*.092,.001,.428),1.723,GOURD)
        for i in range(10):
            a = i*tau*.381
            off = (.273*cos(a),.924+.177*sin(i*4.52),.248*sin(a))
            root = (x+side*.092,.437,.428)
            tip = (root[0]+off[0],off[1],root[2]+off[2])
            m.branch(VINE,root,tip,.013,.007,5)
            where = add(root,(.61*off[0],.61*(off[1]-root[1]),.61*off[2]))
            for j in range(5):
                with m.place(where,yaw=a+1.251*j):
                    k = j*.031
                    for side in (-1,1):
                        m.face(VINE,[(.0,.0,.0),(.0,.049+k,.091),(.0,.042+k,.149),
                                     (.041*side,.029+k,.069)],reverse=side>0)
                with m.place(tip,yaw=a+j*tau/5):
                    dye = MARIGOLD if i%3 else SCARLET
                    petal_tip = (.0,.063+.022*sin(j),.059)
                    for side in [-1,1]:
                        m.face(tint(dye,.914+.163*sin(j)),[(.0,-.029,.0),(.0,.026,.04),
                               petal_tip,(.052*side,.034,.039)],reverse=side>0)
            m.profile(MARIGOLD if i%3 else SCARLET,tip[0],tip[2],
                      [(tip[1]-.021,.008),(tip[1]+.031,.064),(tip[1]+.067,.029)],8,caps=True)
    m.box(TEAK,(0,2.904,0),(6.774,.156,.184),bevel=.022)
    m.box(BRASS,(0,2.933,.09),(6.738,.013,.03))
    m.branch(VARNISH,(0,3.521,-.126),(0,3.521,.179),.487,.506,24,caps=True)
    flower(m,(.0,3.521,.236),.487,18,sun=True)
    return m


def herbs():
    """A low raised herb bed held by a woven panel around the approach."""
    m = Part()
    rng = Random(3681)
    m.box(('74543d',0),(.0,.071,.0),(3.38,.303,.831),bevel=.103)
    for side in [-1,1]:
        z = .396*side
        for j in range(11):
            x = .327*(j-5)
            h = .793 if j%5==0 else .647
            if side<0:h *= .57
            m.branch(TEAK,(x,-.063,z),(x,h,z),.043,.032,6,caps=True)
            if j%5==0:
                m.profile(CORD,x,z,[(h-.141,.042),(h-.047,.046)],7)
        for row in range(7 if side>0 else 3):
            last = None
            for j in range(23):
                x = .1635*(j-11)
                y = .083*row+.082+.019*sin(x*2.361+row*.116)
                depth = z+.052*sin(j*pi*.5+row*pi)
                p = (x,y,depth)
                if last:
                    for flip in [-1,1]:
                        low = (.0,-.064,.0)
                        m.face(WOOD if row%3 else FIBRE,
                               [last,add(last,low),add(p,low),p],reverse=flip>0)
                last = p
    for j in range(8):
        p = (.441*(j-3.5),.191,.144*sin(j*3.61))
        if j%3:
            ginger(m,p,rng.uniform(.716,1.148),j*2.43,j%3==1)
        else:
            fern(m,p,rng.uniform(.671,.967),j,True)
    for j in range(14):
        tuft(m,rng,(rng.uniform(-1.789,1.794),-.012,.538*(-1)**j),rng.uniform(.128,.321),8)
    return m


def pestle():
    """A smooth basin, pestle, a leaf basket and a drying tray."""
    m = Part()
    mortar = ('7a6e59',14)
    m.profile(mortar,.0,.0,[(-.04,.247),(.034,.316),(.157,.327),(.311,.253),
              (.389,.226),(.421,.229),(.431,.186),(.302,.137),(.254,.06)],17,caps=True)
    m.profile(('456323',0),.0,.0,[(.301,.067),(.314,.141)],13,caps=True)
    m.branch(DARK,(-.062,.313,.074),(.323,.706,-.217),.061,.044,12,caps=True)
    reed_tray(m,(-.429,.0,-.278))
    jar(m,(.233,.0,-.531),1.123,GOURD)
    for j in range(4):
        p = (.52+.004*j,.019+j*.047,-.06+j*.02)
        m.profile(FIBRE,p[0],p[2],[(p[1],.143),(p[1]+.02,.202),
                  (p[1]+.051,.221),(p[1]+.048,.194),(p[1]+.016,.078)],12,caps=True)
    return m


def parts():
    return {'GiftCasket':casket(),'TeakPorch':canopy(),'ForestEntry':entry(),
            'HerbBed':herbs(),'GrindingBowl':pestle()}
