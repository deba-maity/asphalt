"""An old sloth bear. Orbital folds, rhinarium and cheek whiskers in head space.

Measurements here are millimetres relative to the head socket except where
explicitly converted to metres for the renderer.
"""
from math import pi, sin, cos
import numpy as np

from armour import arc
from atelier import Metalwork, norm, tint
from coif import Curl
from locks import sample
from vayu import ramp, bell


class Face:
    def __init__(self):
        # Width, muzzle and rear depth at each horizontal section. The lower
        # jaw projects farther than the throat and rests behind the upper lip.
        profile = np.array([
            [-78,1,19,17],[-72,42,106,-27],[-58,73,155,-56],
            [-42,94,187,-76],[-28,105,204,-91],[-16,113,215,-99],
            [-7,116,210,-103],[4,120,218,-108],[18,123,227,-112],
            [36,125,233,-119],[51,126,229,-123],[68,124,204,-122],
            [84,122,166,-120],[102,119,145,-117],[119,116,141,-114],
            [137,115,134,-109],[152,110,124,-101],[173,95,110,-85],
            [191,72,87,-61],[207,42,60,-36],[212,1,13,11]],float)
        self.sections = sample(profile,np.linspace(0.,1.,500))
        assert np.all(np.diff(self.sections[:,0])>0.)

    def section(self,y):
        return (np.interp(y,self.sections[:,0],v) for v in self.sections[:,1:].T)

    @staticmethod
    def seam(u):
        return .92+2.1*bell(u-12.,9.)-.83*bell(u,5.7)-.0041*u*u

    def depth(self,x,y,c):
        _,front,back = self.section(y)
        z = .5*((front+back)+(front-back)*c)
        u = abs(x)
        cheek = bell(y-54.,38.)*bell(u-87.,37.)
        stop = bell(y-70.,42.)*bell(u-53.,22.)
        brow = bell(y-118.-.19*(u-37.),14.)*bell(u-44.,35.)
        orbit = bell(y-100.-.081*(u-46.),16.)*bell(u-48.,25.)
        temple = bell(u-91.,19.)*bell(y-109.,24.)
        plane = bell(y-35.,64.)*ramp(u,17.,78.)
        jaw = bell(y+27.,31.)*ramp(u,28.,94.)
        lip = bell(y-13.,15.)*bell(u-28.,14.)
        chin = bell(y+16.,18.)*bell(u-19.,23.)
        gum = bell(y-self.seam(u),4.8)*bell(u,60.)
        philtrum = bell(u,2.4)*bell(y-15.,15.)
        trough = bell(y-84.-.12*(u-48.),2.6)*bell(u-53.,20.)
        frown = bell(u-12.-.23*(y-109.),3.3)*bell(y-125.,14.)
        muzzle = 10.*cheek+16.*brow-8.*orbit-10.*stop-2.5*temple
        muzzle += -72.*plane-23.*jaw+5.1*lip+3.3*chin-11.*gum-2.7*philtrum
        muzzle -= 2.*trough+1.7*frown
        return z+ramp(c,-.16,.62)*muzzle

    def front(self,x,y,h=0.):
        rx = next(self.section(y))
        c = np.sqrt(1.-np.clip(x/rx,-.99,.99)**2)
        return self.depth(x,y,c)+h

    def surface(self,g,pelt):
        a = np.linspace(-pi,pi,224,endpoint=False)
        y = np.linspace(-78.,212.,194)[:,None]
        x = next(self.section(y))*np.sin(a)
        z = self.depth(x,y,np.cos(a))
        shape = np.stack([x,y+0*x,z],-1)*.001
        around = np.roll(shape,-1,1)-np.roll(shape,1,1)
        g.grid(pelt,shape,norm(np.cross(around,np.gradient(shape,axis=0))))


def animate(M,node,changes,names,steps,amounts):
    """Attach independent, time-sampled shape channels to a rigid face part."""
    mesh = M.j['meshes'][M.j['nodes'][node]['mesh']]
    for pr in mesh['primitives']:
        pos,nrm = [M.arr(pr['attributes'][key]) for key in ('POSITION','NORMAL')]
        pr['targets'] = []
        for change in changes:
            a,b = change(pr['material'],pos,nrm)
            pr['targets'].append(dict(POSITION=M.put(a-pos),NORMAL=M.put(norm(b)-nrm)))
    mesh.update(weights=[.0]*len(names),extras=dict(targetNames=names))
    M.track(node,'weights',steps,np.column_stack(amounts).ravel())


def articulate(M,g,parent,face):
    """Open the lower muzzle about the jaw. Keep the broad nose and eyes still."""
    lining = M.material('Inside muzzle',tint('260f12'),.006,.61)
    x = np.linspace(-57.,57.,85)
    y = face.seam(abs(x))
    fade = 1.-ramp(abs(x),38.,58.)
    depth = face.front(x,y)+1.55*fade
    edge = np.column_stack((x,y,depth))
    strip = np.array([edge+np.column_stack((0.*x,-k*fade,0.*x)) for k in [.0,1.98]])*.001
    axis = np.zeros_like(strip)
    axis[:,:,2] = 1.
    g.grid(lining,strip,axis)
    node = g.finish(parent,'Crescent bear')
    mesh = M.j['meshes'][M.j['nodes'][node]['mesh']]
    mesh.update(weights=[0.],extras=dict(targetNames=['SpeechJaw']))
    for primitive in mesh['primitives']:
        mat = M.j['materials'][primitive['material']]['name']
        points = M.arr(primitive['attributes']['POSITION'])*1000.
        u,v,z = points.T
        corner = abs(u)
        below = face.seam(corner)-v
        extent = ramp(z,61.,157.)*(1.-ramp(corner,37.,74.))
        amount = extent*ramp(below,-.58,3.2)
        if mat == 'Inside muzzle':
            amount = ramp(below,.01,1.92)*(1.-ramp(corner,35.,58.))
        elif mat == 'Lower lip':
            amount = extent*ramp(below,-.48,.50)
        elif mat == 'Coal':
            amount = extent*ramp(below,-2.,2.)*.08
        turn = amount*.129
        dy = (v+9.)*(np.cos(turn)-1.)-(z-64.)*np.sin(turn)
        dz = (v+9.)*np.sin(turn)+(z-64.)*(np.cos(turn)-1.)
        if mat == 'Inside muzzle': dz += 1.9*amount
        delta = np.column_stack((0.*u,dy,dz))*.001
        primitive['targets'] = [dict(POSITION=M.put(delta))]


def regard(M,F,face,pelt,black):
    skin = M.material('Lid rim',tint('241513'),.01,.58)
    wet = M.material('Tear line',tint('160d0b'),.012,.23)
    iris = M.material('Burnt amber',tint('784323'),.03,.31)
    gold = M.material('Amber spokes',tint('be742e'),.012,.41)
    pupil = M.material('Dark pupil',tint('0a0705'),.0,.19)
    gleam = M.material('Corneal light',tint('fff5df'),.0,.12)
    eyes = Metalwork(M)
    # Sclera is very dark. The pair has a common convergence point ahead
    # of the muzzle. Only the near face of the iris protrudes through it.
    globe = np.array([.0188,.0146,.0145])
    depth = 115.4
    for s in (-1.,1.):
        base = np.array([s*.049,.099,depth*.001])
        eyes.oval(wet,base,globe,40,24)
        c = base+[-s*.0021,-.00051,.0111]
        eyes.oval(black,c,[.0097,.0104,.0047],32,21)
        eyes.oval(iris,c+[0.,0.,.0007],[.0088,.0095,.0046],32,21)
        for t in np.arange(34)*2*pi/34.:
            radial = np.array([.0088*sin(t),.0095*cos(t),.0])
            v = np.array([.585,.724,.804+.096*sin(t*13.)])
            line = c+v[:,None]*radial
            line[:,2] += .00073+.00461*np.sqrt(1.-v*v)
            eyes.wire(gold,line,[.000068,.000147,.00005],4)
        eyes.oval(pupil,c+[0.,.00023,.00296],[.0059,.0065,.00269],29,19)
        eyes.oval(gleam,c+[-.00241,.00321,.00517],[.00127,.00131,.00057],13,7)
        eyes.oval(gleam,c+[-.00036,.00396,.00497],.00049,10,6)
        eyes.oval(gold,c+[.0038,-.0039,.00492],.00047,9,5)
    eye = eyes.finish(F,'Amber eyes')
    times = np.unique(np.r_[np.linspace(0.,5.2,81),1.021,3.784])
    shift = .5-.5*np.cos(pi*(times+.29)/2.6)
    amount = bell(times-1.021,.083)+bell(times-3.784,.086)
    animate(M,eye,[lambda m,p,n:(p+[.00163,-.00083,.0],n),
                   lambda m,p,n:(p+[.0,.0,-.0039],n)],
            ['Survey','Withdraw'],times,[shift,amount])

    def eyelids(closed,listen=.0):
        g = Metalwork(M)
        for s in (-1.,1.):
            for d in (1.,-1.):
                # Two rings surround a single aperture. Both margins meet on
                # the spherical surface when closed. The outer edge sinks into
                # the socket and the upper lid tucks beneath the brow.
                v = np.linspace(0.,1.,17)[:,None]
                a = np.linspace(-1.,1.,43)
                x = (15.8+19.*v)*a
                curve = np.cos(.5*pi*a)
                offset = 2.1*a-1.8*(1.-a*a)
                raised = listen*(.74+.29*s)*bell(a+.21,.81)
                gap = (8.24+1.81*raised if d>0 else 4.51-.63*raised)*curve*(1.-.14*a)
                height = offset+d*(gap*(1.-closed)*(1.-v)+v*21.*np.sqrt(1.-a*a))
                edge = ramp(v,.471,1.)
                surface = face.front(s*(49.+x),99.+height,-1.3)
                radius = (x/23.4)**2+(height/19.3)**2
                z = depth+18.14*np.sqrt(np.maximum(.0,1.-radius))
                z += 1.94*bell(v-.217,.209)-.98*bell(v-.596,.081)
                z = np.maximum(z,surface-1.1)
                z = z*(1.-edge)+surface*edge
                pts = np.stack([s*(49.+x),99.+height,z],-1)*.001
                normal = norm(s*d*np.cross(np.gradient(pts,axis=1),np.gradient(pts,axis=0)))
                k = np.arange((len(v)-1)*len(a)).reshape(-1,len(a))[:,:-1].ravel()
                tri = (k[:,None]+[0,1,len(a),1,len(a)+1,len(a)]).reshape(-1,3)
                if d*s<0.:tri = tri[:,::-1]
                g.geometry[pelt].append((pts.reshape(-1,3),normal.reshape(-1,3),tri))
                g.wire(black if d>0. else skin,pts[0]+[0.,0.,.00068],.00109+.00073*curve,8)
                if d<0.:
                    g.wire(wet,pts[0]+[0.,.00078,.00166],.00057,6)
        return g

    lid = eyelids(.0).finish(F,'Orbital folds')
    shut = eyelids(1.)
    intent = eyelids(.0,1.)
    def blink(mat,p,n):
        xyz,normal,_ = zip(*shut.geometry[mat])
        return np.vstack(xyz),np.vstack(normal)
    def lift(mat,p,n):
        xyz,normal,_ = zip(*intent.geometry[mat])
        return np.vstack(xyz),np.vstack(normal)
    animate(M,lid,[blink,lift],['Blink','Listen'],times,[amount,shift*(1.-amount)])


def muzzle(M,g,face,black,cream,ash):
    # The nose is a single depressed surface. A sculpted wing rises above
    # each nares. The dark lining sits behind the lip rather than on top.
    hide = M.material('Rhinarium',tint('211e20'),.012,.619)
    lip = M.material('Lower lip',tint('402924'),.004,.654)
    rings = np.array([[21,.78,220,6],[24,14,223,12],[33,28,227,18],
        [43,38,229,21],[52,41,226,23],[63,40,219,22],[69,34,209,16],
        [72,24,196,11],[73,.87,186,6]],float)
    y,r,z,depth = sample(rings,np.linspace(.0,1.,71)).T[:,:,None]
    t = np.linspace(-pi,pi,157,endpoint=False)
    x = r*np.sin(t)
    z = z+depth*np.cos(t)
    u = abs(x)
    v = (y-47.7+.31*(u-26.)+.031*(u-26.)**2)/5.45
    a = np.sqrt(((u-25.3)/9.1)**2+v**2)
    forward = ramp(np.cos(t),.09,.51)
    z += forward*(2.3*bell(a-1.27,.49)-15.6*bell(a,.86)-1.32*bell(x,2.61))
    z += .19*forward*np.sin(y*4.8+x*3.1)*np.sin(y*2.1-x*2.8)
    pts = np.stack([x,y+0*x,z],-1)*.001
    normal = norm(np.cross(np.gradient(pts,axis=1),np.gradient(pts,axis=0)))
    variation = np.random.default_rng(724).normal(size=normal.shape)
    normal = norm(normal+.111*forward[None,:,None]*variation)
    g.grid(hide,pts,normal)
    # Line the pit with a darker, rougher material.
    mask = (a<.887)&(forward>.75)
    k = np.where(mask[:-1,:-1].ravel())[0]
    k += k//(len(t)-1)
    tri = (k[:,None]+[0,1,len(t),1,len(t)+1,len(t)]).reshape(-1,3)
    ids,i = np.unique(tri.ravel(),return_inverse=True)
    g.geometry[black].append((pts.reshape(-1,3)[ids]+[0.,0.,.00049],
                              normal.reshape(-1,3)[ids],i.reshape(-1,3)))
    rng = np.random.default_rng(419)
    for s in (-1.,1.):
        u = np.linspace(0.,59.,52)
        y = face.seam(u)
        fall = 1.-.93*ramp(u,43.,60.)
        z = face.front(u,y)+2.1*fall
        g.wire(black,np.column_stack([s*u,y,z])*.001,.00144*fall,9)
        y -= 2.03*fall
        g.wire(lip,np.column_stack([s*u,y,face.front(u,y)+.78*fall])*.001,
               .00184*fall,9)
        # Graduated whiskers and vibrissa pits follow the projecting pads.
        for j in range(14):
            x = 20.+7.6*(j%5)+rng.uniform(-1.,1.)
            y = 10.+6.7*(j//5)+rng.uniform(.0,2.2)
            z = face.front(x,y)
            g.oval(ash,[s*x*.001,y*.001,z*.001],[.00142,.00102,.00151],8,5)
            length = rng.uniform(31.,63.)
            extent = rng.uniform(-17.,6.)-.06*x
            line = [[s*x,y,z],[s*(x+.28*length),y+1.4,z+9.],
                    [s*(x+.69*length),y+extent*.31,z+12.],
                    [s*(x+length),y+extent,z+rng.uniform(5.,18.)]]
            arc(g,cream if j%5 else ash,np.array(line)*.001,[.00034,.00022,.000045],5,12)
    y = np.linspace(1.,25.,22)
    g.wire(lip,np.column_stack([0.*y,y,face.front(.0,y)+.6])*.001,.00094,8)
