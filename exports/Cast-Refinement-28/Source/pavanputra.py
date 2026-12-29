"""Shoulder and wrist articulation on the gada and joined-heart poses."""
import numpy as np

from pavana import ease, sternum
from vanara_pectoral import plane, underarm, fan, nape, roll
from vayu import bell


def expression(p):
    """Turn the nose wings forward and soften the transition to the muzzle."""
    from vayu import simian
    x,y,z = (simian(p)*1.e3).T
    u = abs(x)
    side = np.tanh(x/8.)
    front = ease(z,61.,111.)
    def mound(at,level,width,depth):
        return bell(u-at,width)*bell(y-level,depth)*front
    tip = mound(0.,53.,13.1,11.8)
    nostril = mound(15.,50.,6.,5.4)
    wing = mound(20.,54.,8.3,9.7)
    line = mound(0.,44.,9.,10.8)
    bridge = mound(0.,66.,13.,13.)
    lip = mound(7.,14.,28.,15.7)
    chin = mound(16.,-8.,28.,14.)
    corner = mound(29.,15.,13.,12.)
    cheek = mound(43.,69.,19.,14.3)
    brow = mound(19.,106.,17.,8.1)
    arc = mound(41.,112.,13.,6.9)
    ear = ease(u,83.,102.)*ease(y,57.,83.)*ease(z,38.,16.)
    x = x + side*(1.55*wing+.6*tip+1.44*cheek+1.2*chin-.53*corner-2.1*ear)
    y = y + 1.93*tip+1.56*line-1.61*wing-.87*nostril+.9*cheek
    y += -.276*(y-13.)*lip-.77*corner-.62*chin-.68*brow+.76*arc
    z = z + 4.17*tip+4.2*bridge+1.21*wing-1.22*nostril+1.86*line
    z += 3.3*cheek+1.72*brow+.39*arc-3.83*lip+1.4*chin+.79*corner
    # Carry the bridge into a short rounded simian nose. Relieve the
    # pointed profile without losing the broad wings in front view.
    z += 6.3*mound(.0,81.,13.8,13.6)+1.2*mound(.0,42.,13.3,5.7)
    z -= 1.9*mound(.0,52.,12.1,8.)
    z += .94*corner-.41*lip
    y += .86*corner+.27*lip
    z += 7.2*ear
    from kirita import lobe
    return lobe(np.stack([x,y,z],1),'Hanuman')*.001


def shape(p,tri,tone):
    """Join the pectorals to the upper arm without widening the shoulder."""
    plane(p)
    x,y,z = p.T.copy()
    crest = bell(abs(x)-.239,.063)*bell(y-1.35,.062)
    p[:,1] += .0112*crest
    p[:,0] -= np.sign(x)*.0125*crest
    # The peak of the lateral deltoid slopes into the acromion. Keep the
    # strongest light on the upper plane instead of a circular outer rim.
    u = abs(x)
    top = ease(y,1.434,1.507)*ease(u,.201,.273)
    p[:,1] -= .0086*top*bell(u-.298,.067)
    p[:,2] -= .0059*ease(z,.019,.084)*bell(u-.283,.053)*bell(y-1.454,.084)
    p[:,1] += .0041*bell(u-.265,.041)*bell(z-.041,.033)*top
    underarm(p,tri)
    front = p[:,2].copy()
    sternum(p,tone)
    p[:,2] += .29*(front-p[:,2])
    # Release the UV seam under the left strand at the pectoral insertion.
    from vanara_surface import soften
    join = ease(np.linalg.norm(p-[.136,1.461,.161],axis=1),.014,.003)
    soften(p,tri,join,.258,14)


def sleeve(M,body):
    """Seat the rigid torque on a band of skin that turns with the biceps."""
    a = body['attributes']
    p,j,w = [M.arr(a[k]) for k in ('POSITION','JOINTS_0','WEIGHTS_0')]
    bones = {M.j['nodes'][k]['name']:i for i,k in enumerate(M.j['skins'][0]['joints'])}
    for side,d in (('l',1.),('r',-1.)):
        cap = j==bones['Mantle_upperarm_'+side]
        arm = j==bones['upperarm_'+side]
        sel = np.flatnonzero(cap.any(1)&arm.any(1))
        transfer = ease(p[sel,0]*d,.279,.357)*.921*(w[sel]*cap[sel]).sum(1)
        w[sel] += (arm[sel].astype(float)-cap[sel])*transfer[:,None]
    M.set(a['WEIGHTS_0'],w)


def bind(M,body):
    from vanara_radius import mount
    from vanara_palm import folds, opposition
    fan(M,body,travel=True)
    sleeve(M,body)
    nape(M,body)
    mount(M,body)
    folds(M,body,'l',8)
    folds(M,body,'r',11)
    opposition(M,body,36)
    thenar(M,body)


def reach(rig,lift):
    # Let the biceps follow the plane of the bend. The forearm and each
    # fingertip retain their solved positions on the beads and shaft.
    roll(rig,'r',-8.1-3.1*lift)
    inward = ease(lift,.54,.925)
    roll(rig,'l',12.6-5.1*lift+20.3*inward)
    from vanara_radius import follow
    follow(rig)


def relax(M,body):
    from vanara_flex import bend
    bend(M,body,amount=.839,times=(.0,1.11,1.49,1.83,2.517,3.85))


def torque(g,coord,jewel,jade):
    """Seat the jade medallion toward the outside, clear of the bent forearm."""
    from atelier import Metalwork
    shell = Metalwork(g.model)
    angle = .869
    c,s = np.cos(angle),np.sin(angle)
    basis = np.array([[1.,.0,.0],[.0,s,-c],[.0,c,s]])
    anchor = coord(angle,.0,.009)
    jewel(shell,np.zeros(3),.0321,jade)
    for material,parts in shell.geometry.items():
        for p,n,f in parts:
            g.geometry[material].append((anchor+p@basis,n@basis,f))


def breeze(M):
    """A travelling pleat in the free train with the brooch and collar pinned."""
    from atelier import norm
    node = M.nameid('Windward stole')
    mesh = M.j['meshes'][M.j['nodes'][node]['mesh']]
    mesh['extras'] = {'targetNames':['Gust','Lift','Settle']}
    # Each part shares the same displacement field, including the trim and knots.
    # Differentiating it also turns the normals at the edges of the folds.
    def length(p):
        return np.maximum(.0,-.991*p[:,1]-.602*p[:,2]-.102)*ease(p[:,2],-.079,-.151)

    def interpolate(u,x,p):
        return np.stack([np.interp(u,x,col) for col in p.T],1)

    # Integrate small turns along the centre of the train. Merely pushing
    # its loose end sideways stretches the individual links along the hem.
    fabric = mesh['primitives'][0]
    centres = M.arr(fabric['attributes']['POSITION']).reshape(-1,36,3).mean(1)[45:]
    distance = np.linspace(.0,1.12,193)
    line = interpolate(distance,length(centres),centres)
    def drift(p,angle):
        u = length(p)
        phase = angle-2.347*distance
        axis = np.stack([.071*np.sin(phase),.011*np.sin(phase+.319),.059*np.cos(phase)],1)
        axis *= 2.*ease(distance,.0,.486)[:,None]
        step = np.cross(.5*(axis[:-1]+axis[1:]),np.diff(line,axis=0))
        path = np.vstack([np.zeros(3),np.cumsum(step,axis=0)])
        bend = np.cross(interpolate(u,distance,axis),p-interpolate(u,distance,line))
        return interpolate(u,distance,path)+bend
    directions = np.arange(3)*2.*np.pi/3.
    for pr in mesh['primitives']:
        at = pr['attributes']
        p = M.arr(at['POSITION']).astype(float)
        normals = M.arr(at['NORMAL']).astype(float)
        targets = []
        for angle in directions:
            delta = drift(p,angle)
            eps = .0001
            J = np.eye(3)+np.stack([(drift(p+a*eps,angle)-drift(p-a*eps,angle))/(2.*eps)
                                    for a in np.eye(3)],1)
            turned = norm(np.linalg.solve(J,normals[:,:,None])[:,:,0])
            targets.append({'POSITION':M.put(delta),'NORMAL':M.put(turned-normals)})
        pr['targets'] = targets
    t = np.linspace(.0,5.2,81)
    phase = t*2.*np.pi/5.2
    phase = 2.*phase+.43*np.sin(phase-.13)
    values = (1.+np.cos(phase[:,None]-directions))/3.
    values[-1] = values[0]
    mesh['weights'] = values[0].tolist()
    M.track(node,'weights',t,values.ravel())


def elbow(M,body):
    """Support the brachioradialis at the folded wrist-to-heart pose.

    The inside skin compresses against the upper arm. A short child of the
    bend helper lifts the near edge of that fold while keeping the sleeve
    and the straight-arm weights unchanged.
    """
    from atelier import norm, add
    from deformation import pose, skin
    sk = M.j['skins'][0]
    joints = sk['joints']
    parent = M.nameid('Bend_lowerarm_l')
    slot = joints.index(parent)
    inv = M.arr(sk['inverseBindMatrices'])
    bind = np.linalg.inv(inv.reshape(-1,4,4).transpose(0,2,1))
    T = pose(M,2.517)
    state = T@bind
    shoulder,pivot,wrist = [state[joints.index(M.nameid(k+'_l')),:3,3]
                            for k in ('upperarm','lowerarm','hand')]
    arm,fore = norm(pivot-shoulder),norm(wrist-pivot)
    inward,along = norm(fore-arm),norm(fore+arm)
    outer = np.cross(inward,along)
    q = skin(M,body,T)-pivot
    depth,run,height = (q@np.column_stack([inward,along,outer])).T
    attrs = body['attributes']
    J,W = [M.arr(attrs[tag]) for tag in ('JOINTS_0','WEIGHTS_0')]
    influence = (W*(J==slot)).sum(1)
    lift = bell(depth-.054,.026)*bell(run-.005,.018)*ease(height,.003,.033)
    lift *= 1.+.657*bell(height-.027,.016)*bell(depth-.054,.021)
    # Blend the hanging skin up towards the lip, guarding the transition
    # across the crease with a smooth cap on the parent weight.
    weight = (.0147/.060)*lift
    blend = weight*influence/np.maximum(1.e-9,(weight**8+influence**8)**.125)
    # Near a helper boundary the least important slot occasionally still
    # carries a few thousandths of the local weight. Keep it in the parent.
    least = W.argmin(1)
    affected = np.flatnonzero((blend>1.e-5)&(W.min(1)<.006)&(J[np.arange(len(J)),least]!=slot))
    start = (J[affected]==slot).argmax(1)
    end = least[affected]
    J[affected,end] = len(joints)
    W[affected,start] = np.maximum(.0,W[affected,start]+W[affected,end]-blend[affected])
    W[affected,end] = blend[affected]
    W[affected] /= W[affected].sum(1,keepdims=True)
    M.set(attrs['JOINTS_0'],J)
    M.set(attrs['WEIGHTS_0'],W)
    times = np.linspace(.0,5.2,81)
    reach = ease(.5-.5*np.cos(times*np.pi/2.6),.671,.906)
    local = state[slot,:3,:3].T@outer
    child = M.node('ElbowFold_l',None,parent)
    joints.append(child)
    M.track(child,'translation',times,reach[:,None]*local*.060)
    ibm = np.vstack([inv,inv[slot]])
    sk['inverseBindMatrices'] = add(M.j['accessors'],dict(
        bufferView=M.block(ibm.astype('<f4').tobytes()),componentType=5126,
        count=len(ibm),type='MAT4'))


def webs(M,body):
    """Relax the thumb web on the open palm and the last fold of the grip."""
    from vanara_surface import soften
    from vayu import smooth
    a = body['attributes']
    p = M.arr(a['POSITION'])
    tri = M.arr(body['indices']).reshape(-1,3)
    mask = np.zeros(len(p))
    for centre in ((-.822,1.429,-.041),(.794,1.412,.028)):
        mask += ease(np.linalg.norm(p-centre,axis=1),.014,.003)
    ids,_,_ = soften(p,tri,mask,.38,14)
    n = M.arr(a['NORMAL'])
    n[ids] = smooth(p,tri,n)[ids]
    M.set(a['POSITION'],p)
    M.set(a['NORMAL'],n)


def thenar(M,body):
    """Give the free thumb its own broad base, joint and rounded distal pad.

    Use a cross section normal to the thumb axis. Rolling down into the
    palm is preferable to widening the whole hand and separating the four
    fingertips from the bead strings. The overlay nail is built afterwards.
    """
    from atelier import norm
    from vayu import smooth
    a = body['attributes']
    p,n = [M.arr(a[k]) for k in ('POSITION','NORMAL')]
    joints = M.j['skins'][0]['joints']
    inverse = M.arr(M.j['skins'][0]['inverseBindMatrices']).reshape(-1,4,4)
    def at(joint):
        return np.linalg.inv(inverse[joints.index(M.nameid(joint))].T)[:3,3]
    base = at('thumb_02_l')
    along = norm(at('thumb_04_leaf_l')-base)
    up = norm(np.array([.0,.0,1.])-along*along[2])
    across = np.cross(up,along)
    z,y,x = ((p-base)@np.stack([up,across,along]).T*1000.).T
    offset = np.interp(x,[-12.,.0,26.,46.,61.,69.],[2.,-1.,-4.,-6.,-4.,-1.8])
    y -= 1.4*ease(x,64.,34.)
    z -= offset
    trunk = bell(x-27.,36.)
    joint = bell(x-35.,6.)
    pad = bell(x-59.,12.)
    width = .14*trunk+.059*joint+.089*pad
    thick = .202*trunk+.077*joint+.146*pad
    # Begin beyond the web shared by the first metacarpal and index.
    # Shift the knuckle and pad while the web keeps its fitted topology.
    mask = ease(x,15.,33.)*ease(np.hypot(z,y),24.,16.)
    delta = (y*width)[:,None]*across+(z*thick)[:,None]*up
    p += .001*mask[:,None]*delta
    faces = M.arr(body['indices']).reshape(-1,3)
    changed = smooth(p,faces,n)
    n = norm(n+mask[:,None]*(changed-n))
    M.set(a['POSITION'],p)
    M.set(a['NORMAL'],n)


def crease(M,body):
    """Ease the normal gradient over the compressed side of the elbow.

    The bend narrows a 40 mm patch on the upper side of the forearm to
    a few millimetres at its deepest fold. A broader neighbourhood in
    the seated pose keeps the lip from reading like a specular cut.
    """
    from atelier import norm
    from deformation import pose
    a = body['attributes']
    p,n,j,w = [M.arr(a[tag]) for tag in ('POSITION','NORMAL','JOINTS_0','WEIGHTS_0')]
    joints = M.j['skins'][0]['joints']
    bind = np.linalg.inv(M.arr(M.j['skins'][0]['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1))
    T = pose(M,2.517)
    state = T@bind
    shoulder,pivot,wrist = [state[joints.index(M.nameid(k+'_l')),:3,3]
                            for k in ('upperarm','lowerarm','hand')]
    arm,fore = norm(pivot-shoulder),norm(wrist-pivot)
    inward,along = norm(fore-arm),norm(fore+arm)
    outer = np.cross(inward,along)
    f = M.arr(body['indices']).reshape(-1,3)
    area = (p[:,0]>.389)&(p[:,0]<.633)
    ids,rev = np.unique(f[area[f].all(1)],return_inverse=True)
    _,first,mapping = np.unique(np.rint(p[ids]*1.e5),axis=0,return_index=True,return_inverse=True)
    idx = ids[first]
    tri = mapping.ravel()[rev.reshape(-1,3)]
    edges = np.vstack((tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]))
    source,target = np.unique(np.r_[edges,edges[:,::-1]],axis=0).T
    xf = (T[j[idx]]*w[idx,:,None,None]).sum(1)
    skin = xf[:,:,:3]
    q = (skin@p[idx,:,None])[:,:,0]+xf[:,:,3]-pivot
    depth,run,height = (q@np.column_stack([inward,along,outer])).T
    folded = norm((skin@n[idx,:,None])[:,:,0])
    profile = folded.copy()
    for _ in range(22):
        adjacent = np.stack([np.bincount(source,weights=c[target],minlength=len(idx))
                             for c in profile.T],1)
        profile = norm(.41*profile+.59*norm(adjacent))
    patch = ease(height,.019,.044)*bell(run-.003,.019)*bell(depth-.052,.028)
    turn = norm(.58*profile+.42*outer)
    target = norm(folded+.72*patch[:,None]*(turn-folded))
    fitted = norm(np.linalg.solve(skin,target[:,:,None])[:,:,0])
    n[ids] = fitted[mapping.ravel()]
    M.set(a['NORMAL'],n)
