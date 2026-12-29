"""Sew the neckline to a shared seam under its six-row gold binding."""
import numpy as np
from atelier import norm
if __package__:
    from .proportions import ramp, sculpt
else:
    from proportions import ramp, sculpt


def close_darts(m, pr):
    """Split the long side of each T-junction before the sleeve is subdivided."""
    a = pr['attributes']
    p = m.arr(a['POSITION'])
    f = m.arr(pr['indices']).reshape(-1,3)
    _,weld = np.unique(np.rint(p*1.e5),axis=0,return_inverse=True)
    weld = weld.ravel()
    edge = np.stack([f,np.roll(f,-1,1)],axis=2).reshape(-1,2)
    pair = weld[edge]
    _,which,count = np.unique(np.sort(pair,axis=1),axis=0,return_index=True,return_counts=True)
    boundary = which[count==1]
    # At the sleeve cap the same two panels use slightly different
    # positions even on corresponding vertices. Preserve separate UVs.
    unique,ids = np.unique(pair[boundary],return_index=True)
    edge_ids = edge[boundary].ravel()[ids]
    q = p[edge_ids]
    limit = (abs(q[:,0])>.074)&(abs(q[:,0])<.101)&(q[:,1]>1.542)
    dist = np.linalg.norm(q[:,None]-q[None,:],axis=2)
    i,j = np.where(np.triu((dist<.00055)&limit[:,None]&limit[None,:],1))
    if len(i):
        for key in ('POSITION','JOINTS_0','WEIGHTS_0'):
            data = m.arr(a[key])
            for v,src in zip(unique[j],edge_ids[i]):
                data[weld==v] = data[src]
            m.set(a[key],data)
    links = {(i,j):k for k in boundary for i,j in [pair[k]]}
    after = {}
    for i,j in links:
        after.setdefault(i,set()).add(j)
    fresh = []
    touched = set()
    for (i,j),k in links.items():
        row = k//3
        a,b,c = np.roll(f[row],-int(k%3))
        if row in touched or abs(p[a,0])>.16 or p[a,1]<1.39:
            continue
        for h in after.get(j,()):
            if (h,i) not in links:
                continue
            mid = edge[links[h,i],0]
            axis = p[b]-p[a]
            t = (p[mid]-p[a])@axis/max(1.e-10,axis@axis)
            if .14<t<.86 and np.linalg.norm(p[mid]-p[a]-t*axis)<.008:
                f[row] = [a,mid,c]
                fresh.append([mid,b,c])
                touched.add(row)
                break
    if fresh:
        pr['indices'] = m.put(np.vstack([f,fresh]).ravel(),True)


def contour(m, pr, court=False):
    a = pr['attributes']
    p = m.arr(a['POSITION'])
    tex = m.arr(a['TEXCOORD_0'])
    ring = (abs(p[:,0])<.1)&(p[:,1]>(1.45 if court else 1.53))
    def path(t):
        idx = np.flatnonzero(ring&(np.abs(tex[:,1]-t)<.002))
        ids = np.argsort(tex[idx,0])
        q = p[idx[ids[:-1]]].astype(float)
        if len(q)!=80:
            raise ValueError('Unexpected gold collar chart')
        return q
    inner,outer = path(.111),path(.806)
    seam = inner*.54+outer*.46
    # Roll the binding around the cut edge instead of standing the whole
    # strip up above the cloth. Use the same height for the two cut loops.
    def heading(q):
        return np.arctan2(q[:,0],q[:,2]-.012)
    angle = heading(seam)
    def sample(points, row=seam):
        return np.stack([np.interp(heading(points),angle,v,period=2*np.pi) for v in row.T],1)
    return sample


def cloth_edge(m, pr, seam):
    a = pr['attributes']
    p = m.arr(a['POSITION'])
    f = m.arr(pr['indices']).reshape(-1,3)
    # Detect the original cut perimeter, ignoring split texture charts.
    near = (abs(p[:,0])<.13)&(p[:,1]>1.51)&(p[:,1]<1.595)
    tri = f[near[f].any(1)]
    edges = np.stack([tri,np.roll(tri,-1,1)],axis=2).reshape(-1,2)
    local,inv = np.unique(edges,return_inverse=True)
    coords,group = np.unique(np.rint(p[local]*1.e5),axis=0,return_inverse=True)
    group = group.ravel()
    pairs = group[inv.reshape(-1,2)]
    keys,count = np.unique(np.sort(pairs,axis=1),axis=0,return_counts=True)
    ends = np.unique(keys[count==1])
    xyz = coords[ends]/1.e5
    dist = np.linalg.norm(xyz-seam(xyz),axis=1)
    return local[np.isin(group,ends[dist<.011])]


def seam_motion(m, pr, seam):
    """Let the neck turn inside a neckline anchored on the chest and collarbones."""
    a = pr['attributes']
    p,j,w = (m.arr(a[k]) for k in ('POSITION','JOINTS_0','WEIGHTS_0'))
    x,y,z = p.T
    ix = np.flatnonzero((abs(x)<.213)&(y>1.392)&(y<1.62))
    if not len(ix):
        return
    names = [m.j['nodes'][i]['name'] for i in m.j['skins'][0]['joints']]
    u = p[ix]
    q = np.zeros((len(ix),len(names)))
    np.add.at(q,(np.arange(len(ix))[:,None],j[ix]),w[ix])
    for side,sign in [('l',1),('r',-1)]:
        helper = names.index('Bend_upperarm_'+side)
        clav = names.index('clavicle_'+side)
        moved = q[:,helper]*(1.-ramp(sign*u[:,0],.102,.192))
        q[:,helper] -= moved
        q[:,clav] += moved
    d = np.linalg.norm(u-seam(u),axis=1)
    blend = 1.-ramp(d,.011,.043)
    side = np.clip(u[:,0]/.077,-1.,1.)
    collar = .045+.37*side**2
    left = ramp(side,-.66,.66)
    q *= 1.-blend[:,None]
    q[:,names.index('spine_03')] += (1.-collar)*blend
    q[:,names.index('clavicle_l')] += collar*left*blend
    q[:,names.index('clavicle_r')] += collar*(1.-left)*blend
    keep = np.argsort(-q,axis=1)[:,:4]
    val = np.take_along_axis(q,keep,axis=1)
    j[ix],w[ix] = keep,val/val.sum(1,keepdims=True)
    m.set(a['JOINTS_0'],j)
    m.set(a['WEIGHTS_0'],w)


def shoulder(points, pallu=False):
    # Fill the hollow at the sleeve head. Keep the shoulder end of the
    # cloth lower than the neck and retain the width of the upper arm.
    x,y,z = points.T
    u = abs(x)
    fall = ramp(y,1.395,1.532)*(1.-ramp(y,1.58,1.63))
    front = 1.-ramp(abs(z+.010),.018,.086)
    outer = ramp(u,.081,.132)*(1.-ramp(u,.174,.239))
    inner = ramp(u,.042,.079)*(1.-ramp(u,.081,.113))
    height = .0145*outer-.0065*inner
    if pallu:
        # Pressure flattens the high folds where they cross the shoulder.
        height -= (.0075+.008*ramp(y,1.551,1.579))*ramp(u,.069,.104)
    return np.column_stack([x*0,height*front*fall,z*0])


def neckline(m, court=False):
    parts = {m.j['materials'][pr['material']]['name']:pr for pr in m.j['meshes'][0]['primitives']}
    trim = parts['WovenBorder']
    seam = contour(m,trim,court)
    for name in ('Skin','Choli'):
        pr = parts[name]
        a = pr['attributes']
        p = m.arr(a['POSITION'])
        edge = cloth_edge(m,pr,seam)
        target = seam(p[edge])
        axis = norm(np.column_stack([target[:,0]*.30,target[:,0]*0+.092,target[:,2]-.012]))
        p[edge] = target-axis*.0012
        m.set(a['POSITION'],p)
    for name in ('Skin','Choli','WovenBorder','Drape','ShoulderPearls','Jewelwork'):
        if name in parts:
            seam_motion(m,parts[name],seam)
            sculpt(m,parts[name],lambda p: shoulder(p,name=='Drape'))


def sleeves(m, court=False):
    """Fit the silk and embroidery to each arm, preserving the rolled hem."""
    from sections import section
    if __package__:
        from .radius import elbow_weights
    else:
        from radius import elbow_weights
    sk = m.j['skins'][0]
    origin = np.linalg.inv(m.arr(sk['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1))
    parts = {m.j['materials'][pr['material']]['name']:pr for pr in m.j['meshes'][0]['primitives']}
    profiles = {}
    center = np.array([1.461,-.013]) if court else np.array([1.474,-.013])
    for k,d in [('l',1),('r',-1)]:
        idx = sk['joints'].index(m.nameid('upperarm_'+k))
        arm = origin[idx,:3,3]
        offset = center-arm[1:]
        levels = np.linspace(.282 if court else .302,.390,26 if court else 18)-d*arm[0]
        ring = section(m,'upperarm_'+k,levels,offset,.046,0.)
        profiles[d] = ring,arm
    for name in ('Choli','WovenBorder','Jewellery'):
        pr = parts[name]
        a = pr['attributes']
        p = m.arr(a['POSITION'])
        use = (abs(p[:,0])>(.255 if court else .301))&(abs(p[:,0])<.397)&(p[:,1]>1.31)
        for d,(ring,origin) in profiles.items():
            ix = np.flatnonzero(use&(d*p[:,0]>0))
            x,y,z = p[ix].T
            along = d*(x-origin[0])
            height = d*x
            taper = ramp(height,.302,.334)
            yz = p[ix,1:]-center
            angle = np.arctan2(yz[:,1],yz[:,0])
            fit = np.array([ring(t,h)[1:] for t,h in zip(angle,along)])+origin[1:]
            # Use the same offset for all three layers, so the inlaid stones
            # remain above the band and the turned hem still touches the skin.
            cloth = np.hypot(.0469*np.cos(angle),.0457*np.sin(angle))
            cloth -= .0014*ramp(height,.323,.376)
            cloth += .0011*np.sin(angle)-.0005*np.cos(angle)
            if court:
                # The lower-neck court bodice has a flatter, lower sleeve.
                taper = ramp(height,.256,.312)
                cloth = np.hypot(.0414*np.cos(angle),.0445*np.sin(angle))
                cloth += .0013*(1.-ramp(height,.311,.364))
                cloth += .0011*np.sin(angle)*(1.-ramp(height,.319,.358))
                cloth -= .00048*np.cos(angle)
            direction = norm(yz)
            old = direction*cloth[:,None]+center
            ease = .0031-.00045*ramp(height,.325,.375)
            if court:
                ease = .0028-.0005*ramp(height,.325,.375)
            p[ix,1:] += taper[:,None]*(fit+ease[:,None]*direction-old)
        m.set(a['POSITION'],p)
        elbow_weights(m,pr,use)
        if name=='Choli':
            # Some original UV duplicates coincide after subdivision. Drop
            # zero-area faces while keeping normals and chart edges split.
            tri = m.arr(pr['indices']).reshape(-1,3)
            u,v,w = p[tri].transpose(1,0,2)
            keep = np.linalg.norm(np.cross(v-u,w-u),axis=1)>1.e-11
            if not np.all(keep):
                pr['indices'] = m.put(tri[keep].ravel(),True)
