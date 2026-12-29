"""Kabandha's fixed stance, searching turn and reach."""
from abyss import Metalwork, tooth, spline, surface, sample, euler
import numpy as np
from math import pi


def feet(m,mats):
    skin,ridge,amber,bronze,ivory,ink,gum,spark,pale,gold,lava,blood,onyx=mats
    g=Metalwork(m)
    for side in (-1.,1.):
        # Keep the foot on the floor while the spine twists between the knees.
        move=.212 if side<0 else -.192
        rings=np.array([
            [1.39,.0,.523,.23,.292],[1.39,.0,.522,.447,.548],
            [1.398,.043,.521,.492,.574],[1.411,.132,.467,.53,.615],
            [1.419,.288,.391,.492,.551],[1.438,.557,.406,.493,.539],
            [1.462,.728,.368,.541,.641],[1.474,.949,.174,.636,.788],
            [1.417,1.117,-.061,.682,.749],[1.203,1.429,-.251,.639,.712],
            [.954,1.627,-.322,.464,.496],[.78,1.79,-.266,.191,.253],
        ])
        rings[:,2]+=move*np.clip((1.38-rings[:,1])*1.176,0.,1.)
        x,y,z,rx,rz=sample(rings,np.linspace(.0,1.,99)).T[:,:,None]
        a=2*pi*np.arange(61)/61.
        p=np.stack([side*(x+rx*np.cos(a)),np.maximum(y,.0)+.0*a,z+rz*np.sin(a)],-1)
        g.grid(skin,p,surface(p,p-p.mean(1,keepdims=True)))
        g.oval(lava,[1.51*side,.921,.647+.65*move],[.491,.428,.387],37,22)
        for i in range(4):
            c=np.array([side*(1.013+.256*i),.195,.841-.051*i+move])
            end=c+[side*(i-1.3)*.068,-.008,.372]
            spline(g,skin,[c,end,end+[.0,-.012,.174]],[.169,.164,.124],24,15)
            g.oval(ridge,end+[.0,.114,.022],[.124,.068,.141],18,12)
            tooth(g,onyx,end+[.0,.0,.089],end+[side*.063,-.178,.461-.01*i],
                  [side*.021,.043,.051],.138)
        for j in range(2):
            t=np.linspace(.0,pi*2,75)
            c=np.array([side*1.439,.427,.401+move])
            q=c+np.stack([.533*np.cos(t),j*.127-.041*np.sin(t),.599*np.sin(t)],-1)
            g.wire(bronze,q,.059,11)
            g.wire(gold,q+[0.,(-1. if j==0 else 1.)*.043,.0],.021,9)
        for j in range(19):
            a=2*pi*j/19.
            center=c+[.579*np.cos(a),.062-.041*np.sin(a),.637*np.sin(a)]
            g.oval(onyx,center,.064,13,8)
            g.oval(bronze,center+[.034*np.cos(a),.0,.034*np.sin(a)],.044,12,7)
    g.finish(m.base,'Bent knees and feet')


def gesture(m,node,poses,slot='rotation'):
    u=np.linspace(.0,1.,106)
    # The incoming tangent at frame zero is also the outgoing tangent.
    keys=np.asarray([poses[-2],*poses,poses[1]],float)
    x=sample(keys,(u*(len(poses)-1)+1.)/(len(keys)-1))
    if slot=='rotation':x=np.array([euler(*row) for row in x])
    x[-1]=x[0]
    m.j['nodes'][node][slot]=x[0].tolist()
    m.track(node,slot,u*5.2,x)


def reach(m,joint,s,j):
    if s<0:
        keys=[
            [(2,4,-24),(3,7,-25),(2,13,-25),(3,15,-23),
             (-2,17,-20),(-1,11,-22),(2,6,-23),(2,4,-24)],
            [(4,-98,-8),(3,-101,-9),(1,-105,-11),(-8,-106,-9),
             (-12,-111,-3),(-11,-108,-4),(-3,-101,-7),(4,-98,-8)],
            [(11,-28,8),(16,-35,7),(11,-44,3),(4,-46,0),
             (-4,-37,-2),(4,-36,2),(9,-34,8),(11,-28,8)],
        ][j]
    else:
        keys=[
            [(-1,25,-22),(-4,28,-21),(-4,36,-18),(-1,34,-17),
             (1,19,-19),(-1,12,-22),(-3,14,-21),(-1,25,-22)],
            [(2,-89,1),(4,-86,4),(3,-82,6),(2,-91,2),
             (-3,-111,-2),(-6,-122,-4),(-5,-114,-2),(2,-89,1)],
            [(13,-31,3),(17,-27,7),(14,-27,11),(9,-32,7),
             (4,-21,2),(-4,-19,1),(2,-29,5),(13,-31,3)],
        ][j]
    gesture(m,joint,[(x,y*s,z*s) for x,y,z in keys])
