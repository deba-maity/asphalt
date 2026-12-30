"""Distribute flexion through webbing and fingertip pads on the animated rig."""
import numpy as np
from atelier import norm


def area(data, faces):
    a,b,c = data[faces].transpose(1,0,2)
    return np.cross(b-a,c-a)


def grip_pose(m,thumb,curl,sides='rl'):
    """Skin matrices of a hand pose, sampled before the clip sets frame zero."""
    from action import Skeleton, euler, rotate, xyz
    rig = Skeleton(m)
    for side in sides:
        sign = 1. if side=='r' else -1.
        for finger in ('thumb','index','middle','ring','pinky'):
            bends = thumb if finger=='thumb' else curl
            if isinstance(bends,dict):
                bends = bends[finger]
            for i,(a,b,c) in enumerate(bends,1):
                rig.turn(f'{finger}_0{i}_{side}',euler(a,b*sign,c*sign))
    sk = m.j['skins'][0]
    frames = []
    for j in sk['joints']:
        p,q = rig.global_pose(rig.names[j])
        frames.append(np.column_stack([*[rotate(q,u) for u in xyz],p]))
    bind = m.arr(sk['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
    return np.asarray(frames)@bind


def sita_gestures(m,forest):
    """Finger fan at rest, a lightly cupped palm and the clenched hand in flight."""
    idle = {'index':[(10,0,-2),(16,0,0),(10,0,0)],
            'middle':[(13,0,-1),(20,0,0),(11,0,0)],
            'ring':[(16,0,1),(24,0,0),(13,0,0)],
            'pinky':[(18,1,4),(28,0,0),(15,0,0)]}
    gestures = [
        grip_pose(m,[(1,0,0),(2,0,0),(1,0,0)],idle,'l'),
        grip_pose(m,[(2,0,-1),(5,0,0),(16,2,0)],[(26,-1,0),(25,-1,0),(25,-1,0)],'r')]
    if forest:
        gestures.append(grip_pose(m,[(3,0,0),(6,0,0),(16,2,0)],
                                  [(35,0,0),(55,0,0),(34,0,0)],'r'))
    return gestures


def campaign_hands(m,grasp=False):
    """Keep the thumb web open in speech and when catching an arm."""
    poses = []
    for thumb,curve in [
        (((1,-6,21),(0,-3,10),(0,-2,7)),(4,6,3)),
        (((1,-6,21),(0,-3,10),(0,-2,7)),(10,15,9)),
        (((2,-6,20),(3,-3,10),(9,0,7)),(10,15,9)),
        (((2,-6,20),(2,-3,10),(6,-1,7)),(15,24,13)),
    ]:
        a,b,c = curve
        poses.append(grip_pose(m,thumb,[(a,-1,-4),(b,0,0),(c,0,0)]))
    if grasp:
        for scale in (.34,.89):
            curve = [(angle*scale,0,0) for angle in (42.,66.,41.)]
            poses.append(grip_pose(m,[(0,0,0)]*3,curve))
    return poses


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
    poses = [pose(m,time) for time in times]
    # A gesture used in the campaign may bend a digit further than this clip.
    # Test both together so the correction holds in the resting pose too.
    poses.extend(getattr(m,'grip_samples',()))
    for transform in poses:
        rig = transform[joints]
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
