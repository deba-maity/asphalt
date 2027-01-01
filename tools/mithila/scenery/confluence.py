"""The fork, fruit and river junction in Vatsa. The separation between
the streams follows the line of the sediment in kosala/river.gdshader.
"""
from math import cos, pi, sin, tau
from random import Random

from mesh import Part, add, cross, mul, sub, tint, unit
from rivers import FIBRE, OAK, WOOD, stone, tuft, rush
from woodland import fern

BARK = ("735035", 3)
WOOD_END = ("e9b773", 0)
RING = ("a97848", 0)
LEAF = ("749248", 8)
VEIN = ("acc060", 8)
# Keep the stalks attached to vatsa.gd::FRUIT even after a pick.
SOCKETS = [(-.781,1.283,.832),(-.393,1.527,1.04),(-.093,1.173,1.167),
           (.197,1.459,.882),(.547,1.092,1.039),(.761,1.482,.834)]


def mix(a, b, amount):
    return add(mul(a,1-amount),mul(b,amount))


def bough(m, a, b, c, wide, slim, bark=BARK):
    """Join sections with a common rim normal to the curve tangent."""
    axis = unit(cross(sub(c,a),(.21,.61,.49)))
    for j in range(8):
        u = j/7
        p = mix(a,b,u)
        q = mix(b,c,u)
        r = wide*(1-u)+slim*u
        crown = mix(p,q,u)
        step = unit(cross(axis,sub(q,p)))
        section = []
        for k in range(8):
            theta = k*tau/8
            ray = add(mul(axis,cos(theta)),mul(step,sin(theta)))
            section.append(add(crown,mul(ray,r)))
        if j:
            for k in range(8):
                m.face(tint(bark,1+.115*sin(k*1.729)),[base[k-1],base[k],section[k],section[k-1]])
        base = section


def leaf(m, p, theta, size, rise, tinting):
    """Pleated fig leaf with raised ribs, a short petiole and a drip tip."""
    with m.place(p,theta,size):
        start = (0,.023,.066)
        m.branch(VEIN,(0,0,0),start,.0056,.0037,4)
        for j,width in enumerate([.009,.071,.087,.078,.063,.036,.014,.001]):
            t = j/7
            y = .023+.076*sin(pi*t)+rise*t-.054*t*t
            centre = (.016*t*t,y,.066+.248*t)
            sections = [add(centre,(side*width,-.024*sin(pi*t),.018*sin(pi*t)*side))
                        for side in (-1,1)]
            if j:
                m.branch(VEIN,base,centre,.0028-.0017*t,sides=3)
                for side in range(2):
                    pigment = tint(LEAF,tinting*(.96+.091*side+.081*sin(2.212*j)))
                    points = (base,ends[side],sections[side],centre)
                    m.face(pigment,points,shade=(.981,.747,.831,1.),reverse=bool(side))
                    m.face(tint(pigment,.811),points,reverse=not side)
                    if j in (2,3,4,5):
                        m.branch(tint(VEIN,.837),base,mix(centre,sections[side],.851),.0017,.0006,3)
            ends,base = sections,centre


def fruit_tree():
    m = Part()
    r = Random(34171)
    base = (-.036,1.461,.027)
    fork = (.066,1.919,.621)
    bough(m,base,(-.061,1.899,.418),fork,.129,.084)
    for side in (-1,1):
        elbow = (side*.653,1.813,.646)
        tip = (side*1.32,1.637,.442)
        bough(m,fork,(side*.34,1.967,.707),elbow,.071,.046)
        bough(m,elbow,(side*1.062,1.67,.531),tip,.05,.006)
        for j in range(4):
            leaf(m,tip,j*2.37,.86+.52*r.random(),r.uniform(-.14,.086),r.uniform(.84,1.11))
    for j,socket in enumerate(SOCKETS):
        x,y,z = socket
        p = (x*.896,1.921-.116*abs(x),.676)
        lower = (x+.021,y+.13,z-.079)
        bough(m,p,(x-.123,1.711,z-.12),lower,.031,.007)
        m.branch(OAK,lower,add(socket,(0,.014,0)),.008,.004,5)
        for k in range(5):
            a = k*2.49+j
            leaf(m,p,a,r.uniform(.784,1.17),r.uniform(-.116,.154),r.uniform(.77,1.16))
        leaf(m,lower,1.476+.55*cos(2.81*j),.73,.049,r.uniform(.811,1.18))
        leaf(m,lower,-1.322,.663,.083,r.uniform(.867,1.031))
    return m


def cut_wood():
    """Hand-cut sticks of unequal age and bark colour with two rope ties."""
    m = Part()
    r = Random(5333)
    for row in range(3):
        for j in range(5-row):
            y = .079+row*.133
            z = (j-2+row*.5)*.158+.008*r.random()
            rad = r.uniform(.067,.084)
            ends = []
            for side in (-1,1):
                p = (side*r.uniform(.627,.847),y+r.uniform(-.012,.012),z+r.uniform(-.021,.021))
                ends.append(p)
                # Grain lies in the plane of the saw cut. A narrow
                # cambium and a darker core share one set of edge rings.
                for n,fraction in enumerate([1.,.827,.693,.567,.469]):
                    ring = [add(p,(.0,rad*fraction*cos(i*tau/11),rad*fraction*sin(i*tau/11))) for i in range(11)]
                    if n:
                        for i in range(11):
                            m.face(WOOD_END if n%2==0 else RING,
                                   [outer[i-1],outer[i],ring[i],ring[i-1]],reverse=side<0)
                    outer = ring
                for i in range(11):
                    m.face(tint(WOOD_END,.81),[p,ring[i-1],ring[i]],reverse=side<0)
            m.branch(tint(BARK,.77+r.random()*.661),*ends,rad,sides=11)
            if (row+j)%2:
                m.branch(OAK,mix(*ends,.621),add(mix(*ends,.69),(.056,.093,.082)),
                         .033,.019,6,caps=True)
    for x in (-.424,.431):
        for j in range(3):
            start = (x+.026*j,.0,-.288)
            for y,z in ((.067,-.41),(.369,-.247),(.431,-.158),(.441,.134),
                        (.382,.232),(.061,.411),(.0,.297)):
                end = (x+.026*j+.028*y,y,z)
                m.branch(tint(FIBRE,.81+.107*j),start,end,.014,sides=6)
                start = end
    return m


def shoulder(t, side):
    """Tip and two nonparallel banks of a spit pointing down the Sangam."""
    spread = t**.76*(5.77+1.12*sin(5.417*t+side*1.62))
    cut = .201*sin(28.177*t+side)+.19*cos(12.613*t)
    return side*(.11+spread+cut*t)


def knee(t):
    return (.24+.76*t)*(.681+.206*sin(4.582*t+.146)+.216*sin(16.765*t))


def arm():
    m = Part()
    r = Random(7380)
    # Across the spit the wet sand and the vegetation line rise
    # independently. Small facets break up the shallow outer slope.
    strata = [(1.12,-.741,("826447",7)),(1.028,-.241,("9d845c",7)),
              (.969,-.128,("bfa575",7)),(.896,-.066,("d8b77e",7)),
              (.829,.013,("dbc189",7)),(.713,.162,("ad944f",7)),
              (.68,.243,("888346",14)),(.549,.443,("677143",14)),
              (.374,.703,("798246",14)),(.146,.817,("738046",14))]
    for j in range(45):
        t = j/44
        h = knee(t)
        crown = (0,-.139+.91*h,-21*t)
        course = []
        for side in (-1,1):
            edge = []
            for k,(f,y,_) in enumerate(strata):
                x = shoulder(t,side)*(f+.038*sin(t*8+k*1.177))
                stone_height = y + (.027+.023*t)*r.uniform(-1,1)
                z = -21*t+.048*sin(k*.891+14*t)
                edge.append((x,-.13+h*stone_height if k else -.831,z))
            course.extend(edge if side<0 else edge[::-1])
        course.insert(len(strata),crown)
        if j:
            for i in range(1,len(course)):
                s = min(i,len(course)-i)
                pigment = tint(strata[s-1][2],r.uniform(.897,1.119))
                m.face(pigment,[last[i-1],last[i],course[i],course[i-1]])
        last = course
    for k in range(119):
        side = r.choice((-1,1))
        t = r.uniform(.019,.874)
        rim = shoulder(t,side)
        x,z = rim*r.uniform(.814,1.21),-21*t
        width = r.uniform(.164,.931)
        stone(m,r,(x,-.24,z),(width,width*r.uniform(.237,.749),width*.681),7)
        if k%4==2:
            rush(m,(rim*.727,-.127,z),.724+r.random()*.598,t*56,True)
        if k%2==1:
            tuft(m,r,(rim*.532,-.144+.41*knee(t),z),r.uniform(.77,1.34),10)
    for j in range(8):
        t = .24+.071*j
        fern(m,(shoulder(t,(-1)**j)*.427,.51*knee(t)-.137,-21*t),.816+.173*sin(j),1.63*j,True)
    return m


def fork():
    """A bleached sal stump with young ferns, sheltered by the fork tree."""
    m = Part()
    r = Random(31)
    for j in range(21):
        a = j*2.4
        size = r.uniform(.13,.457)
        x = .669*sin(a)+r.uniform(-.231,.311)
        z = .638*cos(a)+r.uniform(-.213,.218)
        stone(m,r,(x,-.131,z),(size,size*r.uniform(.67,1.279),size*.783),6)
    for j in range(5):
        angle = j*1.284
        fern(m,(.624*sin(angle),.021,.457*cos(angle)),.74+r.uniform(-.186,.273),angle,True)
    m.branch(BARK,(-.117,-.24,.281),(.061,.742,.368),.243,.182,10)
    m.branch(OAK,(.061,.742,.368),(.085,.786,.402),.182,.176,10,caps=True)
    m.branch(BARK,(-.082,.324,.301),(-.511,.624,.331),.102,.053,7,caps=True)
    for j in range(3):
        a = j*2.677
        bough(m,(.052,.364,.323),(.53*sin(a),.061,.362+.49*cos(a)),
              (.91*sin(a),-.087,.491+1.07*cos(a)),.121,.03)
    return m


def shelter():
    """The old fig has exposed roots on its two sides, but spare soil at
    its foot for the family mat. Aerial roots hang from the lateral branches.
    """
    m = Part()
    r = Random(5295)
    for j in range(13):
        a = 1.213+3.821*j/12
        v = (sin(a),0,cos(a))
        root = mul(v,r.uniform(.819,1.113))
        high = add(mul(root,.48),(0,r.uniform(1.39,2.48),0))
        elbow = add(mul(root,1.147),(.186*cos(a),.882,-.286*sin(a)))
        p = add(mul(root,1.277),(.0,.193,0))
        bough(m,high,elbow,p,.224,.158)
        for k in (-1,1):
            tip = mul(v,r.uniform(1.67,2.81))
            turn = add(mix(p,tip,.52),(.284*k*cos(a),.017,-.273*k*sin(a)))
            bough(m,p,turn,add(tip,(.131*k,-.069,.163)),.143,.035)
        if j%2:
            fern(m,add(root,(.0,.016,.053)),1.089+.18*sin(j),a,True)
    for side in (-1,1):
        for j in range(9):
            a = j*2.411+.153*side
            foot = (side*(2.213+.328*sin(a)),.011,.618+.218*cos(a))
            if j%3==0:
                fern(m,foot,r.uniform(.57,.918),a)
            else:
                tuft(m,r,foot,.961+.113*side,14)
            p = add(foot,(.292*cos(1.725*a),-.117,.282*sin(1.725*a)))
            stone(m,r,p,(.41,.292,.386),7)
        trunk = (.12*side,1.601,.113)
        shoulder = (1.013*side,2.513,.476)
        outer = (2.734*side,3.071,.843)
        end = (3.784*side,3.584,1.21)
        bough(m,trunk,(.674*side,1.879,.375),shoulder,.327,.237)
        bough(m,shoulder,(1.676*side,2.817,.611),outer,.247,.116)
        bough(m,outer,(3.412*side,3.327,.882),end,.123,.017)
        for j in range(9):
            p = mix(shoulder,outer,j*.125)
            length = r.uniform(.279,1.033)
            for k in range(3):
                u = add(p,(.049*cos(k*2.419+j),-.084,.036*sin(k*2.419+j)))
                v = add(u,(.079*cos(k*2.131+1.31*j),-length*r.uniform(.757,1.294),.084))
                middle = add(mix(u,v,.568),(.026,.019,.042))
                m.branch(BARK,u,middle,.019,.012,5)
                m.branch(OAK,middle,v,.013,.003,4)
            if j%2:
                for k in range(5):
                    leaf(m,p,k*2.366+j,r.uniform(1.2,1.68),r.uniform(-.142,.061),r.uniform(.79,.98))
    # Leaf litter embedded in the turf behind the mat's back edge.
    for j in range(84):
        theta = r.random()*tau
        low = (r.uniform(-1.92,1.92),.007+.004*r.random(),r.uniform(.817,1.461))
        size = r.uniform(.051,.143)
        with m.place(low,theta,size):
            pigment = (r.choice(["ba8640","ad773e","9e9f32","817539","bbaf4f"]),0)
            for side in (-1,1):
                m.face(pigment,[(0,.026,-.73),(side*.36,.091,.06),(.027,.083,.79),(-.018,.17,.126)],
                       shade=(.677,.91,.81,1.),reverse=side>0)
    return m


def parts():
    return {"VatsaShelter":shelter(), "SangamSpit":arm(), "Bower":fruit_tree(), "CutSal":cut_wood(), "ForkStump":fork()}
