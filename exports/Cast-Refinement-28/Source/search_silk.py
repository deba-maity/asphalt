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
            if upper and r['name'] not in ('Sushena','Nala','Nila'):
                # The armpit compresses as the hand rises. Stay on the
                # section that rotates rigidly with the upper arm.
                centre,half = .149,.017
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
    cloth_form = Crossing(torso) if M.turning_shoulder else torso
    fabric = sash(cloth_form,name,colour,gem,side)
    if cloth=='hide':
        cover(torso,side,gem,fabric)
        if r['action']=='club':
            from garrison import plates
            plates(M,name)
        if name=='Shatabali':
            bronze = M.material('Hammered nickel',tint('786f73'),.657,.332)
            rim = M.material('Silver trim',tint('a7a1ad'),.76,.324)
            for pr in M.j['meshes'][0]['primitives']:
                if pr.get('extras',{}).get('garment') not in ('Sun plate','Sun disk'):
                    continue
                surface = M.j['materials'][pr['material']]['name']
                if surface=='Burnished bronze':
                    pr['material'] = bronze
                if surface=='Temple gold':
                    pr['material'] = rim
    if (cloth in ('robe','silk') or name=='Nila') and name!='Mainda':
        necklet(torso,name,gem,fabric,False)
    guards(M,r,cloth,mats)
    anklets(M,3 if cloth!='band' else 2,gem)
    if name in ('Mainda','Dvivida') or M.turning_shoulder:
        fold(M,side,.28 if M.turning_shoulder else 1.)


def fold(M,side,amount):
    """Ease the crease at the armpit while retaining the woven edges."""
    # The weight change between the clavicle and the ribs can throw a kink
    # into the outer fold. Bow that edge in and off the torso before skinning.
    delta = amount*np.array([-.0134*side,.0016,.0069])
    for pr in M.j['meshes'][0]['primitives']:
        if pr.get('extras',{}).get('garment')!='Angavastra':
            continue
        a = pr['attributes']
        p,n = [M.arr(a[k]) for k in ('POSITION','NORMAL')]
        d = p-[.109*side,1.305,.157]
        q = d/np.square([.052,.047,.079])
        amount = np.exp(-np.sum(d*q,axis=1))
        slope = -2.*q*amount[:,None]
        n -= slope*(((n@delta)/(1.+slope@delta))[:,None])
        M.set(a['POSITION'],p+delta*amount[:,None])
        M.set(a['NORMAL'],n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1.e-9))


class Crossing:
    """Let silk slide over the clavicle when the chest turns under a raised arm."""
    def __init__(self,torso):
        self.torso = torso
        self.M = torso.M

    def sample(self,x,row):
        from pavana import ease
        depth,w = self.torso.sample(x,row)
        pull = ease(row,-.307,-.228)*ease(row,.111,.046)
        _,used = np.nonzero(w.reshape(-1,w.shape[-1]))
        active = np.unique(used)
        arc = w[:,:,active].copy()
        for _ in range(88):
            arc[1:-1] = .5*arc[1:-1]+.25*(arc[2:]+arc[:-2])
        for _ in range(31):
            arc[:,1:-1] = .5*arc[:,1:-1]+.25*(arc[:,2:]+arc[:,:-2])
            arc[:,0] = .5*(arc[:,0]+arc[:,1])
            arc[:,-1] = .5*(arc[:,-1]+arc[:,-2])
        w[:,:,active] += pull[:,:,None]*(arc-w[:,:,active])
        if getattr(self.M,'porter',False):
            # The load draws the clavicle forward over the middle rib fold.
            depth += .0053*np.exp(-((row+.065)/.058)**2-((x+.094)/.041)**2)
        return depth+.0031*pull,w
