"""Relax a selected patch through shared vertices while preserving UV splits."""
import numpy as np


def soften(p,f,mask,weight,steps):
    ids,rev = np.unique(f[(mask[f]>.0).any(1)],return_inverse=True)
    _,first,weld = np.unique(np.rint(p[ids]*1.e5),axis=0,return_index=True,return_inverse=True)
    sample = ids[first]
    tri = weld.ravel()[rev.reshape(-1,3)]
    links = np.vstack((tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]))
    a,b = np.unique(np.r_[links,links[:,::-1]],axis=0).T
    degree = np.maximum(1.,np.bincount(a,minlength=len(sample)))
    q = p[sample].copy()
    factor = weight*mask[sample,None]
    for _ in range(steps):
        avg = np.stack([np.bincount(a,weights=c[b],minlength=len(sample)) for c in q.T],1)
        q += factor*(avg/degree[:,None]-q)
    p[ids] = q[weld.ravel()]
    return ids,sample,weld.ravel()
