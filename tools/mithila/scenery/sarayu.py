"""Fifth gate of Kosala. Look through the torana along the trail to Sarayu.

Two posts and the four shaded pavilions use the exact existing foundations.
The elevated side beams span to the watch towers. There is no knee-high
fence across the village approach or the turn out of the cattle pasture.
"""
from math import pi, sin, cos
from random import Random

from mesh import Part, add, tint
from palace import (SAND, ROSE, CREAM, BRONZE, FRIEZE, GOLD, ROOF, WOOD,
                    arch, bracket, canopy, flower, molding, pavilion, shaft, urn)
from ashram import jar, GOURD, LATERITE
from rivers import creel

CLAY = ("cb733c", 0)
TEAL = ("215b57", 0)
BELL = ("b18432", 4)
LAC = ("872923", 0)


def bell(m,x,y,z,r):
    m.branch(BRONZE,(x,y,z),(x,y-r*.72,z),r*.089,sides=6)
    with m.place((x,y-r*1.27,z),scale=r):
        m.profile(BELL,0,0,[(-.457,.62),(-.34,.591),(-.08,.391),
                  (.376,.279),(.624,.091)],10)
        m.profile(GOLD,0,0,[(-.492,.641),(-.394,.671),(-.33,.603)],10)
        m.branch(BRONZE,(0,-.136,0),(0,-.593,0),.074,.146,6,caps=True)


def braid(m,dip,rest,depth,palette):
    rng = Random(7811)
    count = 58
    def sag(t):
        return (6.917*(t-.5), rest-4*dip*t*(1.-t),depth+.046*sin(t*13.1))
    for j in range(count):
        a,b = sag(j/count),sag((j+1)/count)
        radius = rng.uniform(.079,.128)
        hue = tint(palette[j//4%len(palette)],rng.uniform(.856,1.114))
        m.branch(hue,a,b,radius,radius*.841,6)
        if j%2:
            m.branch(hue,a,add(a,(.012,-.112,.019)),radius,radius*.227,5,caps=True)
        if j%5==2:
            bell(m,*a,.138)


def torana():
    m = Part()
    for sign in (-1,1):
        x = sign*3.55
        shaft(m,x,0,6.64,.293,True)
        with m.place((x,0,0)):
            molding(m,-.113,.54,.54,[(ROSE,.227,.28),(SAND,.14,.17),(GOLD,.059,.201)])
            for y in (1.138,4.758,5.774):
                m.profile(TEAL,0,0,[(y-.112,.342),(y+.074,.342)],12)
                m.profile(GOLD,0,0,[(y+.061,.37),(y+.118,.37)],12)
            for side in (-1,1):
                with m.place((0,0,0),pi if side<0 else 0.):
                    flower(m,(0,.736,.409),.247,9,True)
                    bracket(m,0,5.593,0,.977,1.177,BRONZE)
        urn(m,x,7.,0,1.51)
        # The existing watchtower starts at x=7.73. Seat the side arcade
        # in its front corner, behind the limit of the walkable ground.
        shaft(m,8.361*sign,0.,6.14,.392,True)
        with m.place((8.361*sign,0.,0.)):
            molding(m,-.107,.819,.877,[(ROSE,.213,.313),(FRIEZE,.294,.197),
                    (GOLD,.073,.21)])
            m.box(SAND,(sign*.264,3.287,.414),(.724,6.59,1.183),bevel=.076)
            for level in (1.14,5.71):
                m.box(FRIEZE,(sign*.225,level,.236),(.886,.401,1.647),repeat=4)
        for d in (-1,1):
            m.branch(BRONZE,(x,5.663,.229*d),(x*.968,5.71,.512*d),
                     .102,.086,sides=8,caps=True)
        for side in (-1,1):
            with m.place((sign*5.984,.0,.176*side)):
                arch(m,4.936,4.399,1.41,.339,ROSE,5)
        with m.place((sign*5.984,0.,.0)):
            molding(m,5.87,5.229,.721,[(CREAM,.241,.11),(FRIEZE,.354,.173),
                    (ROOF,.171,.719),(GOLD,.044,.762)])
            for j in (-1,0,1):
                urn(m,1.35*j,6.639,0,.621,True)
    arch(m,7.13,4.031,2.09,.716,SAND,7)
    molding(m,6.214,7.759,.831,[(FRIEZE,.416,.114),(CREAM,.151,.247),
            (ROOF,.199,.821),(GOLD,.063,.938)])
    for side in (-1,1):
        with m.place(yaw=0 if side<0 else pi):
            flower(m,(0.,6.591,.907),.722,18,True)
            for j in (-1,1):
                for i in range(4):
                    x = j*(1.159+.597*i)
                    flower(m,(x,6.434,.491),.191,7)
                for x,y,r in [(2.143,5.912,.283),(2.899,5.611,.401)]:
                    flower(m,(j*x,y,.429),r,10,True)
        for j in (-1,1):
            urn(m,1.922*side+j*.449,7.,0.,.866,True)
    with m.place((0,7.,0)):
        canopy(m,1.194,.883,ROOF,12)
    # The two garlands hang at different depths, clear of the entrance.
    braid(m,1.58,5.71,.522,[CLAY,CREAM,LAC])
    braid(m,1.168,5.591,-.404,[LAC,CLAY,CLAY,CREAM])
    return m


def rest_house():
    m = Part()
    with m.place(scale=1.368):
        pavilion(m,SAND,ROOF,False)
    # Loaves, rope and filled water jars rest in the shade. The dais top is
    # 40 cm above the trail, just under the foot of the carved columns.
    with m.place((0,.398,0)):
        m.box(TEAL,(-.119,.034,.0),(2.727,.057,1.94),bevel=.087)
        for side in (-1,1):
            m.box(FRIEZE,(.0,.067,side*.772),(2.438,.019,.123),repeat=7)
        for i in range(3):
            jar(m,(-1.974+.644*i,.0,-1.034),1.727-.124*i,GOURD if i!=1 else LATERITE)
        creel(m,(1.36,.0,-.316),1.063)
        creel(m,(1.564,.0,.581),.836)
        m.box(WOOD,(0,.274,-1.947),(3.117,.541,.507),bevel=.051)
        for j in range(8):
            m.box(CREAM,((j-3.5)*.33,.259,-1.673),(.177,.303,.081),bevel=.04)
    return m


def parts():
    return {"FifthGate":torana(), "WaterHouse":rest_house()}
