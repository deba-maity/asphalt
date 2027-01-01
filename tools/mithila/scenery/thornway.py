"""The two lifting boughs at the entry to Kabandha's ravine.

All fixed trunks and rocks are relative to the trail mark. Both moving
stems have their origins at their original hinge centres. The part on the
player's right curls differently from its counterpart on the left.
"""
from math import cos, sin, tau
from random import Random

import faultwall
from forestpass import joint, sprout
from mesh import Part, add, mul
from palace_garden import smooth, limb, spray
from rivers import tuft
from wildfig import shoot
from woodland import fern

GRANITE = ('948171',14)
OXIDE = ('8c6553',14)
SLATE = ('675444',14)
BARK = ('826047',2)
SCAR = ('a07749',2)
ROOT = ('654235',2)
HEART = ('d4a36b',2)
DRY = ('784f33',2)
PIVOT = 3.351,1.281,-2.705


def thorn(m,rng,p,t,size):
    """Recurved thorns with a sun-dried, ivory point."""
    up = add(p,mul(t,size*.461))
    tip = add(add(p,mul(t,size)),(size*rng.uniform(-.281,.238),-.123*size,.147*size))
    m.branch(DRY,p,up,.149*size,.094*size,5)
    m.branch(HEART,up,tip,.094*size,.002,5)


def burst(leaf,rng,p,step,scale,sign):
    for j in range(7):
        a = j*2.381+.597*step
        drop = rng.uniform(-.234,.123)
        reach = rng.uniform(.251,.549)
        spray(leaf,p,a*sign,drop*scale,reach*scale,.237*scale,j%3,.736+.073*cos(j))


def flex(sign):
    """Leave a clean grasp between the forks, with no thorns near the holding hand."""
    m,leaves = Part(),Part()
    rng = Random(3591+sign)
    path = [(-.063*sign,.0,.0,.096),(.267*sign,.147,.017,.084),
            (.633*sign,.187,.058,.073),(1.038*sign,.012,.046,.064),
            (1.36*sign,-.041,.007,.053),(1.777*sign,-.11,-.014,.043),
            (2.098*sign,-.193,-.023,.031),(2.36*sign,-.131,.004,.011)]
    limb(m,smooth(path,3),BARK,12,ridges=.117)
    # The stem twists towards the camera. Its smooth bark sits inside
    # the hand when held at 0.841 radians on either side.
    grip = [path[2],(.793*sign,.057,.174,.049),(.837*sign,-.08,.236,.042),
            (.84*sign,-.219,.267,.041),(.996*sign,-.207,.233,.038),
            (1.174*sign,-.144,.107,.031),path[4]]
    limb(m,smooth(grip,3),SCAR,11,ridges=.074)
    for i,base in enumerate(path[1:]):
        for j in range(2):
            side = -1. if j else 1.
            p = base[:3]
            length = rng.uniform(.162,.379)
            u = -.18 if j and i>2 else .19
            q = add(p,(.171*sign,u,.36*length*side))
            tip = add(q,(rng.uniform(.061,.232)*sign,u*.647,side*length*.324))
            # The near twigs stay above the grip and off the actor's face.
            if i in (1,2) and j:continue
            limb(m,[(*p,.026),(*q,.017),(*tip,.007)],SCAR if i%2 else BARK,6)
            burst(leaves,rng,tip,i,.716 if j else .81,sign)
            if i>2 or not j:
                thorn(m,rng,q,(-.317*sign,.871,.773*side),rng.uniform(.104,.179))
    return m,leaves


def rise(m,leaf,rng,sign):
    x,y,z = sign*PIVOT[0],PIVOT[1],PIVOT[2]
    foot = x+.537*sign
    nodes = [(foot,-.31,z+.19,.571),(foot+.019*sign,.543,z-.064,.383),
             (foot-.013*sign,1.219,z+.009,.293),(foot+.213*sign,2.41,z-.179,.271),
             (foot+.476*sign,3.921,z-.53,.216),(foot+.911*sign,4.794,z-.779,.147),
             (foot+.777*sign,6.233,z-.911,.081),(foot+1.167*sign,7.043,z-1.093,.027)]
    limb(m,smooth(nodes,4),BARK,19,ridges=.131,phase=sign)
    heel = [nodes[1],(foot-.111*sign,.803,z+.037,.194),
            (foot-.273*sign,1.112,z-.031,.143),(x,y,z,.114)]
    limb(m,smooth(heel,4),ROOT,13,ridges=.089)
    for i in range(7):
        a = -.933+3.194*i/6.
        root = [(foot,.919,z,.164),(foot+.513*sign*sin(a),.283,z+.463*cos(a),.141),
                (foot+.704*sign*sin(a),.138,z+.771*cos(a),.127),
                (foot+.951*sign*sin(a),-.096,z+1.153*cos(a),.034)]
        if sin(a)<-.1:
            root = [(foot+.317*(q[0]-foot),q[1],q[2],q[3]) for q in root]
        limb(m,smooth(root,3),ROOT,8,ridges=.139,flatten=True,phase=a)
    # Receding thicket. Force the low shoots outward over the shoulder
    # of the bank so both camera paths through the centre stay open.
    for j in range(7):
        node = nodes[3+j//2]
        a = sign*(rng.uniform(.817,2.714) if j<4 else j*2.4)
        shoot(m,leaf,rng,(*node[:3],node[3]*.626),rng.uniform(1.996,3.746),a,
              rng.uniform(1.371,2.771))
    for j in range(8):
        source = nodes[1+j%3]
        p = source[:3]
        span = rng.uniform(.644,1.497)
        yaw = .476+j*2.371%2.441
        q = add(p,(.657*span*sign*sin(yaw),.173,.57*span*cos(yaw)))
        tip = add(q,(.472*span*sign*sin(yaw),.97,.771*span*cos(yaw)))
        axis = smooth([(*p,.083),(*q,.062),(*tip,.014)],5)
        limb(m,axis,ROOT,7)
        burst(leaf,rng,tip,j,1.163,sign)
        for k in range(5):
            a = k*2.381
            step = axis[k+5][:3]
            thorn(m,rng,step,(.893*sin(a),.413,.879*cos(a)),rng.uniform(.123,.314))


def middle():
    """Under the lifting branches the two paths are 2.08 m from the centre line."""
    rng = Random(3277)
    m = Part()
    # Leave a clear heel at the approach and an open return by each
    # outstretched foot in the two narrower passages beyond the grip.
    blocks = [(-.057,-2.09,.511,.592,.332,.13),(-.187,-2.481,.549,.881,.617,.231),
              (.374,-2.661,.412,.613,.464,.118),(-.124,-3.041,.634,1.229,.759,.273),
              (.259,-3.691,.471,1.177,.641,.381),(-.366,-4.152,.419,.881,.552,-.34),
              (.042,-4.827,.734,1.36,.837,.071),(.0,-5.614,.691,.633,.531,.216)]
    for j,(x,z,w,h,d,a) in enumerate(blocks):
        joint(m,rng,(x,-.157,z),w,h,d,a,[SLATE,OXIDE,GRANITE][j%3],j in (0,2,5,7))
    for i in range(37):
        a = i*2.388
        z = -3.893+2.09*cos(a)
        x = .716*sin(a)+.078*sin(3.41*i)
        w = rng.uniform(.067,.152)
        joint(m,rng,(x,-.081,z),w,.16+w,.873*w,a,SLATE,False,True)
        if i%2:tuft(m,rng,(x,.0,z),.296,6)
    for j in range(3):sprout(m,rng,[(.0,.025,-1.894),(-.669,.0,-3.826),(.557,.036,-5.661)][j],.318)
    return m


def brambles():
    rng = Random(1645)
    m = Part()
    for side in (-1.,1.):
        x = side*3.887
        for j in range(7):
            a = .066+tau*j/7.
            pos = (x+side*abs(sin(a)),-.071,PIVOT[2]+1.316*cos(a))
            joint(m,rng,pos,rng.uniform(.34,.826),rng.uniform(.42,1.021),.491,a,GRANITE,j%3==1)
            h = .269 if j%2 else .0
            fern(m,(pos[0],h,pos[2]),.771,a,True)
    return m


def broken():
    """A bough torn across the pull of the grain and dropped on the ravine lip."""
    m,leaf = Part(),Part()
    rng = Random(366)
    stem = [(-1.793,.146,-.111,.143),(-1.223,.136,-.032,.139),
            (-.573,.174,.029,.117),(.071,.071,.153,.109),
            (.726,.117,.228,.071),(1.28,.081,.183,.026)]
    limb(m,smooth(stem,4),BARK,16,ridges=.147,phase=.183)
    # Broken end, ring of exposed wood with long splinters.
    m.branch(SCAR,stem[0][:3],(-1.844,.146,-.112),.128,.12,14,caps=True)
    m.branch(HEART,(-1.829,.143,-.113),(-1.846,.144,-.113),.077,.069,11,caps=True)
    for j in range(11):
        a = j*tau/11.
        p = add(stem[0][:3],(.044,.127*sin(a),.127*cos(a)))
        tip = add(p,(-rng.uniform(.093,.214),.071*sin(a),.037*cos(a)))
        m.branch(HEART if j%2 else SCAR,p,tip,.029,.004,5)
    for j,p in enumerate(stem[2:]):
        side = 1. if j%2 else -1.
        q = add(p[:3],(.243,.111,side*.311))
        r = add(q,(.23,.064+.053*cos(j),side*.277))
        limb(m,smooth([p,(*q,.036),(*r,.013)],3),SCAR,6)
        burst(leaf,rng,r,j,.681,side)
    return m,leaf


def parts():
    left,l_sprays = flex(1)
    right,r_sprays = flex(-1)
    base,crown = Part(),Part()
    timber,twig = broken()
    rng = Random(107)
    for side in [-1,1]:rise(base,crown,rng,side)
    return {"WestBriar":left,"WestBriarLeaves":l_sprays,
            "EastBriar":right,"EastBriarLeaves":r_sprays,
            "FallenSprig":timber,"FallenSprigLeaves":twig,
            "BriarRoots":base,"BriarLeaves":crown,"BriarStone":middle(),
            "BriarBanks":brambles(),**faultwall.parts()}
