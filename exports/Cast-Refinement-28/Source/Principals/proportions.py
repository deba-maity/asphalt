"""Sculpt the princes in bind space so the muscles, clothing and rig agree.

Linear values are metres. The shoulder change stops at the elbow, with some
of the lost reach restored through the radius. Keep fingertip spacing intact.
"""
from dataclasses import dataclass
import numpy as np
from atelier import norm


@dataclass(frozen=True)
class Figure:
    shoulder: float
    slope: float
    radius: float
    waist: float
    rib: float
    hip: float
    biceps: float


FIGURES = {
    'Lakshmana': Figure(.049, .005, .026, .186, .123, .111, -.115),
    'Rama': Figure(.041, .003, .032, .138, .087, .097, -.064),
}


def ramp(x, low, high):
    v = np.clip((x-low)/(high-low), 0., 1.)
    return v*v*(3.-2.*v)


def displacement(p, fig):
    x, y, z = p.T
    u = abs(x)
    # Widen the obliques through the belt, easing into the pelvis below.
    trunk = (1.-ramp(u, .192, .28)) * ramp(y, .73, .945)
    belt = 1.-ramp(y, 1.168, 1.392)
    waist = fig.hip + (fig.waist-fig.hip)*ramp(y, .915, 1.093)
    lower = trunk * (belt*waist + (1.-belt)*fig.rib) * (1.-ramp(y, 1.327, 1.442))
    # The outer tip of the clavicle comes in. Leave the sternum and throat fixed.
    cap = ramp(u, .113, .298) * ramp(y, 1.295, 1.386) * (1.-ramp(y, 1.55, 1.635))
    radial = ramp(u, .510, .712) * ramp(y, 1.27, 1.36)
    out = np.sign(x) * (fig.radius*radial - fig.shoulder*cap)
    # Preserve shape through the armpit, then taper the upper arm into the elbow.
    muscle = fig.biceps * ramp(u, .196, .31) * (1.-ramp(u, .407, .51)) * cap
    axilla = np.exp(-((u-.201)/.050)**2 - ((y-1.401)/.060)**2)
    # Shallow groove over the sternum, fading beneath the collar.
    pec = ramp(z, .024, .066) * ramp(y, 1.3, 1.373) * (1.-ramp(y, 1.47, 1.534))
    sternum = (.014 * np.exp(-(x/.052)**2 - ((y-1.44)/.044)**2)
               + .013 * np.exp(-(x/.055)**2 - ((y-1.465)/.037)**2)
               + .005 * np.exp(-((u-.08)/.062)**2 - ((y-1.374)/.066)**2))
    # Soften the abrupt change of section from triceps to olecranon.
    elbow = ramp(y, 1.25, 1.38) * np.exp(-((u-.5)/.032)**2)
    fore = ramp(y, 1.26, 1.35) * np.exp(-((u-.629)/.067)**2)
    muscle += .083*elbow + .034*fore
    return np.stack((x*lower + out,
                     -fig.slope*cap + (y-1.445)*muscle + .003*axilla,
                     (z+.011)*(.54*lower+muscle) - .002*axilla + pec*sternum), axis=1)


def sculpt(m, primitive, field):
    attrs = primitive['attributes']
    p = m.arr(attrs['POSITION']).astype(float)
    offset = field(p)
    ids = np.flatnonzero(np.any(abs(offset) > 1.e-9, axis=1))
    if not len(ids):
        return
    m.set(attrs['POSITION'], p+offset)
    if 'NORMAL' not in attrs:
        return
    # Inverse transpose transport keeps the painted normals and the tangent
    # discontinuities from the original UV islands. Use cofactors at each point.
    normal = m.arr(attrs['NORMAL'])
    tangent = m.arr(attrs['TANGENT']) if 'TANGENT' in attrs else None
    for start in range(0, len(ids), 16384):
        sel = ids[start:start+16384]
        q = p[sel]
        h = .000015
        dx, dy, dz = [axis + (field(q+axis*h)-field(q-axis*h))/(2*h) for axis in np.eye(3)]
        n = normal[sel]
        cof = np.stack([np.cross(dy,dz),np.cross(dz,dx),np.cross(dx,dy)], axis=2)
        if np.any(np.sum(dx * cof[:,:,0], axis=1) <= 0):
            raise ValueError('Sculpt folded part of the bind surface')
        n = norm((cof @ n[:,:,None])[:,:,0])
        normal[sel] = n
        if tangent is not None:
            v = (np.stack([dx,dy,dz],axis=2) @ tangent[sel,:3,None])[:,:,0]
            tangent[sel,:3] = norm(v-n*(v*n).sum(1,keepdims=True))
    m.set(attrs['NORMAL'], normal)
    if tangent is not None:
        m.set(attrs['TANGENT'], tangent)


def move_bones(m, moves):
    """Translate sockets in model space, preserving each local rotation."""
    skin = m.j['skins'][0]
    nodes = m.j['nodes']
    parent = {child:i for i,n in enumerate(nodes) for child in n.get('children',[])}
    bind = np.linalg.inv(m.arr(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1))
    ids = {node:i for i,node in enumerate(skin['joints'])}
    for node,i in ids.items():
        if node not in moves and parent.get(node) not in moves:
            continue
        par = parent[node]
        origin = moves.get(par,np.zeros(3))
        delta = moves.get(node,np.zeros(3))
        translation = nodes[node].get('translation',[0.,0.,0.])
        local = bind[ids[par],:3,:3].T @ (delta-origin)
        nodes[node]['translation'] = (translation+local).tolist()
        bind[i,:3,3] += delta
    m.set(skin['inverseBindMatrices'],np.linalg.inv(bind).transpose(0,2,1).reshape(-1,16))


def chest_and_elbow(m, primitive, bare_arms=False, surface=None):
    # Rebuild the anterior chest gradient across the old pinched central
    # triangle. Merge only coincident positions for the smoothing stencil.
    # Keep the hand charts, tangent splits and all painted attributes intact.
    a = primitive['attributes']
    pos = m.arr(a['POSITION']).astype(float)
    normals = m.arr(a['NORMAL'])
    x,y,z = pos.T
    chest = ramp(y,1.318,1.37)*(1.-ramp(y,1.485,1.528))
    chest *= (1.-ramp(abs(x),.070,.131))*ramp(z,.018,.068)
    elbow = ramp(y,1.29,1.36)*(1.-ramp(abs(abs(x)-.473),.033,.094))
    shape = np.maximum(chest,elbow) if surface is None else surface(pos)
    if bare_arms:
        # Bare arms already carry the elbow crease from the village rig.
        # Fair the biceps without flattening that crease at full flexion.
        limb=ramp(y,1.26,1.357)*ramp(abs(x),.136,.198)*(1.-ramp(abs(x),.365,.43))
        clav=ramp(abs(x),.083,.143)*(1.-ramp(abs(x),.297,.381))*ramp(y,1.278,1.353)
        shape=np.maximum(chest,np.maximum(.76*limb,.21*clav))
    triangles = m.arr(primitive['indices']).reshape(-1,3)
    triangles = triangles[(shape[triangles] > 0).any(1)]
    ids,faces = np.unique(triangles,return_inverse=True)
    _,unique,rev = np.unique(np.round(pos[ids],5),axis=0,return_index=True,return_inverse=True)
    unique = ids[unique]
    rev = rev.ravel()
    f = rev[faces.reshape(-1,3)]
    edges = np.concatenate([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]])
    left,right = np.unique(np.concatenate([edges,edges[:,::-1]]),axis=0).T
    count = np.maximum(1,np.bincount(left,minlength=len(unique)))[:,None]
    def fair(v,weight,steps):
        for _ in range(steps):
            acc = np.zeros_like(v)
            np.add.at(acc,left,v[right])
            v += weight[:,None]*(acc/count-v)
        return v
    q = fair(pos[unique],.60*shape[unique],12)
    if bare_arms:
        # Blend the shoulder rotation across the axillary fold. Preserve
        # the collar and the neck as well as the elbow's corrective joint.
        joint=m.arr(a['JOINTS_0'])
        amount=m.arr(a['WEIGHTS_0'])
        bones,inv=np.unique(joint[unique],return_inverse=True)
        z=np.zeros((len(unique),len(bones)))
        np.add.at(z,(np.arange(len(unique))[:,None],inv.reshape(-1,4)),amount[unique])
        blend=clav
        z=fair(z,.62*blend[unique],15)
        # The cap should follow the clavicle, but the shaft of the humerus
        # is straight. Pass the lateral surface onto the humerus sooner.
        skin=m.j['skins'][0]['joints']
        for side in ('l','r'):
            cap,arm=[np.flatnonzero(bones==skin.index(m.nameid(j+side)))[0]
                     for j in ('Mantle_upperarm_','upperarm_')]
            u=abs(x[unique])
            share=.71*ramp(u,.226,.309)*z[:,cap]
            z[:,cap]-=share
            z[:,arm]+=share
        active=blend[ids]>.0
        sel=np.argsort(-z,axis=1)[:,:4]
        w=np.take_along_axis(z,sel,axis=1)
        joint[ids[active]]=bones[sel][rev[active]]
        amount[ids[active]]=(w/np.maximum(w.sum(1,keepdims=True),1.e-7))[rev[active]]
        m.set(a['JOINTS_0'],joint)
        m.set(a['WEIGHTS_0'],amount)
    pos[ids] = q[rev]
    tri = q[f]
    cross = np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0])
    n = np.zeros_like(q)
    for col in f.T:
        np.add.at(n,col,cross)
    normal = norm(fair(norm(n),.62*shape[unique],7))[rev]
    # A sharp thumb fold may contain inverted bind normals. Orient its
    # entire stencil consistently so that individual creases cannot flip.
    if surface is None:
        normal *= np.where((normal*normals[ids]).sum(1)<0,-1.,1.)[:,None]
    elif np.sum(normal*normals[ids])<0.:
        normal *= -1.
    mix = shape[ids,None]*.97
    normals[ids] = norm(normals[ids]*(1.-mix)+normal*mix)
    m.set(a['POSITION'],pos)
    m.set(a['NORMAL'],normals)
    if 'TANGENT' in a:
        tangent = m.arr(a['TANGENT'])
        tangent[:,:3] = norm(tangent[:,:3]-normals*np.sum(tangent[:,:3]*normals,axis=1,keepdims=True))
        m.set(a['TANGENT'],tangent)


def tuck(p):
    # Seat the top of both dhoti panels underneath the belt at the hips.
    x,y,z = p.T
    t = ramp(y,.913,.977)*(1.-ramp(y,1.001,1.038))
    edge = ramp(abs(x),.075,.146)*t
    return np.stack((-.107*edge*x,.024*edge,-.139*edge*(z+.009)),axis=1)


def triceps(p):
    x,y,z = p.T
    u = abs(x)
    # Blend the back of the triceps into the point of the elbow. The old
    # surface hollowed by over a centimetre immediately before the fold.
    fall = ramp(y,1.32,1.39)*(1.-ramp(z,-.048,.005))
    delta = (.0052*np.exp(-((u-.392)/.042)**2) -
             .0060*np.exp(-((u-.449)/.026)**2) -
             .0023*np.exp(-((u-.475)/.025)**2))
    return np.stack((x*0,x*0,fall*delta),axis=1)


def arm_line(p, blue):
    """Blend the cap into the upper arm, keeping the elbow and wrist sockets."""
    x,y,z = p.T
    u = abs(x)
    field = ramp(y,1.28,1.36)
    shoulder = ramp(u,.161,.241)*(1.-ramp(u,.315,.416))
    head = np.exp(-((u-.226)/.069)**2)
    biceps = np.exp(-((u-.355)/.062)**2)
    # Keep the top slope over the collarbone. Most of the lost mass is
    # on the bottom of the deltoid, above the armlet.
    lower = 1.-ramp(y,1.366,1.527)
    cap = shoulder*(.033+.049*lower) + head*lower*.036 if blue else shoulder*.068+head*lower*.024
    width = (1.14 if blue else .92)*cap + biceps*.028
    # Broaden the wrist just in front of the leather roll.
    wrist = np.exp(-((u-.674)/.049)**2)*(1.-ramp(u,.694,.737))*.044
    lift = (.0016 if blue else .0011)*shoulder
    return field[:,None]*np.stack((x*0.,(y-1.442)*(wrist-cap)+lift,
                                     (z+.011)*(wrist-width)),axis=1)


def settle_silk(p):
    """Close the air gap at the top of the drape above the collarbone."""
    x,y,z = p.T
    amount = ramp(x,.044,.090)*ramp(y,1.399,1.484)
    radial = np.stack((x*0.,y-1.425,z+.012),axis=1)
    return -.0054*amount[:,None]*norm(radial)


def shoulder_ease(p):
    """Give the two deepest folds room to cross the rear deltoid."""
    x,y,z = p.T
    across = ramp(x,.076,.119)*(1.-ramp(x,.173,.213))
    high = ramp(y,1.394,1.437)*(1.-ramp(y,1.522,1.566))
    behind = ramp(-z,.043,.095)
    return (across*high*behind)[:,None]*np.array([0.,.0014,-.0078])


def ceremonial(p):
    """Bring the shaft of the upper arm back under the shoulder."""
    x,y,z = p.T
    low = ramp(abs(x),.246,.318)*(1.-ramp(abs(x),.374,.425))*ramp(y,1.32,1.392)
    return np.stack((x*0.,-.0072*low,.022*low*(z+.009)),axis=1)


def upper_arm(p):
    """Separate the deltoid insertion from the biceps below the armlet."""
    x,y,z = p.T
    u = abs(x)
    zone = ramp(u,.171,.271)*(1.-ramp(u,.392,.463))*ramp(y,1.321,1.377)
    lower = 1.-ramp(y,1.416,1.482)
    insertion = np.exp(-((u-.286)/.037)**2)
    shoulder = np.exp(-((u-.237)/.046)**2)
    belly = np.exp(-((u-.370)/.051)**2)
    back = np.exp(-((u-.392)/.074)**2)
    # Give the underside of the arm some weight when it hangs at his side.
    height = (y-1.441)*(.121*belly-.031*insertion)-.0041*lower-.0034*insertion
    depth = (z+.01)*(.083*shoulder-.049*insertion+.112*belly)
    depth += .0038*belly*ramp(z,.005,.062)-.0014*back*(1.-ramp(z,-.059,.057))
    return zone[:,None]*np.stack((x*0.,height,depth),axis=1)


def shoulder_fold(p):
    """Roll the loose outer edge of the blue silk around the deltoid."""
    x,y,z = p.T
    edge = ramp(x,.084,.177)*ramp(y,1.302,1.389)*(1.-ramp(y,1.466,1.527))
    # Compress the unsupported end of the fold, rather than flattening
    # the embroidered ridges all along the collar.
    envelope = .141-.36*(x-.132)-.49*(y-1.43)
    loose = np.maximum(z-envelope,0.)
    cut = .75*edge*loose**2/(loose+.002)
    return np.stack((-.111*cut,.06*cut,-cut),axis=1)


def follow_clavicle(m, pr):
    """Use the collarbone for the inside of the shoulder during a high reach."""
    att = pr['attributes']
    if 'JOINTS_0' not in att:
        return
    p,j,w = (m.arr(att[k]) for k in ('POSITION','JOINTS_0','WEIGHTS_0'))
    sk = m.j['skins'][0]['joints']
    for side,sign in (('l',1.),('r',-1.)):
        helper = sk.index(m.nameid('Bend_upperarm_'+side))
        collar = sk.index(m.nameid('clavicle_'+side))
        ids = np.flatnonzero((((j==helper)*w).sum(1)>0.) & (sign*p[:,0]<.239) & (p[:,1]>1.25))
        if not len(ids):
            continue
        amount = np.zeros((len(ids),len(sk)))
        np.add.at(amount,(np.arange(len(ids))[:,None],j[ids]),w[ids])
        carry = amount[:,helper]*(1.-ramp(sign*p[ids,0],.176,.239))
        amount[:,helper] -= carry
        amount[:,collar] += carry
        keep = np.argsort(-amount,axis=1)[:,:4]
        chosen = np.take_along_axis(amount,keep,axis=1)
        j[ids] = keep
        w[ids] = chosen/np.maximum(chosen.sum(1,keepdims=True),1.e-8)
    m.set(att['JOINTS_0'],j)
    m.set(att['WEIGHTS_0'],w)


def apply(m, name):
    fig = FIGURES.get(name)
    if fig is None:
        return
    prince = m.study in ('Rama','Lakshmana','RamaForest','LakshmanaForest','RamaKing','RamaGroom')
    # Work before re-fitting the cuffs. The strap and the drape get the same
    # body field, while the hard quiver and the arrows remain rigid.
    meshes = m.j['meshes']
    torso = meshes[0]['primitives']
    kit = next((p for p in meshes if p.get('name')=='RiverKit'),None)
    for primitive in torso + (kit['primitives'][:1] if kit else []):
        material = m.j['materials'][primitive['material']]['name']
        if material in ('SweptHair','KnotBinding','Head','Hair'):
            continue
        if material=='RoadSaffron':
            sculpt(m,primitive,tuck)
        sculpt(m,primitive,lambda p: displacement(p,fig))
        if name=='Rama' and material=='RoadIndigo':
            sculpt(m,primitive,shoulder_fold)
        if prince and material=='RoadIndigo':
            sculpt(m,primitive,settle_silk)
    if prince:
        sculpt(m,torso[0],lambda p: arm_line(p,name=='Rama'))
        sculpt(m,torso[0],upper_arm)
    if m.study in ('RamaKing','RamaGroom'):
        sculpt(m,torso[0],ceremonial)
    sculpt(m,torso[0],triceps)
    chest_and_elbow(m,torso[0])
    rebind_arms(m,fig)
    for pr in torso+(kit['primitives'][:1] if kit else []):
        follow_clavicle(m,pr)
    if prince:
        from deltoid import sockets
        sockets(m,torso[0])
        if m.study in ('RamaKing','RamaGroom'):
            dress_shoulder(m)


def dress_shoulder(m):
    from deltoid import shoulder_silk
    torso = m.j['meshes'][0]['primitives']
    from field_arm import DRAW,ease_joint,crease,ribs
    if m.study in ('Rama','RamaForest','Lakshmana','LakshmanaForest'):
        # Keep the ceremonial shoulder gradient for the closed palms.
        ease_joint(m,torso[0],DRAW)
    # A continuous chest gradient supports the sash and garland when
    # the shoulders turn forward or the seated king bows.
    ribs(m,torso[0])
    if m.study.startswith('Lakshmana'):
        crease(m,torso[0])
    for pr in torso:
        if m.j['materials'][pr['material']]['name']=='RoadIndigo':
            ribs(m,pr)
            shoulder_silk(m,pr)
            sculpt(m,pr,shoulder_ease)


def rebind_arms(m,fig):
    """Keep the elbow and fingers registered to a reshaped upper body."""
    bones = m.j['skins'][0]['joints']
    moves = {}
    for i in bones:
        key = m.j['nodes'][i].get('name','')
        side = key[-2:]
        if side not in ('_l','_r'):
            continue
        base = key[:-2].removeprefix('Bend_').removeprefix('Mantle_')
        wrist = base=='hand' or base.partition('_')[0] in ('index','middle','ring','pinky','thumb')
        if not wrist and base not in ('upperarm','lowerarm'):
            continue
        sign = 1 if side=='_l' else -1
        moves[i] = np.array([sign*(fig.radius*wrist-fig.shoulder),-fig.slope,0.])
    move_bones(m,moves)
    m.radius_gain = fig.radius
