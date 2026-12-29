"""Distribute flexion through webbing and fingertip pads on the animated rig."""
import numpy as np
from atelier import norm


def area(data, faces):
    a,b,c = data[faces].transpose(1,0,2)
    return np.cross(b-a,c-a)


def release(m, times, fitted=False):
    """Solve against several poses without changing the skeleton or joint budget."""
    from deformation import pose
    # After the pad meets the prop correct only the remaining tight folds.
    cutoff,goal,steps = (.03,.20,158) if fitted else (.32,.37,220)
    pr = m.j['meshes'][0]['primitives'][0]
    a = pr['attributes']
    pos,j,w = (m.arr(a[k]) for k in ('POSITION','JOINTS_0','WEIGHTS_0'))
    tri = m.arr(pr['indices']).reshape(-1,3)
    wrist = (abs(pos[:,0])>.635) & (pos[:,1]>1.285)
    tri = tri[wrist[tri].all(1)]
    # Share the solution across UV islands without welding the mesh.
    rows,idx = np.unique(tri,return_inverse=True)
    _,first,group = np.unique(np.rint(pos[rows]*1.e6),axis=0,return_index=True,return_inverse=True)
    group = group.ravel()
    p = pos[rows[first]].astype(float)
    joints = j[rows[first]]
    weight = w[rows[first]].astype(float)
    faces = group[idx.reshape(-1,3)]
    ref = area(p,faces)
    scale = np.linalg.norm(ref,axis=1).clip(1.e-10)
    samples = []
    active = np.zeros(len(scale),dtype=bool)
    for time in times:
        rig = pose(m,time)[joints]
        axes = (rig[:,:,:,:3]*weight[:,:,None,None]).sum(1)
        up = norm((axes[faces].mean(1)@norm(ref)[:,:,None])[:,:,0])
        points = (rig[:,:,:,:3]@p[:,None,:,None])[:,:,:,0]+rig[:,:,:,3]
        bent = (points*weight[:,:,None]).sum(1)
        stress = (area(bent,faces)*up).sum(1)
        active |= stress<cutoff*scale
        samples.append((points,up))
    if not active.any():
        return
    # Limit the solve to the fold and its neighbours.
    for _ in range(4):
        active = np.isin(faces,faces[active]).any(1)
    pick,idx = np.unique(faces[active],return_inverse=True)
    f = idx.reshape(-1,3)
    samples = [(points[pick],up[active]) for points,up in samples]
    base = weight[pick]
    q = base.copy()
    limit = goal*scale[active]
    for _ in range(steps):
        move = np.zeros_like(q)
        count = np.zeros(len(q))
        for points,up in samples:
            bent = (points*q[:,:,None]).sum(1)
            gap = limit-(area(bent,f)*up).sum(1)
            low = gap>1.e-10
            if not low.any():
                continue
            patch = f[low]
            tri = bent[patch]
            tangent = np.roll(tri,-1,axis=1)-np.roll(tri,1,axis=1)
            grad = np.cross(tangent,up[low,None,:])
            # Project the area gradient onto the current joint simplex.
            # Joints with zero influence cannot be introduced here.
            delta = points[patch]-tri[:,:,None,:]
            gradient = (delta*grad[:,:,None,:]).sum(3)
            change = q[patch]*gradient
            slope = (gradient*change).sum((1,2))
            adjust = gap[low]/np.maximum(slope,1.e-15)
            np.add.at(move,patch,adjust[:,None,None]*change)
            np.add.at(count,patch,1.)
        if not count.any():
            break
        q += (.76*move/np.maximum(count,1.)[:,None]).clip(-.04,.04)
        q = np.maximum(q,.01*base)
        q /= q.sum(1,keepdims=True)
    weight[pick] = q
    j[rows] = joints[group]
    w[rows] = weight[group]
    m.set(a['JOINTS_0'],j)
    m.set(a['WEIGHTS_0'],w)
