"""Resolve local buckling of the thumb web in a held greeting."""
import numpy as np
from atelier import norm


def smooth_web(m, pr, time, heel=.691):
    # Alternate the contact plane with area constraints on neighbouring
    # triangles. Solve in the bind pose. Keep UV duplicates together.
    from deformation import pose
    a=pr['attributes']
    v,j,w=(m.arr(a[k]) for k in ('POSITION','JOINTS_0','WEIGHTS_0'))
    tri=m.arr(pr['indices']).reshape(-1,3)
    patch=(abs(v[:,0])>heel+.010)&(abs(v[:,0])<.817)&(v[:,1]>1.33)&(v[:,2]>-.019)
    faces=tri[patch[tri].all(1)]
    ids,flat=np.unique(faces,return_inverse=True)
    f=flat.reshape(-1,3)
    p=v[ids].astype(float)
    _,first,group=np.unique(np.rint(1e6*p),axis=0,return_index=True,return_inverse=True)
    group=group.ravel()
    sides=np.sign(p[:,0])
    sample=(pose(m,time)[j[ids]]*w[ids,:,None,None]).sum(1)
    axes=sample[:,:,:3]
    offset=sample[:,:,3]
    def area(pos):
        a,b,c=pos[f].transpose(1,0,2)
        return np.cross(b-a,c-a)
    ref=area(p)
    scale=np.maximum(np.linalg.norm(ref,axis=1),1e-11)
    normal=norm(ref)
    posed=norm((axes[f].mean(1)@normal[:,:,None])[:,:,0])
    candidate=p.copy()
    # Limit the active set to the fold and two adjacent rings.
    before=area((axes@p[:,:,None])[:,:,0]+offset)
    active=(before*posed).sum(1)<scale*.27
    if not active.any():
        return
    for _ in range(3):
        active=np.isin(group[f],group[f[active]]).any(1)
    f,posed,normal,scale=[a[active] for a in (f,posed,normal,scale)]
    gradient=axes[:,0,:]
    denom=np.maximum(np.square(gradient).sum(1),.19)
    def add(rows,delta):
        bins=group[rows].ravel()
        counts=np.bincount(bins,minlength=len(first))
        move=np.zeros((len(first),3))
        np.add.at(move,bins,delta.reshape(-1,3))
        candidate[:]+=(move/counts.clip(1)[:,None])[group]
    for _ in range(72):
        moving=(axes@candidate[:,:,None])[:,:,0]+offset
        for data,dirs,rest in ((moving,posed,False),(candidate,normal,True)):
            length=(area(data)*dirs).sum(1)
            error=(.48 if rest else .47)*scale-length
            adjust=error>1.e-10
            if not adjust.any():
                continue
            rows=f[adjust]
            corners=data[rows]
            side=np.roll(corners,-1,axis=1)-np.roll(corners,1,axis=1)
            change=np.cross(side,dirs[adjust,None,:])
            if not rest:
                change=(axes[rows].transpose(0,1,3,2)@change[:,:,:,None])[:,:,:,0]
            strength=error[adjust]/np.maximum(np.square(change).sum((1,2)),1e-10)
            add(rows,.84*strength[:,None,None]*change)
        dist=sides*((candidate*gradient).sum(1)+offset[:,0])
        correction=sides*np.maximum(.00018-dist,0.)/denom
        candidate+=gradient*correction[:,None]
    v[ids]=candidate
    m.set(a['POSITION'],v)
