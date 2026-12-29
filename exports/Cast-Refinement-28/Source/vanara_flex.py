"""Smooth the deltoid and olecranon through the posed range of the arm."""
import numpy as np
from action import norm
from deformation import pose
from pavana import ease
from vayu import bell, smooth


def line(p,side):
    """Correct the forward bulge where the upper arm leaves the mantle."""
    d = side if side else 1.
    x,y,z = p.T.copy()
    u = x*d if side else abs(x)
    pad = ease(y,1.26,1.375)*ease(u,.194,.279)*ease(u,.527,.463)
    cap = bell(u-.313,.061)
    middle = bell(u-.421,.059)
    p[:,2] += pad*(.0117*cap-.0118*middle-.034*(z+.01)*middle)
    p[:,1] -= pad*(.0047*cap+.0023*middle)


def bend(M,body,side=0.,amount=1.,times=(.0,1.42,2.517)):
    """Relax skin in bent poses and transfer the mean displacement to bind space.

    Pin the torso, cuff and hand. Keep a rigid upper arm zone if there is a
    band on it. Limit displacement at the inside fold, where a compressed
    skin matrix can amplify a small change in the posed surface.
    """
    a = body['attributes']
    p,j,w,n = [M.arr(a[key]) for key in ('POSITION','JOINTS_0','WEIGHTS_0','NORMAL')]
    f = M.arr(body['indices']).reshape(-1,3)
    u = p[:,0]*side if side else abs(p[:,0])
    mask = ease(u,.181,.289)*ease(u,.611,.557)*ease(p[:,1],1.242,1.321)
    if not side:
        mask *= 1.-ease(u,.339,.36)*ease(u,.451,.429)
    index,rev = np.unique(f[(mask[f]>.0).any(1)],return_inverse=True)
    _,first,weld = np.unique(np.rint(p[index]*1.e5),axis=0,return_index=True,return_inverse=True)
    sample = index[first]
    tri = weld.ravel()[rev.reshape(-1,3)]
    edges = np.vstack((tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]))
    i,k = np.unique(np.r_[edges,edges[:,::-1]],axis=0).T
    degree = np.maximum(1.,np.bincount(i,minlength=len(sample)))
    weight = .59*mask[sample,None]
    correction = np.zeros((len(sample),3))
    for t in times:
        transforms = pose(M,t)
        local = (transforms[j[sample]]*w[sample,:,None,None]).sum(1)
        basis = local[:,:,:3]
        pos = (basis@p[sample,:,None])[:,:,0]+local[:,:,3]
        moving = pos.copy()
        for _ in range(44):
            nearby = np.stack([np.bincount(i,weights=c[k],minlength=len(sample)) for c in moving.T],1)
            moving += weight*(nearby/degree[:,None]-moving)
        # Damped inverse because upper and lower arm can oppose each other.
        transpose = basis.transpose(0,2,1)
        normal = transpose@basis+.043*np.eye(3)
        correction += np.linalg.solve(normal,transpose@(moving-pos)[:,:,None])[:,:,0]
    correction *= amount/len(times)
    size = np.linalg.norm(correction,axis=1,keepdims=True)
    p[index] += (correction/np.maximum(1.,size/.011))[weld.ravel()]
    fresh = smooth(p,f,n)
    n[index] = norm(n[index]+mask[index,None]*(fresh[index]-n[index]))
    M.set(a['POSITION'],p)
    M.set(a['NORMAL'],n)
