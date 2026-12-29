"""Carry palm rotation through the forearm, preserving wrist cross-sections."""
import numpy as np
from atelier import add, norm, mul, quat


# Fractions along the two forearm bones and the local rotation at each ring.
STATIONS = np.array([.12, .36, .57, .78, .97])
ROLL = (0., .18, .46, .74, .965)


def elbow_weights(m):
    """Spread the inner fold without rotating the shoulder or the wrist."""
    if __package__:
        from .proportions import ramp
    else:
        from proportions import ramp
    sk = m.j['skins'][0]
    names = [m.j['nodes'][i]['name'] for i in sk['joints']]
    origins = np.linalg.inv(m.arr(sk['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1))
    a = m.j['meshes'][0]['primitives'][0]['attributes']
    j,w,p = (m.arr(a[k]) for k in ('JOINTS_0','WEIGHTS_0','POSITION'))
    for side,sign in (('l',1),('r',-1)):
        order = [names.index(k+'_'+side) for k in ('upperarm','Bend_lowerarm','lowerarm')]
        pivot = origins[order[2],0,3]
        length = abs(origins[names.index('hand_'+side),0,3]-pivot)
        width = min(.133,length*.56)
        x = (sign*(p[:,0]-pivot))/width
        ids = np.flatnonzero((abs(x)<1.19) & (p[:,1]>1.29))
        # Two overlapping eased transitions leave the crease on the
        # half-angle joint. Preserve the cloth attachments at the ends.
        u = x[ids]
        front = ramp(u,-1.,.30)
        back = ramp(u,-.30,1.)
        shape = np.stack(((1.-front)*(1.-back), front+back-2*front*back, front*back),axis=1)
        weight = (1.-ramp(abs(u),.74,1.16))[:,None]
        mixed = np.zeros((len(ids),len(names)))
        np.add.at(mixed,(np.arange(len(ids))[:,None],j[ids]),w[ids]*(1.-weight))
        mixed[:,order] += weight*shape
        choose = np.argsort(-mixed,axis=1)[:,:4]
        val = np.take_along_axis(mixed,choose,axis=1)
        j[ids] = choose
        w[ids] = val/val.sum(1,keepdims=True)
    m.set(a['JOINTS_0'],j)
    m.set(a['WEIGHTS_0'],w)


def setup(m):
    elbow_weights(m)
    sk = m.j['skins'][0]
    ids = sk['joints']
    nodes = m.j['nodes']
    bind = m.arr(sk['inverseBindMatrices'])
    m.pronation = []
    for side,sign in (('l',1),('r',-1)):
        lower = 'lowerarm_'+side
        index = ids.index(m.nameid(lower))
        elbow = np.linalg.inv(bind[index].reshape(4,4).T)[:3,3]
        hand = ids.index(m.nameid('hand_'+side))
        wrist = np.linalg.inv(bind[hand].reshape(4,4).T)[:3,3]
        keys = [index]
        data = nodes[ids[index]]
        for k in range(1,len(ROLL)):
            key = f'Radius{k}_{side}'
            helper = m.node(key,None,m.nameid('upperarm_'+side),
                            translation=data['translation'],rotation=data['rotation'])
            keys.append(len(ids))
            ids.append(helper)
            bind = np.vstack([bind,bind[index]])
        m.pronation.append((side,keys))
        for primitive in m.j['meshes'][0]['primitives']:
            a = primitive['attributes']
            if 'JOINTS_0' not in a:
                continue
            joints = m.arr(a['JOINTS_0'])
            weights = m.arr(a['WEIGHTS_0'])
            active = ((joints==index)*weights).sum(1)
            p = m.arr(a['POSITION'])
            u = (p[:,0]-elbow[0])/(wrist[0]-elbow[0])
            use = np.flatnonzero((active>0.) & (u>STATIONS[0]) & (p[:,0]*sign>0.))
            if not len(use):
                continue
            # Rigid jewellery takes the central turn, keeping each hoop circular.
            level = u[use] if primitive is m.j['meshes'][0]['primitives'][0] else .57
            value = np.broadcast_to(np.interp(level,STATIONS,np.arange(len(keys))),use.shape)
            left = np.minimum(value.astype(int),len(keys)-2)
            alpha = value-left
            split = active[use]
            base = weights[use]*(joints[use]!=index)
            pairs = np.column_stack([joints[use],np.take(keys,left),np.take(keys,left+1)])
            values = np.column_stack([base,split*(1.-alpha),split*alpha])
            keep = np.argsort(-values,axis=1)[:,:4]
            top = np.take_along_axis(values,keep,1)
            joints[use] = np.take_along_axis(pairs,keep,1)
            weights[use] = top/top.sum(1,keepdims=True)
            m.set(a['JOINTS_0'],joints)
            m.set(a['WEIGHTS_0'],weights)
    sk['inverseBindMatrices'] = add(m.j['accessors'],dict(
        bufferView=m.block(bind.astype('<f4').tobytes()),componentType=5126,
        count=len(bind),type='MAT4'))


def distribute(rig):
    from action import inverse, blend
    for side,_ in rig.M.pronation:
        lower = 'lowerarm_'+side
        hand = 'hand_'+side
        length = norm(rig.original_lengths[hand])
        delta = mul(rig.rot[hand],inverse(rig.orig[hand]))
        if delta[3] < 0:
            delta = -delta
        # Project only the axial component onto the ulna. A bent wrist
        # must still articulate at its socket rather than bending the arm.
        roll = 2.*np.arctan2(np.dot(length,delta[:3]),delta[3])
        for k,fraction in enumerate(ROLL[1:],1):
            rig.rot[f'Radius{k}_{side}'] = mul(rig.rot[lower],quat(length,roll*fraction))
        neutral = mul(quat(length,roll),rig.orig[hand])
        rig.rot['Bend_'+hand] = blend(neutral,rig.rot[hand],.53)
