"""The last strip of ground beneath Lanka's south-facing curtains.

Everything upright fits in the metre and a half between the tower plinth
and the field of play. The ruts follow the three original charge lanes.
"""
from math import cos, pi, sin, tau
from random import Random

from contact import contact
from fortress import (BLOOD, CANVAS, CORD, HEM, IRON, LACQUER, LIGHT,
                      PATINA, PLATE, SLATE, cloth, rectangle)
from mesh import Part, add, tint
from palace import BRONZE, GOLD, WOOD, flower, urn
from suvela import chipped

BURNT=('513836',3)
MAPLE=('a96434',3)
EMBER=('e15e27',10)
SCORCH=('67413a',5)
PALE=('a69d8d',5)


def rib(m,a,b):
    """A broken strut with pointed splinters at the torn end."""
    m.branch(BURNT,a,b,.117,.086,7,caps=True)
    for i in range(5):
        phi=tau*i/5
        p=add(b,(.058*sin(phi),-.021,.058*cos(phi)))
        q=add(p,(.037*sin(phi),.114+.08*cos(phi*2.131),.022*cos(phi)))
        m.branch(MAPLE,p,q,.026,.006,5)


def wheel(m):
    """A split wheel still held on the bronze axle of the chariot."""
    def point(i,r,w=.0):
        a=tau*i/24
        return r*sin(a),r*cos(a),w+.077*sin(a)

    for i in range(24):
        if i in (3,4,5,6):continue
        p,q=point(i,.878),point(i+1,.878)
        m.branch(BURNT,p,q,.116,.127,7,caps=i in (2,7))
        m.branch(IRON,point(i,.967),point(i+1,.967),.049,.046,6)
        m.branch(BRONZE,point(i,.913,.103),point(i+1,.913,.103),.039,.047,6)
        if i%2:continue
        m.branch(MAPLE,point(i,.09),point(i,.839),.061,.041,7)
        m.branch(BRONZE,point(i,.243),point(i,.331),.067,.063,6)
        m.branch(GOLD,point(i,.893,.111),point(i,.893,.162),.041,.026,6,caps=True)
    rib(m,point(4,.09),point(4,.429))
    m.branch(BURNT,(0,0,-.483),(0,0,.167),.19,.191,9,caps=True)
    m.branch(IRON,(0,0,.153),(0,0,.239),.197,.219,10,caps=True)
    flower(m,(0,0,.253),.165,8,True)


def wreck():
    m=Part()
    rng=Random(742)
    with m.place((-.987,.818,.158),.173):
        wheel(m)
    # The canopy has fallen forward onto its sill.
    for j in range(6):
        z=(j-2.5)*.147
        a=(-.663+.11*sin(j*2.73),.319+.033*j,z)
        b=(2.487-.269*sin(j*1.111),.87-.09*j,z)
        m.branch(tint(MAPLE,.681+.241*cos(j)),a,b,.087,.11,6,caps=True)
        if j%2:continue
        m.branch(IRON,add(a,(.313,.057,.0)),add(a,(.383,.076,.0)),.104,.104,6)
    for j in range(5):
        p=(.26+.091*j,.03,-.543+.191*j)
        q=add(p,(.817+.328*cos(j),1.277+.316*sin(j*1.14),-.073))
        rib(m,p,q)
    for j in range(3):
        z=.283-.236*j
        m.branch(BURNT,(-.271,.427,z),(2.189,1.541,z),.071,.056,7)
    def canopy(u,v):
        x=.238+2.107*u
        y=.727+.942*u+.037*sin(11*pi*u)-.317*v*v
        z=.34-v*.832
        return x,y,z
    cloth(m,HEM,13,4,canopy)
    for j in range(4):
        u=.31*j
        cloth(m,CANVAS,1,5,lambda a,b:add(canopy(u+a*.034,b),(.0,.013,.0)))
    for j in range(12):
        p=(-2.632+.443*j,rng.uniform(-.079,.18),.417+.061*cos(j))
        scale=rng.uniform(.141,.376)
        chipped(m,rng,p,scale,scale*.671,scale*.643,SCORCH)
    # Hot coals under the axle. The smoke starts at these same coals.
    for i in range(21):
        x=-.373+.339*sin(i*2.39)
        p=(x,.194+.067*sin(i*1.82),.189+.314*cos(i*2.39))
        q=add(p,(.157,.147+.183*sin(i*1.732),.041))
        m.branch(EMBER if i%3 else LIGHT,p,q,.057,.011,5)
    return m


def pavise(m,at,yaw):
    with m.place(at,yaw):
        for side in (-1,1):
            m.branch(WOOD,(.487*side,-.137,-.196),(.391*side,2.391,.07),.076,.051,6)
            for h in (.47,1.769):
                m.branch(BRONZE,(.409*side,h,-.039),(.398*side,h+.127,-.021),.089,.083,7)
        # Slats follow the convex face of the mantlet. Narrow gaps remain
        # between them for the glints at the foot of the fire baskets.
        for i in range(8):
            x=(i-3.5)*.16
            z=.213-.32*x*x
            h=1.984+.216*cos(x*3.717)
            m.box(tint(MAPLE,.59+.087*cos(i*1.57)),(x,h*.5,z),(.153,h,.117))
            for y in (.384,1.63):
                m.box(PATINA,(x,y,z+.074),(.164,.144,.048))
                m.branch(GOLD,(x,y,z+.079),(x,y,z+.138),.033,.021,5,caps=True)
        m.branch(IRON,(.0,1.058,.209),(.0,1.058,.313),.484,.416,16,caps=True)
        m.branch(BRONZE,(.0,1.058,.293),(.0,1.058,.327),.441,.423,16,caps=True)
        m.branch(LACQUER,(.0,1.058,.316),(.0,1.058,.349),.361,.319,16,caps=True)
        flower(m,(.0,1.058,.361),.239,8,True)


def defence():
    m=Part()
    for j in range(3):
        pavise(m,((j-1)*1.717,.0,-.137+.119*sin(j)),.272*cos(2.472*j))
    m.branch(BURNT,(-2.671,.277,.441),(2.684,.473,.478),.121,.104,8,caps=True)
    for j in range(6):
        x=(j-2.5)*.894
        h=2.421+.441*cos(2.36*j)
        top=(x+.216,h,-.076)
        m.branch(WOOD,(x,-.174,-.457),top,.071,.037,6)
        m.branch(IRON,top,add(top,(.0,.671,.041)),.118,.007,6)
        for k in range(2):
            y=h-.141+.086*k
            m.profile(CORD,x+.191,-.092,[(y,.073),(y+.041,.082)],7)
    x=.383
    m.branch(WOOD,(x,-.117,-.41),(x,4.433,-.41),.097,.056,8,caps=True)
    urn(m,x,4.318,-.41,.581,True)
    m.branch(BRONZE,(x,4.321,-.41),(2.263,4.321,-.41),.074,.049,7)
    for j in range(3):
        def torn(u,v):
            drop=(1.471-.269*j)+.116*sin(3.184*u+j)
            return (.394+.564*j+.547*u,4.32-v*drop,-.41+.091*sin(4.187*u+.743*j)*v)
        cloth(m,BLOOD,5,5,torn)
    return m


def screen():
    m=Part()
    rectangle(m,.0,.0,.0,2.691,.634,.632,.381)
    contact(m,(.0,1.733,.0),(3.048,.971),.524,solid=.461)
    return m


def tracks():
    """Wheel flanges press a groove between two low shoulders of dust."""
    m=Part()
    rng=Random(1395)
    for lane,x0 in enumerate((-2.53,2.53,-1.71)):
        for side in (-1,1):
            prev=[]
            depth=rng.uniform(.687,1.)
            steps=36
            for j in range(steps+1):
                t=j/steps
                drift=.133*sin(4.018*t)+.571*t*t*sin(1.732*lane)
                x=x0+.893*side+drift+.032*sin(.813*j+1.073*side)+.017*cos(2.14*j)
                z=-30.763+(13.186-.762*lane+side*.613)*t
                width=.214+.028*cos(j*1.371)
                y=.0003+.0007*lane
                row=[(x+width*u,y+h,z) for u,h in [
                    (-1,.0),(-.593,.009),(-.341,.004),(.0,.0),(.481,.009),(1,.0)]]
                if prev:
                    weight=depth*min(1.,j*.24,(steps-j+1)*.138)
                    for i in range(len(row)-1):
                        a,b=(prev[i][0]-px)/w,(prev[i+1][0]-px)/w
                        c,d=(row[i+1][0]-x)/width,(row[i][0]-x)/width
                        m.face((.74,.53,.31,weight),[prev[i],prev[i+1],row[i+1],row[i]],
                               [(a,prev[i][2]),(b,prev[i][2]),(c,z),(d,z)])
                prev,px,w=row,x,width
    return m


def debris():
    """Broken shafts, bindings and shield rims below the combat sightlines."""
    m=Part()
    rng=Random(578)
    for j in range(8):
        x=rng.uniform(-1.161,.919)
        z=-3.351+.898*j+.261*sin(j*1.234)
        span=rng.uniform(.336,.976)
        p=(x,.049,z)
        q=add(p,(span*.721*sin(j*2.387),.058,span))
        m.branch(BURNT,p,q,.051,.046,6,caps=True)
        m.branch(PLATE,q,add(q,(.063,.0,.123)),.086,.008,6)
        if j in (1,6):
            m.branch(IRON,(x,.019,z),(x,.079,z),.46,.436,10,caps=True)
            m.branch(LACQUER,(x,.076,z),(x,.103,z),.412,.361,10,caps=True)
            m.branch(BRONZE,(x,.093,z),(x,.147,z),.134,.079,8,caps=True)
        for k in range(3):
            s=rng.uniform(.047,.142)
            chipped(m,rng,(x+.456*sin(k*3.16+j),-.021,z+.23*cos(k)),s*1.37,s,s,SLATE)
    return m


def smoke():
    """Irregular tilted folds meet above each hot axle in a single draw."""
    m=Part()
    for i in range(3):
        a=tau*i/3
        def curl(u,v):
            r=(u-.5)*(.54+1.326*v)
            bend=v*.127*sin(11*v+i)
            return (-.341+r*cos(a)+bend,.274+v*(2.923+.454*cos(a)),.347+r*sin(a))
        cloth(m,SCORCH,4,9,curl)
    return m


def parts():
    return {"AshWreck":wreck(),"AshPavise":defence(),"AshShade":screen(),
            "AshTread":tracks(),"AshSplinters":debris(),"AshSmoke":smoke()}
