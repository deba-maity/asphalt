"""River plants for the crossings. Vertex colours carry the natural variation.

One two-sided material draws the folded blades, seed heads and flowers.
The local Y coordinate keeps each stem rooted and the pads move with the
water. No billboards or per-plant animation tracks.
"""
from math import cos, sin, tau, pi
from random import Random
import numpy as np


def leaf(s, points, rgb, light, floating=False):
    slots=s.zones[s.zone]['rushes'][3]
    begin=len(slots)
    s.face('rushes',points)
    if len(slots)==begin:
        return
    order=[0,1,2] if len(points)==3 else [0,1,2,0,2,3]
    colour=np.array(rgb)/255.
    for n,i in enumerate(order):
        slots[begin+n]=list(np.minimum(1.,colour*light[i]))+[.9 if floating else .24]


def ray(a):
    return np.array([cos(a),.0,sin(a)])


UP=np.array([.0,1.,.0])


def banks(s):
    rng=Random(7639)
    for i in range(9):
        t=rng.uniform(.08,.99)
        root=np.array([-1.782+i*.416+rng.uniform(-.15,.15),-.073,rng.uniform(-.28,.28)])
        h=rng.uniform(.45,.84)*(.54+.46*t)
        colour=rng.choice([(153,157,63),(129,151,72),(174,169,81),(126,153,87)])
        for j in range(9):
            a=j*2.399963+rng.uniform(-.54,.54)
            d=ray(a)
            w=ray(a+1.48)*rng.uniform(.012,.028)
            p=root+rng.uniform(.008,.09)*d
            rise=rng.uniform(.61,1.07)*h
            lean=rng.uniform(.16,.81)
            q=p+(UP*.58+.31*lean*d)*rise
            r=p+(UP*(1.-lean*.42)+lean*d)*rise
            leaf(s,[p-.64*w,p+.64*w,q+w,q-w],colour,[.28,.41,.816,.694])
            leaf(s,[q-w,q+w,r],colour,[.694,.816,1.214])
        if i%3!=0:
            continue
        # One tall flowering culm rises from the leaves.
        d=ray(2.04*i)*.013
        top=root+UP*(h*1.1)+d*3.5
        for axis in (ray(.26),ray(1.83)):
            leaf(s,[root-axis*.008,root+axis*.008,top+axis*.004,top-axis*.004],
                 (171,172,103),[.281,.422,1.14,1.])
        for j in range(8):
            angle=j*2.396
            w=ray(angle+1.55)*.012
            base=top+UP*(j*.015)
            tip=base+ray(angle)*(.074-j*.008)+UP*.073
            leaf(s,[base-w,base+w,tip],(221,188,129),[.64,.83,1.12])


def flower(s,centre,size,angle):
    # The cup folds in on the warmer inner whorl. A slightly lighter
    # midrib running up each petal survives the smaller screen sizes.
    palette=[(209,70,84),(246,119,135),(255,189,170)]
    for ring in range(3):
        count=8-ring
        for j in range(count):
            a=angle+tau*j/count+ring*.418
            n=ray(a)
            w=ray(a+pi*.5)*size*(.32-.053*ring)
            p=centre+size*.13*n
            q=centre+size*((.59-.152*ring)*n+(.23+.117*ring)*UP)
            tip=centre+size*((1.-.287*ring)*n+(.484+.275*ring+.083*sin(a*3.))*UP)
            fold=q+.146*size*UP
            base=[.447,.607,.714][ring]
            leaf(s,[p,q-w,tip,fold],palette[ring],[base,.907,1.14,.94],True)
            leaf(s,[p,fold,tip,q+w],palette[ring],[base,.94,1.14,.78],True)
    for j in range(7):
        d=ray(tau*j/7)*size
        e=ray(tau*(j+1)/7)*size
        c=centre+UP*size*.759
        leaf(s,[c+.22*d,c+.22*e,c+.123*size*UP],(249,188,55),[.927,1.,1.13],True)


def lotuses(s):
    rng=Random(63703)
    for i in range(10):
        centre=np.array([-1.22+.6*(i//2),rng.uniform(.007,.016),(-1)**i*rng.uniform(.18,.66)])
        centre+=ray(2.41*i)*rng.uniform(.04,.171)
        radius=rng.uniform(.151,.262)
        colour=rng.choice([(75,117,70),(91,139,72),(119,148,87),(65,124,89)])
        for j in range(13):
            def edge(k):
                a=2.15*i+k*(tau-.374)/13.
                return centre+radius*(ray(a)*(1.+.072*sin(3.*a))+UP*(.065+.049*cos(5.*a)))
            light=.914+.108*cos(tau*j/13+2.15*i)
            leaf(s,[centre,edge(j+1),edge(j)],colour,[.66,light*1.07,light],True)
        if i in (1,4,8):
            flower(s,centre+UP*.056+ray(i*2.15)*.087,rng.uniform(.107,.148),i*1.22)


def palace_lily(s,x,z,i):
    radius=.298+.063*sin(2.26*i)
    p=np.array([x,.171+.0027*(i%4),z])
    colour=[(85,126,84),(103,134,71),(88,134,91),(66,102,74)][i%4]
    for j in range(16):
        def edge(k):
            a=(tau-.41)*k/16.+3.1*i
            return p+radius*(ray(a)*(1.+.044*cos(a*3.))+UP*(.11+.068*sin(7.*a)))
        leaf(s,[p,edge(j+1),edge(j)],colour,[.678,1.083,.921],True)
    if i%3==1:
        flower(s,p+UP*.072+ray(i*3.1)*.092,.195+.024*cos(i*1.76),i*1.72)
