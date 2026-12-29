"""Tara of Kishkindha, with a jasmine headdress and river-green silk."""

from math import pi, sin, cos
import numpy as np
from vayu import Metalwork, tint, bell, ramp, smooth
from action import euler, mul


def portrait(q):
    # Sculpt the eye socket, muzzle and projecting ears with the same map
    # for the rest surface, both irises and every expression.
    x,y,z = 1000.*q.T
    u = abs(x)
    s = np.tanh(x/11.)
    front = ramp(z,31.,87.)
    temple = ramp(u,61.,81.)*bell(y-64.,32.)*(1.-ramp(z,22.,55.))
    jaw = bell(u-46.,23.)*bell(y-26.,27.)*front
    cheek = bell(u-45.,22.)*bell(y-62.,25.)*front
    muzzle = bell(y-30.,32.)*np.exp(-(x/43.)**4)*front
    chin = bell(y-4.,15.)*bell(x,22.)*front
    alar = bell(y-57.,9.)*bell(u-12.,9.)*front
    tip = bell(y-65.,9.8)*bell(x,10.)*front
    brow = bell(y-111.,9.)*bell(u-31.,23.)*front
    socket = bell(u-32.,28.)*bell(y-96.,16.)*front
    mouth = bell(y-32.,11.)*bell(x,31.)*front
    corner = bell(y-33.,7.)*bell(u-23.,8.)*front
    ear = 11.4*temple
    dx = s*(ear+1.43*cheek+1.32*muzzle+1.35*alar+.83*jaw)
    # Carry the recessed right lobe forward into the undercut of the earring.
    lobe = ramp(-x,52.,68.)*bell(y-46.,21.)*bell(z-14.,23.)
    dx -= 5.71*lobe
    dx += .015*x*ramp(y,-10.,28.)-.058*x*mouth+(u-31.)*.028*socket*s
    dy = (.83*tip+.91*alar+1.21*chin-.43*muzzle-.58*corner+.71*s*corner-1.1*lobe)
    dy += .71*jaw-.31*cheek
    dy += ((u-31.)*.034-.128*(y-96.)+.51*s)*socket
    dy += (1.17+.044*(u-28.))*brow
    dz = 4.35*cheek+5.81*muzzle+.56*chin-1.55*tip-2.18*alar+6.2*lobe
    dz += -.59*mouth-.38*corner+1.03*brow+5.8*temple
    dz += .56*jaw-.83*chin-.83*bell(x,7.6)*bell(y-37.,3.6)*front
    return q+.001*np.column_stack((dx,dy,dz))


def lip_line(p,n,uv):
    # The opposing edges of the closed lips are tangent to the view and
    # can pick up a full rim light. Roll the line into the visible plane.
    from vayu import norm
    x,y,z = p.T
    turn = bell(uv[:,1]-.675,.0019)*ramp(z,.088,.102)
    mask = (abs(y-.036)<.012)&(abs(x)<.031)
    # Share a fraction of a millimetre of resting contact with the UV
    # duplicate along each lip. All speech offsets remain independent.
    ids = np.flatnonzero(mask)
    _,alias = np.unique(np.round(p[ids],6),axis=0,return_inverse=True)
    alias = alias.ravel()
    weight = np.zeros(alias.max()+1)
    np.maximum.at(weight,alias,turn[ids])
    p[ids,1] += .000061*np.sign(n[ids,1])*weight[alias]
    n[mask,2] += .592*turn[mask]
    return norm(n)


def drape(M):
    # Carry the dress and blouse around a fuller waist together. Keep the
    # fabric in contact through the turn and lift at the base of the neck.
    parts = M.j['meshes'][0]['primitives']
    for i,p in enumerate(parts[:4]):
        a = p['attributes']
        v = M.arr(a['POSITION'])
        x,y,z = v.T.copy()
        waist = bell(y-1.16,.164)
        hip = bell(y-.931,.145)
        ribs = bell(y-1.36,.097)*(1.-ramp(abs(x),.094,.174))
        hem = 1.-ramp(y,.251,.813)
        v[:,0] += x*(.177*waist+.076*hip+.052*ribs+(.054*hem if i else .0))
        v[:,2] += z*(.081*waist+.086*hip+.028*ribs+(.039*hem if i else .0))
        # Support the high wrap on the ribs and taper the waistband into
        # the bodice. Let the hanging pallu follow the same fitted curve.
        waistline = bell(y-1.116,.1)
        side = .0078*np.tanh(18.*x)*ramp(abs(x),.034,.102)
        if i == 2:
            from vanara_mala import pieces
            start,end = next(iter(pieces(M,p)))
            skirt = slice(start,end)
            side[skirt] = -.116*x[skirt]
            back = ramp(-z[skirt],.029,.086)
            v[skirt,2] += .013*waistline[skirt]*back
        v[:,0] += side*waistline*(1.-ramp(abs(x),.149,.222))
        # The lower pleats hang off axis from the bearing hip.
        if i in (2,3):
            # Give the toes room under the front arc during the weight shift.
            v[:,1] += (.010+.008*ramp(z,-.052,.095))*(1.-ramp(y,.139,.431))
            v[:,2] -= .031*ramp(-x,.023,.129)*ramp(-z,.019,.122)*(1.-ramp(y,.22,.437))
            v[:,0] -= .017*(1.-ramp(y,.144,.357))*ramp(-x,.095,.241)
            pleats = ramp(1.1-y,.061,.234)
            v[:,0] += pleats*(.016*np.sin(3.7*y+8.*z)+.0078*np.cos(3.4*y-5.*x))
            v[:,2] += pleats*(.011*np.sin(4.3*y-7.*x)+.0046*np.cos(4.7*y+9.*z))
        u = abs(x)
        collar = (1.-ramp(u,.065,.196))*ramp(y,1.48,1.535)*(1.-ramp(y,1.55,1.607))
        v[:,1] += .0044*collar
        v[:,1] += .0047*bell(y-1.489,.042)*bell(abs(x)-.061,.02)*ramp(z,.052,.087)
        if i:
            # Fold the rearmost rim of the neckline flat against the clavicles.
            turn = bell(u-.077,.049)*bell(z+.029,.068)*ramp(y,1.461,1.564)
            v[:,1] -= .0328*turn
            v[:,1] -= .0118*bell(x,.069)*bell(z+.057,.043)*ramp(y,1.465,1.553)
        if not i:
            sole = 1.-ramp(y,.048,.119)
            v[:,1] += sole*(.0034*ramp(z,.081,.193)-.00065)
            v[:,1] += sole*(np.where(x>0.,-.00025,.000023)-.00075*bell(z-.081,.034)+.00058*ramp(z,.105,.132))
            neck = (1.-ramp(u,.051,.075))*bell(y-1.576,.032)
            v[:,0] *= 1.-.043*neck
            v[:,0] *= 1.+.027*bell(y-1.534,.032)
            wrist = bell(u-.653,.069)
            v[:,1] += .079*(y-1.46)*wrist
            v[:,2] += .059*(z+.010)*wrist
            # Give the silk sleeve ease over the hidden inner arm. The
            # upper arm reaches its full section again just before the cuff.
            sleeve = .247*ramp(u,.196,.234)*(1.-ramp(u,.302,.357))*ramp(y,1.29,1.38)
            v[:,1] -= sleeve*(y-1.46)
            v[:,2] -= sleeve*(z+.01)
            skin = M.arr(a['COLOR_0'])
            cast = .9+.1*ramp(u,.24,.35)
            skin *= cast[:,None]*np.array([.839,.778,.763])
            M.set(a['COLOR_0'],skin)
        f = M.arr(p['indices']).reshape(-1,3)
        M.set(a['POSITION'],v)
        M.set(a['NORMAL'],smooth(v,f,M.arr(a['NORMAL'])))
        if i:
            sleeves(M,a,v)
            if i in (1,2):
                # Carry both sides of the wrap under the same girdle as
                # the pelvis turns. Release the upper pleats into the ribs.
                angle = np.arctan2(v[:,0],v[:,2]-.012)
                seam = 1.074-.019*np.cos(angle)
                blend = 1.-ramp(abs(v[:,1]-seam),.021,.104)
                idx = np.flatnonzero(blend>.0)
                pelvis = M.j['skins'][0]['joints'].index(M.nameid('pelvis'))
                merge(M,a,idx,[[pelvis]],np.array([[1.]]),blend[idx])
    from braid_clasp import unbraided
    unbraided(M,parts[3])
    blouse(M,parts)
    tail = parts[4]
    a = tail['attributes']
    v = M.arr(a['POSITION']).reshape(106,45,3)
    line = v[:,:-1].mean(1,keepdims=True)
    phase = np.linspace(0.,1.,len(line))
    taper = 1.-.267*ramp(phase,.016,.27)*(1.-ramp(phase,.85,.988))
    M.set(a['POSITION'],(line+(v-line)*taper[:,None,None]).reshape(-1,3))
    from tailcoat import bristles
    parts.append(bristles(M,tail,3890))


def merge(M,a,index,choice,weight,amount):
    """Blend influences on the named patch and preserve the four strongest."""
    j,w = (M.arr(a[k]) for k in ('JOINTS_0','WEIGHTS_0'))
    totals = np.zeros((len(index),len(M.j['skins'][0]['joints'])))
    rows = np.arange(len(index))[:,None]
    np.add.at(totals,(rows,j[index]),w[index]*(1.-amount[:,None]))
    np.add.at(totals,(rows,choice),weight*amount[:,None])
    keys = np.argsort(-totals,axis=1)[:,:4]
    top = np.take_along_axis(totals,keys,axis=1)
    j[index] = keys
    w[index] = top/top.sum(1,keepdims=True)
    M.set(a['JOINTS_0'],j)
    M.set(a['WEIGHTS_0'],w)


def sleeves(M,a,q,lining=False):
    # The shortened clavicle travel previously left a sharp inward fold
    # where the sleeve meets the bodice. Spread the transfer obliquely so
    # the silk under the arm follows the chest for longer.
    joints = M.j['skins'][0]['joints']
    x,y,z = q.T
    u = np.abs(x)
    amount = ramp(y,1.36,1.42)*ramp(u,.038,.094)*(1.-ramp(u,.266,.314))
    if lining:
        amount = ramp(y,1.345,1.405)*ramp(u,.094,.165)*(1.-ramp(u,.259,.315))
    for side,d in (('r',-1.),('l',1.)):
        take = np.flatnonzero((amount>.0)&(x*d>0.))
        names = ('spine_03','clavicle_'+side,'Bend_upperarm_'+side,'upperarm_'+side)
        keys = np.array([joints.index(M.nameid(k)) for k in names])
        along = u[take]+.37*(y[take]-1.45)
        c = ramp(along,.062,.202)
        b = ramp(along,.123,.264)
        h = ramp(along,.188,.298)
        if lining:
            b = ramp(along,.1,.295)
            h = ramp(along,.181,.288)
        weight = np.column_stack((1.-c,c*(1.-b),c*b*(1.-h),c*b*h))
        merge(M,a,take,keys[None,:],weight,amount[take])


def blouse(M,parts):
    """Follow the shoulder cap and soften the angular gather at the sleeve."""
    from vayu import joints,refine
    p = parts[1]
    a = p['attributes']
    values = [M.arr(a[k]) for k in ('POSITION','NORMAL','TEXCOORD_0','JOINTS_0','WEIGHTS_0')]
    tri = M.arr(p['indices']).reshape(-1,3)
    (q,n,uv,j,w),tri = refine(values,tri,.011)
    _,first,alias = np.unique(np.round(q,5),axis=0,return_index=True,return_inverse=True)
    alias = alias.ravel()
    faces = alias[tri]
    edges = faces[:,[[0,1],[1,2],[2,0]]].reshape(-1,2)
    unique,count = np.unique(np.sort(edges,axis=1),axis=0,return_counts=True)
    fixed = unique[count==1].ravel()
    start,end = np.vstack([unique,unique[:,::-1]]).T
    degree = np.bincount(start,minlength=len(first)).clip(min=1)
    v = q[first].copy()
    x,y,z = v.T.copy()
    u = abs(x)
    region = ramp(y,1.287,1.362)*ramp(u,.054,.084)*(1.-ramp(u,.245,.309))
    amount = region*(1.-ramp(y,1.481,1.524))
    amount[fixed] = 0.
    for _ in range(9):
        avg = np.column_stack([np.bincount(start,weights=axis[end],minlength=len(first)) for axis in v.T])
        v += .46*amount[:,None]*(avg/degree[:,None]-v)
    raise_cap = bell(u-.202,.048)*ramp(y,1.414,1.497)
    v[:,1] += .014*raise_cap
    v[:,2] += .14*(z+.005)*bell(u-.197,.046)*ramp(y,1.404,1.46)
    q = v[alias]
    # Smooth the two gathered sleeve seams at the bodice.
    from tara_hand import Surface
    x,y,z = q.T
    panel = Surface(q,tri,(abs(abs(x)-.135)<.031)&(y>1.417)&(y<1.542)&(z>.015))
    h = panel.refs
    weight = .627*bell(abs(x[h])-.136,.022)*bell(y[h]-1.463,.063)*panel.active
    right = x[h]<.0
    weight *= ramp(z[h],.017,.053)*ramp(y[h],1.42,1.436)
    weight[right] *= ramp(z[h][right],.029,.059)*ramp(y[h][right],1.437,1.45)
    patch = panel.iron(panel.relax(q[h],weight,14))
    q[panel.ids] = patch[panel.alias]
    pr = M.primitive(q,smooth(q,tri,n),tri,p['material'])
    pr['attributes']['TEXCOORD_0'] = M.put(uv)
    parts[1] = joints(M,pr,j,w)
    # Resample underarm weights on the denser surface after relaxing it.
    sleeves(M,pr['attributes'],q,True)


def offering(rig,t):
    from pavana import settle_girdle
    a = pi*t/2.6
    lift = .5-.5*cos(a)
    from royal_pose import balance
    # Transfer the weight onto the forward leg and retain both ankle axes.
    for s,sign in (('l',1.),('r',-1.)):
        reach = .065 if sign>0. else .097
        advance = .009 if sign>0. else .046
        rig.shift('thigh_'+s,[-reach*sign,.0,advance])
    balance(rig,[.018+.011*cos(a-.37),-.011,.012*lift])
    rig.worldturn('spine_01',euler(.42,-2.1,2.9+1.33*cos(a-.37)))
    rig.worldturn('spine_03',euler(-1.56+1.37*lift,2.13,-1.8-1.85*sin(a)))
    settle_girdle(rig,.014,-.0028)
    rig.shift('neck_01',[0.,-.018,0.])
    rig.shift('Head',[0.,-.0044,0.])
    rig.orient('Head',mul(euler(2.6+8.5*lift,8.1-16.4*lift,3.37*cos(a+.41)-1.58),rig.rest['Head'][1]))


def neckline(M):
    # The old sharp transition to the moving head folded back on itself
    # when she lowered her chin. Carry rotation over the entire throat.
    from seam import border
    p = M.j['meshes'][0]['primitives'][0]
    a = p['attributes']
    alias,ids,theta,ring = border(M,p,False)
    q = M.arr(a['POSITION'])
    x,y,z = q.T
    near = (y>1.482)&(abs(x)<.134)
    angle = np.arctan2(x[near],z[near]+.016)
    height = np.interp(angle,theta,ring[:,1],period=2.*pi)
    radius = np.hypot(x[near],z[near]+.008)
    reach = height-y[near]+.182*np.maximum(.0,radius-.05)
    blend = 1.-ramp(reach,.0004,.098)
    blend[np.isin(alias[near],ids)] = 1.
    bone = M.j['skins'][0]['joints']
    head,neck,spine = [bone.index(M.nameid(k)) for k in ('Head','neck_01','spine_03')]
    middle = .942*blend*(1.-blend)
    joint = np.tile([head,neck,spine,0],(len(middle),1))
    weight = np.column_stack([blend,middle,1.-blend-middle,0.*blend])
    assign = reach<.131
    idx = np.flatnonzero(near)[assign]
    mix = 1.-ramp(reach[assign],.09,.13)
    merge(M,a,idx,joint[assign],np.maximum(0.,weight[assign]),mix)
    # Fit a curved throat in polar sections. Use an oblique longitudinal
    # coordinate to keep the folded-in rows in the correct order.
    reach = height-y[near]
    arc = y[near]-.46*(radius-.05)
    around = np.column_stack([np.cos(angle),np.sin(angle)])
    outer = radius.copy()
    for subset in np.array_split(np.arange(len(angle)),48):
        dist = (arc[subset,None]-arc)**2/.017**2
        lateral = np.sum((around[subset,None]-around)**2,axis=2)/.192**2
        proximity = np.exp(-dist-lateral)
        outer[subset] = proximity@radius/np.maximum(.0001,proximity.sum(1))
    fade = ramp(reach,.002,.021)*ramp(arc,1.49,1.534)
    fade[np.isin(alias[near],ids)] = 0.
    shift = .941*(outer-radius)*fade
    q[near,0] *= 1.+shift/radius
    q[near,1] += .46*shift
    q[near,2] += shift*(z[near]+.008)/radius
    M.set(a['POSITION'],q)
    M.set(a['NORMAL'],smooth(q,M.arr(p['indices']).reshape(-1,3),M.arr(a['NORMAL'])))


def limbs(M):
    from vayu import refine,joints
    from pavana import fit_joint_normals
    from Principals.radius import wrist_weights
    from tara_hand import thumbs,pads
    thumbs(M)
    wrist_weights(M)
    parts = M.j['meshes'][0]['primitives']
    p = parts[0]
    a = p['attributes']
    v,n,j,w = [M.arr(a[k]) for k in ('POSITION','NORMAL','JOINTS_0','WEIGHTS_0')]
    u = np.column_stack([M.arr(a[k]) for k in ('TEXCOORD_0','TEXCOORD_1','COLOR_0')]+[M.queen_chart])
    tri = M.arr(p['indices']).reshape(-1,3)
    data,tri = refine([v,n,u,j,w],tri,.0092)
    (v,n,u,j,w),tri = refine(data,tri,.0049,True)
    # Taper the wrist helper before the little finger. Let the metacarpal
    # plane move with the palm through the lift.
    names = [M.j['nodes'][k]['name'] for k in M.j['skins'][0]['joints']]
    for side in ('r','l'):
        hand = names.index('hand_'+side)
        bend = names.index('Bend_hand_'+side)
        fingers = [names.index(k+'_01_'+side) for k in ('index','middle','ring','pinky')]
        x = abs(v[:,0])
        blend = (j==bend)*ramp(x,.67,.707)[:,None]
        blend += np.isin(j,fingers)*(1.-ramp(x,.699,.737))[:,None]
        rows,slots = np.nonzero(j==hand)
        transfer = w[rows]*blend[rows]
        w[rows] -= transfer
        w[rows,slots] += transfer.sum(1)
    # Soften the thin edge along the olecranon and the flat dorsal plane.
    x,y,z = v.T.copy()
    elbow = bell(abs(x)-.456,.043)*ramp(y,1.32,1.404)
    v[:,1] += .092*(y-1.46)*elbow
    v[:,2] += .071*(z+.015)*elbow
    dorsal = bell(abs(x)-.705,.033)*ramp(y,1.445,1.46)
    v[:,1] += .0023*dorsal*bell(z+.01,.031)
    q = M.primitive(v,smooth(v,tri,n),tri,p['material'],u[:,4:7])
    # Keep the neutral colour for GLB viewers, packing the palm and nail
    # masks only in the attribute consumed by the studio hand shader.
    packed = np.column_stack([u[:,7],.827*u[:,8],u[:,[6,4]]])
    q['extras'] = dict(stage=dict(COLOR_0=M.put(packed)))
    q['attributes'].update(TEXCOORD_0=M.put(u[:,:2]),TEXCOORD_1=M.put(u[:,2:4]))
    parts[0] = joints(M,q,j,w)
    fit_joint_normals(M,q)
    pads(M,q)


def expression(M):
    face = next(m for m in M.j['meshes'] if m['name']=='Tara expression mesh')
    keys = face['extras']['targetNames']
    for ch in M.motion['channels']:
        if ch['target']['path']!='weights':
            continue
        sampler = M.motion['samplers'][ch['sampler']]
        old = M.arr(sampler['input']).ravel()
        period = old[-1]
        t = np.unique(np.r_[np.linspace(0.,period,95),.961,3.701].astype('<f4'))
        out = np.zeros((len(t),len(keys)))
        def pose(name,v):
            out[:,keys.index(name)] = np.clip(v,0.,1.)
        listen = .5+.5*np.cos(2.*pi*(t+.131)/period)
        offer = .5-.5*np.cos(2.*pi*(t+.394)/period)
        blink = np.exp(-((t-.961)/.083)**2)+np.exp(-((t-3.701)/.089)**2)
        pose('Welcome',.078+.185*listen)
        pose('Focus',.144+.107*offer)
        pose('Squint',(.122+.077*listen)*(1.-blink))
        pose('Steady',.1+.18*offer)
        pose('Breath',.062+.104*(1.-listen))
        pose('LookDown',.054+.327*offer)
        pose('LookLeft',.09-.191*offer)
        pose('LookRight',.191*offer-.09)
        pose('Smile',.006+.079*listen)
        pose('Concern',.081*offer)
        pose('Blink',blink)
        out[-1] = out[0]
        sampler['input'] = M.put(t)
        sampler['output'] = M.put(out.ravel())


def pearls(M):
    from pavana import arm_section
    from vanara_silk import Torso, point, binder, smooth as soften
    from vesture import skin
    stone = M.material('River stone',tint('107571'),.175,.218)
    gold,sun,old,ruby,jade,pearl = M.metal[:6]
    for side,d in (('l',1.),('r',-1.)):
        g = Metalwork(M)
        shape = arm_section(M,d,False,.151,.033)
        for k in range(9):
            u = k/4.-1.
            ts = np.linspace(0.,2.*pi,66)
            colour = [gold,stone,sun,gold,ruby,gold,sun,stone,gold][k]
            g.wire(colour,[shape(t,u,.0029) for t in ts],.0037 if k%2==0 else .00329,10)
            if k in (2,4,6):
                for j in range(24):
                    t = 2.*pi*j/24.
                    g.oval(stone if k==4 else pearl,shape(t,u,.0064),.00277,8,5)
        g.finish(M.attach('lowerarm_'+side),'Wrists '+side)
    torso = Torso(M,4)
    for k in (0,2):
        g = Metalwork(M)
        phi = np.linspace(-pi,pi,233)
        row = .196-(.14+.043*k)*np.cos(phi)
        x = (.083+.0129*k)*np.sin(phi)
        depth,weights = torso.sample(x,row)
        d = np.maximum(soften(depth,17),soften(depth,4)-.0011)+.00442-.00031*k
        crossing = ramp(row,.069,.137)*(1.-ramp(row,.213,.278))
        d += np.where(x<.0,-.0037,.0041)*crossing
        d += .0025*(1.-ramp(row,.027,.099))
        coords = point(x,row,d)
        g.wire(old,coords,.0024 if k==0 else .0018,8)
        # The pearls sit at equal lengths of string, including on the
        # return behind the neck where the necklace crosses the sari.
        distance = np.r_[0.,np.cumsum(np.linalg.norm(np.diff(coords,axis=0),axis=1))]
        count = int(round(distance[-1]/(.0085 if k==0 else .0078)))
        for j in range(count):
            centre = np.array([np.interp(distance[-1]*j/count,distance,v) for v in coords.T])
            colour = gold if j%4==0 else pearl
            g.oval(colour,centre,.0041 if k==0 else .00371,9,6)
        base = coords[len(coords)//2]
        radius = .0089 if k==0 else .0136
        clasp = base+[0.,-.72*radius,.0064]
        g.oval(gold,clasp,[radius,radius*1.25,.0051],22,13)
        g.oval(stone,clasp+[.0,.0,.0048],[radius*.68,radius*.905,.0042],18,11)
        for a in np.arange(16)*(pi/8):
            g.oval(sun,clasp+[.9*radius*sin(a),1.14*radius*cos(a),.0029],.00187)
        g.oval(pearl,clasp+[.0,-1.5*radius,.0007],.0041)
        skin(M,g,'Pearl collar',binder(coords,weights))
    circlet(M,stone,True)
    circlet(M,stone,False)


def circlet(M,stone,neck):
    """Find the outermost layer along each ray and transfer the skin."""
    from vanara_silk import binder
    from vesture import skin
    g = Metalwork(M)
    gold,sun,old,ruby,jade,pearl = M.metal[:6]
    parts = M.j['meshes'][0]['primitives'][:1 if neck else 3]
    base = 1.583 if neck else 1.074
    offset = -.007 if neck else .012
    fold = .004 if neck else .019
    a = np.linspace(0.,2.*pi,151)
    ca,sa = np.cos(a),np.sin(a)
    h = base-fold*ca
    coords = np.column_stack((sa,h,ca))
    length = np.zeros(len(a))
    influence = np.zeros((len(a),len(M.j['skins'][0]['joints'])))
    for p in parts:
        attrs = p['attributes']
        q,j,w = [M.arr(attrs[key]) for key in ('POSITION','JOINTS_0','WEIGHTS_0')]
        q[:,2] -= offset
        f = M.arr(p['indices']).reshape(-1,3)
        y = q[f,1]
        region = (y.min(1)<h.max())&(y.max(1)>h.min())
        f = f[region]
        a0,b0,c0 = q[f].transpose(1,0,2)
        edge1,edge2 = b0-a0,c0-a0
        for i,(u,v,t) in enumerate(coords):
            direction = np.array([u,0.,t])
            to = np.array([.0,v,.0])-a0
            cross = np.cross(direction,edge2)
            perp = np.cross(to,edge1)
            with np.errstate(divide='ignore',invalid='ignore'):
                det = np.sum(edge1*cross,axis=1)
                wb = np.sum(to*cross,axis=1)/det
                wc = (perp@direction)/det
                d = np.sum(edge2*perp,axis=1)/det
            cut = ((wb>=-1.e-6)&(wc>=-1.e-6)&(wb+wc<=1.000001)&
                   (d>length[i])&(d<(.105 if neck else .24)))
            if not cut.any():
                continue
            k = int(np.argmax(np.where(cut,d,-1.)))
            length[i] = d[k]
            uvw = np.array([1.-wb[k]-wc[k],wb[k],wc[k]])
            influence[i] = 0.
            np.add.at(influence[i],j[f[k]],uvw[:,None]*w[f[k]])
    if np.min(length)<.018:
        raise ValueError('Open neck or waist section')
    if not neck:
        # Sample edges crossing the waistband as well as vertices. Some
        # blouse panels cross the entire width without a vertex in it.
        # The central gold cord has a different gauge to the two rims.
        for p in parts[1:]:
            v = M.arr(p['attributes']['POSITION'])
            f = M.arr(p['indices']).reshape(-1,3)
            y = v[f,1]
            tri = v[f[(y.min(1)<1.12)&(y.max(1)>1.03)]]
            step = np.linspace(0.,1.,41)[:,None,None,None]
            edges = (tri+step*(np.roll(tri,1,axis=1)-tri)).reshape(-1,3)
            x,y,z = edges.T
            phi = np.arctan2(x,z-offset)
            radius = np.hypot(x,z-offset)
            height = abs(y-base+fold*np.cos(phi))
            gauge = np.maximum(.0034,np.sqrt(np.maximum(0.,.0063**2-height**2)))
            mask = (height<.0185)&(radius<.20)
            sector = phi[mask]/(2.*pi)*(len(a)-1)
            for edge in (np.floor,np.ceil):
                np.maximum.at(length,edge(sector).astype(int)%(len(a)-1),
                              (radius+gauge-.0032)[mask])
            length[-1] = length[0]
    radius = length[:-1].copy()
    for _ in range(9):
        radius = .5*radius+.25*(np.roll(radius,1)+np.roll(radius,-1))
        radius = np.maximum(radius,length[:-1]-.0011)
    radius = np.r_[radius,radius[0]]+(.0031 if neck else .0055)
    if neck:
        offsets = [(-.0035,old,.0025),(.0035,sun,.0023)]
    else:
        offsets = [(-.012,old,.0031),(-.007,sun,.0024),(.0,gold,.006),(.007,sun,.0024),(.012,old,.0032)]
    line = np.column_stack((radius*sa,h,offset+radius*ca))
    for dy,colour,width in offsets:
        g.wire(colour,line+[.0,dy,.0],width,9)
    for i in range(0,150,3):
        p = line[i]
        normal = np.array([sa[i],0.,ca[i]])
        if neck:
            g.oval(pearl if i%9 else stone,p+normal*.0026,.0031,8,5)
        else:
            g.oval(sun,p+normal*.0052,[.008,.010,.0078],13,8)
            g.oval(stone if i%6 else ruby,p+normal*.011,.0052,11,7)
            for dy in (-.0136,.0136):
                g.oval(pearl,p+normal*.005+[.0,dy,.0],.0037,9,6)
    drop = .0064 if neck else .021
    centre = line[0]+[0.,-.62*drop,.73*drop]
    g.oval(gold,centre,[drop,drop*1.21,.68*drop],17,12)
    g.oval(ruby if neck else stone,centre+[0.,.0,.62*drop],[.67*drop,.84*drop,.44*drop],16,12)
    g.oval(pearl,centre+[0.,-1.42*drop,.31*drop],.35*drop,10,7)
    skin(M,g,'Throat band' if neck else 'Woven girdle',binder(line,influence))


def coronet(M,r,frame,Q):
    from coif import Curl
    hair = Curl(M,r)
    rng = hair.seed
    for mat,colour in zip(hair.mats,('1a1013','231617','321b1a','4f2c22')):
        m = M.j['materials'][mat]['pbrMetallicRoughness']
        m.update(baseColorFactor=[*tint(colour),1.],roughnessFactor=.651)
    root = M.material('Dark roots',tint('1c1013'),.008,.813)
    g = Metalwork(M)
    g.oval(root,[0.,.117,-.016],[.075,.083,.094],47,27)
    g.oval(root,[0.,.074,-.067],[.067,.064,.061],41,26)
    g.oval(root,[0.,.159,.019],[.061,.041,.074],36,20)
    g.finish(frame,'Mane foundation')
    for s in (-1.,1.):
        for j in range(8):
            xx = s*(.77+2.17*j)
            path = [[.42*xx,146.+j*.5,102.],[xx,163.,108.],[xx,192.,76.],
                    [xx,202.,24.],[xx,193.,-46.],[xx,137.,-109.]]
            hair.lock(path,[.57,3.6,3.7,5.,6.,4.7],2,29,j%3,7)
        for j in range(25):
            # A low parted sweep from a widow's peak over both ears.
            u = j/24.
            shake = 1.64*sin(1.41*j)
            path = [[s*(.66+72.*u),147.+7.*sin(1.34*pi*u)-27.*u*u,102.-40.*u*u],
                    [s*(13.+64.*u),164.+6.*sin(1.19*pi*u)-37.*u*u+shake,111.-48.*u*u],
                    [s*(23.+61.*u),184.+2.*sin(1.23*pi*u)-63.*u*u+shake,93.-67.*u*u],
                    [s*(19.+68.*u),198.-84.*u*u,41.-51.*u*u],
                    [s*(13.+71.*u),198.-93.*u*u,-21.-18.*u*u],
                    [s*(11.+61.*u),167.-64.*u*u,-101.+14.*u*u],
                    [s*(7.+44.*u),101.-10.*u,-136.+19.*u*u]]
            hair.lock(path,[1.43,5.32,6.2,7.1,8.,8.,3.9],3,32,int(rng.choice([0,1,1,1,2])),8)
        for j in range(24):
            u = j/23.
            a = 1.898*u
            path = [[s*33.*sin(a),182.-31.*u,-44.-9.*cos(a)],
                    [s*69.*sin(a),164.-37.*u,-39.-64.*cos(a)]]
            for v in np.linspace(0.,1.,16):
                width = 77.+6.*sin(pi*v)+2.25*sin(4.8*v+j*.91)
                x = s*(width*sin(a)+v*11.7*sin(9.*v+3.*a))
                y = 134.-29.*u-v*(412.-75.*u*u+31.*sin(j*1.1))
                z = (-39.-98.*cos(a)-v**1.5*150.-29.*sin(v*8.+.2*j)*v-37.*sin(v*pi))
                path.append([x,y,z])
            hair.lock(path,[1.6,8.6,10.9,10.2,9.1,7.9,.036],3,42,int(rng.choice([0,1,1,1,2])),9)
        for j in range(23):
            u = j/22.
            x = s*(72.-65.*u)
            path = [[s*59.,111.,-16.],[s*74.,83.,-24.],[x,49.,-15.-51.*u],
                    [x,13.,-24.-57.*u],[x,-16.,-73.-42.*u],
                    [x,-47.,-88.-46.*u],[x,-158.,-117.-63.*u]]
            hair.lock(path,[2.,7.1,9.2,9.7,8.6,8.1,.77],2,28,j%3,8)
        # A short plane of down defines her simian cheek and narrows
        # to the jaw, with a loose S curl in front of each ear.
        for j in range(58):
            a = rng.uniform(0.,1.)
            x = 69.+rng.uniform(-2.,2.)+4.2*a
            y = 116.-55.*a
            z = 68.-28.*a+rng.uniform(-3.,1.2)
            path = [[s*x,y,z-3.],[s*(x+1.9),y-9.,z+1.],
                    [s*(x+1.2),y-16.,z+1.6],[s*(x-1.6),y-23.,z-2.]]
            hair.lock(path,[.96,1.54,1.,.026],1,14,int(rng.choice([0,1,1,2])),5)
        for j in range(23):
            u = j/22.
            x = s*(74.+3.8*sin(3.*u))
            z = 62.-40.*u
            path = [[x,142.,z],[x*1.031,114.,z-1.7],
                    [x*1.052,97.,z-9.2],[x*1.075,75.+18.*u,z-18.*u],
                    [x*1.038,51.+37.*u,z-21.*u]]
            hair.lock(path,[1.47,3.29,2.74,1.71,.041],2,21,j%3,7)
        for j in range(8):
            x = s*(71.+.41*j)
            h = 1.7*j
            path = [[x,126.,61.-h],[x+s*2.,108.,65.-h],
                    [x-4.*s,84.,74.-h],[x+2.*s,64.,67.-h],
                    [x+1.*s,47.,56.-h],[x-6.*s,32.+7.*sin(j),56.-h]]
            hair.lock(path,[1.9,2.5,1.7,1.4,1.2,.017],2,25,j%3,6)
        # Loose temple hairs catch the side light along the polished sweep.
        for j in range(31):
            u = rng.uniform(.0,1.)
            x = s*(69.5+3.1*u)
            z = 71.-14.*u
            sway = rng.uniform(-3.,3.)
            path = [[x,135.,z-9.],[x+s*3.,109.,z+2.],
                    [x-s*4.,88.,z+5.],[x+s*(8.+sway),61.,z-3.],
                    [x+s*5.,44.,z-7.],[x-s*(6.+sway),27.+13.*sin(j),z-9.]]
            hair.lock(path,[.24,.46,.391,.28,.11,.017],0,23,j%4,5)
    from tara_style import hooks,sweep,trailing
    sweep(hair)
    hair.finish(frame)
    trailing(M,frame,hair)
    gold,sun,old,ruby,jade,pearl = M.metal[:6]
    stone = M.material('Teardrop',tint('187e78'),.164,.202)
    g = Metalwork(M)
    hooks(M,g,frame,Q,stone)
    def brow(t):
        # Jasmine rosettes shrink to gold beads over the brow arches.
        s = sin(t)
        return np.array([.090*s,.148-.034*abs(s),.018+.097*cos(t)])
    g.wire(gold,[brow(t) for t in np.linspace(-1.79,1.79,83)],.00173,8)
    for s in (-1.,1.):
        for t in np.linspace(.19,1.773,27):
            g.oval(pearl,brow(t*s),.00271,9,6)
        for t in [.24,.49,.77,1.076,1.36,1.62]:
            p = brow(t*s)
            for j in range(6):
                a = pi*j/3.
                f = p+[.00466*cos(a)*cos(t),.00466*sin(a),-s*.00466*cos(a)*sin(t)]
                g.oval(gold,f,.00336,9,6)
                g.oval(pearl,f+[s*.0014*sin(t),.0,.0016*cos(t)],.00284,9,6)
            g.oval(sun,p,.00362,10,7)
    axis = np.array([[0.,.145,.116],[0.,.166,.114],[0.,.179,.105],[0.,.198,.076],
                     [0.,.206,.033],[0.,.207,-.018],[0.,.191,-.061],[0.,.168,-.102]])
    g.wire(gold,axis,.00213,8)
    for a,b in zip(axis,axis[1:]):
        for t in np.arange(0.,1.,.16):
            g.oval(sun,(1.-t)*a+t*b,.00216,8,5)
    p = np.array([0.,.143,.115])
    g.oval(gold,p,[.0107,.0143,.0058],21,15)
    g.oval(stone,p+[.0,.0,.005],[.0063,.0104,.004],18,13)
    for a in np.arange(16)*pi/8.:
        g.oval(sun,p+[.0091*sin(a),.0129*cos(a),.0033],.00213,9,6)
    g.oval(pearl,p+[.0,-.017,.0],.0031,10,7)
    q = Q[(abs(Q[:,0])<.004)&(abs(Q[:,1]-.114)<.004)]
    g.oval(sun,[.0,.114,q[:,2].max()-.0001],[.00352,.00378,.00143],18,11)
    g.oval(ruby,[.0,.114,q[:,2].max()+.00053],[.00318,.00337,.00143],18,11)
    g.finish(frame,'Jasmine coronet')


def jasmine(M):
    """Weave a garland through the centre of the closed fingers."""
    from wares import leaf
    g = Metalwork(M)
    gold,sun = M.metal[:2]
    cream = M.material('Jasmine buds',tint('dbc59f'),.0,.681)
    white = M.material('Jasmine petals',tint('f2e8d3'),.0,.664)
    pink = M.material('Rose petals',tint('c12c3c'),.0,.617)
    red = M.material('Rosebuds',tint('981021'),.0,.624)
    silver = M.material('Cotton',tint('bf9d6f'),.0,.862)
    green = M.material('Jasmine leaves',tint('385d2e'),.0,.689)
    for s in (-1.,1.):
        def grip(y):
            return np.array([s*(.1325+.052*y+.006*ramp(y,.003,.024)),
                             y,-.0129+.362*y])
        axis = np.linspace(-.057,.045,30)
        g.wire(silver,[grip(h) for h in axis],.0091-.0011*ramp(axis,.002,.022),17)
        for j in range(3):
            path = []
            for t in np.linspace(0.,1.,103):
                a = t*12.*pi+j*2.*pi/3.
                y = -.056+.102*t
                radius = .0088-.001*ramp(y,.002,.022)
                path.append(grip(y)+radius*np.array([sin(a),-.341*cos(a),.911*cos(a)]))
            g.wire(red if j==2 else gold,path,.00156,6)
        for y in (.042,-.047):
            g.oval(gold,grip(y),[.0116,.0051,.0114],16,7)
            for a in np.arange(6)*pi/3.:
                g.oval(white,grip(y)+[.009*sin(a),.005,.009*cos(a)],.0037,8,6)
        g.oval(pink,grip(.048),[.008,.007,.008],13,8)
    # Sample by arc length to keep each flower in contact on the return.
    u = np.linspace(-1.,1.,181)
    arch = u*pi*.5
    curve = np.column_stack((.127*np.sin(arch),-.054-.238*np.cos(arch),
        -.036+.053*np.cos(arch)+.016*np.sin(3.*arch)*np.cos(arch)))
    distance = np.r_[0.,np.cumsum(np.linalg.norm(np.diff(curve,axis=0),axis=1))]
    path = np.column_stack([np.interp(np.linspace(0.,distance[-1],55),distance,v) for v in curve.T])
    tangent = np.gradient(path,axis=0)
    tangent /= np.linalg.norm(tangent,axis=1)[:,None]
    g.wire(silver,path,.0064,9)
    for j,(p,v) in enumerate(zip(path,tangent)):
        side = np.cross(v,[.0,.0,1.])
        side /= np.linalg.norm(side)
        other = np.cross(v,side)
        rose = (j%13) in (0,1,2)
        g.oval(red if rose else cream,p,.0158,13,8)
        for k in range(7):
            a = 2.*pi*k/7.+j*.812
            radial = side*sin(a)+other*cos(a)
            centre = p+.0155*radial
            g.oval(red if rose else cream,centre,.0076,10,6)
            for m in range(4):
                t = m*pi/2.+j*.45
                edge = v*sin(t)+np.cross(v,radial)*cos(t)
                mat = (pink if m!=3 else red) if rose else (white if m!=2 else cream)
                g.oval(mat,centre+.0042*radial+.0047*edge,.00435,8,5)
            if (j%13) in (3,12) and k in (0,2,5):
                leaf(g,green,centre,p+radial*.035+[.0,-.021,.0],.0081,.0046)
        if rose:
            g.oval(sun,p+other*.0229,.0032,8,6)
    mesh = next(item for item in M.j['meshes'] if item['name']=='Jasmine')
    mesh['primitives'] = []
    mesh['weights'] = [.0]
    mesh['extras'] = dict(targetNames=['Settle'])
    for material,parts in g.geometry.items():
        v,n,faces = zip(*parts)
        offsets = np.cumsum([0]+[len(x) for x in v[:-1]])
        tri = np.vstack([f+i for f,i in zip(faces,offsets)])
        position,normal = np.vstack(v),np.vstack(n)
        pr = M.primitive(position,normal,tri,material)
        # The palms roll up with the forearms. Suspend the loop from
        # the knots, so its weight still hangs below the raised grips.
        phi = ramp(-position[:,1],.044,.081)*np.radians(22.)
        def rotate_x(points):
            x,y,z = points.T
            return np.column_stack((x,np.cos(phi)*y-np.sin(phi)*z,np.sin(phi)*y+np.cos(phi)*z))
        rel = position+[.0,.046,.036]
        pr['targets'] = [dict(POSITION=M.put(rotate_x(rel)-rel),NORMAL=M.put(rotate_x(normal)-normal))]
        mesh['primitives'].append(pr)
    times = np.linspace(0.,5.2,65)
    a = pi*times/2.6
    lift = .5-.5*np.cos(a)
    swing = lift*(.889+.098*np.sin(a+.81))
    M.track(M.nameid('Jasmine'),'weights',times,swing)
    from kirita import hang
    from tara_style import nape,seat
    hang(M)
    nape(M)
    seat(M)
