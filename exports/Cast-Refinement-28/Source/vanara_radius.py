"""Distribute wrist roll on the vanara rig, which has no hand helper bone."""
import numpy as np

from action import inverse
from atelier import add, norm, mul, quat
from vayu import ramp


# Fractional distances from the elbow. Put a station under the metal cuff so
# the turn of the guard follows the skin at its centre.
DISTANCE = np.array([.117,.274,.42,.608,.751,.889,.982])
TURN = (.0,.093,.273,.518,.754,.931,.995)


def mount(M,body):
    sk = M.j['skins'][0]
    bind = M.arr(sk['inverseBindMatrices']).copy()
    joints = sk['joints']
    a = body['attributes']
    p,j,w = [M.arr(a[tag]) for tag in ('POSITION','JOINTS_0','WEIGHTS_0')]
    M.wrist_roll = {}
    for side,d in (('l',1.),('r',-1.)):
        arm = M.nameid('lowerarm_'+side)
        lower = joints.index(arm)
        palm = joints.index(M.nameid('hand_'+side))
        elbow = np.linalg.inv(bind[lower].reshape(4,4).T)[:3,3]
        wrist = np.linalg.inv(bind[palm].reshape(4,4).T)[:3,3]
        data = M.j['nodes'][arm]
        helpers = [lower]
        for k in range(1,len(TURN)):
            name = f'Forearm{k}_{side}'
            node = M.node(name,None,M.nameid('upperarm_'+side),
                          translation=data['translation'],rotation=data['rotation'])
            helpers.append(len(joints))
            joints.append(node)
            bind = np.vstack([bind,bind[lower]])
        x = d*(p[:,0]-elbow[0])
        span = abs(wrist[0]-elbow[0])
        ids = np.flatnonzero((p[:,1]>1.268)&(x>span*DISTANCE[0])&(x<span+.054))
        # Preserve opposition and finger weights while evening the wrist fold.
        local = x[ids]-span
        arm_w = np.sum((j[ids]==lower)*w[ids],1)
        hand_w = np.sum((j[ids]==palm)*w[ids],1)
        total = arm_w+hand_w
        blend = 1.-ramp(abs(local),.037,.054)
        hand_w += blend*(ramp(local,-.031,.036)*total-hand_w)
        arm_w = total-hand_w
        f = np.interp(x[ids]/span,DISTANCE,np.arange(len(TURN)))
        low = np.minimum(np.floor(f).astype(int),len(TURN)-2)
        alpha = f-low
        base = w[ids]*~np.isin(j[ids],[lower,palm])
        slots = np.column_stack([j[ids],np.take(helpers,low),np.take(helpers,low+1),
                                 np.full(len(ids),palm)])
        weights = np.column_stack([base,arm_w*(1.-alpha),arm_w*alpha,hand_w])
        order = np.argsort(-weights,axis=1)[:,:4]
        top = np.take_along_axis(weights,order,axis=1)
        j[ids] = np.take_along_axis(slots,order,axis=1)
        w[ids] = top/top.sum(1,keepdims=True)
    M.set(a['JOINTS_0'],j)
    M.set(a['WEIGHTS_0'],w)
    sk['inverseBindMatrices'] = add(M.j['accessors'],dict(
        bufferView=M.block(bind.astype('<f4').tobytes()),componentType=5126,
        count=len(bind),type='MAT4'))


def follow(rig):
    for side in ('l','r'):
        arm = 'lowerarm_'+side
        wrist = 'hand_'+side
        delta = mul(rig.rot[wrist],inverse(rig.orig[wrist]))
        axis = norm(rig.original_lengths[wrist])
        theta = 2.*np.arctan2(np.dot(axis,delta[:3]),delta[3])
        # Keep the same branch when a quaternion crosses its antipode. A
        # rotation in the other direction would wind the sleeve through itself.
        def signed(value):
            return np.arctan2(np.sin(value),np.cos(value))
        anchor = rig.M.wrist_roll.setdefault(side,signed(theta))
        roll = anchor+signed(theta-anchor)
        for k,ratio in enumerate(TURN[1:],1):
            rig.rot[f'Forearm{k}_{side}'] = mul(rig.rot[arm],quat(axis,roll*ratio))
