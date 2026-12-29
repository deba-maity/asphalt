"""Jambavan's planted paws, guard hairs and palm claws."""
from math import cos, sin, pi
import numpy as np

from armour import arc
from atelier import Metalwork, norm, tint
from coif import Curl
from locks import sample
from vayu import ramp, smooth


# The foot joint rests on the same incline as the source toes. Work in
# horizontal sections first, then return to the unrotated bind frame.
ANGLE = 11.96*pi/180.
LEVEL = np.array([[1.,0.,0.],[0.,cos(ANGLE),sin(ANGLE)],[0.,-sin(ANGLE),cos(ANGLE)]])


def shape(M,skin):
    a = skin['attributes']
    p = M.arr(a['POSITION']).copy()
    x,y,z = p.T.copy()
    # Smooth into the lower belly so the waist still clears the girdle.
    barrel = np.exp(-((y-1.22)/.256)**2-(x/.277)**2)*ramp(y,.987,1.093)
    p[:,2] += .037*barrel*ramp(z,.03,.13)
    p[:,0] += .025*barrel*np.tanh(x/.071)
    back = np.exp(-((y-1.13)/.163)**2)*(1.-ramp(abs(x),.033,.237))
    p[:,2] -= .046*back*(1.-ramp(z,-.028,.014))
    # Enlarge the metacarpals, retaining the grip solve on the long fingers.
    paw = ramp(abs(x),.622,.717)*(1.-ramp(abs(x),.765,.819))*ramp(y,1.27,1.361)
    p[:,1] += .123*paw*(y-1.445)
    p[:,2] += .089*paw*(z+.014)
    # Carry the breadth of the paw through the ankle to the calf.
    ankle = ramp(y,.079,.161)*(1.-ramp(y,.247,.419))
    p[:,0] += .169*ankle*(x-.183*np.sign(x))
    p[:,2] += .157*ankle*(z+.049)
    for d in (-1.,1.):
        zone = (x*d>.0)&(y<.261)
        origin = np.array([.183*d,.14,-.055])
        foot = (p[zone]-origin)@LEVEL.T
        u,v,w = foot.T.copy()
        low = 1.-ramp(v,-.032,.094)
        toes = ramp(w,.054,.146)
        foot[:,0] *= 1.+low*(.27-.34*toes)
        foot[:,1] += (.021*low+.006*toes)
        foot[:,2] -= .371*np.maximum(.0,w-.047)
        p[zone] = origin+foot@LEVEL
    M.set(a['POSITION'],p)
    faces = M.arr(skin['indices']).reshape(-1,3)
    M.set(a['NORMAL'],smooth(p,faces,M.arr(a['NORMAL'])))
    return p


def welt(g,mat,axis,sections):
    # Round in cross section and load the pads at the plane of the ground.
    t = np.linspace(-pi,pi,52,endpoint=False)
    w,cx,cy,rx,ry = sample(np.asarray(sections,float),np.linspace(0.,1.,36)).T[:,:,None]
    x = cx+rx*np.sin(t)
    y = cy+ry*np.cos(t)
    y = np.maximum(y,-69.66)+.00058*x*x
    points = (np.stack([x,y,w+0*t],-1)@axis)*.001
    around = np.roll(points,-1,1)-np.roll(points,1,1)
    g.grid(mat,points,norm(np.cross(np.gradient(points,axis=0),around)))


def plant(M,side,black,horn,pad):
    d = 1. if side=='l' else -1.
    frame = M.attach('foot_'+side)
    g = Metalwork(M)
    # A long, broad sole. It rises into the heel with no second row of toes.
    welt(g,black,LEVEL,[[-72,0,-14,1,1],[-68,0,-14,29,29],[-53,0,-12,51,48],
        [-25,0,-9,59,67],[6,0,-6,65,72],[42,0,-9,69,68],
        [87,0,-19,75,58],[133,0,-24,81,54],[161,0,-27,79,45],
        [181,0,-31,65,41],[198,0,-34,49,32],[203,0,-37,2,2]])
    c = Curl(M,dict(var=246 if d>0. else 608,grey=.02))
    c.mats = [black]*4
    rng = c.seed
    for i in range(-2,3):
        x = 32.5*i*d
        z = 203.-4.2*i*i-3.1*i
        r = 20.-.7*i*i-.5*i
        welt(g,pad,LEVEL,[[z-51,x*.912,-31,.6,.6],[z-46,x*.912,-35,12,17],
              [z-22,x*.94,-36,r,31],[z,x,-37,r+2.,36],[z+17,x*1.018,-36,r,32],
              [z+26,x*1.027,-36,14,23],[z+32,x*1.041,-35,.8,1.]])
        line = [[x,-18,z+12],[x*1.03,-19,z+27],[x*1.061,-29,z+45],
                [x*1.082,-46,z+54],[x*1.09,-64,z+59]]
        arc(g,horn,np.asarray(line)@LEVEL*.001,[.0101,.0098,.0079,.0042,.00017],11,17)
        for j in range(31):
            dx = rng.uniform(-12.,12.)
            dz = rng.uniform(-34.,-4.)
            h = rng.uniform(17.,31.)
            path = [[x+dx,-20.,z+dz],[x+dx,-5.,z+dz+.43*h],
                    [x+dx*1.21,-4.,z+dz+h],[x+dx*1.36,-13.,z+dz+1.57*h]]
            c.lock(np.asarray(path)@LEVEL,[.76,1.83,1.03,.042],0,9,1,4)
    for i in range(213):
        a = rng.uniform(-pi,pi)
        x = 57.*sin(a)
        z = 46.+84.*cos(a)
        y = rng.uniform(6.,40.)-21.*cos(a)
        h = min(rng.uniform(31.,78.),y+65.)
        path = [[x*.63,y,z*.71],[x,y-.28*h,z],[x*1.19,y-.69*h,z+23.*cos(a)],
                [x*1.28,y-h,z+29.*cos(a)]]
        c.lock(np.asarray(path)@LEVEL,[.74,2.1,1.7,.012],0,10,0,4)
    g.finish(frame,'Planted paw')
    c.finish(frame)


def paws(M):
    horn = M.material('Weathered horn',tint('724b35'),.013,.71)
    root = M.material('Dark keratin',tint('392218'),.008,.67)
    black = M.material('Sloth bear | paw',tint('2f1d19'),.0,.762)
    pad = M.material('Sloth bear | toe pad',tint('221715'),.02,.711)
    for side,d in [('l',1.),('r',-1.)]:
        plant(M,side,black,horn,pad)
        for i,finger in enumerate(['index','middle','ring','pinky','thumb']):
            node = finger+'_04_leaf_'+side
            g = Metalwork(M)
            # These are the very tips. The curved horn grows out of the nail
            # bed and folds beside the palm when the staff is held.
            scale = (1.,1.04,.98,.84,.89)[i]
            path = [[-18.,4.,.0],[-2.,5.,.0],[9.,4.,.0],
                    [19.,-.5,.0],[25.,-8.,.0],[27.,-16.,.0]]
            if side=='r':
                scale *= .72
            if i==4:
                scale *= .84
            g.oval(root,[-.006*d*scale,.004*scale,.0],np.array([.014,.0083,.0084])*scale,18,10)
            arc(g,horn,np.array(path)*[d,1.,1.]*.001*scale,
                np.array([5.8,8.1,7.1,4.8,2.5,.11])*.001*scale,11,14)
            g.finish(M.attach(node),'Distal claw')


def bindings(M,mats,seed):
    from pavana import arm_section
    from vanara_silk import anklets
    old,gold,light,gem,hide,lining = mats
    anklets(M,3,gem)
    for side,d in (('l',1.),('r',-1.)):
        # The upper arm carries the commander's solitary band. Double the
        # engraved edging on the wrists, inlaid over dark dyed hide.
        for upper in ((True,False) if d>0. else (False,)):
            g = Metalwork(M)
            centre,half = (.14,.021) if upper else (.124,.026)
            radial = arm_section(M,d,upper,centre,half)
            def ring(a,h,pad=.0):
                seat = .0021 if upper else .00048-.0012*h
                return radial(a,h,pad+seat)
            density = 16 if upper else 12
            angle = np.linspace(.0,pi*2,73)
            for h in np.linspace(-1.,1.,14):
                g.wire(seed if upper else hide,[ring(t,h) for t in angle],.00486,7)
            for h in (-1.,-.82,.82,1.):
                g.wire(gold if abs(h)>.9 else light,[ring(t,h,.004) for t in angle],
                       .00391 if abs(h)>.9 else .00197,8)
            for j in range(density):
                a = 2.*pi*j/density
                v = np.linspace(-pi,pi,22)
                g.wire(gold,[ring(a+pi/density*cos(t),.611*sin(t),.00451) for t in v],.00173,7)
                g.oval(old,ring(a,.0,.0047),.0079,10,6)
                g.oval(gem if j%2==0 else light,ring(a,.0,.0096),.00549,10,7)
            frame = M.attach(('upperarm_' if upper else 'lowerarm_')+side)
            g.finish(frame,'Embossed guard '+side)
