"""The sacred fire court and travellers' rest on opposite sides of the ford."""
from math import cos, sin, tau, pi
from random import Random

from ashram import BRICK, CLAY, LATERITE, CORD, CHALK, DARK, WOOD, FIBRE, jar, petal
from leafhome import lamp
from mesh import Part, add, tint
from southsage import strand
from timbercamp import sheaf

COPPER = ('b4742d', 4)
HONEY = ('ffcc5e', 4)
MADDER = ('b6341f', 6)
INDIGO = ('28535a', 6)
COTTON = ('f3c775', 6)
SOOT = ('4a2617', 0)
BRASS = ('ad5f21', 4)
REED = ('97894b', 3)


def bell(m,x,y,z,h):
    """A brass bell on an adjustable braided suspension."""
    m.branch(CORD,(x,y,z),(x,y-h,z),.009,.006,5)
    with m.place((x,y-h,z)):
        m.profile(BRASS,.0,.0,[(-.109,.073),(-.081,.049),(-.031,.041),(-.006,.024),
                  (.009,.013)],11,caps=True)
        m.profile(HONEY,.0,.0,[(-.114,.071),(-.11,.077),(-.101,.077)],11)
        m.profile(COPPER,.0,.0,[(-.153,.017),(-.128,.021),(-.107,.011)],7,caps=True)


def standard(m,at,scale,cloth):
    # A forked banner hangs naturally between a heavy hem and a sheesham crossbar.
    with m.place(at,scale=scale):
        m.profile(BRICK,0,0,[(-.084,.272),(.087,.268),(.163,.204),(.376,.176),
                  (.412,.212),(.448,.187)],9,caps=True,phase=.36)
        m.profile(CLAY,0,0,[(.241,.197),(.331,.191)],9,phase=.36)
        m.branch(DARK,(.0,.21,.0),(.0,4.711,.0),.083,.056,9)
        for h in (.52,.6,2.63,4.3,4.49):
            m.profile(HONEY,.0,.0,[(h-.062,.078),(h-.039,.093),(h,.088)],9)
        m.profile(COPPER,0,0,[(4.541,.084),(4.636,.137),(4.731,.073),(4.849,.011)],10)
        m.branch(WOOD,(-.313,4.431,.0),(1.013,4.431,.0),.043,.039,8,caps=True)
        m.branch(CORD,(.0,4.714,.0),(.921,4.431,.0),.012,.009,5)
        bell(m,-.26,4.431,.0,.314)
        bell(m,.976,4.431,.0,.193)
        last = None
        rows = [(4.468,cloth),(4.391,COTTON),(4.279,cloth),(4.238,COTTON),
                (4.217,cloth),(3.914,cloth),(3.573,cloth),(3.128,cloth),
                (2.971,COTTON),(2.926,cloth),(2.836,COTTON),(2.811,cloth),(2.37,cloth)]
        for i,(y,base) in enumerate(rows):
            strip = []
            for j in range(11):
                t = j/10.
                wave = (4.46-y)*.48
                z = .022+.043*sin(t*17.1+wave)+.113*wave*sin(3.21*wave)
                x = .136+.762*t-.091*wave
                drop = .083*wave*sin(t*4.717+wave)
                if i==len(rows)-1:drop -= .391*(1.-abs(2.*t-1.))
                strip.append((x,y-drop,z))
            if last:
                for j in range(10):
                    paint = COTTON if j in (0,9) else rows[i-1][1]
                    pts = [last[j],strip[j],strip[j+1],last[j+1]]
                    # The standard shader fixes V=0 to the crossbar.
                    uv = [(k/10.,(rows[0][0]-p[1])/2.194)
                          for k,p in zip((j,j,j+1,j+1),pts)]
                    for back in (False,True):m.face(paint,pts,uv,reverse=back)
            last = strip


def altar():
    """Leave a flush corner where the sage steps into the fire."""
    m = Part()
    rng = Random(6031)
    m.box(SOOT,(.0,-.031,.0),(1.59,.076,1.59),bevel=.132)
    for j in range(4):
        with m.place(yaw=j*pi/2):
            for i in range(6):
                x = -.765+i*.264
                rise = .022 if (j==0 and i<2) or (j==3 and i>3) else rng.uniform(.094,.133)
                if j==1:rise = .114
                paint = tint(CLAY if i%3 else LATERITE,rng.uniform(.848,1.116))
                m.box(paint,(x,rise*.5-.018,.791),(.256,rise+.036,.247),bevel=.035)
                m.box(CHALK,(x,rise+.0006,.808),(.257,.004,.019))
                if rise>.06:
                    for angle in (-.963,.0,.963):petal(m,(x,.028,.917),angle,.066,.014,CHALK)
            for i in range(11):
                x = -.639+i*.126
                root = (x,.0,.949)
                for side in (-1.,1.):
                    p = add(root,(.054*side,.0001,.061))
                    q = add(root,(.014*side,.0002,.101))
                    m.face(CHALK,[root,p,q],reverse=side>0.)
    for sign in (-1.,1.):
        x = sign*.768
        m.profile(BRICK,x,-.694,[(.054,.146),(.15,.157),(.164,.108),(.461,.083),
                  (.48,.123),(.529,.137)],8,caps=True)
        m.profile(CHALK,x,-.694,[(.351,.102),(.379,.097)],8)
        with m.place((x,.527,-.694),yaw=-sign*.36,scale=.817):lamp(m,(0,0,0))
    # Small sacrificial dishes on the east, outside the sage's diagonal.
    for i in range(3):
        z = -.314+i*.297
        m.profile(COPPER,.816,z,[(.106,.054),(.133,.059),(.172,.102),
                  (.182,.11),(.193,.107),(.186,.093)],11,caps=True)
        m.profile([LATERITE,CORD,CHALK][i],.816,z,[(.19,.094),(.202,.064),(.218,.012)],11,caps=True)
    return m


def wood_gift():
    # Fuel for the daily rite under a light woven rain screen.
    m = Part()
    rng = Random(426)
    for sign in (-1.,1.):
        for x in (-1.02,1.02):
            y = 1.526-sign*.12
            z = .484*sign
            m.branch(DARK,(x,-.126,z),(x,y+.081,z),.071,.047,7,caps=True)
            m.profile(CORD,x,z,[(y-.17,.064),(y-.083,.071)],9)
        m.branch(WOOD,(-1.211,y-.106,z),(1.211,y-.106,z),.054,.052,8,caps=True)
    for k in range(29):
        x = (k-14)*.088
        reach = rng.uniform(.719,.801)
        m.branch(rng.choice([WOOD,FIBRE,REED]),(x,1.707,-.723),(x,1.324,reach),
                 .053,.046,6,caps=True)
    for j in (-1,0,1):
        x = j*.862
        for k in range(8):
            z = k*.198-.657
            m.branch(CORD,(x,1.748-.251*(z+.723),z),(x,1.698-.251*(z+.723),z+.198),
                     .013,.012,4)
    for k in range(4):
        for j in range(6-k):
            x = (j-.5*(5-k))*.277+rng.uniform(-.012,.012)
            y = .119+k*.238
            r = rng.uniform(.126,.143)
            end = rng.uniform(.532,.657)
            m.branch(tint(DARK,rng.uniform(.63,1.231)),(x,y,-.56),(x,y,end),r,r*.937,8,caps=True)
            for i,f in enumerate([.829,.373]):
                z = end+.0009+i*.001
                m.branch(WOOD if i else FIBRE,(x,y,end-.005),(x,y,z),r*f,r*f,7,caps=True)
    for i in range(3):
        sheaf(m,rng,1.251+i*.231,.098,.502-i*.387,.159,1.041-i*.093)
    return m


def curtain(m,x,z):
    """Reed screen, rolled up to leave a broad entrance to the rest house."""
    for i in range(7):
        y = 2.083-.062*i
        m.branch(REED if i%2 else FIBRE,(x-.768,y,z),(x+.768,y,z),.031,.031,6,caps=True)
    m.branch(WOOD,(x-.797,1.599,z),(x+.797,1.599,z),.091,.091,11,caps=True)
    for dx in [-.589,-.38,.38,.589]:
        m.branch(CORD,(x+dx,2.137,z+.032),(x+dx,1.536,z+.086),.012,.014,5,caps=True)
        m.branch(DARK,(x+dx-.024,1.599,z),(x+dx+.024,1.599,z),.097,.097,12)


def rest():
    """A drinking-water counter between the two huts, reachable from either ford."""
    m = Part()
    m.box(BRICK,(.0,.071,.0),(2.628,.213,1.391),bevel=.114)
    m.box(CLAY,(.0,.201,.0),(2.574,.11,1.338),bevel=.094)
    for j in range(13):
        x = (j-6)*.174
        for side in (-1.,1.):petal(m,(x,.056,.697),side*.687,.107,.019,CHALK)
    for x in (-1.082,1.082):
        for z in [-.477,.477]:
            m.branch(DARK,(x,.241,z),(x,2.377,z),.061,.049,8,caps=True)
            m.profile(CORD,x,z,[(2.108,.061),(2.226,.064)],8)
        m.branch(WOOD,(x,2.347,-.819),(x,2.347,.828),.049,.051,7,caps=True)
    for z in [-.48,.48]:
        m.branch(WOOD,(-1.327,2.28,z),(1.327,2.28,z),.063,.054,8,caps=True)
    # Dyed awning panels with a long yellow hem and an irregular fringe.
    prev = None
    for i in range(25):
        u = i/24.
        x = (u-.5)*2.734
        h = 2.417-.16*sin(u*pi)**2+.018*sin(13.74*pi*u)
        row = [(x,h-.11,-.931),(x,h,-.763),(x,h+.261,-.037),
               (x,h,.811),(x,h-.097,.869),(x,h-.146,.877),(x,h-.189,.863)]
        if prev:
            for j in range(6):
                colour = COTTON if j==4 or i%8 in (1,0) else INDIGO
                for back in [False,True]:m.face(colour,[prev[j],prev[j+1],row[j+1],row[j]],reverse=back)
            m.face(MADDER,[prev[-1],((x+prev[-1][0])*.5,h-.302,.847),row[-1]])
        prev = row
    # Clay water jars in built-up earthen rings. Open bowls and a gourd dipper.
    for x,size in [(-.617,1.919),(.558,2.24)]:
        m.profile(LATERITE,x,-.041,[(.248,.41),(.289,.419),(.371,.394),(.367,.243)],12,caps=True)
        jar(m,(x,.361,-.041),size,CLAY if x>.0 else LATERITE)
        m.profile(('314040',0),x,-.041,[(.361+.332*size,.054*size),(.361+.338*size,.057*size)],12,caps=True)
    for i in range(3):
        m.profile(BRASS,.039,.371,[(.254+.036*i,.107),(.353+.036*i,.162),
                  (.368+.036*i,.159),(.293+.036*i,.099)],11,caps=True)
    m.branch(FIBRE,(-.078,.418,.361),(.237,.737,.498),.019,.023,7,caps=True)
    strand(m,(-1.079,2.263,.532),(1.079,2.263,.532),.217,4)
    return m


def parts():
    m = Part()
    with m.place((4.519,.0,1.426),yaw=-.611):standard(m,(0,0,0),1.,MADDER)
    with m.place((-4.788,.0,2.213),yaw=.471):standard(m,(0,0,0),.943,MADDER)
    for dx in [-.539,-.463,.463,.539]:bell(m,dx,2.148,2.034,.157 if abs(dx)<.5 else .246)
    strand(m,(-.833,2.15,2.041),(.833,2.15,2.044),.131,3)
    door = Part()
    curtain(door,.0,2.037)
    strand(door,(-2.491,2.019,1.984),(-.889,2.047,2.037),.23,3)
    with door.place((1.973,.0,-.139)):
        for x in [-.333,.0,.333]:bell(door,x,1.96,2.082,.34-.184*sin(x*5.728))
    return {"RishiFire":altar(),"FirePoles":m,"WoodGift":wood_gift(),
            "WatchRetreat":rest(),"FordDoor":door}
