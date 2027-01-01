"""Sea-cliffs of Malaya and the causeway seen from high above the water."""
from math import cos, sin, pi, tau
from random import Random

from coast import SHALE, GRANITE, FERN, OCHRE, palm, spur, cluster
from mesh import Part, add, mul, tint
from pampa import basin, ledge, sheet, vines
from rivers import tuft
from woodland import ginger
from maelstrom import rock_surf

BASALT = ('675d63',11)
MICA = ('ad8363',11)


def islet():
    m = Part()
    rng = Random(3992)
    for j in range(9):
        x = j*.941-4.103
        h = 1.627+2.819*sin(j*pi/8)+.932*cos(j*4.117)
        z = 1.732*sin(2.117*j)
        spur(m,rng,(x,-.742,z),(1.621,2.437),h,SHALE if j%3 else BASALT,count=9,top=FERN)
        if j in [1,6]:
            palm(m,(x,h-1.192,z),.898,j*.719,True)
    return m


ROAD_STONE = ('897363','9b8573','a58d7c','827166','907f72')
RED = ('ae3922',6)
WHITE = ('efdcae',0)
SAL = ('8a4d2c',3)
CANE = ('727442',0)
CORD = ('ddac64',0)
LIGHT = ('ffb656',9)


def flag(m, pier, ink, scale):
    with m.place(pier,scale=scale):
        pole = (0.,.0,.0)
        upper = (0.,1.053,.0)
        m.branch(SAL,pole,upper,.061,.054,6,caps=True)
    for k in range(3):
        m.profile(WHITE if k%2 else ('ae3922',0),.0,.0,[(.57+k*.14,.077),(.702+k*.14,.077)],6)
        last = []
        for j in range(5):
            t = j*.25
            z = .119*sin(5.831*t)+.071*t
            row = [(.763*t,1.-.127*t,z),(.763*t,.619+.119*t,z)]
            if last:
                for flip in (True,False):
                    m.face(ink,[last[0],last[1],row[1],row[0]],
                           uv=[(t-.25,1.),(t-.25,.0),(t,.0),(t,1.)],reverse=flip)
            last = row


def ledgestone(m,rng,x,z):
    half_x = .991
    half_z = 1.336
    p = [(half_x,-half_z+.274),(half_x,.991),(half_x-.304,half_z),
         (-.836,half_z),(-half_x,1.09),(-half_x,-1.149),
         (-.828,-half_z),(.787,-half_z)]
    p = [(u+rng.uniform(-.019,.019),v+rng.uniform(-.017,.017)) for u,v in p]
    shade = (rng.choice(ROAD_STONE),11)
    last = []
    for y,r in [(.89,1.),(1.173,.987),(1.248,.927)]:
        points = [(x+r*u,y,z+r*v) for u,v in p]
        if last:
            for i in range(8):
                # The loop travels clockwise viewed along the Y axis.
                m.face(shade,[last[i-1],points[i-1],points[i],last[i]],
                       shade=(.537,.863,.876,.612))
        last = points
    for i in range(8):
        m.face(shade,[(x,1.248,z),last[i],last[i-1]],shade=(1.,.941,.937))


def leg():
    """The five lanes of Nala's crossing run from +14 to -14. A short
    sill takes up the difference between ten 2.729 m spans and one 28 m
    overflight interval, so end points match on every flight segment."""
    m = Part()
    rng = Random(14333)
    m.box(('574d49',11),(.0,.097,.0),(10.11,1.781,28.))
    for sign in (-1,1):
        m.box(('8f7c67',11),(.0,1.034,13.817*sign),(10.19,.369,.366),bevel=.052)
    for i in range(10):
        z = (i-4.5)*2.729
        for lane in range(-2,3):
            x = lane*2.042
            reed = (i,lane) in ((1,2),(3,-1),(7,-2))
            log = (i,lane) in ((0,-2),(1,1),(3,2),(4,1),(5,-1),(5,0),(7,2),(8,-2),(9,1))
            if reed or log:
                count = 12 if reed else 7
                r = 1.014/count
                h = 1.248-r
                m.box(SAL,(x,.987,z),(2.031,.101,2.692))
                for j in range(count):
                    u = x-1.014+r*(1+2*j)
                    dye = tint(CANE if reed else SAL,rng.uniform(.86,1.243))
                    m.branch(dye,(u,h,z-1.348),(u,h,z+1.348),r,r,5)
                for side in (-1,1):
                    m.branch(CORD,(x-.987,1.242,z-.99*side),(x+.987,1.242,z-.99*side),.037,.036,4)
            else:
                ledgestone(m,rng,x,z)
        for side in (-1,1):
            # Tide-polished boulders at the skirt of the viaduct.
            x = 5.02*side
            for k in range(2):
                pos = (x,-.671,z+.731*(1 if k else -1))
                r = rng.uniform(.617,.947)
                spur(m,rng,pos,(r,.911),1.291+.273*rng.random(),SHALE,count=6)
            # Painted posts, short rope handrails, lamps and crossing flags
            # match the construction route, clear of the 2.63 m flight floor.
            p = (side*4.871,1.091,z)
            m.branch(SAL,p,add(p,(.0,.833,.0)),.109,.096,6,caps=True)
            m.profile(RED if i%2 else WHITE,p[0],z,[(1.661,.116),(1.819,.106)],6)
            if i%3==1:
                flag(m,p,[RED,('459b8b',6),('e9b95e',6)][i//3],1.219)
            else:
                m.profile(('69411f',0),p[0],z,[(1.897,.094),(1.993,.159),(2.038,.173)],8)
                m.profile(LIGHT,p[0],z,[(1.957,.096),(2.061,.131),(2.178,.071),(2.314,.009)],7,caps=True)
            if i%2==0:
                mid = (p[0],1.472,z+1.364)
                m.branch(CORD,(p[0],1.714,z),mid,.043,.039,4)
                m.branch(CORD,mid,(p[0],1.714,z+2.729),.039,.043,4)
    return m


def breakers():
    """Broken rows of foam breaking against the retaining stones."""
    m = Part()
    for side in (-1,1):
        last = []
        for j in range(57):
            z = j*.5-14.
            run = .087*sin(3.14*z)+.138*cos(z*2.169)
            row = []
            for k,(d,y,foam) in enumerate([(4.987,-.24,.061),(5.23,.186,.94),
                                           (5.728,.233,.916),(6.191,.117,.311),(6.621,-.19,.0)]):
                h = y+.093*cos(z*3.94+1.471*k)+.047*sin(z*7.92)
                row.append((((d+run)*side,h,z),(z,k*.25),foam))
            if last:
                for i in range(4):
                    points,uv,shade = zip(last[i],last[i+1],row[i+1],row[i])
                    m.face((1.,.0,.0,.311),points,uv,shade=shade)
            last = row
    return m


def gorge():
    """Tilted walls form a tidal channel. The two buttresses carrying the
    falls belong to this same rock, with the water running out to sea."""
    m, drops = Part(), Part()
    rng = Random(7112)
    profile = [(-.12,-.39,SHALE),(.031,-.22,GRANITE),(.097,.42,BASALT),
               (.212,.716,GRANITE),(.273,1.29,FERN),(.294,1.14,MICA),
               (.354,1.242,BASALT),(.474,1.659,GRANITE),(.499,1.523,MICA),
               (.56,1.874,SHALE),(.682,2.583,FERN),(.72,2.44,GRANITE),
               (.786,2.516,BASALT),(.873,3.113,GRANITE),(.946,4.442,FERN),
               (1.,5.339,MICA),(.916,7.334,FERN),(.72,9.16,SHALE),(-.17,10.91,BASALT)]
    for side in (-1,1):
        last = []
        count = 81
        for i in range(count+1):
            z = -42.+73.*i/count
            u = i*.38+side*.716
            a = -.147+1.063*sin(u*.86)+.347*sin(u*2.217)
            width = 11.783+a+max(0,-16-z)*.619
            h = 12.65+5.117*sin(u*.696)+2.721*cos(u*1.84)+.917*sin(i*1.633)
            h += max(0,-.21*z)
            row = []
            for j,(v,back,dye) in enumerate(profile):
                dt = .089*sin(u*7.13+v*3.82)+.117*cos(u*3.741+4.73*v)
                rise = h*(v+.123*dt+.049*sin(2.716*u))
                lean = 1.117*cos(4*u+v*1.873)+.496*sin(7*u+2.387*v)
                x = side*(width+back+lean)
                depth = z+.814*sin(v*3.134+u*.714)+.056*sin(13.*j)
                p = (x,rise,depth)
                row.append(p)
                if (i+j)%4==0 and j in (4,10,14):
                    paint = ('5b703b' if j==4 else '7d984f',8)
                    cluster(m,p,-side*pi*.5,rng.uniform(.841,1.929),paint)
                if i%12==3 and j==14:
                    palm(m,add(p,(.0,-.471,.0)),rng.uniform(.631,1.032),i*1.716,True)
            if last:
                for j in range(1,len(row)):
                    dye = tint(profile[j][2],.949+.156*sin(1.611*i+.311*j))
                    light = (.64,.623,.881,.961) if j not in (4,8,11,15) else (.941,.917,.751,.597)
                    m.face(dye,[last[j-1],last[j],row[j],row[j-1]],
                           shade=light,reverse=side>0)
            last = row
        # Broken volcanic shelves soften the waterline. Stay outside the
        # widest jump target even where a small spur faces the camera.
        for i in range(22):
            z = -30.774+2.472*i
            x = side*(10.93+.611*sin(2.46*i+side)+max(0,-16-z)*.48)
            w = rng.uniform(1.236,2.017)
            h = rng.uniform(1.39,5.93)
            spur(m,rng,(x,-.87,z),(w,w*1.244),h,
                 GRANITE if i%3 else SHALE,count=7,top=FERN)
            if i%4==0:
                cluster(m,(x,h-1.121,z),-side*1.56,1.946,('6e7e43',8))
        # A chute comes down one side first. Its pair appears round the
        # bend as the climb continues. The horizontal run follows the lip.
        z = 4.24 if side<0 else -7.631
        x = 10.527*side
        height = 10.221 if side<0 else 13.677
        for surface in (m,drops):
            with surface.place((x,0,z),yaw=side*pi*.5):
                if surface is m:
                    ledge(m,(0.,height,.0),(4.713,height+1.5,5.246),SHALE)
                    for s in (-1,1):
                        spur(m,rng,(s*2.73,-.761,.611),(1.672,2.219),
                             height+s*.812,GRANITE,top=FERN)
                        for j in range(4):
                            a = 1.53*s+.147*s*j
                            vines(m,rng,(a,height,-.046),1.267+.82*j,.047*j)
                else:
                    sheet(drops,(.061,height+.086,.376),(-.244,-.627,-3.271),
                          1.837,3.696,.416 if side>0 else .791,23,9)
                    sheet(drops,(-1.206,height+.086,.341),(-1.996,-.601,-2.57),
                          .411,.823,.178,19,4)
                    sheet(drops,(.936,height+.116,.114),(.516,-.629,-4.037),
                          .477,1.49,.793,19,4)
                    basin(drops,(-.113,-.593,-3.346),(2.786,3.144),'mist')
                    basin(drops,(.016,-.617,-3.113),(2.147,2.586),'mist')
                    with surface.place((.17,-.193,-3.47),yaw=-.83):
                        basin(drops,(.0,-.271,.0),(3.186,2.866),'mist')
    for j in range(17):
        x = 11.67+1.673*j
        z = -29.713+5.874*cos(j*1.119)
        r = 2.47+1.116*sin(j*2.37)
        h = 1.851+.278*j+2.146*sin(.791*j)
        sign = 1 if j%2 else -1
        spur(m,rng,(x*sign,-1.16,z),(r,r*1.246),h+1.97,SHALE,top=FERN)
    return m,drops


def shelf(alt):
    """Capped at the real landing height. The channel, grip and both
    alternate jump targets use the same 1.282 m catch distance."""
    m = Part()
    rng = Random(857+int(alt))
    rock = GRANITE if alt else SHALE
    layers = [(-.619,1.282,.183,rock,.437),(-.438,1.528,.086,rock,.736),
              (-.273,1.591,.094,MICA,.977),(-.174,1.473,.074,rock,.641),
              (-.112,1.613,.096,FERN,.873),(-.034,1.537,.064,FERN,.961),
              (.0,1.477,.051,('aabe63' if alt else 'a6aa56',11),1.)]
    last = []
    n = 32
    for j,(h,r,g,dye,light) in enumerate(layers):
        row = []
        for i in range(n):
            angle = tau*i/n
            radius = r+g*(.86*sin(angle*7+.78)+.61*cos(angle*4+.167*j))
            radius += .166*sin(angle*2.5+int(alt))**2+.139*cos(angle*1.5)**2
            dh = min(abs(h)*.412,.067)*sin(angle*3-.64)
            row.append((radius*sin(angle),h+dh,radius*cos(angle)))
        if last:
            for i in range(n):
                m.face(tint(dye,.93+.091*sin(i*2.641+j*.793)),
                       [last[i-1],last[i],row[i],row[i-1]],shade=(old,old,light,light))
        last,old = row,light
    def cover(points):
        shade = [1.051-.106*(x*x+z*z)+.075*cos(4.87*x+3.37*z)+.079*sin(6.17*z)
                 for x,_,z in points]
        m.face(('b19d7d' if alt else '989974',7),points,shade=shade)
    core = [mul(p,.68+.09*sin(i*2.17)) for i,p in enumerate(last)]
    for i in range(n):
        cover([last[i-1],last[i],core[i],core[i-1]])
        cover([(.0,.0,.0),core[i-1],core[i]])
    for i in (0,1,2,6,9,12,13,14,17,19,24,25,29):
        p = last[i]
        tuft(m,rng,add(p,(0,-.021,0)),rng.uniform(.097,.329),6)
        if i%3==0:
            vines(m,rng,p,rng.uniform(.612,1.318),tau*i/n+pi)
        if i%2==1:
            root = add(mul(p,1.069),(.0,-.165,.0))
            spur(m,rng,root,(.247,.211),rng.uniform(.164,.273),GRANITE,count=6,top=FERN)
            cluster(m,add(root,(.0,.196,.0)),tau*i/n,.413,('7b9737',8))
    ginger(m,add(last[10],(.0,-.041,.0)),.478,2.473,True)
    return m


def tower():
    """A tide-eaten column. Four raised seams continue from the skirting
    rocks to the dark joint under the moss cap. Height is scaled in game."""
    m = Part()
    rng = Random(42977)
    n = 28
    last = []
    for j,(h,r,light) in enumerate([(0.,2.469,.281),(.732,2.061,.646),
                                    (1.136,1.967,.796),(1.271,1.842,.557),
                                    (1.931,1.639,.828),(2.021,1.553,.659),
                                    (2.132,1.673,.961),(3.271,1.481,.928),
                                    (3.321,1.514,.979),(3.427,1.386,.691),
                                    (4.844,1.426,.871),(5.416,1.241,.593),
                                    (6.,1.319,.526)]):
        row = []
        for i in range(n):
            angle = tau*i/n
            tooth = .071*sin(11*angle+1.713*h)+.117*cos(5*angle-.38*h)
            d = r+tooth+.129*sin(3*angle+1.837*h)
            y = h+min(h*.271,(6.-h)*.317,.204)*cos(3*angle+h*.811)
            row.append((d*sin(angle),y,d*cos(angle)))
        if last:
            for i in range(n):
                paint = MICA if j in (2,6,8) else BASALT if (i+j)%5 else GRANITE
                m.face(tint(paint,.989+.106*sin(i*1.73+h*2.13)),
                       [last[i-1],last[i],row[i],row[i-1]],shade=(old,old,light,light))
        last,old = row,light
    for j in range(6):
        a = j*2.427
        h = rng.uniform(1.916,4.237)
        spur(m,rng,(1.508*sin(a),.0,1.508*cos(a)),(.786,.931),h,SHALE,top=FERN,count=7)
        if j%2:
            with m.place(yaw=a):
                spur(m,rng,(.24,.0,1.347),(.573,.561),4.77,GRANITE,count=7,top=FERN)
                vines(m,rng,(.24,4.52,1.828),1.43,pi)
    return m


def parts():
    walls,fall = gorge()
    return {'MalayaCliffs':walls,'CliffChutes':fall,'MalayaRock':tower(),
            'MalayaRim':shelf(False),'MalayaTurn':shelf(True),'MalayaSurf':rock_surf(),
            'MalayaTor':islet()}


def bridge():
    return {'SkyBridge':leg(),'BridgeFoam':breakers()}
