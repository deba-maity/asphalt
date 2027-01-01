"""Panchavati, the temporary cutting yard while the roof is going up.

Tools and ground sockets sit below the sightline to the forks. The rack
is part of the activity. Stock and rain covers stay in the forest.
"""
from math import cos, sin, tau
from random import Random

from ashram import CLAY, CORD, DARK, FIBRE, GOURD, WOOD, jar
from contact import contact, trunk
from mesh import Part, add, cross, mul, tint, unit
from rivers import tuft
from trestles import loop
from woodland import fern

RIND = ('875832',3)
CUT = ('e3ae64',0)
PITCH = ('68391d',3)
IRON = ('647373',5)
SPLIT = ('f8d794',0)
STRAW = [('ac9143',3),('ceb667',3),('957533',3),('e0bf78',3)]
PALM = [('71813c',3),('8d9d41',3),('82692f',3)]


def stake(m,x,z,h,width,levels):
    m.profile(RIND,x,z,[(-.135,width*1.21),(.122,width*1.07),
              (.73*h,width),(.946*h,width*.914),(h,width*.837)],10,caps=True)
    m.profile(CUT,x,z,[(h-.014,width*.869),(h+.004,width*.851)],10,caps=True)
    for y in levels:
        radius = width*1.131
        for i in range(3):
            u = y+.033*i
            m.profile(CORD,x,z,[(u,radius),(u+.017,radius+.003),(u+.028,radius)],8)


def endgrain(m,p,axis,r,phase,count=13):
    """Sapwood and a wedge of darker grain radiate from an offset heart."""
    side = unit(cross(axis,(1.,.0,.0)))
    center = add(p,add(mul(side,.073*r*sin(phase)),(.062*r*cos(phase),0,0)))
    cut = tint(CUT,.911+.101*cos(phase))
    def sample(a,d,h=.002):
        k = r*d*(1.+.044*cos(a*3.+phase)+.027*sin(a*4.53+phase))
        return add(add(center,add((k*cos(a),.0,.0),mul(side,k*sin(a)))),mul(axis,h))
    last = []
    for width,brightness in [(1.,.42),(.873,.732),(.726,.914),(.491,.71),(.427,.864),(.198,.667)]:
        row = [sample(tau*i/count,width) for i in range(count)]
        if last:
            for j in range(count):
                m.face(cut,[last[j-1],last[j],row[j],row[j-1]],shade=(low,low,brightness,brightness))
        last,low = row,brightness
    for j in range(count):
        m.face(cut,[row[j-1],row[j],add(center,mul(axis,.002))],shade=(.667,.667,.478))
    for i in range(2):
        a = phase+2.49*i
        m.face(PITCH,[sample(a-.021,.963,.004),sample(a+.017,.963,.004),
                      sample(a,.293+.281*i,.004)])


def timber(m,x,y,length,r,rng):
    half = length*.5
    x += rng.uniform(-.017,.017)
    p = (x,y,-half)
    q = (x,y,half)
    wood = tint(RIND,rng.uniform(.844,1.287))
    m.branch(wood,p,q,r,r*.934,13,caps=True)
    endgrain(m,p,(0,0,-1),r*.903,5.77*x-1.538*y)
    endgrain(m,q,(0,0,1),r*.861,4.113*x+2.649*y)
    # The rough shavings face away from the walking side.
    side = -1 if x<0 else 1
    a = (x+.814*r*side,y+.311*r,rng.uniform(-.56,.89))
    b = add(a,(.051*side,.043,.12))
    m.branch(wood,a,b,.041,.032,6,caps=True)


def offcuts(m,rng,x,z,size):
    with m.place((x,.0,z),scale=size):
        for i in range(25):
            yaw = i*2.39
            radius = rng.uniform(.291,.864)
            with m.place((sin(yaw)*radius,.0,cos(yaw)*radius),yaw=rng.uniform(.0,tau)):
                u,v = rng.uniform(.056,.252),rng.uniform(.024,.073)
                ink = rng.choice([CUT,PITCH,RIND,FIBRE,SPLIT])
                a = (-.37*u,-.013,-.41*v)
                b = (-.317*u,.014,.537*v)
                c = (.391*u,.037+.017*cos(i),.38*v)
                d = (.586*u,.0,-.401*v)
                e = (.167*u,.042,-.077*v)
                for left,right in zip((a,b,c,d),(b,c,d,a)):
                    m.face(ink,[e,left,right],shade=(1.1,.617,.791))


def sheaf(m,rng,x,y,z,r,h):
    """A roll of cut leaves ready for the upper course of thatch."""
    with m.place((x,y,z)):
        for k in range(10):
            a = k*2.4
            u = r*(.69 if k<7 else .241)
            root = (u*sin(a),-.101,u*cos(a))
            length = h*rng.uniform(.791,1.124)
            tip = (1.33*root[0],length,1.367*root[2])
            ink = rng.choice(STRAW)
            m.branch(ink,root,tip,r*.363,r*.309,5,caps=True)
            for j in range(3):
                b = a+.711*j
                width = (.017*cos(b),.0,-.017*sin(b))
                leaf = add(tip,(.137*sin(b),.237-.041*j,.121*cos(b)))
                points = [add(tip,mul(width,-1.)),add(tip,width),leaf]
                m.face(ink,points)
                m.face(ink,points,reverse=True)
        for mid in [.29,.48]:
            m.profile(CORD,.0,.0,[(h*mid,r*1.237),(h*mid+.054,r*1.231)],10)


def canopy(m,rng):
    """A low rain sheet, tied in three courses along a sloping crossbar."""
    for x in [-1.316,.0,1.316]:
        a = (x,1.462,-1.637)
        b = (x,2.341,1.416)
        m.branch(DARK,a,b,.068,.042,8,caps=True)
    for z in [-1.319,-.641,.14,.912]:
        y = 1.939+.286*z
        m.branch(RIND,(-1.626,y,z),(1.626,y,z),.061,.053,8,caps=True)
    for row in range(3):
        for j in range(23):
            x = -1.579+j*.143+rng.uniform(-.029,.017)
            z = -1.774+1.011*row+rng.uniform(-.086,.063)
            reach = 1.173+rng.uniform(-.051,.081)
            w = rng.uniform(.096,.139)
            slope = .283+rng.uniform(-.018,.024)
            low = 2.052+.288*z-.016*row
            ink = rng.choice(STRAW if row<1 else PALM)
            for side in [-1.,1.]:
                a = (x,low,z)
                b = (x+side*w,low-.026,z+.114)
                c = (x+side*w*.891,low+slope*reach-.037,z+reach)
                d = (x+.01,low+slope*reach,z+reach+.033)
                for reverse in (True,False):
                    m.face(ink,[a,d,c,b],shade=(.671,.976,1.079,.834),reverse=reverse)
    for x in (-1.311,.0,1.311):
        m.branch(FIBRE,(x,1.551,-1.801),(x,2.428,1.356),.035,.035,6)
    for z in (-1.01,.916):
        y = 2.062+.276*z
        m.branch(CORD,(-1.641,y,z),(1.642,y,z),.024,.024,6)


def shelter():
    rng = Random(9014)
    m = Part()
    shade = Part()
    canopy(m,rng)
    for x in [-1.329,1.329]:
        for z in [-1.11,1.11]:
            h = 2.081+.291*z
            stake(m,x,z,h,.094,[.053,h-.281,h-.147])
            m.branch(RIND,(x,.719,z),(x*.663,1.136,z),.052,.048,7,caps=True)
            contact(shade,(x,.0,z),(.376,.291),.69)
            trunk(shade,(x,0,z),(x,h,z),.143,.316)
        for y in (.346,.716,1.191):
            m.branch(RIND,(x,y,-1.349),(x,y,1.36),.066,.061,7,caps=True)
    for z in [-.921,.932]:
        m.branch(PITCH,(-1.524,.326,z),(1.498,.326,z),.108,.111,9,caps=True)
    for z in (-.836,.0,.836):
        contact(shade,(.0,1.983+.281*z,z),(2.211,1.322),.251,solid=.426)
    for j in range(3):
        for i in range(5-j):
            x = .443*(i-2+j*.5)
            y = .646+j*.372
            with m.place((0,0,.109*j)):
                timber(m,x,y,rng.uniform(2.582,3.193),.217,rng)
    for side in [-1.,1.]:
        for j in range(2):
            z = side*.721+.046*j
            loop(m,CORD,[(-1.156,.431,z),(-1.109,.813,z),(-.712,1.58,z),
                         (-.343,1.617,z),(.391,1.617,z),(.706,1.58,z),
                         (1.112,.817,z),(1.162,.426,z),(1.017,.411,z),(-1.,.412,z)],.024,5)
    contact(shade,(.0,.047,.0),(2.317,2.431),.631,solid=.511)
    for x,z in [(-1.516,-.291),(-1.66,-.181),(1.474,-.786),(1.376,-.541)]:
        fern(m,(x,-.022,z),.731,rng.uniform(.0,tau),True)
    return m,shade


def hatchet(m):
    # Wedge seated in the top of the chopping block. Bind the handle
    # on either side, and sharpen the last strip of the iron head.
    m.branch(DARK,(-.041,.744,.0),(.64,1.261,.0),.041,.062,9,caps=True)
    for t in [.086,.334,.374,.414,.454,.494]:
        p = (t,.777+.759*t,.0)
        m.branch(CORD,p,add(p,(.028,.021,0)),.061,sides=7)
    for side in [-1.,1.]:
        outer = [(-.087,.521,.027*side),(-.066,.81,.058*side),
                 (.132,.854,.046*side),(.193,.51,.023*side)]
        strip = [(-.088,.569,.014*side),(.182,.567,.014*side)]
        m.face(IRON,outer,reverse=side>0)
        m.face(('cdbe98',5),[outer[0],strip[0],strip[1],outer[3]],reverse=side>0)
    for a,b in [((-.087,.521,.027),(-.066,.81,.058)),
                ((-.066,.81,.058),(.132,.854,.046)),
                ((.132,.854,.046),(.193,.51,.023))]:
        m.face(IRON,[a,b,(b[0],b[1],-b[2]),(a[0],a[1],-a[2])])


def workshop():
    m = Part()
    shade = Part()
    rng = Random(661)
    for i in range(8):
        x,z = .464*(i//4)-.276,.499*(i%4)-.701
        sheaf(m,rng,x,.0,z,.182,rng.uniform(.817,1.471))
        contact(shade,(x,.0,z),(.427,.386),.631)
    for x in [-.524,.466]:
        for z in [-1.063,1.116]:
            stake(m,x,z,1.343,.066,[.084,.619,1.114])
            trunk(shade,(x,.0,z),(x,1.341,z),.129,.371)
        m.branch(WOOD,(x,.717,-1.296),(x,.719,1.311),.071,.061,9,caps=True)
    for z in [-1.063,1.116]:
        m.branch(WOOD,(-.741,.67,z),(.661,.669,z),.059,.057,8,caps=True)
    # Coiled vine on the outer rail, two vessels and a broad split stump.
    for i in range(6):
        loop(m,CORD,[(.517+.163*cos(a),.423+.387*sin(a),.413+i*.037)
                     for a in [j*tau/21 for j in range(21)]],.019,5)
    jar(m,(-.713,-.013,1.272),1.513,CLAY)
    jar(m,(-.89,-.013,1.631),1.091,GOURD)
    contact(shade,(-.79,.0,1.471),(.553,.587),.544)
    offcuts(m,rng,.156,1.993,1.437)
    with m.place((.166,.0,1.983),yaw=.293):
        m.profile(PITCH,.0,.0,[(-.146,.593),(.166,.43),(.476,.347),(.546,.392)],
                  19,flutes=.167,caps=True)
        endgrain(m,(.0,.546,.0),(.0,1.,.0),.328,1.773,17)
        hatchet(m)
    contact(shade,(.166,-.0,1.983),(.691,.708),.816)
    trunk(shade,(.166,.0,1.983),(.178,.531,1.982),.554,.469)
    for i in range(8):
        tuft(m,rng,(.571,-.035,-1.321+.31*i),rng.uniform(.131,.417),7)
    return m,shade


def shoes():
    """Grooves for five poles. Keep a 0.414 m slide to the chosen mark."""
    m = Part()
    shade = Part()
    for i in range(5):
        x = (i-2)*1.067
        m.box(PITCH,(x,.002,-1.311),(.441,.049,.893),bevel=.031)
        for side in [-1.,1.]:
            m.box(RIND,(x+.17*side,.064,-1.311),(.096,.193,.841),bevel=.038)
            m.box(FIBRE,(x+.17*side,.164,-1.108),(.084,.012,.046),bevel=.006)
        for z in [-1.713,-.908]:
            m.box(WOOD,(x,.073,z),(.262,.126,.079),bevel=.011)
        contact(shade,(x,.0,-1.319),(.514,.822),.553)
    # Inner X trestles are 0.941 from each end of the 0.811-scale rack.
    # Add risers and a hollow between the cheeks for the 82 mm bearer.
    for side in [-1.,1.]:
        x = side*(2.043-.941*.811)
        m.box(DARK,(x,.447,-1.74),(.196,.314,.148),bevel=.026)
        m.box(FIBRE,(x,.579,-1.72),(.249,.053,.277),bevel=.023)
        for sign in [-1.,1.]:
            m.box(RIND,(x,.629,-1.718+.107*sign),(.211,.132,.059),bevel=.021)
            plane = x+.079*sign
            loop(m,CORD,[(plane,.413,-1.819),(plane,.394,-1.661),
                         (plane,.573,-1.563),(plane,.691,-1.589),
                         (plane,.764,-1.696),(plane,.752,-1.782),
                         (plane,.676,-1.86),(plane,.549,-1.849)],.017,6)
        contact(shade,(x,.0,-1.761),(.366,.733),.427)
        contact(shade,(side*(2.043+.941*.811),.0,-1.761),(.346,.726),.431)
    contact(shade,(0.,.671,-1.718),(2.713,.186),.316,solid=.881)
    return m,shade


def parts():
    roof,base = shelter()
    shed,floor = workshop()
    rack,casts = shoes()
    return {'RafterStore':roof,'RafterShade':base,'ThatchRack':shed,'ThatchShade':floor,
            'BeamGuides':rack,'GuideShade':casts}
