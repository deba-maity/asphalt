"""Shade and low cover at the end of the fawn's trail.

Build one connected fig rooted at the existing solid. A hedge at the
eastern edge conceals the fawn before it steps into the clear patch.
"""
from math import cos, sin, tau
from random import Random

from mesh import Part, add
from palace_garden import limb, smooth, spray
from wildfig import BARK, LOW, SAP, WOOD, shoot
from woodland import ginger
from rivers import tuft

# Coordinates relative to the snare mark (-23, 0, -42).
FOOT = (4.425,.0,-5.703)


def overhang(m,leaves):
    arm = [(4.236,1.811,-5.714,.284),(3.716,2.213,-5.608,.231),
           (3.082,2.417,-5.601,.192),(2.163,2.675,-5.691,.148),
           (1.691,2.686,-5.558,.126),(.919,2.552,-5.34,.107),(.133,2.492,-5.424,.083),
           (-.894,2.514,-5.316,.064),(-1.447,2.319,-5.283,.043),
           (-2.117,2.433,-5.17,.013)]
    limb(m,smooth(arm,3),WOOD,13,ridges=.093,phase=.49)
    for i,source in enumerate(arm[2:]):
        side = -1. if i%2 else 1.
        p = source[:3]
        q = add(p,(-.213,.061,.194*side))
        tip = add(q,(-.232,.168,.196*side))
        m.branch(SAP,p,q,.029,.024,5)
        m.branch(SAP,q,tip,.024,.01,5)
        for k in range(8):
            a = k*2.397
            spray(leaves,tip,a,-.213+.238*cos(k*5.133),.632,.244,1 if k%3 else 0,.743)
    for j in range(5):
        p = arm[3][:3]
        h = 1.041-.123*j
        rng = Random(j*11+52)
        pts = [(*p,.021)]
        for i in range(1,7):
            offset = (.046*sin(i*.946+j*1.01),-i*h/6,.038*cos(j+.231*i)+.042*j)
            q = add(p,offset)
            pts.append((*q,.017-.002*i))
            if i<4 or j%2:continue
            spray(leaves,q,rng.uniform(0,tau),-.109,.194,.081,1,.817)
        limb(m,pts,SAP,5)


def tree(m,leaves,rng):
    main = [(4.425,-.169,-5.703,.674),(4.447,.259,-5.659,.492),
            (4.461,1.173,-5.57,.361),(4.217,1.982,-5.6,.339),
            (4.156,3.091,-5.68,.293),(3.709,4.313,-6.067,.277),
            (3.983,5.561,-6.233,.193),(3.659,6.491,-6.507,.112),
            (3.233,7.417,-6.473,.066)]
    limb(m,smooth(main,3),BARK,21,ridges=.147,phase=.764)
    # Keep the narrow north-west passage under the roots clear for the fawn.
    for i in range(8):
        a = i*tau/8.+.119
        reach = rng.uniform(.89,1.327)
        if sin(a)<-.24 and cos(a)<.31:reach = .644
        with m.place(FOOT,a):
            rib = [(.0,1.066,.133,.151),(.084,.394,.336,.176),
                   (.126,.157,.551*reach,.146),(-.048,-.114,reach,.062)]
            limb(m,smooth(rib,3),LOW,8,flatten=True,phase=a)
    main_root = [(4.586,.786,-5.433,.193),(4.939,.411,-5.771,.146),
                 (5.111,.174,-6.331,.136),(5.279,.027,-7.011,.097),
                 (5.186,.066,-7.673,.077),(5.769,-.094,-8.203,.027)]
    limb(m,smooth(main_root,3),LOW,9,flatten=True)
    for i in range(10):
        p = main[4+i//3]
        a = i*2.41
        shoot(m,leaves,rng,(*p[:3],.624*p[3]),rng.uniform(2.39,3.64),a,
              rng.uniform(1.394,2.817))
    overhang(m,leaves)


def bed(rng):
    m = Part()
    for i in range(3):
        x = 3.419+.221*i
        z = -5.518+.137*sin(i*1.61)
        ginger(m,(x,-.016,z),.943-.114*i,1.24*i,False)
    for j in range(17):
        a = .396*j
        x = 4.591+1.25*cos(a)
        z = -5.779+.833*sin(a)
        if x<4.26 and z<-5.473:continue
        tuft(m,rng,(x,-.031,z),rng.uniform(.334,.724),11)
    return m


def parts():
    rng = Random(18373)
    trunk,leaves = Part(),Part()
    tree(trunk,leaves,rng)
    for i in range(21):
        p = (3.537+.957*sin(i*.211)**2,.13+.216*abs(sin(2.671*i)),-5.391+.304*sin(i*3.41))
        spray(leaves,p,.579+1.63*sin(i*3.36),.137+.289*cos(i),.571,.317,1,.766)
    return {"HindWood":trunk,"HindLeaves":leaves,"FawnCover":bed(rng)}
