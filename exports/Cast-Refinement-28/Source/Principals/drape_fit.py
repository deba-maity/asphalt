"""Support a thread on the outer robe from one shoulder to the other."""
import numpy as np
from atelier import norm
if __package__:
    from .proportions import ramp
else:
    from proportions import ramp


def fitted_path(m, p, r, clearance):
    """Keep the front on the garment and bridge small valleys under tension.

    The line over each clavicle travels up from the chest and over the
    shoulder. Keep the cord in contact as it turns behind the collar.
    """
    surfaces = []
    for part in m.j['meshes'][0]['primitives']:
        if m.j['materials'][part['material']]['name'] not in ('Skin','RoadIndigo','HouseholdMantle'):
            continue
        v = m.arr(part['attributes']['POSITION'])
        f = m.arr(part['indices']).reshape(-1,3)
        q = v[f]
        q = q[(q[:,:,1].max(1)>1.12)&(abs(q[:,:,0]).min(1)<.22)]
        surfaces.append(q)
    v = np.vstack(surfaces).astype(float)
    low = v.min(1)
    high = v.max(1)
    a,b,c = v.transpose(1,0,2)
    u,v = b-a,c-a
    # Intersect the actual triangles at fixed x. Over the chest the pull is
    # forward. Over the shoulder its direction rotates towards the collar.
    x,y,z = p.T
    over = ramp(y,1.440,1.555)
    axis = norm(np.column_stack((x*0,np.maximum(y-1.404,0.)**1.25*1.34,
                                 z+.022-.032*over)))
    length = np.zeros(len(p))
    weight = np.maximum(ramp(z,-.086,-.046),ramp(abs(x),.068,.093)*over)
    for k in np.flatnonzero(weight):
        eligible = np.flatnonzero((low[:,0]<=x[k]) & (high[:,0]>=x[k]))
        origin = p[k]-a[eligible]
        du,dv = u[eligible],v[eligible]
        cross = np.cross(axis[k],dv)
        det = (du*cross).sum(1)
        cut = np.cross(origin,du)
        with np.errstate(invalid='ignore',divide='ignore'):
            t = (dv*cut).sum(1)/det
            beta = (origin*cross).sum(1)/det
            gamma = cut@axis[k]/det
        keep = (beta>=0.) & (gamma>=0.) & (beta+gamma<=1.) & (abs(t)<.095)
        if keep.any():
            length[k] = t[keep].max()+r+clearance
    # A stretched cord cannot drop into every fold in the silk. Let the
    # high points support their neighbours and round the result gently.
    distance = np.linalg.norm(np.diff(p,axis=0),axis=1)
    delta = length.copy()
    for _ in range(3):
        delta[1:] = np.maximum(delta[1:],delta[:-1]-.46*distance)
        delta[:-1] = np.maximum(delta[:-1],delta[1:]-.46*distance)
    for _ in range(5):
        delta[1:-1] = (.5*delta[1:-1]+.25*(delta[:-2]+delta[2:]))
        delta = np.maximum(delta,length-.0025)
    delta = np.clip(delta,-.032,.067)
    return p+axis*(weight*delta)[:,None]
