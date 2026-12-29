"""Let the skin fold over the bent finger joints while the tips stay planted."""
import numpy as np

from pavana import ease


def folds(M,body,side,steps,distal=False):
    a = body['attributes']
    p,j,w = [M.arr(a[tag]) for tag in ('POSITION','JOINTS_0','WEIGHTS_0')]
    triangles = M.arr(body['indices']).reshape(-1,3)
    x,y = p[:,0]*(1. if side=='l' else -1.),p[:,1]
    zone = (x>.724)&(y>1.21)
    triangles = triangles[zone[triangles].all(1)]
    ids,rev = np.unique(triangles,return_inverse=True)
    _,first,weld = np.unique(np.rint(p[ids]*1.e5),axis=0,return_index=True,return_inverse=True)
    index = ids[first]
    tri = weld.ravel()[rev.reshape(-1,3)]
    edges = np.concatenate((tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]))
    target,source = np.unique(np.r_[edges,edges[:,::-1]],axis=0).T
    count = np.maximum(1.,np.bincount(target,minlength=len(index)))
    joints = M.j['skins'][0]['joints']
    used,col = np.unique(j[index],return_inverse=True)
    weights = np.zeros((len(index),len(used)))
    np.add.at(weights,(np.arange(len(index))[:,None],col.reshape(-1,4)),w[index])
    # Eliminate stray weights from the opposite hand before interpolation.
    for i,bone in enumerate(used):
        if not M.j['nodes'][joints[bone]]['name'].endswith('_'+side):
            weights[:,i] = .0
    if np.any(weights.sum(1)<.9):
        raise ValueError('Unexpected non-hand weight',side)
    weights /= weights.sum(1,keepdims=True)
    # Use the welded topology so adjacent fingers remain independent. Leave
    # the centre of the palm, the backs of the knuckles and the pads in place.
    u,v = x[index],y[index]
    mask = ease(u,.791,.818)*ease(v,1.446,1.423)
    mask *= ease(u,.904,.888) if distal else ease(u,.886,.859)
    for _ in range(steps):
        adj = np.stack([np.bincount(target,weights=c[source],minlength=len(index))
                        for c in weights.T],1)
        weights += .61*mask[:,None]*(adj/count[:,None]-weights)
    order = np.argsort(-weights,axis=1)[:,:4]
    top = np.take_along_axis(weights,order,axis=1)
    j[ids] = used[order][weld.ravel()]
    w[ids] = (top/top.sum(1,keepdims=True))[weld.ravel()]
    M.set(a['JOINTS_0'],j)
    M.set(a['WEIGHTS_0'],w)


def opposition(M,body,steps):
    """Distribute thumb opposition across the thenar and first web crease."""
    from vanara_pectoral import _field
    a = body['attributes']
    p,j,w = [M.arr(a[tag]) for tag in ('POSITION','JOINTS_0','WEIGHTS_0')]
    tri = M.arr(body['indices']).reshape(-1,3)
    x,y,z = p.T
    field = ease(abs(x),.746,.778)*ease(abs(x),.831,.798)
    field *= ease(y,1.384,1.411)*ease(y,1.462,1.443)*ease(z,.004,.021)
    group = tri[(field[tri]>.0).any(1)]
    ids,_,_,diffuse,write = _field(M,p,j,w,group)
    diffuse(field[ids],steps)
    write()
    M.set(a['JOINTS_0'],j)
    M.set(a['WEIGHTS_0'],w)


def nail_margin(M,body,nails):
    """Feather the flat hand chart where the raised nail plates take over."""
    at = body['extras']['stage']['COLOR_0']
    chart = M.arr(at)
    p = M.arr(body['attributes']['POSITION']).astype(float)
    q = M.arr(nails['attributes']['POSITION']).astype(float)
    for sign in (1.,-1.):
        skin = np.flatnonzero((p[:,0]*sign>.743)&(chart[:,1]>.0))
        plates = q[q[:,0]*sign>.743]
        for ids in np.array_split(skin,max(1,len(skin)//350)):
            delta = p[ids,None,:]-plates
            d2 = np.einsum('ijk,ijk->ij',delta,delta)
            chart[ids,1] *= ease(np.sqrt(d2.min(1)),.0038,.0093)
    M.set(at,chart)
