"""The planted edges of Anasuya's work court and the tree at the crossing."""
from math import cos, sin, pi, tau
from random import Random

from ashram import CORD, DARK, FIBRE, WOOD
from mesh import Part, add, mul, sub
from palace_garden import limb, smooth, spray
from rivers import tuft
from woodland import fern, ginger

BARK = ('886248',2)
SHADOW = ('5a4132',2)
CASSIA = ('906e53',2)
CANE = ('b89f55',3)
FERN = ('568345',8)
LEAF = ('49814d',8)
GREY = ('85a962',8)
SALMON = ('c95849',8)
PETAL = ('fe9d97',8)


def crown():
    """Tiered forks arch up and turn down over the path. Short overhanging
    panicles grow from the same endpoints as the broad sprays.
    """
    stem = Part()
    leaves = Part()
    rng = Random(354)
    path = [(.0,-.151,.0,.744),(.024,.173,.012,.523),(.084,.522,-.032,.427),
            (.246,1.163,-.117,.321),(.187,2.216,-.031,.293),
            (.197,3.081,.181,.238),(.579,4.186,.297,.193),
            (.377,5.726,.228,.127),(.077,6.086,-.033,.044)]
    limb(stem,smooth(path,3),BARK,19,ridges=.167)
    for i in range(8):
        yaw = i*tau/8+rng.uniform(-.219,.219)
        reach = rng.uniform(1.27,1.922)
        with stem.place((.024,.0,.0),yaw=yaw):
            root = [(.09,.692,.149,.21),(.11,.337,.393,.233),(.0,.116,.654,.163),
                    (.176,.057,.658*reach,.061),(.196,-.11,reach,.032)]
            limb(stem,smooth(root,3),SHADOW,7,flatten=True)
    for j in range(12):
        yaw = j*2.4
        n = path[4+j//3]
        span = (2.67-.876*j/11)*rng.uniform(.88,1.184)
        with stem.place(n[:3],yaw),leaves.place(n[:3],yaw):
            ridge = [(.0,.0,.0,n[3]*.644),(.141,.72,.27*span,n[3]*.581),
                     (-.144,.863,.57*span,n[3]*.426),(-.086,1.338,.831*span,n[3]*.31),
                     (.126,1.559,span,.043)]
            limb(stem,smooth(ridge,3),BARK,8)
            for k in [-1,0,1]:
                lx = k*.699
                peg = ridge[-1-int(k!=0)]
                root = [(*peg[:3],.061),(lx*.683,1.401+.151*k,span+.317,.044),
                        (lx,1.619+.053*k,span+.547,.022)]
                limb(stem,smooth(root,2),CASSIA,5)
                for i in range(6):
                    a = 2.399*i+rng.uniform(-.36,.41)
                    b = rng.uniform(.536,1.197)
                    slot = rng.choice([1,1,2,3])
                    spray(leaves,root[-1][:3],a,rng.uniform(-.491,.87),
                          rng.uniform(1.069,1.774),b,slot,.866+.092*j/12)
                if (j+k)%3==0:continue
                for i in range(2):
                    spray(leaves,root[-1][:3],i*2.09+.417*k,
                          rng.uniform(-1.178,-.732),rng.uniform(.316,.83),
                          rng.uniform(.391,.651),6,.841+.233*rng.random())
    return stem,leaves


def shoot(m,p,h,rng):
    """Stiff stems and paired leaflets below small pink racemes."""
    with m.place(p,yaw=rng.uniform(.0,tau),scale=h):
        tip = (.118,.84,.083)
        m.branch(LEAF,(0,-.076,0),tip,.021,.009,4)
        for k in range(5):
            a = 2.399*k
            ray = (sin(a),.0,cos(a))
            side = (cos(a),.0,-sin(a))
            height = .237+.116*k
            inner = mul(tip,height)
            stem = add(inner,add(mul(ray,.376-.043*k),(.0,.109,.0)))
            m.branch(GREY,inner,stem,.008,.004,3)
            for i in range(3):
                root = add(inner,mul(sub(stem,inner),.317*i+.147))
                for s in [-1.,1.]:
                    mid = add(root,add(mul(side,.064*s),mul(ray,.027)))
                    end = add(mid,add(mul(side,s*.071),(.0,.041,.016)))
                    m.face(FERN if k%2 else LEAF,[root,add(mid,mul(ray,.036)),end,
                           add(mid,mul(ray,-.028))],shade=(.718,.857,1.139,1.))
        m.branch(FERN,tip,(.134,1.,.089),.012,.008,4)
        for j in range(8):
            a = j*2.4
            c = (.126,.833+.021*j,.083)
            ray = (.054*sin(a),.037,.054*cos(a))
            side = (.026*cos(a),.0,-.026*sin(a))
            center = add(c,mul(ray,.49))
            end = add(c,ray)
            m.face(SALMON if j<4 else PETAL,[c,add(center,side),end,sub(center,side)])


def indigo():
    m = Part()
    rng = Random(459)
    # Cut canes woven in and out of five upright stakes.
    for i in range(5):
        x = .792*(i-2)
        h = .77+.111*sin(i*3.2)
        m.branch(DARK,(x,-.153,.0),(x,h,.0),.058,.043,7,caps=True)
        for y in [.257,.597]:
            for k in range(2):
                m.profile(CORD,x,0,[(y+.018*k,.063),(y+.017+.018*k,.062)],7)
    for j in range(7):
        y = .127+.074*j
        for i in range(8):
            x = .396*(i-4)
            z1 = .054*cos(pi*.5*i+pi*j)
            z2 = .054*cos(pi*.5*(i+1)+pi*j)
            m.branch([FIBRE,CANE,WOOD][j%3],(x-.017,y,z1),(x+.407,y+.006,z2),.019,.016,5)
    for i in range(8):
        x = -1.437+.401*i+rng.uniform(-.099,.104)
        z = -.216-.187*rng.random()
        shoot(m,(x,0,z),rng.uniform(.811,1.38),rng)
        tuft(m,rng,(x,-.022,.167),.256,8)
    ginger(m,(-1.496,-.02,.183),.693,1.137,True)
    fern(m,(1.163,-.027,.118),.622,.475,True)
    return m


def parts():
    tree,cascade = crown()
    return {'CassiaTrunk':tree,'CassiaFlowers':cascade,'IndigoBeds':indigo()}
