"""Fit the bridal pearls to the shoulders and the folded sari."""
import numpy as np
from proportions import ramp, sculpt


def bridal_pearls(m):
    parts = {m.j['materials'][p['material']]['name']:p for p in m.j['meshes'][0]['primitives']}
    sculpt(m,parts['Drape'],pleats)
    reseat(m,parts['ShoulderPearls'])
    pearl_shadow(m,parts)


def pieces(m,pr):
    f=m.arr(pr['indices']).reshape(-1,3)
    n=len(m.arr(pr['attributes']['POSITION']))
    l,r=f.ravel(),np.roll(f,1,axis=1).ravel()
    a=np.arange(n)
    for _ in range(30):
        b=a.copy()
        np.minimum.at(a,l,b[r]);np.minimum.at(a,r,b[l]);a=a[a]
        if (a==b).all():break
    keys,inv,size=np.unique(a,return_inverse=True,return_counts=True)
    return keys,inv,size


def paths(side,layer):
    # Each side of the necklace rests on a different number of layers.
    # Coordinates in millimetres relative to the upper chest, outer to inner.
    if side<0:
        p = np.array([
            [72,1532,-53],[86,1555,-39],[90,1557,-14],
            [91,1554,12],[92,1545,38],[93,1535,64],
            [92,1522,89],[90,1509,114],[87,1488,132],
            [84,1464,139],[80,1442,139],[74,1417,138],
            [63,1396,137],[49,1384,145],[29,1376,154],
            [12,1373,155],[3.75,1372,155.]
        ])
    else:
        p = np.array([
            [84,1539,-52],[92,1553,-38],[98,1558,-15],
            [101,1553,13],[103,1551,38],[103,1547,65],
            [102,1539,91],[101,1527,114],[98,1506,135],
            [96,1482,149],[94,1455,153],[90,1433,153],
            [81,1412,150],[66,1394,148],[46,1381,152],
            [25,1374,155],[12,1373,155],[3.75,1372,155.]
        ])
    x,y,z = p.T
    p[:,0] += layer*7.9*ramp(x,10,71)
    p[:,1] -= layer*(8.3*(1.-ramp(y,1382,1435))+(4.3 if side<0 else 3.8)*ramp(y,1520,1555))
    p[:,2] -= layer*(1.35 if side<0 else -1.2)*ramp(y,1382,1448)*(1.-ramp(y,1500,1546))
    drape = ramp(y,1428,1500)*(1.-ramp(y,1518,1549))
    p[:,2] -= layer*drape*7.4
    p[:,0] *= side
    for _ in range(3):
        p = np.vstack([p[0],np.stack((p[:-1]*.75+p[1:]*.25,p[:-1]*.25+p[1:]*.75),axis=1).reshape(-1,3),p[-1]])
    return p*.001


def arc(p):
    d = np.r_[0.,np.linalg.norm(np.diff(p,axis=0),axis=1).cumsum()]
    return d/d[-1]


def sample(v,marks,path):
    return np.column_stack([np.interp(v,marks,c) for c in path.T])


def pleats(p):
    x,y,z=p.T
    shoulder = ramp(x,.053,.109)*ramp(y,1.431,1.546)*(1.-ramp(abs(z),.064,.116))
    collapse = np.maximum(y-1.548,0.)
    return np.column_stack((x*0.,-shoulder*(.003+collapse*.69),-.004*shoulder*ramp(z,.011,.078)))


def reseat(m,pr):
    from contact import matrices,bind_shift
    a = pr['attributes']
    v = m.arr(a['POSITION'])
    T = matrices(m,pr,np.arange(len(v)),4.31,'spine_03')
    p = (T[:,:,:3]@v[:,:,None])[:,:,0]+T[:,:,3]
    keys,inv,size = pieces(m,pr)
    ctr = np.stack([np.bincount(inv,weights=d,minlength=len(keys)) for d in p.T],1)/size[:,None]
    # Six cords, two clasps and individual pearls and spacers.
    lines = np.flatnonzero(size>300)
    clasps = np.flatnonzero(size==264)
    if len(lines)!=6 or len(clasps)!=2:
        raise ValueError("Unexpected pearl strand topology")
    move = np.zeros_like(p)
    offsets = np.zeros_like(ctr)
    start = 0
    for i,line in enumerate(lines):
        side = -1 if i<3 else 1
        layer = 1-i%3 if i<3 else i%3-1
        where = np.flatnonzero(inv==line)
        old = p[where].reshape(-1,6,3).mean(1)
        new = paths(side,layer)
        q = arc(old)
        dst = arc(new)
        move[where] = np.repeat(sample(q,dst,new)-old,6,axis=0)
        end = line+1
        while end<len(keys) and size[end]==35:
            end+=1
        beads = np.r_[start:line,line+1:end]
        def map_to_curve(t):
            seg = np.diff(old,axis=0)
            local = t[:,None]-old[:-1]
            u = np.clip((local*seg).sum(2)/np.sum(seg*seg,axis=1),0.,1.)
            closest = np.linalg.norm(local-seg*u[:,:,None],axis=2).argmin(1)
            mark = q[closest]+np.diff(q)[closest]*u[np.arange(len(t)),closest]
            return sample(mark,dst,new)
        offsets[beads] = map_to_curve(ctr[beads])-ctr[beads]
        start = end
        if layer==0:
            # Keep the gold bezel, pearl halo and central ruby together.
            clasp = clasps[i//3]
            first = np.flatnonzero(size[clasp:]==88)
            after = clasp+first[0] if len(first) else len(keys)
            target = map_to_curve(ctr[clasp:clasp+1])[0]
            offsets[clasp:after] = target-ctr[clasp]+[0.,.003,.003]
        if i==2:
            start = clasps[0]+np.flatnonzero(size[clasps[0]:]==88)[0]
    shift = bind_shift(T,move+offsets[inv])
    m.set(a['POSITION'],v+shift)


def pearl_shadow(m,parts):
    """Stitches carry the shadow, including across the fold of the pallu."""
    from contact import matrices
    def at_lift(pr):
        v = m.arr(pr['attributes']['POSITION'])
        T = matrices(m,pr,np.arange(len(v)),4.31,'spine_03')
        return (T[:,:,:3]@v[:,:,None])[:,:,0]+T[:,:,3]
    pins = np.vstack([paths(sign,layer) for sign in (-1,1) for layer in (-1,0,1)])
    for name in ['Choli','Drape']:
        pr = parts[name]
        p = at_lift(pr)
        x,y,z = p.T
        use = np.flatnonzero((np.abs(x)<.166)&(y>1.292)&(z>-.069))
        index = pr['attributes']['COLOR_0']
        c = m.arr(index)
        for start in range(0,len(use),192):
            rows = use[start:start+192]
            sub = p[rows]
            d2 = np.sum((sub[:,None,:]-pins)**2,axis=2).min(1)
            ao = .36*np.exp(-d2/.00017)+.19*np.exp(-d2/.00059)
            c[rows,3] = np.minimum(c[rows,3],1.-ao)
        m.set(index,c)
