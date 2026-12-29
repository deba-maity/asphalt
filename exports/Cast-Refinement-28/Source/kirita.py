"""Cast gold headdresses of the Kishkindha house and hanging ear ornaments."""
from math import pi, sin, cos
import numpy as np

from atelier import Metalwork, norm
from action import euler


def crown(M,g,name,gem):
    gold,sun,old,ruby,jade,pearl = M.metal[:6]
    lion,king,prince = name=='Vali',name=='Sugriva',name=='Angada'
    base = .153 if prince else .145
    height = .043 if prince else .094 if king else .106
    top = .618 if prince else .801 if king else .978

    def ring(t,k,stand=.0):
        """Elliptical taper above a compound moulding following the brow."""
        over = max(.0,k)
        radius = .108-(.026 if king else .051)*over*over
        rz = .116 if king else .131
        if cos(t)<0.: rz=.123
        rz -= (.021 if king else .061)*over
        arch = .023*(np.hypot(sin(t),.106)-.106)+.018*(1.-cos(t))
        y = base + height*k - arch*(1.-(.841 if lion else .333 if king else .03)*over)
        return np.array([(radius+stand)*sin(t), y, .003+(rz+stand)*cos(t)])

    def band(k,stand,radius,metal):
        g.wire(metal,[ring(t,k,stand) for t in np.linspace(.0,2*pi,127)],radius,9)

    # The plate continues underneath the open ribbons on the front.
    arc = np.linspace(0.,2*pi,124,endpoint=False)
    levels = np.linspace(-.016,top,22)
    shell = np.array([[ring(t,k,-.002) for t in arc] for k in levels])
    n = norm(np.cross(np.gradient(shell,axis=1),np.gradient(shell,axis=0)))
    inner = shell-.0047*n
    g.grid(old,shell,n)
    g.grid(old,inner,-n)
    band(.0,.0,.0048,sun)
    band(.004/height,.002,.0034,gold)
    band(.0134/height,.0034,.0031,sun)
    fillet = .024 if prince else .037
    band(fillet/height,.001,.0049,gold)
    band((fillet-.004)/height,.004,.0021,sun)
    band(top,.0,.0047,sun)
    for t in np.linspace(.0,2.*pi,103,endpoint=False):
        g.oval(pearl if prince else gold,ring(t,.0087/height,.0028),.00222,8,5)
    # A jewel sits in the centre of each rolled lozenge. The floral
    # settings shift in phase on the prince's narrower circlet.
    segments = 38 if prince else 30
    high = .0192 if prince else .0235
    sweep = pi/segments*.864
    for i in range(segments):
        theta = 2*pi*i/segments
        def lozenge(a,d):
            return ring(theta+sweep*sin(a),(high+d*cos(a))/height,.0034)
        g.wire(sun,[lozenge(t,.0049 if prince else .0086)
                    for t in np.linspace(.0,2*pi,21)],.00153,6)
        core = ring(theta,high/height,.00473)
        stone = gem if i%2==0 else pearl
        if prince:
            size = .00384
        else:
            size = .00645 if i%2==0 else .00496
        g.oval(stone,core,size,13,8)
        if not prince:
            for sign in (-1.,1.):
                g.oval(gold,ring(theta+sign*sweep,high/height,.00391),.0029,9,5)

    if not prince:
        # Converging ribs echo the relief on Vali's thunderbolt. His
        # brother wears shorter open petals with a central turquoise bead.
        ratio = 23 if lion else 19
        for i,t in enumerate(np.arange(ratio)*2.*pi/ratio):
            u = np.linspace(.0,1.,15)
            stem = .39 if lion else .402
            tip = top+(.011 if lion else .163+.125*max(cos(t),0.)**7)
            walk = stem+u*(tip-stem)
            bow = np.sin(pi*u)**.893*(.101 if lion else .139)
            for sign in (-1.,1.):
                # Slightly asymmetric relief over the plates catches the rim.
                petals = [ring(t+sign*v,k,.005) for v,k in zip(bow,walk)]
                g.wire(sun if sign>0. else gold,petals,.00172+.00126*np.sin(pi*u),7)
            centre = ring(t,.585 if lion else .64,.0058)
            if lion:
                g.wire(gold,[ring(t,k,.0048) for k in walk],.0021,6)
                g.oval(ruby if i%2 else sun,centre,.00526,10,6)
                g.oval(pearl,ring(t,.886,.0049),.00289,9,6)
            else:
                g.oval(old,centre,.0083,12,8)
                g.oval(gem,ring(t,.65,.0103),.00673,13,9)
                g.oval(sun,ring(t,tip,.0048),.00392,10,6)
        band(.43,.003,.00227,sun)
        band(.765 if lion else .782,.002,.00265,gold)
    if lion:
        # Tapered finial with six lobes. Each fillet encircles the
        # turned spire so the crown also reads in silhouette from behind.
        q = np.linspace(.0,1.,28)
        def steeple(t,u):
            r = .0569*(1.-u)**1.073+.0036
            r += np.sin(6*pi*u)*.00391*(1.-u)
            h = .246-.0071*(1.-cos(t))*.5
            return np.array([r*sin(t),h+(.296-h)*u,.003+1.111*r*cos(t)])
        outer = np.array([[steeple(t,u) for t in arc] for u in q])
        g.grid(gold,outer,norm(np.cross(np.gradient(outer,axis=1),np.gradient(outer,axis=0))))
        for u in (.062,.174,.362,.525,.683,.812):
            g.wire(sun,[steeple(t,u) for t in np.linspace(.0,2.*pi,68)],.00264,9)
        g.oval(ruby,[.0,.294,-.005],[.0082,.011,.0082],22,15)

    # Central bezel, raised wire, alternating claws and pearls.
    width = .0173 if prince else .023 if lion else .0217
    centre = ring(.0,.015/height,.0142 if prince else .0054)
    axis = np.array([.0,.51 if prince else .329,1.])
    front = norm(axis)
    frame = np.stack([[1.,0.,0.],np.cross(front,[1.,0.,0.]),front])
    base_metal = Metalwork(M)
    base_metal.oval(old,[.0,.0,.0],[width*1.061,width*1.197,.008],30,17)
    for j in range(18):
        angle = j*pi/9.
        p = np.array([width*.966*sin(angle),width*1.101*cos(angle),.005])
        base_metal.oval(gold,p,width*.168,11,7)
        if j%2==0:
            base_metal.oval(pearl,p+[.0,.0,width*.105],width*.109,10,6)
    for radius,h,material in ((.79,.004,gold),(.701,.007,sun)):
        base_metal.wire(material,[[width*radius*sin(t),width*radius*1.118*cos(t),h]
            for t in np.linspace(.0,2*pi,54)],width*.081,8)
    base_metal.oval(gem,[.0,.0,.0078],[width*.641,width*.763,.00633],29,16)
    for material,parts in base_metal.geometry.items():
        for p,n,f in parts:
            g.geometry[material].append((p@frame+centre,n@frame,f))


def piercing(M,g,frame,side,name,stone):
    """The loop hangs from a small hinge below the fixed earring post."""
    gold,sun,old,ruby,jade,pearl = M.metal[:6]
    if name=='Sugriva':
        post = np.array([side*.096,.045,.018])
    elif name=='Hanuman':
        post = np.array([side*.094,.047,.025])
    else:
        post = np.array([side*.097,.047,.025])
    radius = .0084 if name=='Angada' else .0094
    g.oval(old,post,radius,16,9)
    g.oval(gold,post+[side*.003,.0,.002],radius*.83,16,9)
    g.oval(stone,post+[side*.006,.0,.006],radius*.704,19,11)
    g.wire(gold,[post-[side*.004,.0,.008],post],.0028,9)
    joint = post+[side*.002,-.0059,.0008]
    g.oval(sun,joint,.00357,9,6)
    hanging = Metalwork(M)
    size = {'Vali':.0185,'Sugriva':.0161,'Angada':.0142,'Hanuman':.0169}[name]
    def loop(t,dist=1.):
        return size*np.array([side*.582*sin(t)*dist,cos(t)*dist-1.,-.641*sin(t)*dist])
    ring = np.linspace(.0,2.*pi,43)
    hanging.wire(gold,[loop(t) for t in ring],.00283,10)
    hanging.wire(sun,[loop(t,.861) for t in ring],.00136,7)
    for i in range(14):
        t = 2.*pi*i/14.
        hanging.oval(old if i%2 else gold,loop(t)+[side*.002,.0,.00186],.00211,9,5)
    centre = loop(pi)+[.0,-.004,.0]
    hanging.oval(sun,centre,.00472,13,8)
    hanging.oval(pearl if name!='Vali' else stone,centre+[.0,-.0053,.0],
                 [.0041,.0059,.0041],13,9)
    tag = 'Kundala '+('l' if side>0. else 'r')
    hook = hanging.finish(frame,tag)
    M.j['nodes'][hook]['translation'] = joint.tolist()


def hang(M):
    """Counter the head roll with a small delayed swing about the pin."""
    from deformation import pose
    sk = M.j['skins'][0]
    index = sk['joints'].index(M.nameid('Head'))
    times = np.linspace(.0,5.2,81)
    # Follow the direction of gravity in the head frame. The ends of the
    # hoop are a single rigid body with independent swing from the stud.
    keys = times[::4]
    turns = np.stack([pose(M,t)[index,:3,:3] for t in keys])
    samples = turns[:,1,:]
    up = np.stack([np.interp(times,keys,c) for c in samples.T],1)
    roll = np.degrees(np.arctan2(up[:,0],up[:,1]))
    pitch = np.degrees(np.arctan2(-up[:,2],up[:,1]))
    from vanara_mane import follow
    yaw = np.degrees(np.arctan2(turns[:,0,2],turns[:,2,2]))
    follow(M,times,pitch,roll,np.interp(times,keys,yaw))
    a = np.pi*times/2.6
    for side,d in (('l',1.),('r',-1.)):
        sway = np.sin(2.*a-.5*d)+.37*np.cos(3.*a+.41*d)
        values = np.array([euler(-.84*x+1.67*t,.7*d*t,-.92*z-2.19*t)
                           for t,x,z in zip(sway,pitch,roll)])
        values[-1] = values[0]
        node = M.nameid('Kundala '+side)
        M.track(node,'rotation',times,values)


def lobe(p,name):
    """Uncover the lower rim of the ear and draw it down around the stud."""
    from pavana import ease
    x,y,z = p.T.copy()
    u = abs(x)
    rear = 8. if name=='Sugriva' else .0
    if name=='Sugriva':
        # This head carries painted roots under the helix. Keep that region
        # inside the hair at the back while the lower lobe moves forward.
        patch = ease(u,74.,98.)*ease(z,9.,-7.)*ease(y,33.,54.)*ease(y,109.,82.)
        p[:,0] -= np.sign(x)*17.2*patch
    ear = ease(u,73.,94.)*ease(z,43.,19.)*ease(z,-36.-rear,-8.-rear)
    ear *= ease(y,29.-rear,43.-rear)*ease(y,104.,79.)
    bottom = ear*ease(y,76.,52.)
    p[:,0] += np.sign(x)*(4.6*ear+2.9*bottom)
    p[:,1] -= 6.1*bottom
    p[:,2] += 8.1*ear+2.1*bottom
    return p


def badge(M,gem,side,p,w):
    """Emboss a solar crest into the upper third of the shoulder plate."""
    from vanara_silk import binder
    from vesture import skin
    gold,sun,old,ruby,jade,pearl = M.metal[:6]
    anchor = (14,14)
    i,j = anchor
    tangent = norm(p[i,j+4]-p[i,j-4])*side
    rise = norm(p[i+4,j]-p[i-4,j])
    axis = norm(np.cross(tangent,rise))
    up = norm(np.cross(axis,tangent))
    turn = np.stack([tangent,up,axis])
    centre = p[anchor]+axis*.0051
    g = Metalwork(M)
    g.oval(old,[.0,.0,.0],[.042,.043,.011],31,17)
    for j in range(16):
        a = j*pi/8.
        t = np.linspace(.0,1.,13)
        u = a+.097*np.sin(t*pi)
        ray = np.stack([np.sin(u),np.cos(u),.0*t],axis=1)
        radius = .023+t*(.027 if j%2==0 else .017)
        path = ray*radius[:,None]
        path[:,2] = .0078-.0056*t
        g.wire(gold,path,.0057*(1.-t**1.6)+.0007,7)
        g.oval(pearl if j%2 else sun,path[3]+[.0,.0,.005],.0031,9,6)
        if j%2==0:
            g.oval(sun,path[-1],.00241,8,5)
    g.oval(sun,[0.,0.,.009],[.0214,.0214,.0082],22,12)
    g.oval(gem,[.0,.0,.0129],[.0169,.0172,.0086],25,13)
    for parts in g.geometry.values():
        for q,n,_ in parts:
            q[:] = q@turn+centre
            n[:] = n@turn
    region = p[11:17,12:17]
    skin(M,g,'Sun disk',binder(region,np.broadcast_to(w[anchor],(*region.shape[:2],w.shape[-1]))))
