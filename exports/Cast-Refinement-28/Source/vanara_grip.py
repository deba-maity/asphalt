"""Distribute pressure between the fingertips and the wrapped grip."""

import numpy as np
from atelier import norm
from action import R_GRIP, inverse, rotate
from deformation import pose
from pavana import ease
from vayu import smooth


def sculpt(M,body):
    """Round the gripping thumb over the leather and taper the free wrist."""
    from vayu import bell
    attrs = body['attributes']
    p,n = [M.arr(attrs[tag]) for tag in ('POSITION','NORMAL')]
    joints = M.j['skins'][0]['joints']
    inverse = M.arr(M.j['skins'][0]['inverseBindMatrices']).reshape(-1,4,4)
    def at(joint):
        return np.linalg.inv(inverse[joints.index(M.nameid(joint))].T)[:3,3]
    root = at('thumb_02_r')
    along = norm(at('thumb_04_leaf_r')-root)
    up = norm(np.array([.0,.0,1.])-along*along[2])
    across = np.cross(along,up)
    z,y,x = ((p-root)@np.stack([up,across,along]).T*1000.).T
    z -= np.interp(x,[-12.,.0,26.,46.,61.,69.],[2.,-1.,-4.,-6.,-4.,-1.8])
    y -= 1.4*ease(x,64.,34.)
    pad = bell(x-56.,18.)
    joint = bell(x-35.,9.)
    width = .159+.119*joint+.279*pad
    thickness = .132+.106*joint+.226*pad
    gain = ease(x,6.,31.)*ease(np.hypot(z,y),25.,17.)
    p += .001*gain[:,None]*((width*y)[:,None]*across+(thickness*z)[:,None]*up)

    mask = gain
    if getattr(M,'is_vayu',False):
        # Follow the metacarpal back into the thumb side of the wrist.
        # Leave the cuff section and the contact patch on the beads fixed.
        x,y,z = (p*1000.).T
        shape = bell(x-719.,18.)*bell(y-1418.,27.)*ease(z,-12.,19.)
        shape *= ease(x,684.,706.)
        p += shape[:,None]*np.array([-.0049,-.0093,.0116])
        mask = np.maximum(mask,shape)
    delta = smooth(p,M.arr(body['indices']).reshape(-1,3),n)-n
    M.set(attrs['POSITION'],p)
    M.set(attrs['NORMAL'],norm(n+delta*ease(mask,.0,.064)[:,None]))


def spiral(M):
    """Outer leather surface from both helical windings of the gada."""
    node = M.j['nodes'][M.nameid('Grip Mace')]
    mount = M.j['nodes'][node['children'][0]]
    geometry = M.j['meshes'][mount['mesh']]['primitives']
    wraps = []
    for part in geometry:
        material = M.j['materials'][part['material']]['name']
        if material not in ('Forge | strap','Forge | patina'):
            continue
        p = M.arr(part['attributes']['POSITION'])
        f = M.arr(part['indices']).reshape(-1,3)
        wraps.append(p[f[(abs(p[:,1])<.101)[f].all(1)]])
    return np.vstack(wraps)


def radius(mesh,q):
    """Intersect the finger rays with the actual spiral, keeping the outermost hit."""
    axis = q.copy()
    axis[:,1] = .0
    direction = norm(axis)
    start = q-axis
    mid = mesh.mean(1)
    # The gap can exceed a millimetre between neighbouring windings.
    i,j = np.where(np.linalg.norm(q[:,None]-mid,axis=2)<.015)
    a,b,c = mesh[j].transpose(1,0,2)
    u,v = b-a,c-a
    h = np.cross(direction[i],v)
    g = np.cross(start[i]-a,u)
    det = (h*u).sum(1)
    with np.errstate(divide='ignore',invalid='ignore'):
        x = ((start[i]-a)*h).sum(1)/det
        y = (g*direction[i]).sum(1)/det
        distance = (v*g).sum(1)/det
    hit = (x>=-1.e-6)&(y>=-1.e-6)&(x+y<1.000001)
    surface = np.full(len(q),.018)
    np.maximum.at(surface,i[hit],distance[hit])
    return surface


def pads(M,body):
    """Keep finger bones and nails fixed. Compress the skin at the grip."""
    sculpt(M,body)
    attrs = body['attributes']
    p,n,j,w = [M.arr(attrs[tag]) for tag in ('POSITION','NORMAL','JOINTS_0','WEIGHTS_0')]
    bones = M.j['skins'][0]
    wrist = bones['joints'].index(M.nameid('hand_r'))
    matrix = M.arr(bones['inverseBindMatrices']).reshape(-1,4,4)[wrist].T
    centre = np.linalg.inv(matrix)[:3,3]+M.j['nodes'][M.nameid('Grip Mace')]['translation']
    frame = np.stack([rotate(inverse(R_GRIP),e) for e in np.eye(3)])
    T = pose(M,2.517,'hand_r')
    hand = np.flatnonzero(p[:,0]<-.708)
    B = (T[j[hand]]*w[hand,:,None,None]).sum(1)
    local = (B[:,:,:3]@p[hand,:,None])[:,:,0]+B[:,:,3]
    q = (local-centre)@frame.T
    axis = q.copy()
    axis[:,1] = .0
    distance = np.linalg.norm(axis,axis=1)
    take = (distance<.032)&(abs(q[:,1])<.074)
    ids = hand[take]
    r = radius(spiral(M),q[take])
    gap = distance[take]-r
    # Ease outward pressure into the surrounding pads. The smaller finger
    # closes the last fraction of a millimetre against a raised seam.
    d2 = np.sum((q[take,None]-q[take][None])**2,axis=2)
    contact = np.maximum(.0,-gap[:,None]-.09e-3)*np.exp(-d2/.008**2)
    shift = contact.max(0)
    peak = np.flatnonzero(q[take,1]<-.032)
    last = peak[gap[peak].argmin()]
    shift -= max(.0,gap[last]-.00004)*np.exp(-d2[last]/.009**2)
    delta = (norm(axis[take])*shift[:,None])@frame
    p[ids] += np.linalg.solve(B[take,:,:3],delta[:,:,None])[:,:,0]
    changed = smooth(p,M.arr(body['indices']).reshape(-1,3),n)
    factor = .61*ease(abs(shift),.00008,.0011)
    n[ids] = norm(n[ids]+factor[:,None]*(changed[ids]-n[ids]))
    M.set(attrs['POSITION'],p)
    M.set(attrs['NORMAL'],n)
