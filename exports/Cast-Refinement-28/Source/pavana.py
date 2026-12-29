"""Shoulder girdle, arm sections and wrist alignment for the vanara studies."""
from math import atan2

import numpy as np
from action import mul, norm, quat, rotate, rotation


def ease(x, a, b):
    t = np.clip((x - a) / (b - a), 0., 1.)
    return t*t*(3.-2.*t)


def bell(x, centre, width):
    return np.exp(-((x-centre)/width)**2)


def musculature(q, strength=1.):
    """Keep the deltoid attached to the clavicle, with a narrower insertion.

    The T pose runs down X, with the flexor surface toward positive Z.
    Preserve the seam at the base of the neck and both palm sockets.
    """
    x, y, z = (q * 1000.).T
    u = abs(x)
    v = y-1445.
    w = z+10.
    front = ease(w, -18, 88)
    rear = ease(-w, -8, 92)
    cuff = ease(u, 182, 267) * ease(y, 1269, 1346)
    cap = bell(u, 282, 72)
    triceps = bell(u, 388, 68)
    elbow = bell(u, 493, 44)
    flexors = bell(u, 571, 68)
    wrist = bell(u, 686, 51) * (1-ease(u, 685, 731))
    # The latissimus should carry down to the top of the belt. Avoid
    # extending the sternum into the bead strings or the palm over them.
    flank = ease(y, 976, 1094) * (1.-ease(y, 1230, 1397)) * (1.-ease(u, 186, 228))
    oblique = bell(u, 142, 46) * bell(y, 1220, 106)
    d = np.stack((
        x * (.108 * flank + .017 * oblique),
        v * cuff * (-.157 * cap - .093 * triceps + .046 * elbow - .038 * flexors + .109 * wrist),
        w * cuff * (-.175 * cap - .177 * triceps + .073 * elbow - .025 * flexors + .081 * wrist)
        + w * .043 * flank * (1. - front * .68)
    ), axis=1)
    # The posterior deltoid sat higher than the sloping trapezius. Soften
    # the valley between them and break the circular silhouette at the biceps.
    top = ease(y, 1433, 1517)
    d[:, 1] += (4.1 * bell(u, 199, 48) - 2.8 * bell(u, 318, 76)) * top
    d[:, 1] += cuff * ((5.1 * front - 2.2) * triceps - 3.8 * flexors * rear)
    d[:, 2] += cuff * (8.2 * bell(u, 315, 58) * rear + 6. * triceps * rear)
    d[:, 2] -= 3.7 * bell(u, 210 + .25 * v, 36) * front * bell(v, -17, 62)
    d[:, 2] += 2.6 * bell(u, 178 + .27 * v, 26) * front * bell(v, -13, 67)
    d[:, 2] += 5.6 * bell(u, 217 + .07*v, 29) * front * bell(v,53.,32.)
    # Bring out the extensor ridge and blend it out before the wrist crease.
    d[:, 2] += 3.7 * flexors * bell(v, 13, 23) * front
    d[:, 2] -= 16.1 * bell(u, 511, 22) * bell(v, 17, 51) * rear
    d[:, 2] += (6.3 * bell(u, 469, 27) + 10.7 * bell(u, 554, 28)) * rear * bell(v, 9, 64)
    d[:, 1] -= 7.3 * bell(u, 467, 31) * ease(v, 7, 51)
    d[:, 1] += 3.8 * bell(u, 505, 22) * ease(v, 12, 55)
    d[:, 2] += 3.6 * bell(u, 466, 34) * rear
    d[:, 2] += 4.1 * bell(u, 546, 26) * rear * bell(v,-15.,27.)
    # The broad cap narrows into the deltoid tuberosity between the two
    # heads of the upper arm. Keep this plane continuous into the chest.
    crease = bell(u, 306.+.45*v, 31.) * bell(v, -7., 72.)
    d[:, 2] -= 4.6*crease*front
    d[:, 2] += 5.5*bell(u, 259.+.37*v, 34.)*bell(v, 11., 57.)*front
    d[:, 1] += 1.9*bell(u, 271., 39.)*top*front
    # The cap fans into the upper third of the humerus, with the lateral
    # triceps behind and a long narrow division above the elbow.
    ridge = bell(u, 324.+.37*v, 52.)*bell(w, 45., 33.)
    split = bell(u, 371.+.22*v, 49.)*bell(w, 37., 14.)
    septum = bell(u, 441., 44.)*bell(w, 2.+.31*(u-421.), 17.)
    d[:,1] += (5.8*ridge-3.6*split-4.1*septum)*ease(v,7.,56.)
    d[:,1] -= 4.2*bell(u,276.,48.)*ease(v,35.,83.)
    d[:,2] += front*(4.4*bell(u,424.,46.)*bell(v,23.,24.)-2.8*bell(u,449.,31.)*bell(v,-2.,8.))
    # Carry the long back muscles down into the belt. The lateral wall
    # needs depth as well as width, particularly in the rear three-quarter.
    lower = bell(y,1186.,157.) * (1.-ease(u,119.,223.)) * ease(y,978.,1061.)
    back = 1.-ease(z,-27.,81.)
    d[:, 2] -= lower * back * (19.1 + 6.2*bell(u,51.,32.))
    d[:, 2] -= 7.6 * bell(y,1330.,117.) * bell(u,84.,51.) * back
    # Shallow tendinous intersections above the sash.
    abs_zone = bell(u,49.,53.)*front
    for level in (1145.,1204.,1263.,1323.):
        d[:,2] -= 2.6 * abs_zone * bell(y,level-.085*u,8.3)
        d[:,2] += 2.4 * abs_zone * bell(y,level+25.-.085*u,20.)
    d[:,2] -= 2.4 * bell(u,98.+.077*(y-1193.),7.) * front * bell(y,1225.,87.)
    return q + d * (.001 * strength)


def sternum(q,tone):
    x,y,z = q.T
    u = np.abs(x)
    region = (u>.058)&(u<.083)&(z>.046)&(y>1.255)&(y<1.554)
    height,depth = y[region],z[region]
    keys = np.linspace(1.28,1.535,70)
    profile = np.array([np.average(depth,weights=bell(height,h,.012)) for h in keys])
    fold = bell(u,0.,.029)*.011+bell(u,0.,.053)*.006
    target = np.interp(y,keys,profile)-fold
    mask = ease(y,1.291,1.35)*(1.-ease(y,1.494,1.531))
    mask *= ease(z,.034,.077)*(1.-ease(u,.031,.077))
    q[:,2] += .91*mask*(target-z)
    tone *= 1.+.161*mask*bell(u,0.,.017)


def muscle_tone(q):
    """Restrained skin colour at insertions, vessels and flexion creases."""
    x,y,z = (q*1000.).T
    u = abs(x)
    v = y-1445.
    w = z+10.
    front = ease(w,0.,72.)
    top = ease(v,0.,52.)
    arm = ease(u,191.,251.)*ease(y,1287.,1350.)
    pit = bell(u,235.,61.) * bell(v,-76.,33.)
    elbow = bell(u,516.,35.)*bell(w,-63.,32.)
    flex = bell(u,500.+.17*v,12.)*front
    groove = bell(u,371.+.22*v,49.)*bell(w,37.,14.)
    septum = bell(u,438.,42.)*bell(w,2.+.31*(u-421.),17.)
    insertion = bell(u,309.+.45*v,16.)*bell(v,5.,72.)*front
    shadow = arm * (.16*pit + .146*flex + .087*insertion + top*(.08*groove+.095*septum))
    highlight = arm * (.041*bell(u,324.+.37*v,52.)*bell(w,45.,33.)*top
                       + .038*bell(u,428.,39.)*bell(v,23.,24.)*front)
    warm = .16*arm*elbow
    return np.column_stack([1.+highlight-shadow-warm*factor for factor in (.34,.88,1.)])


def plant_soles(q):
    """Settle the ball and toe pads while keeping the arch and ankle axes."""
    x,y,z = (q*1000.).T
    toes = ease(z,134.,168.)
    ball = ease(z,-11.,69.)*(1.-ease(z,198.,244.))
    metatarsal = np.where(x>0.,9.84,3.99)
    lower = ball*((1.-toes)*metatarsal + toes*np.where(x>0.,5.1,1.97))
    heel = 2.91*(x<0.)*(1.-ease(z,-41.,-1.))
    q[:,1] += (heel-lower)*(1.-ease(y,76.,149.))*.001
    return q


def shoulder_weights(M, pr):
    """Diffuse the armpit blend over the welded triangle fan at UV islands."""
    a = pr['attributes']
    p = M.arr(a['POSITION'])
    faces = M.arr(pr['indices']).reshape(-1,3)
    x, y, z = p.T
    mask = ease(abs(x),.119,.181) * (1.-ease(abs(x),.315,.377))
    mask *= ease(y,1.233,1.312) * (1.-ease(y,1.519,1.573))
    sub = faces[(mask[faces] > .0001).any(axis=1)]
    ids, rev = np.unique(sub, return_inverse=True)
    _, which, welded = np.unique(np.rint(1e5*p[ids]), axis=0, return_index=True, return_inverse=True)
    welded = welded.ravel()
    index = ids[which]
    tri = welded[rev.reshape(-1,3)]
    pairs = np.concatenate((tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]))
    target, src = np.unique(np.r_[pairs,pairs[:,::-1]],axis=0).T
    count = np.maximum(1.,np.bincount(target,minlength=len(index)))
    J = M.arr(a['JOINTS_0'])
    W = M.arr(a['WEIGHTS_0'])
    ids_used, reduced = np.unique(J[index], return_inverse=True)
    influences = np.zeros((len(index),len(ids_used)))
    np.add.at(influences,(np.arange(len(index))[:,None],reduced.reshape(-1,4)),W[index])
    for _ in range(22):
        adjacent = np.stack([np.bincount(target,weights=c[src],minlength=len(index)) for c in influences.T],1)
        influences += .59*mask[index,None]*(adjacent/count[:,None]-influences)
    choice = np.argsort(-influences,axis=1)[:,:4]
    top = np.take_along_axis(influences,choice,axis=1)
    J[ids] = ids_used[choice][welded]
    W[ids] = (top/top.sum(axis=1,keepdims=True))[welded]
    M.set(a['JOINTS_0'],J)
    M.set(a['WEIGHTS_0'],W)
    # The compressed shoulder seam caught the key as a hard specular line.
    # Preserve the forms while averaging the normal across its two UV islands.
    source = M.arr(a['NORMAL'])
    normals = source[index].copy()
    softness = mask[index]*ease(p[index,1],1.343,1.45)
    for _ in range(44):
        adjacent = np.stack([np.bincount(target,weights=c[src],minlength=len(index)) for c in normals.T],1)
        normals = norm(normals + .59*softness[:,None]*(adjacent/count[:,None]-normals))
    source[ids] = normals[welded]
    M.set(a['NORMAL'],source)


def wrist_weights(M,pr):
    """Release the forearms and fingers from incidental trunk weights.

    The male vanara rig has a lower arm helper and a direct wrist joint.
    Keep that pair and the existing distribution among the finger joints.
    """
    sk = M.j['skins'][0]
    names = [M.j['nodes'][i]['name'] for i in sk['joints']]
    trunk = [i for i,name in enumerate(names)
             if name in ('root','pelvis','spine_01','spine_02','spine_03')]
    a = pr['attributes']
    p,j,w = [M.arr(a[k]) for k in ('POSITION','JOINTS_0','WEIGHTS_0')]
    distal = ease(abs(p[:,0]),.566,.611)*ease(p[:,1],1.25,1.33)
    w *= 1.-distal[:,None]*np.isin(j,trunk)
    weights = w.sum(1,keepdims=True)
    if np.any(weights<.001):
        raise ValueError('Unexpected trunk-only weight in the distal arm')
    M.set(a['WEIGHTS_0'],w/weights)


def hand_surface(M, pr):
    """Round the palm silhouette and bring out the extensor tendons in bind space."""
    a = pr['attributes']
    p, normal, colour = [M.arr(a[k]) for k in ('POSITION','NORMAL','COLOR_0')]
    triangles = M.arr(pr['indices']).reshape(-1,3)
    use = triangles[np.any(np.abs(p[triangles,0]) > .688, axis=1)]
    ids, rev = np.unique(use, return_inverse=True)
    _, first, map_to = np.unique(np.rint(p[ids]*1e5),axis=0,return_index=True,return_inverse=True)
    map_to = map_to.ravel()
    tri = map_to[rev.reshape(-1,3)]
    pos = p[ids[first]].copy()
    links = np.concatenate([tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]])
    u,v = np.unique(np.concatenate((links,links[:,::-1])),axis=0).T
    degree = np.maximum(1.,np.bincount(u,minlength=len(pos)))
    extent = ease(np.abs(pos[:,0]),.688,.744)
    palm = 1.-ease(abs(pos[:,0]),.795,.836)
    for rate in [.55,.54,.45,-.27,.27] + [palm*f for f in (.54,.46,.52,.49,.43,.38,.32,.29)]:
        average = np.stack([np.bincount(u,weights=c[v],minlength=len(pos)) for c in pos.T],1)/degree[:,None]
        pos += (rate*extent)[:,None]*(average-pos)
    x,y,z = (pos*1000.).T
    x = abs(x)
    dorsal = ease(y,1436,1453)
    warm = np.zeros_like(x)
    white = np.zeros_like(x)
    for root,mid,end,depth,slant in [(827,857,883,19,-.015),(824,860,888,-4,-.03),
                                       (819,852,879,-28,-.01),(808,838,863,-48,-.044)]:
        lateral = z-depth-slant*(x-root)
        tendon = lateral+(depth+10.)*.0034*np.maximum(0.,root-x)
        cable = bell(tendon,0.,5.1) * bell(x,774,51) * dorsal
        head = bell(lateral,0.,9.) * bell(x,root-5.,10.)
        joint = bell(lateral,0.,10.) * (bell(x,mid,5.9)+.65*bell(x,end,4.7))
        fold = bell(lateral,0.,9.) * (bell(x,mid-2.,2.1)+.84*bell(x,end,2.01))
        digit = ease(y,1433.,1444.)
        pos[:,1] += .001*(1.48*cable+(2.08*head+1.15*joint-.55*fold)*digit)
        warm += (.142*head+.14*joint+.18*fold)*digit
        white += .031*cable
    # The thumb mound rolls into the metacarpals, and the extensor
    # tendons emerge from under a broad, gently rounded wrist.
    pos[:,1] += .001*dorsal*(3.6*bell(x,769.,27.)*bell(z,-5.,27.) +
                             1.1*bell(x,742.,14.)*bell(z,-26.,12.))
    p[ids] = pos[map_to]
    tint = np.stack([white-.44*warm,white-.81*warm,white-warm],1)
    colour[ids,:3] *= 1.+tint[map_to]
    from vayu import smooth
    surface = smooth(p, triangles, normal)
    hand = surface[ids[first]]
    for _ in range(7):
        average = np.stack([np.bincount(u,weights=c[v],minlength=len(pos)) for c in hand.T],1)/degree[:,None]
        hand = norm(hand+(.19+.41*palm)[:,None]*(average-hand))
    normal[ids] = norm(normal[ids]+extent[map_to,None]*.93*(hand[map_to]-normal[ids]))
    M.set(a['POSITION'],p)
    M.set(a['NORMAL'],normal)
    M.set(a['COLOR_0'],colour)


def elbow_folds(rig):
    """Clear the inside crease and preserve the olecranon on flexion."""
    for side in ('l', 'r'):
        shoulder, elbow, wrist = [rig.global_pose(n+'_'+side)[0] for n in ('upperarm','lowerarm','hand')]
        upper = norm(elbow-shoulder)
        fore = norm(wrist-elbow)
        angle = np.dot(upper,fore)
        amount = .0112 * ease(1.-angle, .42, 1.48)
        rig.shift('Bend_lowerarm_'+side,norm(upper-fore)*amount)


def elbow_surface(M,pr):
    """Carry planes across splits in the bending forearm and triceps."""
    a = pr['attributes']
    p = M.arr(a['POSITION'])
    n = M.arr(a['NORMAL'])
    f = M.arr(pr['indices']).reshape(-1,3)
    mask = ease(abs(p[:,0]),.391,.437)*(1.-ease(abs(p[:,0]),.566,.616))
    ids,rev = np.unique(f[(mask[f]>0.).any(axis=1)],return_inverse=True)
    _,first,alias = np.unique(np.round(p[ids],5),axis=0,return_index=True,return_inverse=True)
    alias = alias.ravel()
    tri = alias[rev.reshape(-1,3)]
    u,v = np.unique(np.vstack([tri[:,pair] for pair in [[0,1],[1,2],[2,0],[1,0],[2,1],[0,2]]]),axis=0).T
    valence = np.maximum(1.,np.bincount(u,minlength=len(first)))
    blend = mask[ids[first],None]
    moving = p[ids[first]].copy()
    def lap(surface):
        avg = np.stack([np.bincount(u,weights=c[v],minlength=len(first)) for c in surface.T],1)
        return blend*(avg/valence[:,None]-surface)
    for _ in range(6):
        moving += .55*lap(moving)
        moving -= .14*lap(moving)
    p[ids] = moving[alias]
    from vayu import smooth
    normals = smooth(p,f,n)[ids[first]]
    for _ in range(9):
        normals = norm(normals+.52*lap(normals))
    n[ids] = norm(n[ids]+blend[alias]*(normals[alias]-n[ids]))
    M.set(a['NORMAL'],n)
    M.set(a['POSITION'],p)
    # The flexor side shortens at a deep bend. Spread its rotation around
    # the hinge so the forearm does not turn back through the biceps.
    joints = M.arr(a['JOINTS_0'])
    weights = M.arr(a['WEIGHTS_0'])
    sk = M.j['skins'][0]['joints']
    x,y,z = (p*1000.).T
    for side,sign in [('l',1.),('r',-1.)]:
        hold = np.array([sk.index(M.nameid(name+'_'+side))
                         for name in ('upperarm','Bend_lowerarm','lowerarm')])
        u = x*sign
        region = np.flatnonzero((u>409.)&(u<596.)&(y>1300.))
        lateral = .38*(y[region]-1445.)
        alpha = ease(z[region]-lateral,-14.,32.)*ease(y[region],1300.,1360.)
        alpha *= ease(u[region],409.,443.)*(1.-ease(u[region],564.,596.))
        along = u[region]-515.
        proximal = ease(along,-110.,28.)
        distal = ease(along,-28.,110.)
        upper = (1.-proximal)*(1.-distal)
        lower = proximal*distal
        curve = np.stack([upper,1.-upper-lower,lower],1)
        field = np.zeros((len(region),len(sk)))
        np.add.at(field,(np.arange(len(region))[:,None],joints[region]),weights[region]*(1.-alpha[:,None]))
        field[:,hold] += curve*alpha[:,None]
        index = np.argsort(-field,axis=1)[:,:4]
        blend = np.take_along_axis(field,index,1)
        joints[region] = index
        weights[region] = blend/blend.sum(1,keepdims=True)
    M.set(a['JOINTS_0'],joints)
    M.set(a['WEIGHTS_0'],weights)


def arm_section(M, sign, upper, centre, half, steps=72):
    """Fit a chased cuff to the actual limb, retaining its asymmetric cross section."""
    pr = M.j['meshes'][0]['primitives'][0]
    p = M.arr(pr['attributes']['POSITION'])
    mesh = M.arr(pr['indices']).reshape(-1, 3)
    sk = M.j['skins'][0]
    joint = M.nameid(('upperarm_' if upper else 'lowerarm_') + ('l' if sign > 0 else 'r'))
    base = np.linalg.inv(M.arr(sk['inverseBindMatrices'])[sk['joints'].index(joint)].reshape(4,4).T)
    p -= base[:3,3]
    x = p[:,0] * sign
    keep = (abs(x-centre) < half+.053) & (abs(p[:,1]) < .156)
    mesh = mesh[keep[mesh].all(axis=1)]
    start, end = np.stack([mesh, np.roll(mesh, -1, axis=1)]).reshape(2,-1)
    t = np.arange(steps)*2*np.pi/steps
    offset = np.array([.007, -.002] if upper else [0., .001])
    dx, dy = np.cos(t)[:,None], np.sin(t)[:,None]
    sections = []
    for h in np.linspace(-1.,1.,13):
        plane = centre + h*half
        cut = (x[start] >= plane) != (x[end] >= plane)
        a,b = start[cut],end[cut]
        fraction = ((plane-x[a])/(x[b]-x[a]))[:,None]
        pts = (p[a,1:] + fraction * (p[b,1:]-p[a,1:])).reshape(-1, 2, 2)-offset
        orig, endpt = pts.transpose(1,0,2)
        px,py = orig.T
        vx,vy = (endpt-orig).T
        cross = dx*vy-dy*vx
        with np.errstate(invalid='ignore', divide='ignore'):
            distance = (px*vy-py*vx)/cross
            weight = (px*dy-py*dx)/cross
        r = np.max(np.where((weight>=-.00001)&(weight<=1.00001),distance,0), axis=1)
        if np.min(r) < .016 or np.max(r) > .17:
            raise ValueError('Missing limb section', sign, upper, h, r.min(), r.max())
        for _ in range(3):
            r = .5*r + .25*(np.roll(r,1)+np.roll(r,-1))
        sections.append(r + .0009)
    values = np.asarray(sections)
    def coord(t,h,pad=0.):
        v = np.clip((h+1.)*6,0,12)
        a = min(int(v), 11)
        u = (t*steps/(2*np.pi)) % steps
        b = int(u) % steps
        j = (b+1)%steps
        f = u-int(u)
        radius = ((a+1-v)*((1-f)*values[a,b]+f*values[a,j])+
                  (v-a)*((1-f)*values[a+1,b]+f*values[a+1,j]))
        y,z = offset + (radius+pad)*np.array([np.cos(t),np.sin(t)])
        return np.array([sign*(centre+h*half),y,z])
    return coord


def settle_girdle(rig, inset, drop=.002):
    """Move the whole shoulder including twist helpers before the arm solve."""
    neck = rig.global_pose('neck_01')[0]
    for side in ('l','r'):
        toward = neck-rig.global_pose('upperarm_'+side)[0]
        toward[1] = 0
        rig.shift('clavicle_'+side, norm(toward)*inset-[0.,drop,0.])


def open_palm(rig, thumb_direction, side='l', extension=0., deviation=0.):
    """Build the palm plane from the forearm and the intended radial edge."""
    wrist = rig.global_pose('hand_'+side)[0]
    axis = norm(wrist-rig.global_pose('lowerarm_'+side)[0])
    thumb = norm(np.cross(axis,np.cross(thumb_direction,axis)))
    sign = 1. if side=='l' else -1.
    if extension or deviation:
        # Positive extension opens the palm. Deviate toward the thumb.
        axis = norm(axis + np.tan(np.radians(deviation))*thumb
                    + np.tan(np.radians(extension))*sign*np.cross(thumb,axis))
        thumb = norm(np.cross(axis,np.cross(thumb,axis)))
    q = rotation([sign,0.,0.], axis)
    radial = rotate(q, [0.,0.,1.])
    angle = atan2(np.dot(np.cross(radial, thumb), axis), np.dot(radial, thumb))
    return mul(quat(axis,angle),q)


def strand(M,design,radius,beads=False):
    """Fit the thread and the two malas to the torso. Transfer the skin weights.

    Project from the spine to the outer triangles. The upper turn runs over
    the left clavicle, then the back length returns beneath the right arm.
    """
    prim = M.j['meshes'][0]['primitives'][0]
    attrs = prim['attributes']
    p = M.arr(attrs['POSITION'])
    f = M.arr(prim['indices']).reshape(-1,3)
    use = (abs(p[:,0])<.224)&(p[:,1]>1.)&(p[:,1]<1.63)
    f = f[use[f].all(1)]
    a,b,c = p[f].transpose(1,0,2)
    mid = (a+b+c)/3.
    v,w = b-a,c-a
    joints = M.arr(attrs['JOINTS_0'])
    weights = M.arr(attrs['WEIGHTS_0'])
    count = len(M.j['skins'][0]['joints'])
    influences = np.zeros((len(design),count))
    fit = design.copy()
    for i,point in enumerate(design):
        x,y,z = point
        if beads:
            # Cast up through the curved shoulder instead of diagonally into the neck.
            centre = np.array([x,min(y,1.443),-.011])
        else:
            turn = ease(y,1.421,1.516)*ease(x,.065,.115)
            centre = np.array([turn*x,y-(y-1.442)*turn,.06*(1.-ease(y,1.25,1.469))])
        axis = norm(point-centre)
        rel = mid-centre
        along = rel@axis
        near = np.flatnonzero((along>.025)&(np.einsum('ij,ij->i',rel,rel)-along*along<.00059))
        h = np.cross(axis,w[near])
        t = centre-a[near]
        k = np.cross(t,v[near])
        with np.errstate(divide='ignore',invalid='ignore'):
            denominator = np.sum(v[near]*h,axis=1)
            u = np.sum(t*h,axis=1)/denominator
            r = (k@axis)/denominator
            d = np.sum(w[near]*k,axis=1)/denominator
        hit = (u>=-1.e-5)&(r>=-1.e-5)&(u+r<=1.00001)&(d>0.)
        if not np.any(hit):
            raise ValueError('Missing cord contact at station',i,point)
        pick = np.argmax(np.where(hit,d,-np.inf))
        ring = f[near[pick]]
        fac = np.maximum(0.,[1.-u[pick]-r[pick],u[pick],r[pick]])
        np.add.at(influences[i],joints[ring],weights[ring]*fac[:,None])
        normal = norm(np.cross(v[near[pick]],w[near[pick]]))
        gap = radius/max(.73,abs(np.dot(normal,axis)))
        fit[i] = centre+axis*(d[pick]+gap)
    # Smooth the yarn across grooves and avoid following the sternum cleft.
    for _ in range(8):
        fit = .5*fit+.25*(np.roll(fit,1,axis=0)+np.roll(fit,-1,axis=0))
        influences = .5*influences+.25*(np.roll(influences,1,axis=0)+np.roll(influences,-1,axis=0))
    return fit,influences


def thread_weights(fit,influences):
    ids = np.argsort(-influences,axis=1)[:,:4].astype('<u2')
    blend = np.take_along_axis(influences,ids,axis=1)
    blend /= blend.sum(axis=1,keepdims=True)
    def bind(vertices,bones):
        # Each station drives the entire cross section, including its trim.
        station = np.concatenate([
            np.linalg.norm(group[:,None]-fit[None],axis=2).argmin(axis=1)
            for group in np.array_split(vertices,max(1,len(vertices)//256))
        ])
        return ids[station],blend[station]
    return bind


def lay_cord(M,design):
    fit,weights = strand(M,design,.0071)
    # At the turn, lift the inner yarn on to the changing deltoid slope.
    x,y,z = fit.T.copy()
    raised = ease(x,.091,.118)*ease(y,1.473,1.526)*ease(z,-.021,.039)*ease(z,.128,.071)
    fit[:,1] += .0045*raised
    fit[:,2] += .0029*raised
    return np.r_[fit,fit[:1]],thread_weights(fit,weights)


def nail_beds(M,feet=False):
    """Lay the nail bed on the distal phalanx, sharing the surface weights."""
    from vayu import joints
    body = M.j['meshes'][0]['primitives'][0]
    attrs = body['attributes']
    p = M.arr(attrs['POSITION'])
    f = M.arr(body['indices']).reshape(-1,3)
    outer = abs(p[:,0])>.739
    if feet:
        outer |= (p[:,1]<.113)&(p[:,2]>.109)
    f = f[outer[f].all(1)]
    sk = M.j['skins'][0]
    names = {M.j['nodes'][j]['name']:i for i,j in enumerate(sk['joints'])}
    bind = np.linalg.inv(M.arr(sk['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1))
    J,W = [M.arr(attrs[name]) for name in ('JOINTS_0','WEIGHTS_0')]
    V,N,F,C,weights,texcoords = [],[],[],[],[],[]
    reference = M.arr(attrs['NORMAL'])
    uv = M.arr(attrs['TEXCOORD_0'])
    cols,rows = 11,13
    grid = np.arange(cols*rows).reshape(rows,cols)[:-1,:-1].ravel()
    tris = (grid[:,None]+[0,1,cols,1,cols+1,cols]).reshape(-1,3)
    u,v = [t.ravel() for t in np.meshgrid(np.linspace(-1.,1.,cols),np.linspace(0.,1.,rows))]
    def plates(side):
        for name,half in [('thumb',.00715),('index',.00605),('middle',.00613),('ring',.00593),('pinky',.00492)]:
            is_thumb = name=='thumb'
            root = bind[names[name+'_03_'+side],:3,3]
            end = bind[names[name+'_04_leaf_'+side],:3,3]
            axis = norm(end-root)
            length = np.linalg.norm(end-root)
            top = np.array([0.,0.,1.] if is_thumb else [0.,1.,0.])
            up = norm(top-axis*(axis@top))
            across = norm(np.cross(axis,up))
            # Oval shoulders at the cuticle and a slightly flatter free edge.
            taper = {'index':.74,'middle':.91,'ring':.84,'pinky':.77,'thumb':.93}[name]
            width = taper*half*u*(.75+.23*np.sin(v*np.pi)**.6)
            run = length*(.35+.51*v+.089*u*u*(1.-1.51*v)+.028*u*(1.-v))
            yield root,axis,across,up,run,width,(root+end)*.5
        if feet:
            from vanara_feet import plates as toes
            for root,half,length in toes(1. if side=='l' else -1.):
                width = half*u*(.624+.376*np.sin(v*np.pi)**.52)
                run = length*(v+u*u*(.14-.263*v))
                yield root,np.array([0.,0.,1.]),np.array([1.,0.,0.]),np.array([0.,1.,0.]),run,width,root

    for side in ('l','r'):
        for number,(root,axis,across,up,run,width,centre) in enumerate(plates(side)):
            xy = np.column_stack((run,width))
            near = (np.linalg.norm(p-centre,axis=1)<.031)
            faces = f[near[f].all(1)]
            local = (p-root)@np.array([axis,across,up]).T
            a,b,c = local[faces].transpose(1,0,2)
            d,e = b-a,c-a
            det = d[:,0]*e[:,1]-d[:,1]*e[:,0]
            rel = xy[:,None]-a[None,:,:2]
            with np.errstate(divide='ignore',invalid='ignore'):
                s = (rel[:,:,0]*e[:,1]-rel[:,:,1]*e[:,0])/det
                t = (rel[:,:,1]*d[:,0]-rel[:,:,0]*d[:,1])/det
            ok = (s>=-1.e-5)&(t>=-1.e-5)&(s+t<=1.00001)
            h = np.where(ok,a[:,2]+s*d[:,2]+t*e[:,2],-np.inf)
            index = np.arange(len(u))
            pick = np.argmax(h,axis=1)
            free = h[index,pick]
            hit = np.isfinite(free)
            if hit.mean()<.88:
                raise ValueError('Incomplete nail bed',number,side,hit.mean())
            relief = .00007+.00037*(1.-u*u)*np.sin(v*np.pi)**.72
            if feet and number>=5:
                relief *= 1.61
            vertex = (root + run[:,None]*axis + width[:,None]*across +
                      (np.where(hit,free,0.)+relief)[:,None]*up)
            # A skin-coloured proximal border and near-transparent ivory tip.
            out = np.tile([1.,.9,.939],(len(u),1))
            out -= (.224*u**4+.249*bell(v,0.,.105))[:,None]*[.81,1.,.96]
            out += ease(v,.821,1.)[:,None]*[0.,.1,.061]
            if feet and number>=5:
                # The short keratin edge catches warm light at floor level.
                out = np.minimum(1.,out+[.031,.076,.056])
                out -= .116*bell(v,.082,.127)[:,None]
            tri = tris[hit[tris].all(1)]
            normals = np.zeros_like(vertex)
            tang = vertex[tri[:,1:]]-vertex[tri[:,0:1]]
            face = np.cross(tang[:,0],tang[:,1])
            if (face@up).sum()<0.:
                tri = tri[:,::-1]
                face *= -1.
            for col in tri.T:
                np.add.at(normals,col,face)
            used,inv = np.unique(tri,return_inverse=True)
            F.append(inv.reshape(-1,3)+sum(map(len,V)))
            V.append(vertex[used])
            selection = faces[pick[used]]
            r,k = s[used,pick[used]],t[used,pick[used]]
            mix = np.maximum(0.,np.stack([1.-r-k,r,k],1))
            native = (reference[selection]*mix[:,:,None]).sum(1)
            N.append(norm(norm(normals[used])*.47+native*.53))
            C.append(out[used])
            texcoords.append((uv[selection]*mix[:,:,None]).sum(1))
            skin = np.zeros((len(used),len(names)))
            np.add.at(skin,(np.arange(len(used))[:,None,None],J[selection]),W[selection]*mix[:,:,None])
            weights.append(skin)
    skin = np.vstack(weights)
    idx = np.argsort(-skin,axis=1)[:,:4]
    sw = np.take_along_axis(skin,idx,axis=1)
    # Use the surrounding skin texture, lighting and tone on both hands.
    prim = M.primitive(np.vstack(V),np.vstack(N),np.vstack(F),body['material'],np.vstack(C))
    prim['attributes']['TEXCOORD_0'] = M.put(np.vstack(texcoords))
    M.j['meshes'][0]['primitives'].append(joints(M,prim,idx,sw/sw.sum(axis=1,keepdims=True)))


def fit_joint_normals(M, prim, moments=(0.,1.22,1.77,2.13,2.6,3.12,3.45,4.81)):
    """Fit smooth bind normals against the actual deformed envelope.

    Linear blend skinning applies the weighted matrix to a normal, even
    where weights change rapidly across the surface. Blend back the
    normals from several poses of the elbow and palm to soften this seam.
    """
    from deformation import pose
    a = prim['attributes']
    p,j,w,n = [M.arr(a[tag]) for tag in ('POSITION','JOINTS_0','WEIGHTS_0','NORMAL')]
    f = M.arr(prim['indices']).reshape(-1,3)
    u = abs(p[:,0])
    arm = ease(u,.398,.448)*(1.-ease(u,.58,.632))
    palm = ease(u,.667,.726)*(1.-ease(u,.786,.829))
    mask = arm+.684*palm
    ids,rev = np.unique(f[(mask[f]>0.).any(1)],return_inverse=True)
    _,first,alias = np.unique(np.round(p[ids],5),axis=0,return_index=True,return_inverse=True)
    alias = alias.ravel()
    tri = alias[rev.reshape(-1,3)]
    verts = ids[first]
    edges = np.vstack([tri[:,pair] for pair in [[0,1],[1,2],[2,0]]])
    left,right = np.unique(np.vstack([edges,edges[:,::-1]]),axis=0).T
    original = n[verts]
    total = .57*original
    for time in moments:
        matrices = pose(M,time)
        xf = (matrices[j[verts]]*w[verts,:,None,None]).sum(1)
        posed = (xf[:,:,:3]@p[verts,:,None])[:,:,0]+xf[:,:,3]
        x,y,z = posed[tri].transpose(1,0,2)
        area = np.cross(y-x,z-x)
        normal = np.zeros_like(posed)
        for col in tri.T:
            np.add.at(normal,col,area)
        normal = norm(normal)
        for _ in range(3):
            average = np.stack([np.bincount(left,weights=c[right],minlength=len(verts)) for c in normal.T],1)
            normal = norm(normal+norm(average))
        local = norm(np.linalg.solve(xf[:,:,:3],normal[:,:,None])[:,:,0])
        total += local
    mapped = norm(total)
    for _ in range(2):
        average = np.stack([np.bincount(left,weights=c[right],minlength=len(verts)) for c in mapped.T],1)
        mapped = norm(mapped+norm(average))
    n[ids] = norm(n[ids]+mask[ids,None]*(mapped[alias]-n[ids]))
    M.set(a['NORMAL'],n)
