"""The mango tree in Sita's parable, including the hand-scale fruit.

The long bough stops at the original film prop. The fruit and its slender
stalk have the exact same pick centre as the old crop.
"""
from math import cos, sin, tau
from random import Random

from mesh import Part, add, mul, sub, unit
from palace_garden import limb, smooth, spray
from woodland import fern, ginger

ROOT = (3.941,0,-1.692)
START = (2.183,2.476,-.263)
ELBOW = (.489,1.573,.141)
TIP = (-.062,1.43,.307)
STALK = add(ELBOW,mul(sub(TIP,ELBOW),.461))
PICK = add(STALK,(.0,-.147,.0))
BARK = ('74513b',2)
ROOTS = ('68452e',2)
TWIG = ('775338',3)
RIND = ('dc9e32',6)
GREEN = ('b3b93b',6)
LIME = ('92b235',8)
SHOOT = ('347246',8)


def canopy(m,leaf,rng):
    path = [(3.941,-.173,-1.692,.627),(3.883,.214,-1.632,.521),
            (3.794,1.17,-1.753,.414),(3.697,2.631,-1.512,.337),
            (3.985,3.617,-1.263,.304),(3.83,4.957,-1.375,.227),
            (4.019,6.147,-1.817,.167),(3.862,7.543,-1.611,.067)]
    limb(m,smooth(path,4),BARK,21,ridges=.147)
    for i in range(8):
        with m.place(ROOT,i*2.399):
            span = rng.uniform(1.073,1.724)
            foot = [(-.031,1.31,.063,.162),(.094,.554,.314,.211),
                    (.113,.11,.721,.148),(.057,.033,.815*span,.077),
                    (-.063,-.103,span,.036)]
            limb(m,smooth(foot,3),ROOTS,7,flatten=True)
    for j in range(12):
        p = path[3+j//3]
        angle = 2.411*j
        length = rng.uniform(2.017,3.613)
        with m.place(p[:3],angle),leaf.place(p[:3],angle):
            stem = [(0,0,0,.436*p[3]),(-.13,.841,.351*length,.317*p[3]),
                    (.177,1.093,.653*length,.247*p[3]),(.093,1.55,length,.042)]
            limb(m,smooth(stem,3),BARK,7)
            for sign in [-1.,0.,1.]:
                tip = (.661*sign,1.714+.293*sin(j+sign),1.036*length+.17)
                limb(m,[(*stem[-1][:3],.041),(*tip,.016)],BARK,5)
                for i in range(6):
                    a = i*2.334+sign
                    spray(leaf,tip,a,rng.uniform(-.711,.874),rng.uniform(1.317,2.074),
                          rng.uniform(.616,1.253),rng.choice([0,0,1,2]),.769+.231*j/12.)
    elbow = [(3.83,1.819,-1.677,.224),(3.321,2.471,-1.071,.174),
             (2.919,2.639,-.796,.147),(2.49,2.616,-.344,.107),
             (*START,.07),(1.94,2.559,-.514,.054),(1.077,2.833,-.667,.011)]
    limb(m,smooth(elbow,3),BARK,9)
    for j in range(12):
        a = 2.397*j
        spray(leaf,elbow[-1][:3],a,rng.uniform(-.39,.523),.842,.387,j%2,.896)


def fruit(m,point,size,colour):
    # Crescent outline, with the beak offset from the shoulder.
    sections = [(-.088,.009,.013),(-.074,.029,.013),(-.048,.047,.007),
                (-.007,.057,.0),(.033,.054,-.007),(.066,.044,-.011),
                (.078,.022,-.008),(.073,.009,-.006)]
    slopes = (-.943,-.719,-.396,-.068,.083,.515,.934,.891)
    outline = smooth([(*p,t) for p,t in zip(sections,slopes)],3)
    rows = []
    n = 23
    with m.place(point,scale=size):
        for index,(y,r,c,dy) in enumerate(outline):
            k = index/3.
            row = []
            for i in range(n):
                a = tau*(i%n)/n
                d = 1.+.073*sin(a*3.+k*.11)
                p = (c+r*cos(a),y+.003*sin(a+1.37),r*d*.876*sin(a))
                normal = unit((cos(a)*(1.-.571*abs(dy)),dy,sin(a)*(1.-.448*abs(dy))))
                row.append((p,normal))
            rows.append(row)
        for k,(lo,hi) in enumerate(zip(rows,rows[1:])):
            for i in range(n):
                p,normals = zip(lo[i-1],hi[i-1],hi[i],lo[i])
                m.face(colour,p,[(i/n,k/21),(i/n,(k+1)/21),((i+1)/n,(k+1)/21),
                                 ((i+1)/n,k/21)],normals=normals)
        for i in range(n):
            m.face(colour,[rows[0][i-1][0],rows[0][i][0],(.013,-.091,.0)])
            m.face(colour,[rows[-1][i][0],rows[-1][i-1][0],(-.006,.071,.0)])
        m.branch(TWIG,(-.006,.061,0),(0,.092,0),.006,.004,7,caps=True)


def frond(m,base,angle,level,length,width,green):
    ray = (sin(angle),0,cos(angle))
    across = (cos(angle),0,-sin(angle))
    root = add(base,mul(ray,.02))
    root = add(root,(.0,-.014,0))
    m.branch(LIME,base,root,.0034,.0027,4)
    sections = []
    for i in range(6):
        f = i/5.
        blade = width*(.083+sin(3.14159*f)**.874)*(.74+.31*f)
        center = add(add(root,mul(ray,length*f)),(0,.046*sin(f*3.421)+level*f,0))
        tip = add(center,(0,-.472*blade,.0))
        left,right = add(tip,mul(across,-blade)),add(tip,mul(across,blade))
        sections.append([left,center,right])
    for i,(one,two) in enumerate(zip(sections,sections[1:])):
        for j in [0,1]:
            u0,u1 = j*.5,(j+1)*.5
            v0,v1 = i*.2,(i+1)*.2
            m.face(green,[one[j],one[j+1],two[j+1],two[j]],
                   uv=[(u0,v0),(u1,v0),(u1,v1),(u0,v1)],shade=(.671,.833,1.,.861))


def branch():
    m = Part()
    rng = Random(1193)
    limb(m,smooth([(*START,.063),(1.81,2.213,-.133,.05),(1.134,1.997,.024,.044),
                   (.866,1.739,.083,.034),(*ELBOW,.022)],3),TWIG,9)
    limb(m,[(*ELBOW,.026),(*STALK,.019),(*TIP,.007)],TWIG,8)
    m.branch(TWIG,STALK,add(PICK,(.0,.091,.0)),.005,.003,6)
    # A narrow spray bends behind the picking hand, leaving the stalk
    # and the upper half of the fruit legible through the close lens.
    twig = add(STALK,(.084,.034,-.078))
    m.branch(TWIG,STALK,twig,.008,.005,5)
    for j in range(5):
        frond(m,twig,1.54+.434*j,-.123-.02*j,.224,.037,LIME if j==2 else SHOOT)
    for j in range(3):
        frond(m,TIP,2.13-.313*j,.036+.036*j,.112,.023,SHOOT)
    stems = [(1.134,1.997,.024),(.866,1.739,.083),ELBOW,TIP]
    for k,p in enumerate(stems):
        for j in range(7):
            if k==3 and j>2:continue
            a = j*2.432+1.72
            if k==3:a = 3.+.191*j
            if k==2 and sin(a)<-.371:continue
            frond(m,p,a,rng.uniform(-.166,-.025),rng.uniform(.134,.249),
                  rng.uniform(.021,.044),LIME if j%5==0 else SHOOT)
        if k<3:
            hook = add(p,(.046+.037*k,-.191-.023*cos(k),-.046))
            m.branch(TWIG,p,add(hook,(0,.083,0)),.006,.003,5)
            fruit(m,hook,.923,GREEN if k==2 else RIND)
    return m


def parts():
    wood,leaves = Part(),Part()
    canopy(wood,leaves,Random(3401))
    roots = Part()
    for j in range(5):
        a = j*2.399
        place = add(ROOT,(1.04*sin(a),-.024,1.04*cos(a)))
        if j%3==0:ginger(roots,place,.74,a,True)
        else:fern(roots,place,.74,a,True)
    hand = Part()
    fruit(hand,(0,0,0),1.,RIND)
    return {"MangoStump":wood,"MangoLeaves":leaves,"MangoBed":roots,
            "MangoBough":branch(),"PickedFruit":hand}
