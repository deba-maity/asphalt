"""Anchor fine eyebrow hairs on a moving face and open out the eyelash fan.

The brow guide is in local head millimetres. Each ribbon is rooted on the
actual facial triangles and follows the full set of 28 moving expressions.
Use the existing lid margin and lashes for the blink. No extra materials.
"""
from argparse import ArgumentParser

from study import (ART, WORK, Source, Surface, copy_scene, reader, save, unit, dot, np,
                   smooth, parts, head_name)
from portrait import expression_delta
from drape_scan import connected

GUIDES = {
    'rama': [
        [9,12,16,20,24,28,32,36,40,44,48,52,56,59],
        [107,108.2,109.4,110.8,111.5,111.8,112,112.4,112.2,111.9,111.6,111.4,109.8,109.3],
        [.7,2.7,3.7,4.,4.,3.73,3.39,3.6,3.32,3.1,2.65,2.21,1.64,.43]],
    'lakshmana': [
        [7,10,14,20,25,31,36,40,44,48,52,55],
        [111,111.4,112.2,112.5,112.8,112.7,112.1,111.5,110.1,108.1,106.6,104.5],
        [.5,2.6,3.6,4.,4.3,4.2,4.,3.8,3.3,2.8,1.75,.44]],
    'malini': [
        [12,16,20,24,29,32,35,39,42,45,49,52],
        [99.,100.6,101.8,103.,103.6,103.3,103.2,103.,102.9,102.5,101.1,99.7],
        [.39,1.67,1.95,1.97,2.07,2.18,2.01,1.9,1.6,1.41,.87,.23]],
    'sita': [
        [14,17,20,24,28,32,35,38,40,44,47,50],
        [97.6,98.7,99.7,100.5,100.7,101.5,101.3,101.,100.7,99.9,98.6,97.5],
        [.4,1.1,1.6,1.89,2.07,2.,1.85,1.63,1.5,1.2,.8,.23]]
}


def guides(role, seed):
    rng = np.random.default_rng(seed)
    axis, centre, radius = GUIDES[role]
    x = np.arange(0.,1.,1./(61 if role in ('sita','malini') else 91))
    u = axis[0]+(axis[-1]-axis[0]-4.36)*x+rng.uniform(-.59,.59,len(x))
    along = smooth(x,.03,.47)
    level = rng.uniform(-1.,1.,len(x))
    length = rng.uniform(.78,1.18,len(x))
    # At the inner ridge the hairs grow upwards. At the temple, let
    # their ends tip down over the single line of the painted brow.
    end = u+length*(1.61+3.88*along)
    base = np.maximum(-1., level-.7*(1.-along))
    peak = np.minimum(1.27, level+.93*(1.-along)+.17)
    if role in ('sita','malini'):
        end = .73*end+.27*u
    y0 = np.interp(u,axis,centre)+base*np.interp(u,axis,radius)
    y1 = np.interp(end,axis,centre)+peak*np.interp(end,axis,radius)
    y1 += length*(.8+.36*along)+rng.uniform(-.39,.41,len(x))
    # Take the grain of the lower edge back towards the centre.
    y1 -= along*np.maximum(level,.0)*2.16
    y1 -= smooth(x,.74,1.)*1.48
    y1 = np.minimum(y1, np.interp(end,axis,centre)+np.interp(end,axis,radius)+.93)
    y0 += .25*np.sin(u*.32+seed*.77)
    y1 += .36*np.sin(u*.29+seed*.77)
    sign = 1. if seed%2 else -1.
    start = np.c_[u*sign,y0]
    finish = np.c_[end*sign,y1]
    middle = .52*start+.48*finish
    middle[:,0] -= .29*sign*(1.-along)
    middle[:,1] += .39*length
    centres = np.stack([start,middle,finish],1)
    lateral = unit((finish-start)[:,::-1]*[-1.,1.])
    width = (.104 if role in ('sita','malini') else .155)*rng.uniform(.62,1.26,len(u))
    points = centres[:,[0,0,1,1,2]]
    points += lateral[:,None,:]*width[:,None,None]*np.array([-1.,1.,-.71,.71,.0])[None,:,None]
    lift = np.array([.063,.063,.403,.403,.723])[None,:]*length[:,None]
    colour = (.59 if role in ('sita','malini') else .78)+rng.uniform(-.36,.18,len(u))
    return points.reshape(-1,2), lift.ravel(), np.repeat(colour,5)


def project(g,shell,points):
    x,y,z = g.p.T*1000.
    use = shell & (y>75.) & (y<142.) & (abs(x)<74.) & (z>37.)
    tri = g.tri[use[g.tri].all(1)]
    frame = g.p[tri]*1.e3
    xy = np.concatenate((frame[:,:,:2],np.ones((*frame.shape[:2],1))),2)
    good = abs(np.linalg.det(xy)) > .0001
    cells = tri[good]
    coords = np.linalg.inv(xy[good])
    bary = np.einsum('nj,kji->nki',np.c_[points,np.ones(len(points))],coords)
    depth = np.einsum('nki,ki->nk',bary,frame[good,:,2])
    depth[bary.min(2)<-.00003] = -np.inf
    idx = np.argmax(depth,axis=1)
    if not np.isfinite(depth[np.arange(len(idx)),idx]).all():
        raise ValueError('Eyebrow leaves forehead projection')
    return cells[idx], bary[np.arange(len(idx)),idx]


def apply(role,src_file,output):
    src=Source(src_file)
    b=copy_scene(src)
    pr=next(parts(reader(b)))[1]
    attr=pr['attributes']
    g=Surface.read(src,pr)
    groups=connected(g)
    count=np.bincount(groups)
    shell=groups==count.argmax()
    points,lift,tint=[np.concatenate(pair) for pair in zip(guides(role,141),guides(role,326))]
    ids,bary=project(g,shell,points)
    lash = (count[groups]==5) & (abs(g.uv[:,0]+.24)<.0001)
    links = np.array([np.flatnonzero(groups==j) for j in np.unique(groups[lash])])
    strength = {'malini':1.96, 'sita':2.21, 'lakshmana':1.63,'rama':1.71}[role]
    weight = smooth(abs(g.p[links[:,0],0]),.017,.039)
    spread = strength*(.8+.26*weight)
    def attach(p,n):
        q = p.copy()
        # The fan rotates down with the lid in a blink. Retain its root
        # line and the width of the narrow ribbons, including at the tips.
        centre = p[links[:,:2]].mean(1)
        middle = p[links[:,2:4]].mean(1)
        end = p[links[:,4]]
        q[links[:,2:4]] += ((spread-1.)[:,None]*(middle-centre))[:,None,:]
        q[links[:,4]] += (spread-1.)[:,None]*(end-centre)
        normal = unit(np.einsum('ij,ijk->ik',bary,n[ids]))
        surface = np.einsum('ij,ijk->ik',bary,p[ids])
        return np.vstack([q,surface+normal*lift[:,None]*.001]),np.vstack([n,normal])

    p,n=attach(g.p,g.n)
    triangles = np.array([[0,2,1],[1,2,3],[2,4,3]])
    cells = (triangles[None]+np.arange(len(g.p),len(p),5)[:,None,None]).reshape(-1,3)
    a,c,d=p[cells].transpose(1,0,2)
    flip=dot(np.cross(c-a,d-a),n[cells].mean(1))<0.
    cells[flip]=cells[flip,::-1]
    attr['POSITION']=b.array(p)
    attr['NORMAL']=b.array(n)
    attr['TEXCOORD_0']=b.array(np.vstack([g.uv,np.c_[np.full(len(tint),-.34),tint]]))
    colour=src.array(attr['COLOR_0'])
    attr['COLOR_0']=b.array(np.vstack([colour,np.ones((len(tint),colour.shape[1]))]))
    pr['indices']=b.array(np.vstack([g.tri,cells]).ravel(),component=5123)
    names=src.doc['meshes'][0]['extras']['targetNames']
    for name,key in zip(names,pr['targets']):
        posed=g.p+expression_delta(src,key['POSITION'])
        if role in ('sita','malini') and name=='Blink':
            # A slight retraction under the closing lids keeps the
            # corneal dome behind the upper lid as the gaze shifts.
            from eyes import groups as eye_shells
            visible=g.tri[g.uv[g.tri,0].min(1)>=.0]
            left,right=eye_shells(g.p,visible)
            posed[left|right,2]-=.000175 if role=='sita' else .000135
        pos,norm=attach(posed,unit(g.n+expression_delta(src,key['NORMAL'])))
        key['POSITION']=b.array(pos-p)
        key['NORMAL']=b.array(norm-n)
    print('Hairs on brow',len(tint)//5,'lashes',len(links),'vertices',len(p))
    save(b,output)


if __name__=='__main__':
    parser=ArgumentParser()
    parser.add_argument('role',choices=GUIDES)
    parser.add_argument('--test',action='store_true')
    args=parser.parse_args()
    name=head_name(args.role)
    apply(args.role,WORK/('smooth-'+name),(WORK/('fine-'+name) if args.test else ART/name))
