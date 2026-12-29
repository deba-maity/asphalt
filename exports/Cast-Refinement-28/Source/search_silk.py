"""Drapery and fitted jewellery for the field parties."""
from math import sin, cos, pi
import numpy as np

from atelier import Metalwork, tint
from pavana import arm_section
from vanara_silk import Torso, anklets, sash, necklet, cover


def guards(M,r,cloth,mats):
    old,gold,glint,gem,_,lining = mats
    core = M.material('Forge | strap',tint('57261a' if cloth=='hide' else r['skirt']),.017,.618)
    for side,d in (('l',1.),('r',-1.)):
        for upper in (True,False):
            if upper and (cloth=='band' or (cloth=='robe' and d<0.)):
                continue
            g = Metalwork(M)
            centre,half = (.14,.019) if upper else (.123,.028 if cloth=='hide' else .022)
            radius = arm_section(M,d,upper,centre,half)
            def circle(t,h,pad=.0):
                return radius(t,h,pad+(.0017 if upper else .0002-.0018*h))
            a = np.linspace(0.,pi*2,69)
            for h in np.linspace(-1.,1.,14):
                g.wire(core,[circle(t,h) for t in a],.00427,7)
            for h in (-1.,-.78,.78,1.):
                g.wire(gold if abs(h)>.84 else glint,[circle(t,h,.0039) for t in a],
                       .00324 if abs(h)>.84 else .0019,7)
            n = 14 if upper else 11
            for i in range(n):
                t = 2.*pi*i/n
                if cloth=='hide':
                    for f in (-1.,1.):
                        g.wire(gold,[circle(t+f*h*.156,h,.0044) for h in np.linspace(-.76,.76,9)],.00187,6)
                else:
                    g.wire(gold,[circle(t+.91*pi/n*cos(v),.567*sin(v),.00431)
                                 for v in np.linspace(.0,2.*pi,17)],.00167,6)
                g.oval(old,circle(t,.0,.00429),.00587,11,7)
                g.oval(gem if i%2 else glint,circle(t,.0,.00783),.00397,11,7)
            node = ('upperarm_' if upper else 'Forearm3_')+side
            g.finish(M.attach(node),'Fitted band '+node)


def costume(M,r,cloth,mats):
    name = r['name']
    gem = mats[3]
    torso = Torso(M)
    side = 1. if r['var']%2 else -1.
    colour = {'Nala':'a14819'}.get(name,r['skirt'])
    fabric = sash(torso,name,colour,gem,side)
    if cloth=='hide':
        cover(torso,side,gem,fabric)
    if cloth in ('robe','silk') or name=='Nila':
        necklet(torso,name,gem,fabric,False)
    guards(M,r,cloth,mats)
    anklets(M,3 if cloth!='band' else 2,gem)
