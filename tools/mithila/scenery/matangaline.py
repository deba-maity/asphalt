"""The two runs to Matanga's boundary and Lakshmana's flowering creeper.

Local origin is the first duel. Left and right lanes remain flat at
x=-2.418 and x=2.497. Six pale boundary stakes follow the old route.
"""
from math import cos, sin, tau, hypot
from random import Random
from mesh import Part, add, mul, tint
from contact import contact, trunk
from coast import spur, cluster
from pampa import SLATE, MOSS, WARM, DARK
from rivers import stone, tuft
from streambed import spray
from woodland import fern

CORD = ('c8a35d',3)
BARK = ('62452b',3)
COPPER = ('b26634',4)
OCHRE = ('ad391d',5)
LIMESTONE = ('e9c47f',0)
SAND = ('b38a5d',14)
HERB = ('6a9142',8)


def cover(m,shade,rng):
    """Asymmetric shields of folded rock. A high central shoulder
    breaks into level shards below the last leap."""
    def at(z,t,off):
        ridge = .114*cos(5.02*z)-.084*sin(7.117*z)
        low = min(1.,max(.0,(z+.986)*1.473),max(.0,(3.79-z)*1.053))
        w = .674+.287*low+.094*cos(4.123*z)+.094*sin(2.943*z)
        x = w*t+.129*sin(z*3.518)+.043*cos(11.237*z)
        y = off*(.219+low*(.959+ridge-.074*cos(z*2.117)))-.123
        y += .143*t*cos(z*4.113)-.107*sin(z*3.861+3.5*t)*low
        return x,y,z

    columns = [(-1.02,-.22,.44,DARK),(-1.01,.16,.67,SLATE),
               (-.89,.321,.91,WARM),(-.96,.392,.783,SLATE),
               (-.87,.787,1.,WARM),(-.714,.836,.79,DARK),(-.63,1.012,.889,MOSS),
               (-.38,1.091,1.,WARM),(.133,1.061,.964,WARM),(.261,.94,.782,SLATE),
               (.356,1.039,.87,MOSS),(.716,.913,1.,WARM),(.872,.802,.841,SLATE),
               (.783,.646,.647,DARK),(.941,.618,.94,WARM),(1.,.183,.684,SLATE),
               (.983,-.17,.501,DARK)]
    prev = []
    for i in range(1,24):
        z = -.973+4.638*i/24
        row = []
        for j,(r,h,light,col) in enumerate(columns):
            tip = min(1.,i*.737,(24-i)*.779)
            mottle = .018*cos(i*1.717+j*2.346)
            p = at(z+.077*cos(5.674*r+z),r*tip+mottle,h*tip+mottle)
            row.append(p)
        if prev:
            for j in range(1,len(row)):
                shade_a = columns[j-1][2]
                shade_b = columns[j][2]
                col = tint(columns[j][3],.929+.078*sin(1.317*i+1.114*j))
                m.face(col,[prev[j-1],row[j-1],row[j],prev[j]],
                       shade=(shade_a,shade_a,shade_b,shade_b))
        if i in [1,23]:
            for j in range(1,len(row)):
                centre = at(z-.169 if i==1 else z+.176,0.,-.111)
                m.face(columns[j][3],[centre,row[j-1],row[j]],reverse=i!=1)
        prev = row
    for j in range(15):
        x = (-1. if j%2 else 1.)*(.854+.137*sin(2.81*j))
        z = -.576+.286*j
        h = .557+.283*sin(4.21*j)
        spur(m,rng,(x,-.154,z),(.303,.39),h,SLATE if j%3 else WARM,top=MOSS,count=6)
        tuft(m,rng,(x*1.063,.0,z),.227+.107*cos(j),6)
        if j%3==2:fern(m,(x*.979,.034,z),rng.uniform(.283,.46),j*2.173,True)
    for j in range(6):
        z = .184+j*.51
        x = .419*sin(j*1.851)
        h = .714+.281*sin(j*2.194)
        p = (x,.391,z)
        spur(m,rng,p,(.567,.537),h,SLATE if j%2 else WARM,top=SLATE,count=7)
        if j in (1,2,4):
            fern(m,(x,.437+h*.731,z),.736,j*2.416,True)
            for k in range(4):
                cluster(m,(x,.376+h*.791,z),k*1.57+.934*j,.51,HERB)
    contact(shade,(0.,.0,1.268),(1.652,2.817),.834,solid=.682,count=16)
    contact(shade,(0.,.983,1.461),(1.229,2.528),.489,solid=.527,count=14)


# Manually paired inside and outside banks make the two sharp turns
# without inverting a strip. Knot 5 marks the start of the exposed leap.
BEND = [
    ((9.481,-3.74),(10.283,-1.723)),((7.742,-2.974),(8.417,-1.107)),
    ((6.179,-2.411),(7.021,-.747)),((4.806,-2.179),(5.304,-.261)),
    ((3.112,-1.364),(4.011,.149)),((2.424,-.962),(3.647,.471)),
    ((1.827,-.315),(3.474,.797)),((1.677,.331),(3.429,1.114)),
    ((1.776,1.441),(3.371,1.621)),((1.702,2.563),(3.22,2.318)),
    ((1.796,3.424),(3.279,2.896)),((2.211,3.914),(3.623,3.286)),
    ((3.177,4.317),(4.283,3.361)),((4.523,4.611),(4.757,3.447)),
    ((5.817,4.749),(6.221,3.381)),((6.991,5.197),(7.117,3.697)),
    ((8.142,5.441),(8.831,3.791)),((10.447,6.123),(11.032,4.764))]


def banks():
    """Interpolated x/z edge pairs. The U coordinate follows distance,
    so the stream flows in one direction around both bends."""
    def interp(i,t,p):
        a,b,c,d = [BEND[min(len(BEND)-1,max(0,i+k))][p] for k in (-1,0,1,2)]
        return [v+.5*t*(w-u+t*(2*u-5*v+4*w-r+t*(3*(v-w)-u+r)))
                for u,v,w,r in zip(a,b,c,d)]
    distance = 0.
    for j in range((len(BEND)-1)*6+1):
        i,t = divmod(j,6)
        ends = []
        for side in [0,1]:
            x,z = interp(i,t/6,side)
            ends.append((x+.061*sin(.741*j+side*1.343),z+.039*sin(.854*j+side*2.691)))
        centre = tuple(.5*(a+b) for a,b in zip(*ends))
        if j:distance+=hypot(centre[0]-old[0],centre[1]-old[1])
        old = centre
        yield j,distance,ends


def channel(m,earth,water,shade,rng):
    floor = (1.,1.,1.,.5)
    prev = []
    for j,distance,edges in banks():
        a,b = edges
        course = []
        for s in [.0,.061,.183,.398,.606,.831,.942,1.]:
            x,z = [u+(v-u)*s for u,v in zip(a,b)]
            y = .026+.0032*sin(2.51*distance+3.94*s)+.0017*cos(.741*j-9.131*s)
            course.append(((x,y,z),(distance,s)))
        if prev:
            for k in range(1,len(course)):
                strip = (prev[k-1],course[k-1],course[k],prev[k])
                water.face((.0,.0,.0,1.),[p for p,t in strip],[t for p,t in strip])
        prev = course
        terrain = []
        for side,(x,z) in enumerate(edges):
            q,v = edges[1-side]
            dx,dz = x-q,z-v
            width = hypot(dx,dz)
            dx,dz = dx/width,dz/width
            edge = max(.0,min(1.,(x-3.832)*1.951))
            height = .061+.287*edge
            cut = .581+.34*edge+.116*sin(1.37*j)
            if side==1 and 18<j<85:
                cut*=1.-.623*min(1.,(j-18)*.071,(85-j)*.087)
            bank = []
            for r,h,k in [(-.034,.016,.379),(.034,.056,.529),(.144,height,.671),
                          (.411,height*.67,.796),(.664,.024,.91),(1.,-.064,1.)]:
                bank.append(((x+dx*cut*r,h,z+dz*cut*r),k))
            terrain.append(bank)
            if j:
                for k in range(1,len(bank)):
                    sample = (last[side][k-1],bank[k-1],bank[k],last[side][k])
                    earth.face(floor,[p for p,c in sample],shade=[c for p,c in sample],reverse=side==0)
            if j%5==1 or x>4.52:
                size = (.239+.148*cos(2.12*j)) if x>4.52 else rng.uniform(.057,.129)
                stone(m,rng,(x,.011,z),(size*1.187,size*.52,size*.927),6)
            if x>4.331 and j%3==2:
                tuft(m,rng,(x+dx*.231,.043,z+dz*.231),rng.uniform(.343,.942),8)
            if j%3==0:
                contact(shade,(x,.0,z),(.477,.532),.343,count=7,solid=.271)
        last = terrain
    for i in range(10):
        x = 9.853+1.421*cos(i*1.38)
        z = (-2.943 if i%2 else 5.722)+.825*sin(i*4.531)
        spur(m,rng,(x,-.163,z),(1.67,1.124),1.981+.857*cos(i),WARM,count=7,top=MOSS)


def boundary(m,shade,rng):
    """Low mossed thresholds and saffron markers. The actual goal is
    behind the boundary at z=6.614, never beneath a roof or a wall."""
    for i in range(11):
        x = i*.771-3.848
        z = 5.211+.067*cos(i*2.413)
        h = .027+.011*sin(i)
        with m.place((x,-.069,z),.126*cos(i*1.47)):
            spur(m,rng,(.0,.0,.0),(.408,.356),h+.074,SAND,count=7,top=MOSS,flat=True)
            if i%2==0:
                m.profile(LIMESTONE,0.,0.,[(.091,.119),(.171,.103),(.286,.068),(.389,.059)],7,caps=True)
                m.profile(OCHRE,0.,0.,[(.204,.101),(.271,.087)],7)
                m.profile(COPPER,0.,0.,[(.286,.076),(.309,.076)],7)
                m.branch(CORD,(.0,.224,.041),(.163,.083,.126),.014,.026,5)
        contact(shade,(x,.0,z),(.821,.55),.491,solid=.24)
        if i in (0,10):tuft(m,rng,(x,.0,z-.114),.411,8)
    for side in [-1,1]:
        x = 4.729*side
        z = 5.271
        with m.place((x,0.,z)):
            # Outward-running sacred cords make the line readable in
            # profile. Both central exits stay completely open.
            for j in range(4):
                p = (j*1.237*side,.0,.139*sin(j*1.773))
                y = 1.493 if j==0 else .877+.126*cos(2.413*j)
                m.branch(BARK,add(p,(0.,-.13,0.)),add(p,(0.,y,0.)),.078,.047,7)
                m.profile(OCHRE,p[0],p[2],[(y-.266,.081),(y-.057,.069)],7)
                m.profile(LIMESTONE,p[0],p[2],[(y-.109,.074),(y+.023,.081),(y+.137,.023)],7,caps=True)
                if j:
                    for h in [-.164,-.459]:
                        a = add(last,(0.,h,0.))
                        for k in range(1,5):
                            t = k*.25
                            b = add(add(mul(last,1.-t),mul(add(p,(.0,y,.0)),t)),(.0,h-.56*t*(1.-t),.0))
                            m.branch(CORD,a,b,.023,.021,5)
                            if k<4:
                                tip = add(b,(.159*side,-.213,.058))
                                m.face(OCHRE,[b,add(b,(-.111*side,.023,.012)),tip])
                                m.face(('e2aa52',8),[b,tip,add(b,(.049*side,-.039,.011))])
                            a = b
                last = add(p,(.0,y,.0))
                foot = m.transform(p)
                contact(shade,foot,(.449,.427),.56,solid=.24)
                trunk(shade,foot,add(foot,(0.,y,0.)),.097,.473)
                tuft(m,rng,p,.344+.167*sin(j*2.356),9)
            for j in range(8):
                x = .36*side*j
                z = .55+.197*cos(j)
                spur(m,rng,(x,-.17,z),(.457,.443),.446+.193*cos(j*2.171),SLATE,count=6,top=MOSS)
                tuft(m,rng,(x,.0,z+.226),.481+.176*sin(2.117*j),7)


def bell(m,centre,yaw,k):
    """A pendant calyx, five curling petals and a long stigma."""
    with m.place(centre,yaw,k):
        for side in [-1,1]:
            m.face(HERB,[(0.,.0,0.),(.733*side,.281,.194),(1.367*side,.036,.317),
                         (.697*side,-.316,.187)],shade=(.512,.897,1.181,.629),reverse=side<0)
        for i in range(5):
            with m.place(yaw=tau*i/5):
                a = (-.391,-.47,.489)
                b = (.39,-.47,.489)
                tip = (.063,-.739,1.)
                for side in [False,True]:
                    m.face(('fff3ce',8),[(.0,.0,.0),a,tip,b],shade=(.617,.91,1.241,1.),reverse=side)
        m.branch(('ffaa2f',8),(.0,-.21,.0),(.037,-1.11,.171),.216,.091,5,caps=True)


def creeper():
    """A flowering climber behind the tying of the garland. Both white
    and saffron petals are drawn from the colours of its two knots."""
    m,leaves,shade = Part(),Part(),Part()
    rng = Random(11871)
    for j in range(7):
        x,z = j*1.134-3.431,.184*sin(j*2.77)
        h = 1.136+.563*cos(j*2.411)
        spur(m,rng,(x,-.24,z),(.93,.86),h,WARM,count=8,top=MOSS)
        fern(m,(x,.0,z+.787),.99+.31*cos(j),j*2.361,True)
        tuft(m,rng,(x,.0,z+.729),rng.uniform(.26,.67),9)
        contact(shade,(x,.0,z),(1.527,1.341),.724,solid=.47)
    for side in [-1.,1.]:
        a = (side*2.54,-.11,-.31)
        trunk(shade,a,(side*2.639,3.25,.0),.243,.541)
        for j in range(9):
            b = (side*(2.71+.173*sin(j*1.836)-.054*j*j),.72+3.17*sin(j*.219),.22*cos(j*1.726))
            m.branch(BARK,a,b,.266-.022*j,.217-.019*j,7)
            a = b
            for k in range(3):
                yaw = 2.177*k+1.941*j
                c = add(b,(.699*sin(yaw),.411+.257*cos(k),.646*cos(yaw)))
                m.branch(BARK,b,c,.093,.032,5)
                for n in range(4):
                    spray(leaves,c,n*1.582+yaw,.851,.63,.22+.479*cos(j*2.731+n),rng.randrange(3),rng.uniform(.577,.97))
                if k==1:continue
                tip = add(c,(.087,-rng.uniform(.447,1.697),.244))
                point = c
                for n in range(5):
                    t = (n+1)*.2
                    q = add(add(mul(c,1.-t),mul(tip,t)),(.073*sin(n*2.647),.0,.073*cos(n*1.667)))
                    m.branch(HERB,point,q,.016,.011,3)
                    point = q
                    if n%2==1:continue
                    bell(m,q,1.441*n+1.731*j,.107+.031*cos(n*2.361))
        contact(shade,(side*1.916,2.85,.083),(3.672,2.048),.527,solid=.37,count=14)
    return dict(MarkVine=m,MarkVineLeaves=leaves,MarkVineShade=shade)


def parts():
    m,earth,water,shade = Part(),Part(),Part(),Part()
    rng = Random(7335)
    cover(m,shade,rng)
    channel(m,earth,water,shade,rng)
    boundary(m,shade,rng)
    return dict(SanctuaryRidge=m, MatangaClay=earth, MatangaBend=water, MatangaShade=shade,
                **creeper())
