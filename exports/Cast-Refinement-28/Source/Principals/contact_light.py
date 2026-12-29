"""Bake soft local contact from the individual outfit into the body chart.

The childhood, road and coronation outfits do not all carry a quiver.
In particular the road contact texture contains a diagonal leather strap.
Reserve negative V on the torso of this skin for the new contact weight.
The UVs used to shade the palm and fingers remain in the positive chart.
"""
import numpy as np
if __package__:
    from .proportions import ramp
else:
    from proportions import ramp


def sample(m, part):
    """Sample long cloth edges too, so sparse triangles do not leave stripes."""
    q = m.arr(part['attributes']['POSITION'])
    tri = q[m.arr(part['indices']).reshape(-1,3)]
    tri = tri[(tri[:,:,1].max(1)>1.0)&(tri[:,:,2].max(1)>-.15)]
    if not len(tri):
        return np.empty((0,3))
    a,b,c = tri.transpose(1,0,2)
    edge = np.max(np.linalg.norm(tri-np.roll(tri,1,axis=1),axis=2),axis=1)
    points = [q[(q[:,1]>1.0)&(abs(q[:,0])<.32)]]
    for low,high,k in ((.010,.021,2),(.021,.039,4),(.039,.075,8),(.075,1.,14)):
        use = (edge>low)&(edge<=high)
        if not use.any():
            continue
        i,j = np.triu_indices(k+1)
        u,v = (i/k)[:,None],((k-j)/k)[:,None]
        points.append(((1-u-v)*a[use,None]+u*b[use,None]+v*c[use,None]).reshape(-1,3))
    return np.vstack(points)


def shade(m):
    parts = m.j['meshes'][0]['primitives']
    body = parts[0]
    a = body['attributes']
    p = m.arr(a['POSITION'])
    x,y,z = p.T
    # Leave the old arm contact intact under the armpit. Feather the edge
    # across the top of the clavicle and keep the throat transition.
    mask = ramp(y,1.0,1.10)*(1.-ramp(y,1.528,1.576))
    cap = ramp(y,1.408,1.504)
    mask *= (1.-ramp(abs(x),.148+.060*cap,.194+.067*cap))
    mask *= ramp(z,-.068,.048)
    idx = np.flatnonzero(mask>0.)
    values = m.arr(a['TEXCOORD_1'])
    samples = [sample(m,part) for part in parts[1:]
               if m.j['materials'][part['material']]['name'] not in
               ('SweptHair','KnotBinding','RoadSaffron')]
    for node in m.j['nodes']:
        if 'mesh' not in node:
            continue
        mesh = m.j['meshes'][node['mesh']]
        if mesh.get('name')=='RiverKit':
            samples.append(sample(m,mesh['primitives'][0]))
    q = np.vstack(samples)
    q = q[(q[:,1]<1.625)&(q[:,2]>-.126)&(abs(q[:,0])<.324)]
    _,keep = np.unique((q/.004).round().astype(int),axis=0,return_index=True)
    q = q[keep].astype('f4')
    # Distances to the outer fabric and to the small solids in each link.
    # Local occlusion moves with the weighted vertices under the ornament.
    for lo in range(0,len(idx),96):
        use = idx[lo:lo+96]
        sub = p[use]
        near = q[((q>sub.min(0)-.085)&(q<sub.max(0)+.085)).all(1)]
        if len(near):
            d = np.maximum((sub**2).sum(1)[:,None]+(near**2).sum(1)-2*(sub@near.T),0.).min(1)
            ao = .963-.421*np.exp(-d/.00036)-.218*np.exp(-d/.00146)
        else:
            ao = .963
        values[use,0] = ao
        values[use,1] = -mask[use]
    m.set(a['TEXCOORD_1'],values)
