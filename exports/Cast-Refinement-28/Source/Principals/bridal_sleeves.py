"""Shape Sita's bridal blouse in the raised offering pose."""

import numpy as np
from atelier import norm
from proportions import ramp, sculpt


def bridal_sleeves(m):
    top = next(pr for pr in m.j['meshes'][0]['primitives']
               if m.j['materials'][pr['material']]['name']=='Choli')
    sculpt(m,top,ease_cap)
    crown(m,top)
    outline = silhouette(m,top)
    panels(m,top,outline)
    # The old neckline baked in the shadow of a much larger collar.
    a = top['attributes']
    x,y,z = m.arr(a['POSITION']).T
    lift = ramp(y,1.465,1.518)*ramp(abs(x),.034,.066)*(1.-ramp(abs(x),.111,.159))*ramp(z,-.043,.023)
    shade = m.arr(a['COLOR_0'])
    shade[:,:3] += .53*lift[:,None]*(1.-shade[:,:3])
    m.set(a['COLOR_0'],shade)
    skin = m.j['meshes'][0]['primitives'][0]
    sculpt(m,skin,under_silk)
    lining(m,skin)


def crown(m, cloth):
    """Let the inside sleeve open a little later than the outside."""
    a = cloth['attributes']
    p,j,w = (m.arr(a[k]) for k in ('POSITION','JOINTS_0','WEIGHTS_0'))
    names = [m.j['nodes'][i]['name'] for i in m.j['skins'][0]['joints']]
    for side,sign in [('l',1),('r',-1)]:
        use = np.flatnonzero((p[:,0]*sign>.071)&(p[:,0]*sign<.291)&(p[:,1]>1.315))
        u,y = sign*p[use,0],p[use,1]
        mix = ramp(u,.071,.119)*ramp(y,1.315,1.377)*(1.-ramp(u,.247,.291))
        k = np.zeros((len(use),len(names)))
        np.add.at(k,(np.arange(len(use))[:,None],j[use]),w[use]*(1.-mix[:,None]))
        clav = ramp(u,.052,.183)
        rotate = ramp(u,.112,.282+.038*(1.-ramp(y,1.413,1.487)))
        arm = ramp(u,.166,.291)
        shape = np.column_stack([1.-clav,clav*(1.-rotate),clav*rotate*(1.-arm),clav*rotate*arm])
        indices = [names.index(b) for b in ('spine_03','clavicle_'+side,'Bend_upperarm_'+side,'upperarm_'+side)]
        k[:,indices] += mix[:,None]*shape
        order = np.argsort(-k,axis=1)[:,:4]
        val = np.take_along_axis(k,order,axis=1)
        j[use] = order
        w[use] = val/val.sum(1,keepdims=True)
    m.set(a['JOINTS_0'],j)
    m.set(a['WEIGHTS_0'],w)


def ease_cap(p):
    x,y,z = p.T
    u = abs(x)
    cover = ramp(u,.092,.152)*(1.-ramp(u,.192,.284))
    neck = ramp(y,1.363,1.412)*(1.-ramp(y,1.55,1.593))
    under = (1.-ramp(y,1.429,1.489))*neck
    top = ramp(y,1.459,1.52)*neck
    # A little fullness at the crown and a deeper seam under the arm.
    fullness = ramp(u,.108,.162)*(1.-ramp(u,.214,.297))
    drop = ramp(u,.086,.122)*(1.-ramp(u,.151,.244))
    radial = fullness*.041*neck
    height = (y-1.463)*radial + .0055*cover*top-.006*drop*under
    front = (z+.008)*radial
    return np.column_stack((np.zeros_like(x),height,front))


def silhouette(m,pr):
    """Sew through the three UV charts. Return offsets to bind space."""
    from contact import matrices,bind_shift
    a = pr['attributes']
    v = m.arr(a['POSITION']).astype(float)
    x,y,z = v.T
    u = abs(x)
    region = ramp(u,.072,.127)*(1.-ramp(u,.23,.298))*ramp(y,1.295,1.394)
    dart = ramp(u,.043,.060)*(1.-ramp(u,.081,.111))*ramp(z,.081,.106)
    region = np.maximum(region,.72*dart*ramp(y,1.385,1.42)*(1.-ramp(y,1.454,1.504)))
    tri = m.arr(pr['indices']).reshape(-1,3)
    # Adjacent UV charts disagree by about one micron. Rounding can
    # put copies on opposite sides of a bin and open holes in the silk.
    order = np.argsort(v[:,0])
    xs = v[order,0]
    alias = np.arange(len(v))
    for gap in range(1,len(v)):
        i = np.flatnonzero(xs[gap:]-xs[:-gap]<.000004)
        if not len(i):
            break
        a1,a2 = order[i],order[i+gap]
        same = np.linalg.norm(v[a1]-v[a2],axis=1)<.000004
        a1,a2 = a1[same],a2[same]
        alias[np.maximum(a1,a2)] = np.minimum(a1,a2)
    while (alias[alias]!=alias).any():
        alias = alias[alias]
    ids,inv = np.unique(alias,return_inverse=True)
    inv = inv.ravel()
    f = inv[tri]
    side = np.column_stack((f.ravel(),np.roll(f,-1,axis=1).ravel()))
    l,r = np.unique(np.vstack([side,side[:,::-1]]),axis=0).T
    count = np.bincount(l,minlength=len(ids)).clip(min=1)[:,None]
    mat = matrices(m,pr,np.arange(len(v)),4.31,'spine_03')
    p = (mat[:,:,:3]@v[:,:,None])[:,:,0]+mat[:,:,3]
    shoulder = p[ids].copy()
    under = ramp(u,.071,.114)*(1.-ramp(u,.120,.222))
    pressure = ramp(y,1.303,1.392)*(1.-ramp(y,1.428,1.489))
    shoulder[:,1] -= (.034*under*pressure)[ids]
    inside = ramp(u,.207,.287)*(1.-ramp(u,.306,.362))
    shoulder[:,0] += (.009*np.sign(x)*inside*pressure)[ids]
    # Round the diagonal seam as it leaves the bodice for the sleeve.
    curve = ramp(u,.112,.198)*(1.-ramp(u,.221,.303))
    shoulder[:,0] -= (.0065*np.sign(x)*curve*region)[ids]
    shoulder[:,2] -= (.005*curve*ramp(z,.004,.047)*region)[ids]
    def fair(q,amount,steps):
        for i in range(steps):
            acc = np.zeros_like(q)
            np.add.at(acc,l,q[r])
            q += amount[:,None]*(acc/count-q)
        return q
    soft = fair(shoulder,.47*region[ids],11)[inv]
    delta = bind_shift(mat,soft-p)
    # UV twins share one bind position and one skin record. Reuse the
    # same adjacency for panel construction even after float32 export.
    m.set(a['POSITION'],(v+delta)[alias])
    for key in ['JOINTS_0','WEIGHTS_0']:
        m.set(a[key],m.arr(a[key])[alias])
    i,j,k = soft[tri].transpose(1,0,2)
    face = np.cross(j-i,k-i)
    turn = np.zeros_like(shoulder)
    for corner in f.T:
        np.add.at(turn,corner,face)
    normal = norm(fair(norm(turn),.53*region[ids],4))[inv]
    old = m.arr(a['NORMAL'])
    dest = norm(bind_shift(mat,normal))
    dest *= np.where(np.sum(dest*old,axis=1)<0.,-1.,1.)[:,None]
    mix = .93*region[:,None]
    normal = norm(old*(1.-mix)+dest*mix)
    m.set(a['NORMAL'],normal)
    if 'TANGENT' in a:
        tangent = m.arr(a['TANGENT'])
        dot = np.sum(normal*tangent[:,:3],axis=1,keepdims=True)
        tangent[:,:3] = norm(tangent[:,:3]-dot*normal)
        m.set(a['TANGENT'],tangent)
    return borders(f,ids)


def under_silk(p):
    """Compress the biceps under the seam. Leave the elbow and cuff edge free."""
    x,y,z = p.T
    u = abs(x)
    press = .092*(1.-ramp(u,.262,.314))+.031*ramp(u,.292,.341)*(1.-ramp(u,.355,.385))
    press *= ramp(u,.201,.223)*ramp(y,1.362,1.418)
    return np.column_stack((x*0.,-press*(y-1.476),-press*(z+.012)))


def borders(tri,ids):
    edge=np.column_stack([tri.ravel(),np.roll(tri,-1,axis=1).ravel()])
    _,cnt,k=np.unique(np.sort(edge,axis=1),axis=0,return_index=True,return_counts=True)
    return ids[edge[cnt[k==1]]]


def loops(E):
    adj={}
    for i,j in E:
        adj.setdefault(i,set()).add(j)
        adj.setdefault(j,set()).add(i)
    seen=set();components=[]
    for root in adj:
        if root in seen:continue
        queue=[root];group=[]
        while queue:
            x=queue.pop()
            if x in seen: continue
            seen.add(x)
            group.append(x)
            queue.extend(adj[x])
        components.append(np.asarray(group))
    return components


def panels(m,pr,edges):
    from atelier import add
    from contact import matrices
    a = pr['attributes']
    v = m.arr(a['POSITION']).astype(float)
    norm0 = m.arr(a['NORMAL'])
    tri = m.arr(pr['indices']).reshape(-1,3)
    inserts = []
    joined = set()
    for ix in loops(edges):
        x,y,z = v[ix].T
        # Exclude the collar, hem and sleeve ends. The edge can move
        # below the old underarm mark when the elbows draw inward.
        if abs(x).max()>.18 or y.min()<1.30 or abs(x).min()<.083:
            continue
        if len(ix)>8:
            joined.add(int(np.sign(x.mean())))
        nxt = dict(edges[np.isin(edges[:,0],ix)])
        order = [int(ix[0])]
        for _ in range(len(ix)-1):
            order.append(nxt[order[-1]])
        if nxt[order[-1]]!=order[0] or len(set(order))!=len(order):
            raise ValueError('The sleeve panels need simple ordered boundaries')
        ids = np.array(order)
        n = len(ids)
        # Score all possible stitches in rest, lift and reach. Exclude
        # triangles which fold back into either panel or stretch across the arm.
        i,j,k = np.where(np.triu(np.ones((n,n),bool),1)[:,:,None]&np.triu(np.ones((n,n),bool),1)[None,:,:])
        xyz = v[ids]*1000
        def points(t):
            if t is None:return xyz,norm0[ids]
            T = matrices(m,pr,ids,t,'spine_03')
            return (T[:,:,:3]@xyz[:,:,None])[:,:,0]+T[:,:,3]*1000,norm((T[:,:,:3]@norm0[ids,:,None])[:,:,0])
        value = np.zeros(len(i))
        for t in [None,0.,4.31,7.2]:
            p,nm = points(t)
            x,y,z = p[i],p[j],p[k]
            area = np.cross(z-x,y-x)
            likeness = np.sum(norm(area)*norm(nm[i]+nm[j]+nm[k]),axis=1)
            length = ((x-y)**2+(y-z)**2+(z-x)**2).sum(1)
            aspect = length/np.linalg.norm(area,axis=1).clip(min=.001)
            value += length+aspect*18+320.*(1.-likeness)+3.e4*np.maximum(0.,.08-likeness)
        cost = np.zeros((n,n,n))
        cost[i,j,k] = value
        best = np.zeros((n,n))
        split = np.zeros((n,n),int)
        for d in range(2,n):
            for i in range(n-d):
                k = i+d
                j = np.arange(i+1,k)
                total = cost[i,j,k]+best[i,j]+best[j,k]
                pos = total.argmin()
                best[i,k] = total[pos]
                split[i,k] = j[pos]
        pending = [(0,n-1)]
        while pending:
            i,k = pending.pop()
            if k-i<2:continue
            j = split[i,k]
            inserts.append(ids[[i,k,j]])
            pending.extend(((i,j),(j,k)))
    if joined!={-1,1}:
        raise ValueError('Both sleeves need a panel joining the bodice')
    ids,rev = np.unique(np.asarray(inserts),return_inverse=True)
    for name,index in list(a.items()):
        data = m.arr(index)
        extra = data[ids].copy()
        if name=='TEXCOORD_0':
            x,y,z = v[ids].T
            extra[:,0] = .308+1.54*(y-1.475)
            extra[:,1] = -2.765+1.64*z
        data = np.vstack([data,extra])
        if name=='JOINTS_0':
            a[name] = add(m.j['accessors'],dict(bufferView=m.block(data.astype('<u2').tobytes()),
                                componentType=5123,count=len(data),type='VEC4'))
        else:
            a[name] = m.put(data)
    pr['indices'] = m.put(np.vstack([tri,len(v)+rev.reshape(-1,3)]).ravel(),True)


def lining(m,skin):
    """End the concealed upper arm inside the opaque silk, above the cuff."""
    v = m.arr(skin['attributes']['POSITION'])
    tri = m.arr(skin['indices']).reshape(-1,3)
    u = abs(v[:,0])
    covered = (u>.215)&(u<.333)&(v[:,1]>1.32)
    keep = ~covered[tri].all(1)
    # Reuse the original index block instead of appending another 2.6 MB.
    index = skin['indices']
    remaining = tri[keep].reshape(-1,1)
    m.j['accessors'][index]['count'] = len(remaining)
    m.set(index,remaining)
