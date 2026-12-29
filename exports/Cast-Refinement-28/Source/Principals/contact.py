"""Compress pads at a held prop, returning displacements to the bind mesh."""
import numpy as np
from atelier import norm


def apply(m, primitive, indices, delta):
    a = primitive['attributes']
    p = m.arr(a['POSITION'])
    p[indices] += delta
    m.set(a['POSITION'],p)
    # Rotate the normals only where a pad moved, including its first ring.
    tri = m.arr(primitive['indices']).reshape(-1,3)
    edits = np.zeros(len(p))
    edits[indices] = np.linalg.norm(delta,axis=1)
    near = tri[(edits[tri]>1.e-7).any(1)]
    if not len(near):
        return
    affected = np.unique(near)
    influence = np.zeros(len(p))
    for column in near.T:
        np.maximum.at(influence,column,edits[near].max(1))
    normal = m.arr(a['NORMAL'])
    u,v,w = p[tri].transpose(1,0,2)
    area = np.cross(v-u,w-u)
    sums = np.zeros_like(p)
    for col in tri.T:
        np.add.at(sums,col,area)
    old = normal[affected]
    corrected = norm(sums[affected])
    corrected[(corrected*old).sum(1)<0.] *= -1.
    mix = np.clip(influence[affected,None]/.002,0.,.77)
    normal[affected] = norm(old*(1.-mix)+corrected*mix)
    m.set(a['NORMAL'],normal)
    if 'TANGENT' in a:
        tangent = m.arr(a['TANGENT'])
        v = tangent[affected,:3]
        n = normal[affected]
        tangent[affected,:3] = norm(v-(v*n).sum(1,keepdims=True)*n)
        m.set(a['TANGENT'],tangent)


def matrices(m, primitive, ids, t, joint=None):
    from deformation import pose
    a = primitive['attributes']
    j = m.arr(a['JOINTS_0'])[ids]
    w = m.arr(a['WEIGHTS_0'])[ids]
    return (pose(m,t,joint)[j]*w[:,:,None,None]).sum(1)


def bind_shift(mat,delta):
    # Invert blended local rotations with a small regulariser at the folds.
    rot = mat[:,:,:3]
    inv = np.linalg.pinv(rot, rcond=.15)
    return (inv@delta[:,:,None])[:,:,0]


def cylinder(m,shield=False):
    from action import LEFT_CENTER
    if __package__:
        from .mudra import hilt
    else:
        from mudra import hilt
    sword = getattr(m,'sword',False)
    joint = 'hand_r' if sword else 'hand_l'
    offset = hilt(m) if sword else getattr(m,'bow_center',LEFT_CENTER)
    radius = getattr(m,'handle_radius',.01738) if sword else .01323
    lean = 0. if sword else .103
    if shield:
        joint,offset,radius,lean = 'hand_l',m.shield_offset,m.shield_radius,0.
    sk = m.j['skins'][0]
    i = sk['joints'].index(m.nameid(joint))
    bind = np.linalg.inv(m.arr(sk['inverseBindMatrices'])[i].reshape(4,4).T)
    origin = bind[:3,3]+offset
    primitive = m.j['meshes'][0]['primitives'][0]
    p = m.arr(primitive['attributes']['POSITION'])
    selected = np.flatnonzero((np.abs(p[:,0]-origin[0])<.116) & (p[:,1]>1.33))
    mat = matrices(m,primitive,selected,4.3,joint)
    offset = (mat[:,:,:3]@p[selected,:,None])[:,:,0]+mat[:,:,3]-origin
    # Allow the entire thickness of the binding. The shallow falloff past
    # the contact circle avoids a hard line in the thumb and palm.
    r = offset[:,:2].copy()
    r[:,0] -= offset[:,2]*lean
    dist = np.linalg.norm(r,axis=1,keepdims=True)
    change = radius-dist
    push = np.where(change<-.002,0.,np.where(change<.002,(change+.002)**2/.008,change))
    if push.max()>.009:
        raise ValueError('Adjust joint pose before fitting the grip')
    delta = np.zeros_like(offset)
    delta[:,:2] = norm(r)*push
    apply(m,primitive,selected,bind_shift(mat,delta))
