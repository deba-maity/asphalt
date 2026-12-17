"""Adaptive silhouette subdivision for shoulders, chest, elbows and wrists.

Interpolate on the moving surface, not just the bind pose. A new vertex
must follow the curve in actual walking, heaving and resting poses. Keep the
coarser edge wherever a four-influence interpolation can't represent it.
"""
import sys
from pathlib import Path
if not __package__:
    sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from cast.surface import ART, Source, reader, CACHE, parts, np, unit, dot, norm_bytes
from cast.deformation import farthest
from hashlib import sha256
from fit_chapter_poses import solve_fit
from time import monotonic


def mid(a,b,na,nb):
    # Cubic point-normal edge, damped so that narrow cords above the skin
    # stay proud of the arm. Limit bulging in the underarm fold.
    delta=b-a
    bulge=.105*(dot(delta,nb)[...,None]*nb-dot(delta,na)[...,None]*na)
    bound=.00235
    return .5*(a+b)+bulge*np.minimum(1.,bound/np.maximum(.000001,np.linalg.norm(bulge,axis=-1,keepdims=True)))


def split_faces(faces,updates):
    out=[]
    for (a,b,c),(ab,bc,ca) in zip(faces,updates):
        if ab<0 and bc<0 and ca<0:
            out.append((a,b,c))
        elif ab>=0 and bc>=0 and ca>=0:
            out.extend(((a,ab,ca),(ab,b,bc),(ca,bc,c),(ab,bc,ca)))
        else:
            if ab<0 or ca>=0:
                if ca>=0 and bc<0:
                    a,b,c=c,a,b
                    ab,bc,ca=ca,ab,bc
                elif bc>=0:
                    a,b,c=b,c,a
                    ab,bc,ca=bc,ca,ab
            if bc<0:
                out.extend(((a,ab,c),(ab,b,c)))
            else:
                out.extend(((a,ab,c),(ab,bc,c),(ab,b,bc)))
    return np.array(out,dtype=np.int32)


def samples(skin,motion,seq):
    relevant=[name for name in skin.names if name.startswith(('upperarm','lowerarm','Bend_','spine_','clavicle','hand'))]
    data=motion.matrices(seq,relevant)
    orientation=data[:,:,:,:3]
    rot=np.einsum('aji,abjk->abik',orientation[:,0],orientation)
    take=farthest(rot.reshape(len(seq),-1),94)
    return seq[take]


def curved_fit(skin,motion,seq,edges):
    mesh=skin.mesh
    left,right=edges.T
    p0=mid(mesh.p[left],mesh.p[right],mesh.n[left],mesh.n[right])
    n0=unit(mesh.n[left]+mesh.n[right])
    count=len(left)
    ids,remap=np.unique(edges,return_inverse=True)
    p,n=skin.pose(motion,seq,ids)
    a,b=remap.T
    goal=mid(p[:,a],p[:,b],n[:,a],n[:,b])
    mass=np.zeros((count,len(skin.names)))
    for side in (left,right):
        np.add.at(mass,(np.arange(count)[:,None],skin.joints[side]),skin.weights[side]*.5)
    bones=np.argsort(-mass,axis=1,kind='stable')[:,:4]
    w=np.take_along_axis(mass,bones,axis=1)
    w/=w.sum(1,keepdims=True)
    unique,by=np.unique(bones,return_inverse=True)
    transforms=motion.matrices(seq,[skin.names[k] for k in unique])[:,by].astype(float)
    pf,wf=solve_fit(transforms,p0.astype(float),w,goal)
    m=np.einsum('tnkij,nk->tnij',transforms,wf)
    fitted=np.einsum('tnij,nj->tni',m[:,:,:,:3],pf)+m[:,:,:,3]
    shift=np.linalg.norm(pf-p0,axis=1)
    error=np.linalg.norm(fitted-goal,axis=2)
    good=(shift<.0035)&(error.max(0)<.00124)&(error.mean(0)<.00049)
    return pf,n0,bones,wf,good


def new_surface(skin,motion):
    t0=monotonic()
    mesh=skin.mesh
    # Plan edge cuts on the physical surface, then transfer them to every
    # texture island touching that edge with the same four joint weights.
    _,first,groups=np.unique(mesh.p.round(5),axis=0,return_index=True,return_inverse=True)
    face=mesh.tri
    splits=face[:,[[0,1],[1,2],[2,0]]]
    edges,per_face=np.unique(np.sort(splits,axis=2).reshape(-1,2),axis=0,return_inverse=True)
    welded,group_id=np.unique(np.sort(groups[edges],axis=1),axis=0,return_inverse=True)
    canonical=first[welded]
    a,b=canonical.T
    centre=.5*(mesh.p[a]+mesh.p[b])
    x,y,z=centre.T
    length=np.linalg.norm(mesh.p[a]-mesh.p[b],axis=1)
    angle=dot(mesh.n[a],mesh.n[b])
    region=(y>1.126)&(y<1.547)&(abs(x)<.694)
    candidate=np.where(region&(length>.010)&(length<.080)&((angle<.985)|(length>.032)))[0]
    real=canonical[candidate]
    seq=samples(skin,motion,np.arange(0,len(motion.samples),3))
    p,n,bones,w,good=curved_fit(skin,motion,seq,real)
    print('PN candidates',len(real),'mobile fit',good.sum(),flush=True)
    # For each parent triangle verify that every subtriangle turns in the
    # same direction throughout the motion, including at the underarm.
    look=np.full(len(welded),-1,dtype='i')
    look[candidate[good]]=np.flatnonzero(good)
    mapped=group_id[per_face].reshape(-1,3)
    flat=look[mapped]
    selected=(flat>=0).any(1)
    tris=face[selected]
    ids,corner=np.unique(tris,return_inverse=True)
    positions,normal=skin.pose(motion,seq,ids)
    unique,by=np.unique(bones,return_inverse=True)
    transforms=motion.matrices(seq,[skin.names[k] for k in unique])[:,by]
    new_matrix=np.einsum('tnkij,nk->tnij',transforms,w)
    new_xyz=np.einsum('tnij,nj->tni',new_matrix[:,:,:,:3],p)+new_matrix[:,:,:,3]
    new_normals=unit(np.einsum('tnij,nj->tni',new_matrix[:,:,:,:3],n))
    full=np.concatenate((positions,new_xyz),axis=1)
    vertex_normals=np.concatenate((normal,new_normals),axis=1)
    a,b,c=(positions[:,i] for i in corner.T)
    prior=np.cross(b-a,c-a)
    norm=unit(prior)
    twice=np.linalg.norm(prior,axis=2)
    for _ in range(10):
        flat=look[mapped[selected]]
        new_faces=split_faces(corner,np.where(flat<0,-1,flat+len(ids)))
        parents=np.repeat(np.arange(len(tris)),(flat>=0).sum(1)+1)
        a,b,c=(full[:,i] for i in new_faces.T)
        area=np.cross(b-a,c-a)
        facing=dot(area,norm[:,parents])
        relative=facing/np.maximum(twice[:,parents],1e-11)
        tilt=facing/np.maximum(np.linalg.norm(area,axis=2),1.e-11)
        local=unit(sum(vertex_normals[:,k] for k in new_faces.T))
        alignment=dot(unit(area),local)
        unhealthy=np.unique(parents[((relative<.12)|(tilt<.86)|(alignment<.48)).any(0)])
        losing=mapped[selected][unhealthy].ravel()
        losing=losing[look[losing]>=0]
        if not len(losing):break
        look[losing]=-1
    cut=look[group_id]>=0
    replace=np.full(len(edges),-1,dtype='i')
    replace[cut]=np.arange(len(mesh.p),len(mesh.p)+cut.sum())
    detail=look[group_id[cut]]
    triangles=split_faces(face,replace[per_face].reshape(-1,3))
    print('Added',cut.sum(),'vertices for',len(triangles)-len(face),'triangles in',round(monotonic()-t0,2),'s')
    if triangles.min()<0 or triangles.max()>=len(mesh.p)+cut.sum():raise ValueError('invalid subdivision')
    return dict(position=p[detail],normal=n[detail],joints=bones[detail],weights=w[detail],edges=edges[cut],
                triangles=triangles)


def round_body(b,primitive,label='rama-acting'):
    if not (CACHE/(label+'.json')).exists():return
    sys.path.insert(0,str(Path(__file__).resolve().parent))
    from scan import Motion,Skinned
    src=reader(b)
    skin=Skinned(src,'Skin')
    key=sha256(b'pn5')
    key.update((CACHE/(label+'.json')).read_bytes())
    for a in (skin.mesh.p,skin.mesh.n,skin.mesh.tri,skin.weights,skin.joints):key.update(norm_bytes(a))
    path=CACHE/('pn-'+key.hexdigest()[:18]+'.npz')
    if not path.exists():
        data=new_surface(skin,Motion(label))
        np.savez(path,**data)
    else:data=np.load(path)
    attr=primitive['attributes']
    for name,k in [('POSITION','position'),('NORMAL','normal'),('JOINTS_0','joints'),('WEIGHTS_0','weights'),
                   ('TEXCOORD_0',None),('COLOR_0',None),('TEXCOORD_1',None)]:
        if name not in attr:continue
        a=src.array(attr[name])
        midpoint=data[k] if k else a[data['edges']].mean(1)
        attr[name]=b.array(np.vstack((a,midpoint)),component=5123 if k=='joints' else 5126)
    primitive['indices']=b.array(data['triangles'].ravel(),'SCALAR',5123)
