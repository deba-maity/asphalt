"""Ease creases across the performed shoulder, biceps and elbow contours.

Fit the position of the outer surface to its intended normals in a diverse
set of performed poses. Keep the arm bands, cloth and wrist landmarks
stationary. Only accept changes which preserve the orientation and shape
of every neighbouring triangle in the training set.
"""
from study import (ART, WORK, np, unit, dot, Source, smooth, copy_scene, parts,
                   reader, save, body_name, shape_quality)
from scan import Motion, Skinned
from deformation import farthest
from fit_chapter_poses import solve_fit, deform
from argparse import ArgumentParser
from pathlib import Path
from time import monotonic


def sample(motion, count):
    names = ['spine_03','clavicle_l','clavicle_r','upperarm_l','upperarm_r',
             'lowerarm_l','lowerarm_r','Bend_upperarm_l','Bend_upperarm_r']
    select = np.arange(0,len(motion.samples),4)
    m = motion.matrices(select,names)
    rot = np.einsum('tji,tnjk->tnik',m[:,0,:,:3],m[:,:,:,:3])
    subset = select[farthest(rot.reshape(len(m),-1),count)]
    # Include all rest clips. Widely separated rotations can hide a
    # highly visible and persistent angular notch in the standing pose.
    key = {}
    for i, row in enumerate(motion.samples):
        key.setdefault(row[1],i)
    return np.unique(np.r_[subset, np.array(list(key.values()),int)])


def quality(p, n, t):
    a,b,c = (p[:, i] for i in t.T)
    u,v = (b-a)*1000.,(c-a)*1000.
    direction = unit(sum(n[:,i] for i in t.T))
    return dot(np.cross(u,v),direction)*np.sqrt(3.) / np.maximum(.001,dot(u,u)+dot(v,v)-dot(u,v))


def lift(mat,p,n,w):
    m = np.einsum('tnkij,nk->tnij',mat,w)
    return (np.einsum('tnij,nj->tni',m[:,:,:,:3],p)+m[:,:,:,3],
            unit(np.einsum('tnij,nj->tni',m[:,:,:,:3],n)))


def contour(body,motion,width,passes):
    mesh = body.mesh
    _, first, weld = np.unique(mesh.p.round(5),axis=0,return_index=True,return_inverse=True)
    x,y,z = mesh.p[first].T
    u = abs(x)
    free = smooth(u,.171,.235)*smooth(y,1.251,1.34)*(1.-smooth(u,.61,.651))
    band = abs(u+.16*(y-1.445)-.359)
    free *= smooth(band,.026,.052)
    # Keep the lower deltoid free of the band itself while giving the
    # outer edge above the bracelet enough room to curve out and roll in.
    tri = weld[mesh.tri]
    faces = tri[(free[tri]>.00001).any(1)]
    used, local = np.unique(faces,return_inverse=True)
    t = local.reshape(-1,3)
    ids = first[used]
    weight = free[used]
    affected = weight > .0
    edges = np.unique(np.sort(t[:,[[0,1],[1,2],[2,0]]].reshape(-1,2),axis=1),axis=0)
    i,j = edges.T
    seq = sample(motion,width)
    groups,index = np.unique(body.joints[ids],return_inverse=True)
    matrices = motion.matrices(seq,[body.names[k] for k in groups])
    rest = np.broadcast_to(np.eye(4)[:3],(3,len(groups),3,4))
    mat = np.concatenate((matrices,rest))[:,index].astype(float)
    pos,nor = mesh.p[ids].astype(float),mesh.n[ids].astype(float)
    w = body.weights[ids].astype(float)
    start, norm = lift(mat,pos,nor,w)
    fit = start.copy()
    local_normal = unit(norm[:,i]+norm[:,j])
    length = np.linalg.norm(start[:,j]-start[:,i],axis=2)
    score = smooth(dot(norm[:,i],norm[:,j]),.37,.89)/np.maximum(.008,length)
    clip = np.minimum(.008, .54*length)
    for step in range(passes):
        # For a circular arc the chord is perpendicular to the sum of
        # the end normals. Balance all incident chords simultaneously.
        gap = dot(fit[:,j]-fit[:,i],local_normal)
        flow = score*np.clip(gap,-clip,clip)
        correction = np.empty_like(fit[:,:,0])
        for row in range(len(fit)):
            def add(a,v):
                return np.bincount(a,v,minlength=len(ids))
            mass = add(i,score[row])+add(j,score[row])
            correction[row] = (add(i,flow[row])-add(j,flow[row]))/np.maximum(mass,.001)
        shift = fit-start + norm*(correction*weight[None]*.79)[:,:,None]
        length_mm = np.linalg.norm(shift,axis=2)*1000.
        fit = start + shift*np.minimum(1.,6.4/np.maximum(length_mm,.0001))[:,:,None]
    # One set of four weights per vertex remains compatible with all of
    # the samples, including pivots and the rapid exit from a line.
    p1,w1 = solve_fit(mat,pos,w,fit)
    dp,dw = p1-pos,w1-w
    move = affected.astype(float)
    reference = quality(start,norm,t)
    limit = np.minimum(.098,.67*reference)
    for step in range(16):
        q = pos + move[:,None]*dp
        mass = w + move[:,None]*dw
        target, normal = lift(mat,q,nor,mass)
        valid = quality(target,normal,t)
        failed = (valid < limit).any(0)
        if not failed.any():
            break
        # Revert the smallest possible neighbourhood where a tight
        # opposing bend invalidated a correction in another pose.
        problem = np.unique(t[failed])
        move[problem] *= .62
        if step >= 12:
            move[problem] = 0.
    print(len(seq),'poses, adjusted',int((move>.0).sum()),'points, minimum',round(valid.min(),5),
          'worst shift mm',round(np.linalg.norm(target-start,axis=2).max()*1000.,3),flush=True)
    print('chord error p50 p90 p98 mm',flush=True)
    for pose in (start,target):
        deviation = abs(dot(pose[:,j]-pose[:,i],local_normal))*1000.
        print(np.percentile(deviation[:,affected[i]&affected[j]],[50,90,98]).round(3),flush=True)
    renumber = np.full(len(first),-1)
    renumber[used] = np.arange(len(used))
    selected = np.isin(weld,used[affected])
    k = renumber[weld[selected]]
    return selected, q[k], mass[k], body.joints[ids[k]]


def rebuild(src,motion,target,width,passes):
    begin = monotonic()
    body = Skinned(src,'Skin')
    mask,p,w,j = contour(body,motion,width,passes)
    b = copy_scene(src)
    attr = dict(parts(reader(b)))['Skin']['attributes']
    for field,values in [('POSITION',p),('WEIGHTS_0',w),('JOINTS_0',j)]:
        original = src.array(attr[field])
        original[mask] = values
        attr[field] = b.array(original, component=5123 if field=='JOINTS_0' else 5126)
    save(b,target)
    print('done',round(monotonic()-begin,2),'seconds')


if __name__ == '__main__':
    parser = ArgumentParser()
    parser.add_argument('motion')
    parser.add_argument('target',type=Path)
    parser.add_argument('--source',type=Path)
    parser.add_argument('--width',type=int,default=102)
    parser.add_argument('--passes',type=int,default=6)
    args = parser.parse_args()
    motion = Motion(args.motion)
    rebuild(Source(args.source or ART/body_name(motion.name)),motion,args.target,args.width,args.passes)
