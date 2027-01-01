"""Rain-cut banks above Sutikshna's cottages and the broken homestead.

Each bank is a closed mound with a steep face and a sodded crest. The
base starts below the road. The near lip folds around outcrops, and
short branches and grasses tie the eroded rim into the surrounding soil.
"""
from math import cos, sin
from random import Random

from mesh import Part, tint
from rivers import tuft, stone
from woodland import ledge, fern, ginger
from forestpass import sprout, joint

MOSS = ('68783d',14)
SOD = ('59622f',14)
PEAT = ('5b5031',14)
SEAM = ('845536',14)
MUD = ('775444',14)
LOAM = ('a97c53',14)
DARK = ('634b41',14)


def ground(x):
    height = 3.63-.637*sin(.527*x)+.241*sin(1.141*x)+.119*cos(1.461*x)
    shoulder = .786+.29*cos(.763*x)+.267*sin(1.511*x)+.371*sin(.341*x)
    end = min(1.,(8.93-abs(x))*.268)
    return height*end,shoulder*end


def bluff():
    m = Part()
    profile = [
        (-.11,1.462,PEAT),(.109,.917,SOD),(.174,.394,PEAT),(.341,.211,SEAM),
        (.523,-.074,LOAM),(.627,-.567,DARK),(.632,-.431,PEAT),(.691,-.428,SEAM),
        (.771,-.577,SEAM),(.841,-.314,MUD),(.888,-.257,SOD),(.929,-.316,SOD),
        (1.,-.987,MOSS),(.896,-1.779,MOSS),(.719,-2.451,SOD),
        (.461,-3.069,PEAT),(.196,-3.677,PEAT),(-.16,-4.013,MUD)]
    prev = []
    for i in range(49):
        x = (i-24)*.36
        h,z = ground(x)
        smear = .204*cos(2.317*x)+.219*sin(.391*x)
        rim = []
        for j,(y,d,_) in enumerate(profile):
            level = h*y+.096*sin(j*1.746+3.317*x)
            if j==0 or j+1==len(profile):level=-.414
            run = .463+.53*min(1.,max(.0,h*.381))
            drift = sin(.154*x+.717*j)*.063
            rim.append((x+drift,level,z+smear*y+d*run))
        if prev:
            for j in range(len(rim)-1):
                a = min(1.,.611+.43*profile[j][0])
                b = .662 if j in [4,6,8] else min(1.,a+.126)
                shade = .927+.091*sin(i*2.497+j*.724)+.041*cos(4.241*i)
                m.face(tint(profile[j][2],shade),[prev[j],rim[j],rim[j+1],prev[j+1]],
                       shade=(a,a,b,b))
        if i in (0,48):
            p = (x,.011,z-.413)
            for j in range(len(rim)):m.face(SOD,[rim[j-1],rim[j],p],reverse=i==48)
        prev = rim
    return m


def spur():
    m = bluff()
    rng = Random(2114)
    for j in range(13):
        x = (j-6)*1.251
        h,z = ground(x)
        size = rng.uniform(.76,1.476)
        height = h*rng.uniform(.477,.831)
        # Short shelves break up the talus without tall, pointed pillars.
        joint(m,rng,(x,-.173,z-.111),size,height+.293,.867*size,
              .137*j,rng.choice([DARK,LOAM,SEAM]),mossy=True)
        dx,dz = x+rng.uniform(-.611,.311),z+rng.uniform(.271,1.116)
        ledge(m,rng,(dx,.113,dz),(.774*size,.651*size,.58*size),
              rng.choice([PEAT,SEAM,DARK]),count=7,simple=True)
        p = (dx+.493*size,.013,dz+.491*size)
        if j in [2,5,9,11]:fern(m,p,.961,.314*j,True)
        else:sprout(m,rng,p,.726)
        for i in range(3):
            a = 2.41*i
            stone(m,rng,(p[0]+.163*cos(a),.0,p[2]+.167*sin(a)),(.184,.101,.098),5)
            tuft(m,rng,(x+.487*cos(a),.061,z+1.319+.267*sin(a)),.33,6)
        if 1<=j<=11:
            # Weathering has exposed a second, rounder bed at the crest.
            wide = rng.uniform(.668,1.017)
            # Close the exposed underside of the outer shoulders. The
            # spur ends are much more steeply graded than its centre.
            shoulder = j in (1,2,10,11)
            high = 1.731 if shoulder else 1.49
            lift = .037 if shoulder else .137+.173*sin(1.711*j)
            joint(m,rng,(x,h+lift-high,z-1.044),wide,high,.867*wide,
                  .413*j,SEAM if j%3 else PEAT,mossy=True,small=True)
            if j%2:
                ginger(m,(x,h+lift-.201,z-.937),.963,.71*j,False)
            else:
                fern(m,(x,h+lift-.237,z-.873),.911,.416*j,True)
            tuft(m,rng,(x+.187,h+lift-.211,z-.511),.611,8)
    return m


def fringe():
    """Rain has cut down the bank leaving small, irregular steps of soil."""
    m = Part()
    rng = Random(4173)
    for i in range(9):
        x = (i-4)*.681
        z = .721*cos(1.471*i)+.341*cos(3.311*i)
        h = rng.uniform(.292,.957)
        ledge(m,rng,(x,.0,z),(.786,h,.684),MUD if i%3 else SOD,count=7,simple=i%2==0)
        tuft(m,rng,(x,.0,z+.671),h*.581,6)
        sprout(m,rng,(x-.384,.047,z+.537),.327,6)
        if i%2:ginger(m,(x+.477,.031,z+.412),.74,3.127*i,i==1)
    fern(m,(.467,.0,.021),.911,.147,True)
    return m


def parts():
    return {'DrySpur':spur(),'StormRun':fringe()}
