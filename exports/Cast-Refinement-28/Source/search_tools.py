"""Hands and carried objects share a moving frame for the field parties."""
from math import sin, cos, pi
import numpy as np

from action import euler, grip, inverse, mul, rotate
from atelier import tint
from pavana import elbow_folds
from wares import leaf


def apothecary(g):
    M = g.model
    dark = M.material('Dark willow',tint('56301e'),.0,.785)
    willow = M.material('Split willow',tint('774324'),.0,.716)
    pale = M.material('Reed',tint('a37548'),.0,.764)
    copper = M.material('Chased copper',tint('c97745'),.63,.342)
    green = [M.material('Herb '+str(j),tint(code),.0,.697)
             for j,code in enumerate(('214526','457c32','678938','90a851'))]
    stem = M.material('Herb stem',tint('63551e'),.0,.769)
    bud = M.material('Flower',tint('f4e5ba'),.0,.584)
    rng = np.random.default_rng(1552)

    def rim(a,h,pad=.0):
        span = 1.-.202*(1.-h)**1.5
        return [(.174*span+pad)*sin(a),-.044+.082*h,(.129*span+pad)*cos(a)]
    # A shallow basket of split willow, woven over twelve opposing pairs of ribs.
    g.oval(dark,[.0,-.043,.0],[.142,.0076,.106],46,9)
    g.oval(dark,[.0,.018,.0],[.171,.009,.126],49,9)
    for j in range(48):
        a = j*pi/24.
        g.wire(willow,[rim(a,h,.0)for h in np.linspace(.0,1.,15)],.00417,7)
    for i,h in enumerate(np.linspace(.0,1.,12)):
        a = np.linspace(.0,pi*2,193)
        g.wire(pale if i in (2,9) else willow if i%2 else dark,
               [rim(t,h,.0042*cos(24.*t+i*pi)) for t in a],.00472,7)
    for h in (.0,.953,1.):
        g.wire(copper if h==.953 else dark,[rim(a,h,.0043)for a in np.linspace(.0,pi*2,81)],.00432,8)
    # Sprigs of small leaves and flowering tips. The paired, varied leaves
    # on each stem share a vein and a narrow fold along the midrib.
    for i in range(17):
        a = i*2.399963
        start = np.array([.059*sin(a),.016,.035*cos(a)])
        reach = rng.uniform(.027,.1)
        height = rng.uniform(.081,.154)-.029*cos(a)
        axis = np.array([reach*sin(a),height-.013,reach*.56*cos(a)])
        g.wire(stem,[start,start+axis*.41,start+axis],.00219,5)
        for j in range(4):
            p = start+axis*(.247+.195*j)
            for d in (-1.,1.):
                angle = a+d*(1.026+.28*sin(j*2.48))
                span = rng.uniform(.031,.049)*(1.-j*.081)
                v = np.array([span*sin(angle),rng.uniform(-.0031,.019),span*cos(angle)])
                colour = int(rng.choice([0,1,1,2,2,3]))
                rise = rng.uniform(.006,.013)
                leaf(g,green[colour],p,p+v,.341*span,rise)
                g.wire(green[min(colour+1,3)],[p+v*t+[.0,rise*sin(pi*t)+.00025,.0]
                       for t in np.linspace(.0,.916,9)],.00052,5)
        if i%4==2:
            for k in range(5):
                tip = start+axis+[.0041*sin(k*2.4),.004*k,.0041*cos(k*2.4)]
                g.oval(bud,tip,[.0039,.0048,.0038],10,6)


def equipment(g,r,key):
    if key=='Leaves':
        apothecary(g)
    elif key=='Chart':
        from causeway import chart
        chart(g)
    elif key=='Hawser':
        from causeway import cable
        cable(g)
    elif key=='Copper':
        from honey import vessel
        vessel(g)
    elif key=='Stone':
        from quarry import slab
        slab(g,r['name'])
    else:
        raise ValueError('Unassigned field equipment',r['name'],key)


def cradle(rig,side,d,centre,tilt,frame,t):
    # Thumbs stay outside the upper edge. Long fingers turn under the base.
    cuff = euler(.0,d*43.,180.)
    wrist = np.array([d*.191,-.0773,-.057])
    world = mul(tilt,cuff)
    goal = centre+rotate(tilt,wrist)
    rig.arm(side,goal,[d*.451,1.122,.036])
    rig.orient('hand_'+side,mul(world,rig.rest['hand_'+side][1]))
    grip(rig,side,.059)
    for i,finger in enumerate(('index','middle','ring','pinky')):
        rig.turn(finger+'_01_'+side,euler((4.51,.71,-.25,2.08)[i],.0,d*(4.-2.6*i)))
    thumb = [[.191,-.036,.014],[.18,-.012,.033],[.157,.011,.052]]
    for j,p in enumerate(thumb):
        node = 'thumb_0'+str(j+1)+'_'+side
        target = 'thumb_0'+str(j+2)+('_leaf' if j==2 else '')+'_'+side
        rig.align(node,target,centre+rotate(tilt,np.array(p)*[d,1.,1.]))
    if d<0 and t==0.:
        rig.M.j['nodes'][frame].update(translation=rotate(inverse(cuff),-wrist).tolist(),
                                      rotation=inverse(cuff).tolist())


def carry(rig,r,key,frame,t):
    phase = t*pi/2.6
    lift = .5-.5*cos(phase)
    sway = sin(phase)
    if key=='Leaves':
        centre = np.array([.009*sway,1.249+.031*lift,.322+.012*sway+.035*lift])
        tilt = euler(.6-3.9*lift,-1.9+2.7*sway,1.1*cos(phase))
        for side,d in (('r',-1.),('l',1.)):
            cradle(rig,side,d,centre,tilt,frame,t)
    elif key=='Chart':
        from causeway import trace
        trace(rig,frame,t)
    elif key=='Hawser':
        from causeway import haul
        haul(rig,frame,t)
    elif key=='Copper':
        from porter import keeper
        keeper(rig,frame,t)
    elif key=='Stone':
        from quarry import bear
        bear(rig,r['name'],frame,t)
    elbow_folds(rig)
    from vanara_radius import follow
    follow(rig)
