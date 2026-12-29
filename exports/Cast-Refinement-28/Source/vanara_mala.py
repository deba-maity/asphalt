"""Seat the strands on the moving clavicle and the silk crossing the shoulder.

Sample contact on three different poses after the garment and arm solves.
Move each seed as a unit. Preserve the chest ornaments under Hanuman's hand.
"""

import numpy as np

from deformation import pose, skin
from pavana import ease


def pieces(M,part):
    # Metalwork appends contiguous grids, each with its own vertex range.
    f = M.arr(part['indices']).reshape(-1,3)
    hi = np.maximum.accumulate(f.max(1))
    lo = np.minimum.accumulate(f.min(1)[::-1])[::-1]
    split = hi[:-1][hi[:-1]<lo[1:]]+1
    return list(zip(np.r_[0,split],np.r_[split,hi[-1]+1]))


def closest(triangles,centres):
    """Nearest triangle points, including the edges and the three corners."""
    dot = lambda a,b: np.sum(a*b,axis=1)
    mid = triangles.mean(1)
    span = np.linalg.norm(triangles-mid[:,None],axis=2).max(1)
    separation = np.linalg.norm(centres[:,None]-mid,axis=2)
    i,j = np.where(separation<span+.032)
    p = centres[i]
    a,b,c = triangles[j].transpose(1,0,2)
    n = np.cross(b-a,c-a)
    n /= np.maximum(1.e-15,np.linalg.norm(n,axis=1))[:,None]
    flat = p-dot(p-a,n)[:,None]*n
    targets = [flat]
    valid = np.ones(len(p),bool)
    for left,right in ((a,b),(b,c),(c,a)):
        edge = right-left
        valid &= dot(np.cross(edge,p-left),n)>=.0
        t = np.clip(dot(p-left,edge)/np.maximum(1.e-15,dot(edge,edge)),.0,1.)
        targets.append(left+t[:,None]*edge)
    options = np.stack(targets,axis=1)
    distance = np.linalg.norm(options-p[:,None],axis=2)
    distance[~valid,0] = np.inf
    order = np.lexsort((distance.min(1),i))
    picked = order[np.r_[True,np.diff(i[order])>0]]
    if len(picked)!=len(centres):
        raise ValueError('Missing shoulder contact on a necklet')
    return options[picked,distance[picked].argmin(1)]


def stones(M,jewels):
    for k,part in enumerate(jewels):
        p = M.arr(part['attributes']['POSITION'])
        for a,b in pieces(M,part):
            # Ten longitude lines on the seeds and eleven on the pearls.
            if b-a not in (80,88):
                continue
            centre = p[a:b].mean(0)
            radius = np.ptp(p[a:b],axis=0).max()*.5
            x,y,z = centre
            if y>1.476 and abs(x)>.069 and -.143<z<.169 and .0046<radius<.01:
                yield k,a,b,centre,radius


def contact(M,jewels,seeds,body,cloth):
    surfaces = []
    for part in [body]+cloth:
        xyz = M.arr(part['attributes']['POSITION'])
        x,y,z = xyz.T
        region = (abs(x)<.213)&(y>1.415)&(y<1.642)
        f = M.arr(part['indices']).reshape(-1,3)
        surfaces.append((part,f[region[f].all(1)]))
    radii = np.array([r for *_,r in seeds])
    distances,deltas = [],[]
    for t in (.0,1.343,2.517):
        T = pose(M,t,'spine_03')
        tris = np.vstack([skin(M,part,T)[tri] for part,tri in surfaces])
        transformed = [skin(M,part,T) for part in jewels]
        centres = np.array([transformed[k][a:b].mean(0) for k,a,b,_,_ in seeds])
        shift = closest(tris,centres)-centres
        depth = np.linalg.norm(shift,axis=1)
        distances.append(depth-radii)
        # Clavicle turns are small relative to the sternum. Invert them
        # using the blend at the centre of each seed for a rigid adjustment.
        moving = []
        for part in jewels:
            at = part['attributes']
            j,w = [M.arr(at[key]) for key in ('JOINTS_0','WEIGHTS_0')]
            moving.append((T[j,:,:3]*w[:,:,None,None]).sum(1))
        basis = np.array([moving[k][a:b].mean(0) for k,a,b,_,_ in seeds])
        direction = shift/np.maximum(depth,1.e-7)[:,None]
        deltas.append(np.linalg.solve(basis,direction[:,:,None])[:,:,0])
    # Use the tightest fit, allowing for compression in the skin or cloth.
    margin = .62*np.min(distances,axis=0)+.38*np.mean(distances,axis=0)-.00031
    direction = np.mean(deltas,axis=0)
    return direction*np.clip(margin,-.002,.0095)[:,None]


def place(M):
    parts = M.j['meshes'][0]['primitives']
    body = parts[0]
    jewels,cloth = [],[]
    for part in parts:
        group = part.get('extras',{}).get('garment')
        if group in ('Rudraksha','Palace collar'):
            jewels.append(part)
        elif group=='Angavastra':
            cloth.append(part)
    seeds = list(stones(M,jewels))
    if len(seeds)<32:
        raise ValueError('Incomplete shoulder turn on the necklet')
    xyz = np.array([c for _,_,_,c,_ in seeds])
    move = contact(M,jewels,seeds,body,cloth)
    move *= ease(xyz[:,1],1.477,1.532)[:,None]
    # Blend adjacent displacements on the same strand to avoid a kink
    # where the necklace passes over a ridge in the gold embroidery.
    r = np.array([r for *_,r in seeds])
    d = np.linalg.norm(xyz[:,None]-xyz,axis=2)
    weights = np.exp(-.84*(d/(2.13*r))**2)*(abs(r[:,None]-r)<.0003)
    move = .69*move+.31*(weights@move)/weights.sum(1)[:,None]
    for part in jewels:
        at = part['attributes']['POSITION']
        p = M.arr(at)
        for a,b in pieces(M,part):
            points = p[a:b] if b-a>200 else p[a:b].mean(0,keepdims=True)
            if points[:,1].max()<1.437:
                continue
            dist = np.linalg.norm(points[:,None]-xyz,axis=2)
            strength = ease(dist.min(1),.037,.013)
            gain = 1./(.005**4+dist**4)
            p[a:b] += (gain@move)*(strength/gain.sum(1))[:,None]
        M.set(at,p)
    shade(M,body,xyz+move,r)


def shade(M,body,xyz,r):
    """Small contact shadow under each seed, following the fitted shoulders."""
    at = body['attributes']
    p = M.arr(at['POSITION'])
    # Relax the narrow crease between the pectorals and the upper abdomen
    # immediately beside the pendant. On the turned torso the reflected
    # highlight otherwise runs from the pendant to the waist.
    from atelier import norm
    x,y,z = p.T
    mask = ease(abs(abs(x)-.043),.034,.012)*ease(abs(y-1.303),.079,.041)
    mask *= ease(z,.094,.142)
    normals = M.arr(at['NORMAL'])
    inward = -np.sign(x)*normals[:,0]
    strength = mask*ease(inward,.062,.412)
    normals[:,0] *= 1.-.587*strength
    M.set(at['NORMAL'],norm(normals))
    ids = np.flatnonzero((p[:,1]>1.451)&(abs(p[:,0])<.185)&(p[:,1]<1.645))
    gap = np.min(np.linalg.norm(p[ids,None]-xyz,axis=2)-r,axis=1)
    colour = M.arr(at['COLOR_0'])
    colour[ids,:3] *= (1.-.35*ease(gap,.014,.0))[:,None]
    M.set(at['COLOR_0'],colour)
    stage = body.get('extras',{}).get('stage',{})
    if 'COLOR_0' in stage:
        chart = M.arr(stage['COLOR_0'])
        chart[ids,2:] = np.clip(colour[ids][:,[2,0]],.0,1.)
        M.set(stage['COLOR_0'],chart)
