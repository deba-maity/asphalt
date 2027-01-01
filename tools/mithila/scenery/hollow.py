"""Viradha's hollow and the fallen sal on the forest approach."""
from math import sin, cos, tau
from random import Random

from mesh import Part, add, mul, sub, tint
from palace_garden import smooth, limb
from forestpass import joint, sprout
from woodland import fern, ginger

BARK = ("855d47", 3)
BURL = ("6f4f36", 3)
WOOD = ("d5aa77", 3)
MOSS = ("797a38", 14)
GNEISS = ("8d7760", 14)
SHALE = ("654e4a", 14)
GOLD = ("c78439", 4)
HEMP = ("d79749", 5)
HIDE = ("b69271", 3)
DARK = ("452e33", 3)
VINE = ("484b2e", 3)
LEAF = ("728443", 8)
BONE = ("d9b988", 0)


def creeper(m, rng, start, drop, steps=11):
    knots = []
    phase=rng.uniform(.0,6.28)
    for i in range(steps):
        t=i/(steps-1)
        p=add(start,(.112*sin(phase+t*6.821),-drop*t,.077*sin(1.7*t+phase)))
        knots.append((*p,.033-.027*t))
        if i<2 or i%3==1:
            continue
        side=.197*(1 if i%2 else -1)
        tip=add(p,(side,-.302,.073))
        left=add(p,(side*.768,-.072,.113))
        right=add(p,(side*.213,-.171,-.037))
        centre=add(p,(side*.459,-.122,.114))
        ring=[p,left,tip,right]
        for j in range(4):
            face=[ring[j],centre,ring[(j+1)%4]]
            m.face(LEAF,face,shade=(.741,1.,.583))
            m.face(LEAF,face,reverse=True,shade=(.794,.943,.532))
    limb(m,knots,VINE,5)


def span():
    m=Part()
    rng=Random(17218)
    # A trunk has lodged on the unbroken stump across the path.
    # The sag and roll are modelled in the timber, not in a flat strip.
    main=[(-4.773,-.411,.0,.916),(-4.467,2.467,-.233,.749),
          (-3.816,4.711,.146,.696),(-3.207,5.738,.163,.624),
          (-1.664,6.169,-.087,.508),(.281,6.414,-.313,.461),
          (2.312,6.117,-.147,.367),(4.114,5.613,.172,.282),
          (5.439,5.199,.471,.153),(6.291,4.962,.836,.061)]
    right=[(4.717,-.461,-.132,1.244),(4.543,1.363,.0,.787),
           (4.084,3.211,.423,.614),(4.227,5.347,.318,.539),
           (4.484,6.117,.311,.436),(5.311,7.325,.211,.377),
           (6.734,7.818,.087,.143)]
    for curve in (main,right):
        limb(m,smooth(curve,5),BARK,16,ridges=.154)
    for sign in (-1,1):
        base = sign*4.638
        for j in range(8):
            a = tau*j/8
            dx,dz = sin(a),cos(a)
            points=[(base+.121*dx,2.353,-.051,.337),(base+.654*dx,1.249,.56*dz,.311),
                    (base+1.143*dx,.477,1.151*dz,.326),(base+1.687*dx,.146,1.718*dz,.174),
                    (base+1.983*dx,-.227,2.161*dz,.032)]
            limb(m,smooth(points,4),tint(BURL,rng.uniform(.821,1.218)),9,ridges=.131,flatten=True,phase=a)
        # Branch axes are sampled on the actual bent trunk. The left
        # trunk has rolled over and its high junction is now well inboard.
        for j in range(3 if sign<0 else 2):
            p=(main if sign<0 else right)[j+2][:3]
            q=add(p,(sign*rng.uniform(1.12,2.33),rng.uniform(.0,.814),rng.uniform(-.811,.412)))
            r=add(q,(sign*rng.uniform(.671,1.137),rng.uniform(.417,1.33),rng.uniform(-.823,.23)))
            tip=add(r,(sign*rng.uniform(.269,1.411),rng.uniform(.117,.93),rng.uniform(.287,.864)))
            limb(m,smooth([(*p,.334),(*q,.173),(*r,.091),(*tip,.021)],4),BARK,9)
            creeper(m,rng,q,1.243+.358*j)
            for k, fork in enumerate((q,r,tip)):
                s=1 if k%2==0 else -1
                bend=add(fork,(sign*.28,.373,s*.582))
                end=add(bend,(sign*.631,.291,s*.333))
                limb(m,smooth([(*fork,.061),(*bend,.034),(*end,.006)],3),BARK,6)
                sprout(m,rng,bend,1.393,9)
                fern(m,end,1.432,sign*k+.117*j,True)
    cable = smooth(main,4)
    for j in range(17):
        a = j/16.
        p=cable[12+j][:3]
        fall = .341+abs(a-.46)*3.223+rng.uniform(.21,.918)
        creeper(m,rng,p,min(fall,p[1]-4.057))
        if j%3==1:
            fern(m,add(p,(-.087,.186,.0)),1.517,j*.683,True)
    for side in (-1.,1.):
        for j in range(6):
            fern(m,(side*(4.529+.386*cos(j)),-.023,1.578*sin(j)),1.137+.461*sin(j*2.34),j*1.367)
        p=(main if side<0 else right)[2][:3]
        stem=add(p,(side*.04,1.837,-1.006))
        limb(m,smooth([(*p,.354),(*stem,.173),(*add(stem,(side*.94,.94,-1.47)),.033)],3),BARK,9)
    return m


def abutment():
    m=Part()
    rng=Random(8672)
    for i in range(6):
        x,z=1.016*(i-2.5),.611*sin(.971*i)
        h=1.134+1.32*abs(cos(.673*i))
        joint(m,rng,(x,-.306,z),1.291,h,1.744,1.384*i,GNEISS,True)
        for j in range(3):
            p=(x+(j-1)*.571,-.211,z+1.215+.612*sin(i*1.56+j))
            joint(m,rng,p,.791,h*.436,.731,.983*j,SHALE,j%2==0,True)
        if i%2:
            fern(m,(x,-.086,z+2.411),1.418,.194*i)
        else:ginger(m,(x,.433,z+1.81),1.117,i*.314,True)
        sprout(m,rng,(x,h*.662,z+.716),.96,7)
    return m


def lair():
    # Deep, open-front cleft. The top of the shelf stands out above
    # the eye-line, but the central opening is never closed by stones.
    rng=Random(6382)
    m=Part()
    for i in range(15):
        a=tau*(.108+.784*i/14)
        p=(7.712*sin(a),-.743,6.157*cos(a))
        h=4.37+2.784*abs(sin(a*.911))+rng.uniform(-.46,.723)
        joint(m,rng,p,2.617,h,2.74,a+.334,SHALE,i%3==0)
        joint(m,rng,(p[0]*.812,-.42,p[2]*.881),1.931,1.641+1.333*abs(sin(a*2.321)),1.731,a,GNEISS,True)
        if i%2:creeper(m,rng,(p[0]*.811,h*.794,p[2]*.721),rng.uniform(1.74,3.941))
    for i in range(7):
        x,z=(i-3)*1.873,-4.611+.32*cos(2.673*i)
        joint(m,rng,(x,4.743+.33*sin(i*2.173),z),2.664,2.487,4.376,i*.143,MOSS,i%3!=0)
        for n in range(3):
            p=(x-.511+.614*n,5.391,z+3.911+.328*sin(x+n))
            creeper(m,rng,p,1.273+rng.uniform(.0,1.671))
        fern(m,(x,6.694,z+1.032),1.613,i*2.125,True)
    return m


def camp():
    # A single abandoned watch, with a split drum, bindings and a pair
    # of antlers. No interactive objects are hidden among these pieces.
    rng=Random(42431)
    m=Part()
    m.profile(DARK,0.,0.,[(-.018,.313),(.134,.413),(.371,.394),(.586,.311)],17,caps=True)
    for h in (.071,.467,.541):
        m.profile(GOLD,0.,0.,[(h,.401),(h+.046,.381)],17)
    for j in range(13):
        a=j*tau/13.
        p=(.383*cos(a),.091,.383*sin(a))
        q=(.41*cos(a+.27),.501,.41*sin(a+.27))
        r=(.383*cos(a+.47),.091,.383*sin(a+.47))
        m.branch(HEMP,p,q,.011,.011,5)
        m.branch(HEMP,q,r,.011,.011,5)
        if j not in (1,2,3):
            m.face(HIDE,[(.0,.564,.0),(.376*cos(a+.484),.582,.376*sin(a+.484)),
                         (.376*cos(a),.582,.376*sin(a))])
    for side in (-1,1):
        with m.place((-.07,.0,.827),yaw=.413):
            p=(side*.034,.023,.0)
            q=(side*.341,.104,-.056)
            r=(side*.691,.187,.057)
            end=(side*.816,.173,.291)
            limb(m,smooth([(*p,.084),(*q,.046),(*r,.027),(*end,.004)],4),BONE,9)
            for j in range(3):
                v=add(q,mul(sub(r,q),j*.325))
                tip=add(v,(-side*.131,.192+.061*j,.214+.084*j))
                limb(m,smooth([(*v,.024),(*add(v,(side*.029,.147,.083)),.016),(*tip,.003)],3),BONE,6)
    for j in range(11):
        a=tau*j/11
        p=(-1.109+.54*cos(a),-.068,.183+.418*sin(a))
        joint(m,rng,p,.214,.266,.177,a,SHALE,False,True)
        if j%3==0:
            m.branch(BARK,(-.803,.041+.0034*j,.36*sin(j)),(-1.481,.091+.0034*j,.37*cos(a)),.063,.041,7,caps=True)
    return m


def parts():
    return {"TangledSal":span(),"GneissRoots":abutment(),"DarkCleft":lair(),"LostDrum":camp()}
