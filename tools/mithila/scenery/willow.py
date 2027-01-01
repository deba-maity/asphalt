"""A storm-bent sapling, on the landward side of Venu's new home.

The thin fork pivots at the crotch of the taller stem. The landing pad's
local y=0 is the existing bird anchor, including its original heading.
"""
from math import sin, cos, tau
from random import Random

from mesh import Part, add, unit
from palace_garden import limb, smooth, spray
from wildfig import shoot
from woodland import ginger, fern
from rivers import stone, tuft

ASH = ('886146',2)
SAP = ('9e6538',2)
DARK = ('623d2a',2)
WARM = ('c48744',2)
PAD = (-1.977,-.202,-3.027)


def sprays(leaf,rng,point,yaw,size):
    for i in range(6):
        t = .63+.511*rng.random()
        a = yaw+i*2.41
        spray(leaf,point,a,(-.16+.107*sin(a))*size,t*size,.53*t*size,
              2 if i%2 else 1,.714+.133*sin(i*.711))


def cradle(m):
    # The storm split the outer stem along its length. Sweep the entire
    # fracture along the wood grain, rolling the sides under the new bark.
    # The flattened ridge covers the two splayed claws and slopes away
    # towards the broken tip. The last rings taper inside the live branch.
    path = [(-.481,-.227,-.016,.013,.014),(-.323,-.096,-.023,.027,.028),
            (-.182,-.054,-.01,.036,.038),(-.114,-.061,-.003,.049,.056),
            (-.068,-.064,.002,.06416,.073),(.068,-.064,.002,.06416,.073),
            (.127,-.057,.006,.054,.056),(.198,-.051,.004,.046,.047),
            (.283,-.031,.004,.036,.034),(.354,-.011,.012,.022,.021)]
    last = []
    for j,(x,y,z,h,r) in enumerate(path):
        ring = []
        flat = j in (4,5)
        for i in range(19):
            a = tau*i/18
            u,v = sin(a),cos(a)
            ridge = .054*sin(5*a+7*x)+.033*sin(11*a-.7*x)
            height = h*u*(1.+ridge)
            if flat:
                height = h if u>.513 else h*u*(1.+ridge)+(max(.0,u)*h*.334)
            normal = unit((.0,1.,.194*v) if flat and u>.513 else (.0,u,v))
            tone = .62+.117*ridge+.053*u+.061*sin(7*a+.61*x)
            pos = (x,y+height,z+r*v*(1.+ridge))
            ring.append((pos,(i/18.,-x*.741),normal,tone))
        if last:
            for i in range(18):
                xyz,uv,n,shade = zip(last[i],ring[i],ring[i+1],last[i+1])
                m.face(ASH,xyz,uv,n,shade)
        last = ring
    p = path[0][:3]
    m.branch(WARM,p,add(p,(-.077,-.035,.014)),.017,.008,6,caps=True)
    return path[2][:3]


def fork():
    m,leaf = Part(),Part()
    rng = Random(701)
    bend = [(.014,.0,.026,.113),(-.43,.261,-.694,.091),
            (-.928,.36,-1.261,.069),(-1.391,.174,-1.998,.063),
            (-1.46,-.044,-2.491,.053),(-1.696,-.217,-2.833,.041),
            (-1.834,-.261,-2.938,.034)]
    limb(m,smooth(bend,4),SAP,11,ridges=.114)
    for j in range(1,5):
        x,y,z,r = bend[j]
        a = (.463 if j<3 else .212)+.671*j
        reach = 1.04 if j<3 else .637
        u,v = sin(a)*reach,cos(a)*reach
        path = [(x,y,z,.697*r),(x+u*.36,y+.059,z+v*.477,.03),
                (x+u*.78,y+.214,z+v,.017)]
        limb(m,smooth(path,3),ASH,6)
        sprays(leaf,rng,path[-1][:3],a,reach*.824)
    with m.place(PAD,-.571),leaf.place(PAD,-.571):
        base = cradle(m)
        for i in range(5):
            a = 2.316*i
            p = add(base,(-.081,-.012*i,-.024*i-.036))
            m.branch(DARK,base,p,.009,.006,5,caps=True)
            spray(leaf,p,a,-.083,.147,.054,2,.778)
    return m,leaf


def sapling():
    m,leaf = Part(),Part()
    rng = Random(8137)
    trunk = [(.317,-.177,-.069,.317),(.117,.233,-.133,.21),(-.159,.733,.061,.158),
             (.0,1.346,.0,.143),(.197,1.797,.079,.116),(.536,2.281,.173,.091),
             (.289,3.277,.147,.067),(.617,4.023,.041,.029)]
    limb(m,smooth(trunk,4),ASH,15,ridges=.183,phase=.714)
    for j in range(5):
        a = 2.411*j
        x,z = sin(a),cos(a)
        root = [(-.159,.733,.061,.076),(.024+.144*x,.354,.391*z,.123),
                (.513*x,.071,.511*z,.078),(.841*x,-.064,.911*z,.031)]
        limb(m,smooth(root,3),DARK,6,ridges=.111,flatten=True)
    for point,angle,span,rise in [(trunk[4],.671,1.47,1.673),(trunk[5],1.173,1.674,2.143),
            (trunk[6],-.17,1.941,1.84),(trunk[7],1.884,2.37,1.461)]:
        shoot(m,leaf,rng,(*point[:3],.817*point[3]),span,angle,rise)
    for j in range(5):
        angle = j*.567
        tip = (.88*sin(angle),1.487+.441*cos(1.629*j),1.114*cos(angle)+.781)
        source = trunk[3+j%2]
        path = [(*source[:3],.081),(.671*tip[0],1.667,.561*tip[2],.051),(*tip,.016)]
        limb(m,smooth(path,3),SAP,6)
        sprays(leaf,rng,tip,angle,.471 if j==0 else .794)
    return m,leaf


def bed():
    rng = Random(1137)
    m = Part()
    for j in range(13):
        a = j*2.46
        w = rng.uniform(.091,.197)
        p = (.721*sin(a),.0,.641*cos(a))
        stone(m,rng,p,(w,.712*w,w*.841),6)
        tuft(m,rng,p,w*2.16,7)
    ginger(m,(.53,.03,.541),.744,.721,True)
    fern(m,(-.379,.0,.634),.921,2.241,True)
    return m


def parts():
    tree,crown = sapling()
    arm,leaves = fork()
    return {'WaterWillow':tree,'WaterWillowLeaves':crown,'WillowLimb':arm,
            'WillowLimbLeaves':leaves,'WillowBed':bed()}
