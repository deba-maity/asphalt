"""Foot pressure from the settled pose, and nail beds for all ten toes."""
import numpy as np

from atelier import norm
from deformation import pose
from pavana import ease
from vayu import bell, smooth


def settle(M,body,ground=False):
    a = body['attributes']
    p,j,w,n = [M.arr(a[key]) for key in ('POSITION','JOINTS_0','WEIGHTS_0','NORMAL')]
    f = M.arr(body['indices']).reshape(-1,3)
    labels = [M.j['nodes'][k]['name'] for k in M.j['skins'][0]['joints']]
    for side,d in (('l',1.),('r',-1.)):
        foot = (p[:,0]*d>.07)&(p[:,1]<.204)
        keep = [labels.index(name+'_'+side) for name in ('foot','ball','calf')]
        w[foot] *= np.isin(j[foot],keep)
        w[foot] /= w[foot].sum(1,keepdims=True)
    M.set(a['WEIGHTS_0'],w)

    # Fit the rounded heel and outer arch with the actual stance and ankle roll.
    mask = ease(p[:,1],.188,.093)
    from vanara_surface import soften
    index,sample,weld = soften(p,f,mask,.57,8)
    q = p[sample].copy()
    x,y,z = q.T.copy()*1.e3
    outside = ease(abs(x),159.,221.)
    upper = ease(y,31.,61.)*ease(y,126.,91.)
    # A short taper down to the toes. Outer digits stop progressively sooner.
    ridge = z-161.+21.*ease(abs(x),187.,237.)
    q[:,1] -= .0128*upper*bell(ridge,29.)
    q[:,1] += .0023*ease(y,16.,31.)*bell(ridge-34.,8.)
    q[:,1] += .0047*ease(abs(x),216.,232.)*ease(y,31.,42.)*bell(z-153.,11.)
    # The outside edge bears weight between heel and toes.
    q[:,1] -= .0082*ease(y,88.,29.)*outside*bell(z-14.,42.)

    # The studio moves the root down 78 mm before applying character scale.
    T = pose(M,.0)
    B = (T[j[sample]]*w[sample,:,None,None]).sum(1)
    up = B[:,1,:3]
    height = (q*up).sum(1)+B[:,1,3]-.078
    load = .0025+.004*ease(z,82.,141.)*ease(abs(x),158.,216.)
    if ground:
        # Carry the weight through a heel pad and the metatarsal heads.
        # Preserve the arch and spare the lifted tips of the smaller toes.
        heel = ease(z,-19.,-68.)
        toe = ease(z,11.,69.)*ease(z,205.,184.)
        load += .0031*heel+toe*(.0023+.0011*ease(x,.0,-93.))
    pressed = height-load
    floor = (-.00006 if ground else -.00039)+.5*(pressed+np.hypot(pressed,.0016))
    q += (floor-height)[:,None]*ease(height,.034,.016)[:,None]*norm(up)
    p[index] = q[weld.ravel()]
    fresh = smooth(p,f,n)
    n[index] = norm(n[index]+mask[index,None]*(fresh[index]-n[index]))
    M.set(a['POSITION'],p)
    M.set(a['NORMAL'],n)


def plates(sign):
    """Axes, width and visible extent of each plate on the instep side."""
    for x,z,half,length in ((152.,185.,8.8,12.7),(180.,186.,5.9,9.1),
                            (199.,178.,5.1,8.),(216.,162.,4.6,7.),(232.,148.,3.8,5.3)):
        root = np.array([x*sign,44.,z-.5*length])*.001
        yield root,half*.001,length*.001


def anklet(M,body,side,count=4,top=-.313,step=.013):
    """Trace the tapered ankle in the posed calf frame, below the dhoti."""
    from deformation import skin
    bone = 'calf_'+side
    sk = M.j['skins'][0]
    root = sk['joints'].index(M.nameid(bone))
    bind = M.arr(sk['inverseBindMatrices']).reshape(-1,4,4)[root].T
    origin = np.linalg.inv(bind)[:3,3]
    p = skin(M,body,pose(M,.0,bone))-origin
    f = M.arr(body['indices']).reshape(-1,3)
    # In a turned stance the opposite ankle can overlap this one in X.
    # Select only the required leg in the untouched bind coordinates.
    bind_x = M.arr(body['attributes']['POSITION'])[:,0]
    own_leg = bind_x>.0 if side=='l' else bind_x<.0
    region = own_leg&(abs(p[:,0])<.12)&(p[:,1]<-.264)
    tri = f[region[f].all(1)]
    left,right = np.stack([tri,np.roll(tri,1,axis=1)]).reshape(2,-1)
    angles = np.linspace(.0,2.*np.pi,64,endpoint=False)
    ux,uz = np.sin(angles)[:,None],np.cos(angles)[:,None]
    layers = []
    for row in range(count):
        y = top-step*row
        crossing = (p[left,1]>=y)!=(p[right,1]>=y)
        a,b = p[left[crossing]],p[right[crossing]]
        t = (y-a[:,1])/(b[:,1]-a[:,1])
        pts = a+(b-a)*t[:,None]
        centre = (pts.min(0)+pts.max(0))*.5
        u,v = (pts-centre).reshape(-1,2,3).transpose(1,0,2)
        dx,_,dz = (v-u).T
        det = ux*dz-uz*dx
        with np.errstate(divide='ignore',invalid='ignore'):
            distance = (u[:,0]*dz-u[:,2]*dx)/det
            along = (uz*u[:,0]-ux*u[:,2])/det
        r = np.max(np.where((along>=-1.e-5)&(along<=1.00001),distance,.0),axis=1)
        if not (.023<r.min() and r.max()<.093):
            raise ValueError('Missing ankle section',side,row)
        for _ in range(5):
            r = .5*r+.25*(np.roll(r,-1)+np.roll(r,1))
        layers.append((centre,r+.0023))

    def offset(row,angle):
        centre,section = layers[row]
        radius = np.interp(angle,angles,section,period=2.*np.pi)
        return centre+radius*np.array([np.sin(angle),.0,np.cos(angle)])
    return offset


def hoop(g,material,points,radius,sides=11):
    """Close the tube with a periodic tangent, including at the front join."""
    p = np.asarray(points)
    along = norm(np.roll(p,-1,axis=0)-np.roll(p,1,axis=0))
    radial = norm(np.cross(along,[0.,1.,0.]))
    across = np.cross(along,radial)
    a = np.linspace(.0,2.*np.pi,sides,endpoint=False)[None,:,None]
    ns = radial[:,None,:]*np.cos(a)+across[:,None,:]*np.sin(a)
    ring = p[:,None,:]+radius*ns
    g.grid(material,np.r_[ring,ring[:1]],np.r_[ns,ns[:1]])
