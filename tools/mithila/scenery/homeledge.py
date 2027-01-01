"""The search party's windward watch on Mahendra.

Two low islands of sand frame the landing hollow. The broken signal
pennon, a rolled reed mat and the cold hearth belong to the same party
that has been scanning the southern water through the crossing.
"""
from math import cos, pi, sin, tau
from random import Random

from coast import cluster
from contact import contact, trunk
from mesh import Part, add, mul, sub, tint, unit
from rivers import binding, creel, stone, tuft
from woodland import fern

BAMBOO = ("a87441",3)
WAX = ("dcb272",3)
CORD = ("bd8e52",0)
BLACK = ("3e302a",3)
TEAL = ("187469",6)
SCARLET = ("b83422",6)
GOLD = ("eea33e",4)
CLOTH = ("e9d399",6)
LEAF = ("6c8d46",8)


def lash(m,a,b,turns,radius):
    u = unit(sub(b,a))
    side = unit((u[1],-u[0],.0))
    across = (u[2]*side[1],-u[2]*side[0],u[1]*side[0]-u[0]*side[1])
    last = None
    for i in range(8*turns+1):
        t = i/(8*turns)
        angle = t*tau*turns
        centre = add(a,mul(sub(b,a),t))
        p = add(centre,add(mul(side,radius*cos(angle)),mul(across,radius*sin(angle))))
        if last:
            m.branch(CORD if i%4 else WAX,last,p,.014,.015,4)
        last = p


def guy(m,a,b):
    last = a
    for j in range(1,12):
        t = j/11
        p = add(add(a,mul(sub(b,a),t)),(.0,-.081*sin(pi*t),.061*sin(pi*t)))
        m.branch(CORD,last,p,.013,.012,5)
        last = p


def pennon():
    """A double-ended silk streamer. The local U starts at the mast seam,
    with a short forked tail held free of both eyes and the landing mark.
    """
    m = Part()
    for h,r,w,dye,dip in [(3.306,.833,2.491,TEAL,.917),(2.244,.294,1.577,SCARLET,.621)]:
        def point(u,v):
            fork = (1.-abs(v*2.-1.))*.196 if r>.451 else .117*v
            length = w*u*(1.-fork*u)
            drop = dip*(.417*u*u+.291*sin(pi*u))+.051*v*u
            return (-.061-length,h-drop-r*v*(1.-.26*u),.096*sin(u*5.311+v*.716)*u)
        edges = [.0,.029,.079,.116,.244,.381,.5,.606,.729,.867,.919,.972,1.]
        for j in range(21):
            u,t = j/21,(j+1)/21
            for i in range(len(edges)-1):
                lo,hi = edges[i:i+2]
                uv = [(t,lo),(t,hi),(u,hi),(u,lo)]
                silk = dye
                if i in (0,2,9,11) or j==20:
                    silk = CLOTH
                elif i in (1,10) or j in (0,1,8):
                    silk = GOLD
                m.face(silk,[point(*k) for k in uv],uv=uv)
    return m


def standard():
    m,shade = Part(),Part()
    rng = Random(1791)
    post = (.0,3.42,.0)
    m.branch(BAMBOO,(.0,-.114,.0),post,.093,.061,12,caps=True)
    m.profile(GOLD,.0,.0,[(3.361,.087),(3.413,.128),(3.482,.076),(3.511,.121),
                         (3.623,.078),(3.711,.011)],10,caps=True)
    for h in [.47,1.847,2.143,2.488,3.26]:
        r = .096-.007*h
        lash(m,(.0,h-.057,.0),(.0,h+.047,.0),3,r)
    for i in range(6):
        angle = i*tau/6
        p = (.247*sin(angle),-.013,.251*cos(angle))
        stone(m,rng,p,(.241,.23+.066*cos(angle),.17),8)
    for x,z in [(-1.586,.236),(-.561,-1.361),(.946,-1.039)]:
        a,b = (.0,2.376,.0),(x,.267,z)
        c = (x*.914,-.071,z*.919)
        m.branch(BAMBOO,c,b,.047,.041,6,caps=True)
        m.branch(GOLD,b,add(b,(.0,.038,.0)),.048,.047,6,caps=True)
        guy(m,a,b)
        contact(shade,c,(.278,.274),.46)
    contact(shade,(.0,.0,.0),(.711,.736),.784,solid=.417)
    trunk(shade,(.0,.0,.0),post,.164,.513)
    contact(shade,(-1.1,2.514,.0),(1.311,.497),.291)
    return {"WindStandard":m,"WindStandardShade":shade,"SearchPennon":pennon()}


def urn(m,x,z,size):
    with m.place((x,-.014,z),scale=size):
        m.profile(("965031",0),0.,0.,[(.0,.171),(.106,.251),(.246,.293),
                  (.437,.317),(.539,.291),(.61,.197),(.662,.147),(.732,.143),(.753,.186),
                  (.781,.178),(.776,.126),(.647,.112),(.523,.174)],16)
        m.profile(("432e24",0),0.,0.,[(.542,.168),(.553,.167)],12,caps=True)
        for y,radius,paint in [(.394,.321,CLOTH),(.427,.323,TEAL),(.463,.319,CLOTH)]:
            m.profile(paint,.0,.0,[(y-.011,radius),(y+.012,radius)],16)
        binding(m,.0,.0,.682,.149,2)


def mat(m,x,z,turn):
    """Split reeds still held in a roll by a pair of ties."""
    with m.place((x,.168,z),turn):
        for i in range(23):
            a = i*tau/23
            h,d = .149*cos(a),.157*sin(a)
            m.branch(WAX if i%3 else BAMBOO,(-.661,h,d),(.674,h,d),.024,.024,5,caps=True)
        for u in (-.361,.394):
            lash(m,(u-.031,.0,.0),(u+.031,.0,.0),2,.181)
        for i in range(13):
            j = i-6
            p = (j*.101,-.134,.113)
            q = (j*.101+.063,-.144,.932+.084*sin(j*2.61))
            m.branch(WAX if i%3 else CORD,p,q,.047,.049,7,caps=True)
        for d in (.241,.769):
            m.branch(CORD,(-.631,-.099,d),(.712,-.11,d),.013,.013,5)


def coals():
    m,shade = Part(),Part()
    rng = Random(97761)
    ash = ("908278",0)
    m.profile(ash,0.,0.,[(-.041,.731),(.037,.661),(.093,.387)],18,caps=True)
    for i in range(13):
        a = tau*i/13
        x,z = .646*cos(a),.636*sin(a)
        stone(m,rng,(x,.052,z),(.223,.213+.096*cos(1.231*i),.264),9)
        contact(shade,(x,.0,z),(.381,.413),.52)
    for j in range(16):
        angle = 2.39*j
        low = (.521*cos(angle),.103,.512*sin(angle))
        high = (.217*cos(angle+2.61),.244+.061*sin(1.413*j),.21*sin(angle+2.61))
        m.branch(tint(BLACK,1.041+.393*cos(j*.721)),low,high,.061,.033,6,caps=True)
        if j%3!=0:
            a,b = add(low,(.0,.048,.0)),add(high,(.0,.026,.0))
            m.branch(tint(ash,.616+.213*sin(j)),a,b,.021,.012,5)
    contact(shade,(.0,.0,.0),(1.11,1.041),.451,solid=.714)
    # The watcher's provisions sit on the windward side of the hearth.
    urn(m,-.81,-.741,1.023)
    urn(m,-1.441,-.376,.639)
    creel(m,(-1.58,-.013,-1.011),1.061)
    contact(shade,(-1.132,.0,-.742),(1.116,.821),.72,solid=.421)
    mat(m,.836,-1.34,.137)
    contact(shade,(.84,.0,-.921),(1.162,.922),.646,.217,solid=.321)
    for i in range(5):
        origin = (1.04+.087*sin(1.817*i),.046,-.231+.136*i)
        tip = add(origin,(.924-.121*cos(i),.004,-.064+.013*sin(i)))
        m.branch(tint(BAMBOO,.769+.043*i),origin,tip,.069,.062,8,caps=True)
    for i in range(3):
        origin = (1.173-.163*cos(i),.147,-.157+.133*i)
        m.branch(WAX,origin,add(origin,(.786,.0,-.061)),.064,.055,8,caps=True)
    contact(shade,(1.491,.0,.073),(.882,.467),.634,.091,solid=.382)
    return {"SpentHearth":m,"SpentHearthShade":shade}


def shell(m,x,y,z,angle,size):
    """Fluted valves lying in the wrack. Irregular ridges catch the light."""
    with m.place((x,y,z),angle,size):
        root = (.0,.009,.0)
        last = []
        for j in range(9):
            a = (j-4)*.237
            row = []
            r = .837+.153*cos(a*2.131)
            for u in (.38,.87,1.):
                h = .171*sin(u*pi)+.026*cos(j*pi)
                row.append((.612*u*r*sin(a),h,u*r*cos(a)))
            paint = CLOTH if j%3 else ("fbddc8",0)
            if last:
                m.face(paint,[root,last[0],row[0]],shade=(.516,.796,.874))
                for k in (0,1):
                    m.face(paint,[last[k],last[k+1],row[k+1],row[k]],shade=(.813,1.186,1.11,.936))
            last = row


def dune():
    """Wind piles sand at the roots. These are the only raised surfaces
    near the beach, and sit fully outside the circle where Hanuman lands.
    """
    m,plants = Part(),Part()
    rng = Random(97473)
    rows = []
    n = 37
    def height(t,a):
        ridge = .364+.064*sin(a*4.73)+.063*cos(3.441*a)
        h = .319+.117*sin(a*2.41)*t+.033*sin(a*4.42)
        return h*(1.-t**1.7)+.072*cos(5.61*a)*t*(1.-t)+.037*sin(17.*t)-.031*t-.061*max(.0,t-ridge)
    def crest(t,a):
        w = t*(1.+.114*cos(4.131*a)+.063*sin(9.127*a))
        return w*1.883*sin(a), height(t,a), w*1.237*cos(a)
    for t in [.139,.267,.421,.583,.684,.751,.847,.912,1.]:
        line = [crest(t,tau*i/n) for i in range(n)]
        for i in range(n):
            j = (i+1)%n
            pigment = (.917+.048*cos(i*1.871),.0,.0,.5)
            if rows:
                prev = rows[-1]
                m.face(pigment,[prev[i],line[i],line[j],prev[j]])
            else:
                m.face(pigment,[(.0,.319,.0),line[i],line[j]])
        rows.append(line)
    for i in range(9):
        a = 2.387*i
        p = crest(.397+.281*sin(i*1.411),a)
        tuft(plants,rng,add(p,(.0,-.131,.0)),.421+.117*cos(i*2.73),8)
        if i%3==0:
            cluster(plants,p,a,.459,LEAF)
    for a in (.637,2.376,4.571):
        point = crest(.447,a)
        fern(plants,add(point,(.0,-.084,.0)),.917,a,True)
    for i in range(13):
        a = i*2.37
        h = rng.uniform(.086,.294)
        stone(plants,rng,crest(.742+.217*sin(i+.41),a),(h,h*.646,h*.893),7)
    return {"SeaDrift":m,"SeaDriftTops":plants}


def wrack():
    m,shade = Part(),Part()
    rng = Random(63181)
    for i in range(19):
        x = 1.674*sin(3.49*i)
        z = .481*cos(1.188*i)+.271*x
        s = rng.uniform(.031,.104)
        stone(m,rng,(x,.0,z),(s,s*.642,s*.866),6)
        if i%3!=2:
            contact(shade,(x,.0,z),(s*2.381,s*1.731),.596)
    for i in range(6):
        x,z = 1.241*cos(i*6.772),.427*sin(i*1.87)
        shell(m,x,.008,z,2.431*i,.172+.06*cos(i*1.327))
    # A root bleached by salt and two broken twigs.
    grain = ('ae8155',3)
    last = (-.881,.0,.06)
    for i in range(6):
        p = (-.623+.224*i,.091+.067*cos(i*2.38),.116*cos(i*1.163))
        m.branch(grain,last,p,.052-.006*i,.041-.005*i,6,caps=True)
        if i in (2,4):
            m.branch(WAX,p,add(p,(.18,.017,.311-i*.168)),.023,.011,5)
        last = p
    contact(shade,(.0,.0,.0),(1.18,.274),.362,.11)
    return {"WrackLine":m,"WrackLineShade":shade}


def parts():
    return {**standard(),**coals(),**dune(),**wrack()}
