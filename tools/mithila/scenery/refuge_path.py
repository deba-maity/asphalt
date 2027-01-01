"""Rock or stream. Geometry of the two marked paths up to the dry cave.

Local -Z is distance along each walk. Bends match guarded_path.gd. The
reeds open around a shallow ford. Its dry crowns follow the actual lift
used for both actors, including the two corners and the ends of the pass.
"""
from math import atan2, cos, pi, sin, tau
from random import Random
from mesh import Part, add, mul, tint
from coast import cluster
from contact import contact
from rivers import FIBRE, ROPE, OAK, WOOD, RED, binding, creel, stone, rush, tuft
from woodland import SLATE, GREY, ledge, ginger, fern

FORD = [(1.254,6.86),(1.98,9.095),(.173,11.201),(-2.292,14.203),(-1.816,16.354)]
HEIGHT = .087
CLAY = ('906b46',0)
IRON = ('55463b',14)
MUD = ('75543b',7)
TURMERIC = ('f7bd65',0)


def track(m, position, angle, side, paint):
    """A short heel and forefoot with a raised rim in the drying mud."""
    with m.place(position, angle):
        sole = [(.025,.15),(.061,.094),(.044,.036),(.074,-.077),(.047,-.121),
                (-.011,-.147),(-.076,-.076),(-.041,.007),(-.047,.084),(-.026,.124)]
        inner = [(x*side,.0,z) for x,z in sole]
        rim = [(x*1.23*side,.006,z*1.11) for x,z in sole]
        for i in range(len(inner)):
            m.face(paint,[(0,.0,0),inner[i-1],inner[i]],reverse=side<0)
            m.face(paint,[inner[i-1],rim[i-1],rim[i],inner[i]],
                   shade=(.821,1.197,1.121,.749),reverse=side<0)


def tracks(m, first, last, dye, count):
    x1,z1 = first
    x2,z2 = last
    a = atan2(x1-x2,z2-z1)
    # A strip of churned earth breaks into grass at its outer edges.
    # Low banks merge back into the existing forest floor.
    rng = Random(count*245)
    last_row = []
    for i in range(2*count+1):
        t = i/(2*count)
        x = x1+(x2-x1)*t+.046*sin(11*t)
        z = z1+(z2-z1)*t+.061*cos(16*t)
        width = .667+.098*cos(i*1.344)+.087*sin(2.257*i)
        row = [(x+width*u,height,-z+.088*sin(u*4.121+i*.969)) for u,height in
               [(-1.52,-.017),(-1.,.009),(-.493,.001),(.517,.002),(1.,.016),(1.48,-.026)]]
        if last_row:
            for j in range(5):
                base = ('927a52',7) if j in (1,2,3) else ('6e693d',0)
                dye_mix = tint(base,.971+.153*sin(i*.683+j*.317))
                m.face(dye_mix,[last_row[j],last_row[j+1],row[j+1],row[j]],
                       shade=(.898,.964,.978,.866))
        if i%2:
            side = 1 if i%4==1 else -1
            tuft(m,rng,(x+side*width,.0,-z),rng.uniform(.106,.237),5)
            if i%3:
                stone(m,rng,(x-side*width,-.014,-z),(.117,.083,.079),6)
        last_row = row
    for i in range(count):
        side = 1 if i%2 else -1
        t = (i+.36)/count
        x = x1+(x2-x1)*t+.096*side+.047*sin(1.489*i)
        z = z1+(z2-z1)*t+.008*sin(i*3.77)
        track(m,(x,.009,-z),a-side*.081,side,dye)


def post(m, x, z):
    # Venu's lower loop is at the same 1.213 m as the moving handline.
    y = 1.213
    r = .079
    m.branch(OAK,(x,-.141,z),(x,y+.173,z),1.137*r,r,8,caps=True)
    m.branch(WOOD,(x,y+.173,z),(x,y+.226,z),r,.62*r,8,caps=True)
    m.profile(RED,x,z,[(y-.239,1.191*r),(y-.103,1.191*r)],8)
    binding(m,x,z,y-.096,1.116*r,6)
    for side in [-1,1]:
        p = (x+r*.619*side,y-.075,z+r)
        q = add(p,(.043*side,-.096,.053))
        end = add(q,(.053,-.211+.081*side,.026))
        m.branch(TURMERIC,p,q,.027,.031,5)
        m.branch(FIBRE,q,end,.029,.019,5)
        m.branch(RED,end,add(end,(.017*side,-.117,.041)),.046,.019,5,caps=True)
    for j in range(6):
        a = j*tau/6
        m.branch(ROPE,(x,.211,z),(x+.163*sin(a),-.028,z+.183*cos(a)),.034,.052,4)


def turn(rocky):
    """Each cover stands to the right of the marked waiting position.
    West of its backing is the walking lane. East is the column of troops.
    """
    m,shadow = Part(),Part()
    rng = Random(41 if rocky else 68)
    if not rocky:
        creel(m,(.326,.0,.123),.831)
        contact(shadow,(.314,.0,.091),(.569,.51),.59)
    for j in range(5):
        x = 1.621+.277*cos(j*1.717)
        z = (j-2)*.731
        if rocky:
            h = 1.612+.394*sin(j*1.472)+.521*sin(j*pi/4)
            ledge(m,rng,(x,-.196,z),(.771,h,.718),SLATE if j%2 else GREY,8,False,-.106)
        else:
            rush(m,(x-.462,.0,z),1.076+.318*cos(j*1.17),j*.727,False)
            rush(m,(x+.216,.0,z+.231),1.219+.374*sin(j*1.13),1.317*j,True)
        contact(shadow,(x,0,z),(1.34,1.361),.621 if rocky else .438,solid=.356)
        tuft(m,rng,(x-.785,-.024,z+.15),.29+.111*cos(j*2.41),6)
        if j%2==0:
            p = (x-.739,-.019,z-.289)
            if rocky:ginger(m,p,.794,j*2.3,True)
            else:stone(m,rng,p,(.39,.37,.428),7)
    return m,shadow


def fan():
    """One cut bough. Only the blades flex and the grip stays at the origin."""
    m = Part()
    m.branch(WOOD,(-.461,.0,.0),(.461,.0,.0),.044,.031,7,caps=True)
    for j in range(11):
        a = -1.181+.238*j
        foot = (a*.318,.0,.0)
        tip = (a*.916,.783+.253*sin(j*2.31),.057+.099*cos(j*2.1))
        bend = add(mul(add(foot,tip),.5),(.041,.077,-.037))
        m.branch(OAK,foot,bend,.026,.017,5)
        m.branch(ROPE,bend,tip,.017,.009,5)
        for i in range(4):
            p = add(mul(bend,1-i*.333),mul(tip,i*.333))
            cluster(m,p,(-1 if (i+j)%2 else 1)*1.377,.421+.076*cos(2.43*j+i),
                    ('6c8839' if i%2 else '8ca63c',8))
    return m


def rockpath():
    m,shadow = Part(),Part()
    rng = Random(6717)
    tracks(m,(.0,.0),(-1.94,7.14),('c99553',0),15)
    tracks(m,(1.167,14.982),(-1.374,23.61),CLAY,17)
    # The shelf recedes from both the long rope and the short route.
    # Both have exactly the same three waiting places.
    for i in range(9):
        t = i/8
        x = 1.141+2.297*t+.267*cos(1.91*i)
        y = 8.234+5.971*t
        h = 1.513+.972*sin(pi*t)+.396*sin(3.516*i)
        ledge(m,rng,(x,-.154,-y),(.986,h,.841),GREY if i%3 else IRON,8,False,.17)
        ledge(m,rng,(x-.704,-.11,-y+.391),(.513,h*.331,.517),SLATE,7,True)
        if i%2==0:
            point = (x-.886,.0,-y-.161)
            ginger(m,point,.841,i*.744,i%3==0)
            contact(shadow,(x-.317,.0,-y),(1.863,2.096),.718,solid=.411)
    # Jagged left lip stays low under the travelling camera.
    for i in range(15):
        d = 1.631+1.471*i
        x = -4.962+.396*sin(i*.731)
        ledge(m,rng,(x,-.156,-d),(.868,.721+.47*cos(1.796*i),1.117+.416*sin(i*3.916)),SLATE,7,True)
        tuft(m,rng,(x+.56,-.04,-d+.316),rng.uniform(.364,.624),6)
        contact(shadow,(x,0,-d),(1.08,1.733),.493)
        if i%3==0:
            fern(m,(x+.637,.0,-d),.973,.893*i,True)
    return m,shadow


def lane(d):
    for a,b in zip(FORD,FORD[1:]):
        if d<=b[1]:
            t = max(.0,(d-a[1])/(b[1]-a[1]))
            return a[0]+(b[0]-a[0])*t
    return FORD[-1][0]


def lift(dx):
    q = max(0.,min(1.,(abs(dx)-.61)/.47))
    return HEIGHT*(1.-q*q*(3-2*q))


def ford(m, paint):
    # Tapered stone blocks span the same width through every change of
    # direction. They share a dark lip, with no open seam at the bends.
    rng = Random(831)
    ds = [6.535]
    for a,b,n in zip(FORD,FORD[1:],[4,4,5,4]):
        ds.extend(a[1]+(b[1]-a[1])*i/n for i in range(n))
    ds.extend([16.354,16.941])
    columns = [-1.081,-.971,-.859,-.761,-.612,-.379,.011,.358,.611,.749,.884,.996,1.081]
    def edge(i,boundary,off):
        if boundary in (0,len(ds)-1):return ds[boundary]
        return (ds[boundary]+.094*sin(i*.871+boundary*1.671)+.027*cos(5.291*i-boundary)
                +.032*off*sin(boundary*3.1))
    for idx,(lo,hi) in enumerate(zip(ds,ds[1:])):
        dye = tint((rng.choice(['d0bf9f','a7a4a1','b7a896','9f9f96']),7),rng.uniform(.947,1.147))
        last = []
        for j,(t,h,brightness) in enumerate([(0.,-.013,.313),(.046,-.008,.791),
                                              (.141,.0,.985),(.743,.0,1.),(.941,-.007,.854),(1.,-.013,.321)]):
            ring = []
            for i,off in enumerate(columns):
                zz = edge(i,idx,off)*(1.-t)+edge(i,idx+1,off)*t
                shift = max(0.,(abs(off)-.611)/.47)
                xx = off+.076*sin(i*.692+idx*2.133+j*.364)*shift*sin(pi*t)
                yy = lift(xx)+h+.018*sin(idx*1.79+i*2.23)*shift
                ring.append((lane(zz)+xx,yy,-zz))
            if last:
                for k in range(len(columns)-1):
                    a,b,c,d = last[k],last[k+1],ring[k+1],ring[k]
                    left = .956+.113*sin(1.673*k+idx*2.617)
                    right = .956+.113*sin(1.673*(k+1)+idx*2.617)
                    m.face(dye,[a,b,c,d],[(u[0]*.51,-u[2]*.51) for u in [a,b,c,d]],
                           shade=(old*left,old*right,brightness*right,brightness*left))
            last,old = ring,brightness
        if not 0<idx<len(ds)-2:continue
        d = lo*.511+hi*.489
        side = 1 if idx%2 else -1
        a = atan2(lane(lo)-lane(hi),hi-lo)
        track(paint,(lane(d)+.177*side,.093,-d),a-.071*side,side,TURMERIC)


def banks(m, water, shadow):
    rng = Random(214)
    # The channel drains into a shallow marsh before the marching lane.
    # UV.y measures across the water, irrespective of projected width.
    last = []
    rim = [[],[]]
    for i in range(63):
        t = i/62
        x = -6.56+12.06*t
        q = min(1.,min(t/.23,(1.-t)/.157))
        half = (.13+(5.361+.191*cos(x*1.794)+.174*sin(x*2.51))*q*q*(3-2*q))
        middle = 11.634+.437*cos(x*1.096)+.19*sin(x*2.39)
        row = [(x,.012+.003*sin(x*3.09+j*1.792),-middle+half*(1-j/6)) for j in range(13)]
        if last:
            for j in range(12):
                water.face(('b8d6c1',0),[last[j],row[j],row[j+1],last[j+1]],
                           [(t-1/62,j/12),(t,j/12),(t,(j+1)/12),(t-1/62,(j+1)/12)])
        last = row
        for k,side in enumerate((-1,1)):
            z = -middle+half*side
            dist = abs(x-lane(-z))
            h = min(1.,dist/2.)*(.043+.019*sin(1.51*x+side))
            width = .382+.117*cos(x*1.346)
            points = [(x,-.017,z-.269*side),(x,h,z-.161*side),
                      (x,h*1.094,z+.015*side),(x,-.027,z+width*side)]
            if rim[k]:
                for j in range(3):
                    m.face(MUD if j<2 else CLAY,[rim[k][j],rim[k][j+1],points[j+1],points[j]],
                           reverse=side<0,shade=(.617,.913,.921,.781))
            rim[k] = points
            if dist>1.17 and i%3==0:
                tuft(m,rng,(x,-.018,z),rng.uniform(.251,.473),6)
            if dist>1.38 and i%7==0:
                stone(m,rng,(x,-.046,z),(.321,.191,.251),7)
    for i in range(19):
        d = 6.836+i*.514
        for side in [-1,1]:
            x = lane(d)+side*(1.314+.327*cos(i*1.731))
            if i%3==1:
                rush(m,(x,.013,-d),.495+.181*sin(i*3.177),i*.971,True)
            else:
                tuft(m,rng,(x,.006,-d),rng.uniform(.176,.523),7)
            if i%2==0:
                stone(m,rng,(x+side*.486,-.051,-d+.079),(.267,.182,.221),6)
            if i%3==0:
                x = side*(4.519+.343*sin(i*1.317))
                rush(m,(x,.0,-d),1.311+.36*cos(i*.796),i*1.236,True)
                contact(shadow,(x,.0,-d),(1.311,1.472),.533)
    tracks(m,(0.,.0),(1.081,5.727),('563521',0),12)
    tracks(m,(-1.653,17.491),(.679,24.552),('54301d',0),14)


def parts():
    dry,trace = rockpath()
    rock,foot = turn(True)
    cane,bed = turn(False)
    marker = Part()
    post(marker,0.,0.)
    channel,surface,shadow,print_marks = Part(),Part(),Part(),Part()
    banks(channel,surface,shadow)
    ford(channel,print_marks)
    return {"RidgeCover":rock,"RidgeCoverShade":foot,
            "RushCover":cane,"RushCoverShade":bed,
            "RidgeWalk":dry,"RidgeWalkShade":trace,
            "QuietFord":channel,"QuietFordShade":shadow,
            "QuietWater":surface,"QuietSteps":print_marks,
            "BendLine":marker,"CutBough":fan()}
