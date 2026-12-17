"""Fit the arrow case rigidly, then close both ends of its moving sling."""
from argparse import ArgumentParser
from pathlib import Path
from study import (ART, WORK, np, Source, body_name, unit, dot, parts, reader,
                   copy_scene, save, smooth)
from scan import Motion, Skinned
from fit_chapter_poses import solve_fit, deform
from quiver_fit import orient


def shift_case(b, src, name, rotation, translation):
    mesh = Skinned(src,name)
    dominant = mesh.joints[np.arange(len(mesh.weights)),mesh.weights.argmax(1)]
    part = np.array([mesh.names[j].startswith('Travel') for j in dominant])
    p,n = mesh.mesh.p.copy(),mesh.mesh.n.copy()
    p[part] = p[part]@rotation.T + translation
    n[part] = n[part]@rotation.T
    attr = dict(parts(reader(b)))[name]['attributes']
    attr['POSITION'] = b.array(p)
    attr['NORMAL'] = b.array(n)


def join(src, b, rig, actor, rot, shift, upper):
    """Match the seam exactly, even as the bag rocks independently.

    Form the leather extension in the hinge's own frame. A rigid fastening
    sits inside the case. Distribute the bend over eight new cross sections.
    """
    pr = dict(parts(reader(b)))['Leather']
    attr = pr['attributes']
    strap = Skinned(src,'Leather')
    hinge = strap.names.index('TravelQuiver')
    grid = np.where(strap.mesh.uv[:,1]>=7.9)[0].reshape(-1,19)
    seam = grid[-1 if upper else 0]
    src_attr = dict(parts(src))['Leather']['attributes']
    start = {name:src.array(index)[seam] for name,index in src_attr.items()}
    before = reader(b)
    now = {k:before.array(v) for k,v in attr.items()}
    base = np.array([.161,1.006,-.169])
    rim = np.array([-.207,1.557,-.184])
    centre = (base+(.871 if upper else .054)*(rim-base))@rot.T+shift
    centre += ([-.029,-.012,.036] if upper else [.027,.008,.004])
    count = len(seam)
    layers = 8
    w = start['WEIGHTS_0'].astype(float)
    j = start['JOINTS_0'].astype(int)
    layer = np.arange(1,layers+1)/layers
    t = layer[:,None,None]
    source_p = start['POSITION'].astype(float)
    uv = start['TEXCOORD_0'].copy()
    across = (uv[:,0]-.2485)/.481
    width = unit(np.array([-.10,.993,.031] if upper else [.65,-.76,-.068]))
    outside = unit(np.array([-.94,-.22,.031] if upper else [.78,.55,.04]))
    end = centre + .031*across[:,None]*width
    # Roll the edge under the stitching on the two sides of the ribbon.
    roll = smooth(abs(across),.379,.499)
    end -= roll[:,None]*.0035*outside
    seq = np.flatnonzero(rig.areas=='road')[::14]
    parent = rig.matrices(seq,['TravelQuiver'])[:,0]
    start_world = strap.pose(rig,seq,seam,False)
    end_world = np.einsum('tij,nj->tni',parent[:,:,:3],end) + parent[:,None,:,3]
    bridge = .006 if upper else .015
    arc = (4.*t*(1.-t))*outside[None,None,:]*bridge
    targets = ((1.-t)*start_world[:,None,:,:] + t*end_world[:,None,:,:] +
               np.einsum('tij,lnj->tlni',parent[:,:,:3],arc))
    # Allocate the otherwise least significant slot to the case. The
    # first row remains the unmodified, shared strap vertices.
    order = np.argsort(-w, axis=1)
    j = np.take_along_axis(j,order,axis=1)
    w = np.take_along_axis(w,order,axis=1)
    j[:,3] = hinge
    w[:,3] = 0.
    w /= w.sum(1,keepdims=True)
    weights = w[None]*(1.-t)
    weights[:,:,3] = layer[:,None]
    joint = np.tile(j,(layers,1))
    groups, lookup = np.unique(joint,return_inverse=True)
    mat = rig.matrices(seq,[strap.names[k] for k in groups])[:,lookup]
    guess = (source_p[None]*(1.-t)+end[None]*t+arc).reshape(-1,3)
    x,mass = solve_fit(mat,guess,weights.reshape(-1,4),targets.reshape(len(seq),-1,3))
    x[-count:] = end
    mass[-count:] = [0.,0.,0.,1.]
    error = np.linalg.norm(deform(mat,x,mass)-targets.reshape(len(seq),-1,3),axis=2)
    print('top' if upper else 'bottom','mm',np.percentile(error*1000.,[50,90,99,100]).round(2))
    normal = unit(start['NORMAL'][None]*(1.-t)+t*unit(outside+2.8*across[:,None]*width)[None])
    tex = np.tile(uv[None],(layers,1,1))
    tex[:,:,1] += (.266 if upper else -.433)*layer[:,None]
    tone = np.ones((layers,count,4))
    tone[:,:,:3] = (.63+.18*np.sin(np.pi*t))*start['COLOR_0'][None,:,:3]
    more = dict(POSITION=x,NORMAL=normal.reshape(-1,3),TEXCOORD_0=tex.reshape(-1,2),
                COLOR_0=tone.reshape(-1,4),WEIGHTS_0=mass,JOINTS_0=joint)
    first = len(now['POSITION'])
    rings = np.vstack((seam,np.arange(first,first+layers*count).reshape(layers,count)))
    tri = []
    for row, following in zip(rings,rings[1:]):
        for k in range(count-1):
            a,c = row[k:k+2]
            d,e = following[k:k+2]
            tri.extend(((a,d,e),(a,e,c)))
    faces = np.asarray(tri)
    if not upper:
        faces = faces[:,::-1]
    index = np.concatenate([before.array(pr['indices']).ravel(),faces.ravel()])
    for name, values in now.items():
        attr[name]=b.array(np.vstack([values,more[name]]),component=5123 if name=='JOINTS_0' else 5126)
    pr['indices']=b.array(index, component=5123)


def fit(role, source, target, angle=12., offset=13.5):
    src=Source(source)
    b=copy_scene(src)
    motion=Motion('fig-'+role)
    rot, shift=orient(angle,offset)
    for name in ['Leather','Fletching']:
        shift_case(b,src,name,rot,shift)
    join(src,b,motion,role,rot,shift,False)
    join(src,b,motion,role,rot,shift,True)
    save(b,target)


if __name__=='__main__':
    parser=ArgumentParser()
    parser.add_argument('role')
    parser.add_argument('source',type=Path)
    parser.add_argument('--out',type=Path)
    parser.add_argument('--angle',type=float,default=12.)
    parser.add_argument('--offset',type=float,default=13.5)
    args=parser.parse_args()
    fit(args.role,args.source,args.out or ART/body_name(args.role),args.angle,args.offset)
