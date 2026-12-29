"""Support the acromion as the princes draw, guard and signal."""
import numpy as np
from atelier import norm, mul, quat
from proportions import ramp


def share_turn(rig, side):
    """Remove excess axial twist left by the direction-only arm solve."""
    from action import inverse, rotate, rotation
    upper = 'upperarm_'+side
    lower = 'lowerarm_'+side
    rest = rig.orig[upper]
    before = rig.rot[upper]
    axis = norm(rotate(rest,rig.original_lengths[lower]))
    delta = mul(before,inverse(rest))
    swing = rotation(axis,rotate(delta,axis))
    twist = mul(inverse(swing),delta)
    if twist[3]<0.:
        twist *= -1.
    roll = 2.*np.arctan2(np.dot(twist[:3],axis),twist[3])
    angle = 2.*np.arctan2(np.linalg.norm(swing[:3]),swing[3])
    # The draw arm turns further than the bow arm. Rotate the skin at
    # the shoulder independently of the elbow and the cuff below it.
    lift,wrap,carry = (.544,.119,.47) if side=='r' else (.58,.15,.76)
    partial = quat(swing[:3],angle*lift)
    rig.rot['Mantle_'+upper] = mul(mul(partial,quat(axis,roll*wrap)),rest)
    rig.rot[upper] = mul(mul(swing,quat(axis,roll*carry)),rest)
    # Preserve the world orientation of the forearm and all its children.
    undo = mul(inverse(rig.rot[upper]),before)
    rig.rot[lower] = mul(undo,rig.rot[lower])


def sockets(m, skin):
    """Share cap motion across the collar, shoulder and upper arm."""
    a = skin['attributes']
    p,j,w = (m.arr(a[k]) for k in ('POSITION','JOINTS_0','WEIGHTS_0'))
    names = [m.j['nodes'][i]['name'] for i in m.j['skins'][0]['joints']]
    for side,sign in [('l',1.),('r',-1.)]:
        distance = sign*p[:,0]
        use = np.flatnonzero((distance>.122)&(distance<.369)&(p[:,1]>1.26))
        u,y,z = distance[use],p[use,1],p[use,2]
        collar,cap,shaft = [names.index(k+side) for k in
                            ('clavicle_','Mantle_upperarm_','upperarm_')]
        k = np.zeros((len(use),len(names)))
        np.add.at(k,(np.arange(len(use))[:,None],j[use]),w[use])
        inside = ramp(u,.122,.298)
        outside = ramp(u,.206,.368)
        share = np.column_stack((1.-inside,inside-outside,outside))
        area = (1.-ramp(u,.333,.369))*ramp(y,1.295,1.373)
        ids = [collar,cap,shaft]
        total = k[:,ids].sum(1)
        k[:,ids] += area[:,None]*(share*total[:,None]-k[:,ids])
        if side=='l' and m.study=='Rama':
            # Under the silk the pectoral stretches as the collar rises.
            # Move gradually from rib to collar. Dropping a fifth influence
            # abruptly can invert a row of short triangles near the axilla.
            mask = ramp(z,.033,.083)*(1.-ramp(u,.205,.230))
            mask *= ramp(y,1.265,1.319)*(1.-ramp(y,1.508,1.544))*ramp(u,.114,.146)
            zone = [names.index('spine_0'+str(i)) for i in (3,2,1)]+[collar,cap]
            f = ramp(u,.127,.244)
            h = ramp(u,.132,.292)*ramp(y,1.313,1.383)
            v = (1.-ramp(y,1.31,1.413))*.3
            blend = np.column_stack(((1.-f)*(1.-v),(1.-f)*v,np.zeros_like(u),f*(1.-h),f*h))
            k[:,zone] += mask[:,None]*(blend*k[:,zone].sum(1)[:,None]-k[:,zone])
        order = np.argsort(-k,axis=1)[:,:4]
        val = np.take_along_axis(k,order,axis=1)
        j[use] = order
        w[use] = val/val.sum(1,keepdims=True)
    m.set(a['JOINTS_0'],j)
    m.set(a['WEIGHTS_0'],w)


def shoulder_silk(m, cloth):
    """Match the sash to the revised shoulder through the whole arc."""
    from torque import Contact
    body = m.j['meshes'][0]['primitives'][0]
    skin = m.arr(body['attributes']['POSITION'])
    contact = Contact(m,(skin[:,0]>.039)&(skin[:,0]<.292)&(skin[:,1]>1.205))
    a = cloth['attributes']
    p,j,w = (m.arr(a[k]) for k in ('POSITION','JOINTS_0','WEIGHTS_0'))
    x,y,z = p.T
    strength = ramp(y,1.34,1.449)*ramp(x,.067,.132)
    use = np.flatnonzero(strength>0)
    joint,weight,_,_ = contact.fit(p[use],.00094)
    intensity = strength[use,None]
    keys = np.column_stack((j[use],joint))
    load = np.column_stack((w[use]*(1.-intensity),weight*intensity))
    total = np.zeros((len(use),len(m.j['skins'][0]['joints'])))
    np.add.at(total,(np.arange(len(use))[:,None],keys),load)
    order = np.argsort(-total,axis=1)[:,:4]
    val = np.take_along_axis(total,order,axis=1)
    j[use] = order
    w[use] = val/val.sum(1,keepdims=True)
    m.set(a['JOINTS_0'],j)
    m.set(a['WEIGHTS_0'],w)
