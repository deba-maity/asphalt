"""Cleaved blocks for the mountain bearer and the causeway crew."""
from math import sin, cos, pi
import numpy as np

from action import euler, norm
from atelier import tint
from pavana import ease


# Half width, height and depth in metres.
DIMENSIONS = {'Gandhamadana':(.284,.106,.139), 'VanaraWorker':(.231,.067,.112)}


def shell():
    """Six subdivided planes with shared edge vertices and outward winding."""
    count = np.array([111,47,61])
    rows = []
    faces = []
    start = 0
    for k in range(3):
        u,v = (k+1)%3,(k+2)%3
        a,b = np.meshgrid(np.arange(count[u]+1),np.arange(count[v]+1),indexing='ij')
        indices = np.arange(a.size).reshape(a.shape)
        x,y = indices[:-1,:-1],indices[1:,:-1]
        z,w = indices[1:,1:],indices[:-1,1:]
        quad = np.stack((x,y,z,x,z,w),2).reshape(-1,3)
        for d in (0,1):
            p = np.zeros((a.size,3),dtype=int)
            p[:,k],p[:,u],p[:,v] = d*count[k],a.ravel(),b.ravel()
            rows.append(p)
            faces.append(start+(quad if d else quad[:,::-1]))
            start += len(p)
    points,weld = np.unique(np.vstack(rows),axis=0,return_inverse=True)
    return 2.*points/count-1.,weld.ravel()[np.vstack(faces)]


def slab(g,name):
    """Round the broken edges while retaining the flat bearing face."""
    heavy = name=='Gandhamadana'
    scale = np.asarray(DIMENSIONS[name])
    points,faces = shell()
    x,y,z = points.T
    limits = [np.ones_like(x)]
    rng = np.random.default_rng(5136 if heavy else 893)
    # Intersect the rays from the middle with the changing planes of each edge.
    for i,j in ((0,1),(0,2),(1,2)):
        for d in (-1.,1.):
            for e in (-1.,1.):
                v = rng.uniform(.44,1.7)
                chip = rng.uniform(.17,.41) if heavy else rng.uniform(.094,.212)
                if (j==1 and e<0.) or (i==1 and d<0.):
                    chip *= .47
                limit = (d*points[:,i]+e*v*points[:,j])/(1.+v-chip)
                limits.append(limit)
    for d in (-1.,1.):
        for e in (-1.,1.):
            low = 2.74 if heavy else 2.82
            high = rng.uniform(1.74,2.27) if heavy else 2.42
            limits.extend(((d*x+e*z-y)/low,(d*x+e*z+y)/high))
    radius = 1./np.maximum.reduce(limits)
    p = points*radius[:,None]
    x,y,z = p.T.copy()
    if heavy:
        # A high fractured ridge, a cleft at one end and a sheared upper corner.
        crest = .197+.211*np.sin(3.3*x+.17*z)+.151*z
        notch = np.maximum(.0,.156-.72*abs(x-.32-.5*z))
        p[:,1] += (crest-notch)*ease(y,.14,.977)
        p[:,0] += .091*ease(y,-.41,.891)
        p[:,2] -= .12*ease(x,-.7,.878)*ease(y,.13,.817)
    else:
        # A dressed stone starts as a longer rectangle, marked out for a joint.
        facet = np.maximum(.0,.167-np.abs(x+.516)*1.4)
        p[:,2] -= .073*facet*ease(z,.76,.94)
        p[:,1] += (.07*x+.076*np.sin(2.7*x+.44*z))*ease(y,-.21,.96)
    v = .008*np.sin(6.*x+11.7*y+3.3*z)+.0047*np.cos(19.*x-3.1*y+7.3*z)
    v += .0027*np.sin(33.1*x+16.*z+8.2*y)
    v += rng.uniform(-.0029,.0029,len(p))
    p *= 1.+v[:,None]*[.89,1.21,1.91]
    # Protect the underside from displacement. Cut fine parallel chisel grooves
    # across the front face near the left edge and round the lower lip.
    flat = ease(y,-.81,-.993)
    p[:,1] += flat*(y-p[:,1])
    run = (x+.651+.043*y)*117.
    cut = np.maximum(.0,np.cos(run))**3*ease(z,.9,.99)
    p[:,2] -= .021*cut*ease(abs(x+.633),.18,.079)*ease(abs(y),.76,.41)
    p *= scale
    q = p[faces]
    area = np.cross(q[:,1]-q[:,0],q[:,2]-q[:,0])
    normal = np.zeros_like(p)
    for k in range(3):
        np.add.at(normal,faces[:,k],area)
    normal = norm(normal)
    stone = g.model.material('Quarry slab',tint('504b4b' if heavy else 'b8845a'),.0,.872)
    g.geometry[stone].append((p,normal,faces))


def bear(rig,name,frame,t):
    """Both palms share the underside of the moving stone."""
    from porter import support
    from vanara_pectoral import roll
    phase = pi*t/2.6
    lift = .5-.5*cos(phase)
    sway = sin(phase)
    height = DIMENSIONS[name][1]
    heavy = name=='Gandhamadana'
    if heavy:
        centre = np.array([.012+.018*lift,1.284+.038*lift,.383+.026*lift])
        tilt = euler(1.4-3.7*lift,4.3+4.1*lift,-2.41+4.27*lift)
        width,depth,pad,yaw = .211,.134,.03892,57.2
    else:
        centre = np.array([-.013+.03*lift,1.259-.023*lift,.351+.019*lift])
        tilt = euler(.16+1.6*lift,5.71+3.7*lift,-2.49+1.2*lift-1.36*sway)
        width,depth,pad,yaw = .194,.112,.03648,56.4
    for side,d in (('r',-1.),('l',1.)):
        cuff = euler(1.7,d*yaw,180.-d*2.65)
        wrist = np.array([d*width,-height-pad,-depth])
        support(rig,side,d,wrist,cuff,centre,tilt,frame,t)
    roll(rig,'l',25.4+2.31*lift)
    roll(rig,'r',-44.1-.27*lift)


def brow(g,circ,mats,silk,edge,name):
    M = g.model
    old,gold,bright,gem,*_ = mats
    if name=='VanaraWorker':
        from pathfinders import ribbons
        flax = M.material('Flax',tint('c08a5e'),.0,.89)
        linen = M.material('Madder',tint('9b3324'),.0,.76)
        for i in range(11):
            line = np.linspace(.0,2.*pi,113)
            a = i*.19
            h = .031+i*.097
            pts = [circ(t,h+.163*sin(t)+.084*sin(3.*t+a),.006) for t in line]
            g.wire(linen if 3<=i<9 else silk,pts,.0046,7)
            if i in (1,3,8,10):
                g.wire(flax,[circ(t,h+.163*sin(t)+.084*sin(3.*t+a),.01) for t in line],.0014,6)
        for i in range(18):
            a = -.17+i*.054
            p = [circ(a+.041*t,.314+.518*t+.097*sin(a),.011) for t in np.linspace(.0,1.,6)]
            g.wire(flax,p,.00068,5)
        ribbons(g,circ,linen,edge,gold,old)
        return
    jade = M.material('Malachite',tint('0c4934'),.21,.247)
    copper = M.material('Oxide edge',tint('934923'),.619,.311)
    # Three peaks and their reflections recall the mountain ridge.
    for j in range(-5,6):
        t = .196*j
        level = 1.17+.29*(j%2)+.796*cos(1.46*t)
        a = np.linspace(.0,1.,13)
        for sign in (-1.,1.):
            p = [circ(t+sign*.097*(1.-v),.53+(level-.53)*v,.007) for v in a]
            g.wire(copper,p,.0061,8)
            g.wire(bright,[circ(t+sign*.097*(1.-v),.53+(level-.53)*v,.012) for v in a],.0015,6)
            p = [circ(t+sign*.093*(1.-v),.52-.476*v,.012) for v in a]
            g.wire(gold,p,.0022,7)
        g.oval(jade,circ(t,.81,.009),[.0081,.015,.0081],16,11)
        g.oval(bright,circ(t,level,.0096),.0041,12,9)
    for d in (-1.,1.):
        for i in range(9):
            a = d*(1.27+i*.213)
            g.oval(gold,circ(a,.53,.0061),.0076,11,8)
            g.oval(jade,circ(a,.53,.011),.0057,11,8)
    g.oval(gold,circ(.0,.847,.018),[.017,.022,.008],21,14)
    g.oval(jade,circ(.0,.847,.023),[.012,.016,.006],19,13)
