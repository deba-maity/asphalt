"""Stitch the transparent gauze above the braid to the lower silk train."""
import numpy as np
from atelier import norm
from proportions import ramp


def fall(u,t):
    # t is zero along the seam between the gauze and heavier silk. Both
    # layers share a continuous family of pleats and border positions.
    wa = np.clip(t,0.,1.)
    neck = np.clip(-t/.303,0.,1.)
    angle = u*(1.335-.083*wa+.175*neck)
    fold = 9.4*angle+.36*np.sin(8.*t+2.7*angle)+.32*np.cos(t*4.5+angle)
    rib = (.009+.010*wa)*np.sin(fold)+(.003+.002*wa)*np.cos(2.*fold+.4)
    rib *= (1.-.72*neck)
    width = .194+.089*wa+.031*wa**2-.041*neck**2
    drag = .029*wa*np.sin(6.63*wa)+.063*wa**2-.017*np.sin(t*7.3)
    centre = 1.293-.98*t
    height = centre+.043*u*u+(.096*u+.037*u**2+.015*np.sin(11.*angle))*wa
    depth = .164+.197*wa+.015*np.sin(7.*wa)-.013*neck
    x = np.sin(angle)*(width+rib)+drag
    z = -depth*(.31+.69*np.cos(angle))-rib-.027*wa
    z += .036*u**4*neck
    p = np.stack([x,height,z],axis=-1)
    return p


def seam(m):
    pr = next(pr for pr in m.j['meshes'][0]['primitives']
              if m.j['materials'][pr['material']]['name']=='DawnVeil')
    a = pr['attributes']
    uv = m.arr(a['TEXCOORD_0']).astype(float)
    x,y = uv.T
    end = np.abs(x).max()
    span = np.sign(x)*(1.-y/y.max())
    v = m.arr(a['POSITION']).astype(float)
    under = ramp(np.abs(x),252.,405.)
    side = ramp(np.abs(x),353.,552.)
    blend = under+(side-under)*ramp(np.abs(span),.274,.9)
    t = .000945*(np.abs(x)-end)
    pts = fall(span,t)
    # Close the split over the braid. The last warp end on either side
    # meets its counterpart on the centre line, with identical weights.
    rows = len(np.unique(y))
    curve = v.reshape(-1,rows,3)[:,-1]
    centre = np.repeat((curve+curve[::-1])*.5,rows,axis=0)
    tail = np.repeat(curve,rows,axis=0)
    spread = ramp(y,87.,153.)
    crown = ramp(np.abs(x),.0,77.)*(1.-ramp(np.abs(x),131.,223.))
    v += (centre-tail)*spread[:,None]
    v[:,2] -= .012*spread*crown
    p = v+(pts-v)*blend[:,None]
    m.set(a['POSITION'],p)
    # Preserve wrinkles around the veil border, blend the normals at the seam.
    norm0 = m.arr(a['NORMAL'])
    grad = np.gradient(p.reshape(-1,len(np.unique(y)),3),axis=(0,1))
    new = norm(np.cross(*grad)).reshape(-1,3)
    new *= np.where((new*norm0).sum(1)<0.,-1.,1.)[:,None]
    m.set(a['NORMAL'],norm(norm0+(new-norm0)*blend[:,None]))
    j,w = (m.arr(a[k]) for k in ('JOINTS_0','WEIGHTS_0'))
    sk = m.j['skins'][0]['joints']
    shoulder = sk.index(m.nameid('spine_03'))
    q = np.zeros((len(w),len(sk)))
    np.add.at(q,(np.arange(len(q))[:,None],j),w*(1.-blend[:,None]))
    q[:,shoulder]+=blend
    at = np.flatnonzero(y==y.max())
    q[at] = .5*(q[at]+q[at[::-1]])
    order = np.argsort(-q,axis=1)[:,:4]
    val = np.take_along_axis(q,order,axis=1)
    m.set(a['JOINTS_0'],order)
    m.set(a['WEIGHTS_0'],val/val.sum(1,keepdims=True))
    return np.unique(span[abs(x)==end])
