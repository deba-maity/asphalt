"""Turn up the hem and carry its edging through the knee and hip motion."""
import numpy as np

from atelier import Metalwork
from pavana import ease
from vayu import smooth, joints


def hem(M,cloth):
    attrs = cloth['attributes']
    p,n,uv,j,w = [M.arr(attrs[key]) for key in
                  ('POSITION','NORMAL','TEXCOORD_0','JOINTS_0','WEIGHTS_0')]
    f = M.arr(cloth['indices']).reshape(-1,3)
    u,v = uv.T
    # A diagonal crease can pull apart the two copies of the front seam.
    # Preserve their separate UVs and give them the same surface and weights.
    for side in (-1.,1.):
        leg = (p[:,0]*side>.02)&(p[:,1]<.895)
        a,b = [np.flatnonzero(leg&(abs(u-edge)<1.e-6)) for edge in (.0,1.)]
        a,b = a[np.argsort(v[a])],b[np.argsort(v[b])]
        if len(a)!=len(b) or np.max(abs(v[a]-v[b]))>1.e-6:
            raise ValueError('Mismatched silk seam',side)
        p[a] = p[b] = .5*(p[a]+p[b])
        j[b],w[b] = j[a],w[a]
    # Soften the folded corners while preserving the planes above the knee.
    mask = ease(p[:,1],.896,.564)
    from vanara_surface import soften
    soften(p,f,mask,.49,8)
    n = smooth(p,f,n)
    for key,arr in [('POSITION',p),('NORMAL',n),('JOINTS_0',j),('WEIGHTS_0',w)]:
        M.set(attrs[key],arr)

    # The rolled edge and both woven threads share the cloth weights.
    g = Metalwork(M)
    stations = {}
    gold,sun,old = M.metal[:3]
    for edge,radius,material in ((.0,.00295,gold),(.03125,.00162,sun),(.0625,.00114,old)):
        stations[material] = []
        for side in (-1.,1.):
            pick = np.flatnonzero((p[:,0]*side>.02)&(p[:,1]<.631)&(abs(v-edge)<1.e-6))
            pick = pick[np.argsort(u[pick])]
            g.wire(material,p[pick]+n[pick]*radius*.38,radius,7)
            stations[material].append(np.repeat(pick,7))
    for material,parts in g.geometry.items():
        v,n,f = zip(*parts)
        offsets = np.cumsum([0]+[len(x) for x in v[:-1]])
        faces = np.vstack([tri+k for k,tri in zip(offsets,f)])
        border = M.primitive(np.vstack(v),np.vstack(n),faces,material)
        source = np.concatenate(stations[material])
        M.j['meshes'][0]['primitives'].append(joints(M,border,j[source],w[source]))


def panel(M,node,material):
    front = M.j['meshes'][M.j['nodes'][node]['mesh']]
    pr = next(pr for pr in front['primitives'] if pr['material']==material)
    u = np.linspace(.306,.694,49)
    v = np.linspace(.012,.985,38)
    pr['attributes']['TEXCOORD_0'] = M.put(np.stack(np.meshgrid(np.r_[u,u[::-1]],v),-1).reshape(-1,2))
