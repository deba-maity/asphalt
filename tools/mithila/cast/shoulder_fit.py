"""Fit the deltoid and the upper-arm attachment under all recorded poses.

In a good patch, each edge lies near the plane halfway between its two
endpoint normals. The normal constraints are linear in bind-space positions
after applying the weighted joint poses. Solve for one surface that works
across the sampled movements. Preserve the texture islands, skeleton, hand
poses, wardrobe and vertex count.
"""
from pathlib import Path
from argparse import ArgumentParser
import json
import sys

if not __package__:
    sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from cast.surface import Source, Surface, CACHE, parts, copy_scene, unit, smooth, np, dot
from cast.musculature import weighted_field
from scipy.sparse import coo_matrix, csr_matrix
from scipy.sparse.linalg import spsolve


def region(pos):
    x,y,z=pos.T
    return (smooth(abs(x),.145,.189)*(1.-smooth(abs(x),.312,.394))
            *smooth(y,1.274,1.382)*(1.-smooth(y,1.508,1.587)))


def triangles(points,ids):
    a,b,c=points[ids].transpose(1,0,2)
    return np.cross(b-a,c-a)


def project(axes,p):
    return np.einsum('nij,nj->ni',axes,p)


def offsets(p,n,edges,samples,gain):
    a,b=edges.T
    w=region(p)
    matrix=np.zeros((len(edges),6,6))
    rhs=np.zeros((len(edges),6))
    for i,(m,t) in enumerate(samples):
        if i%4==1:continue # Hold out every fourth pose for evaluation.
        v=project(m,p)+t
        normal=unit(project(m,n))
        direction=unit(normal[a]+normal[b])
        edge=v[b]-v[a]
        radius=np.linalg.norm(edge,axis=1)
        agreement=smooth(dot(normal[a],normal[b]),.24,.84)
        scale=agreement/(radius**2+.007**2)
        error=dot(edge,direction)
        # A sharp fold should not smooth the opposite wall of the armpit.
        scale*=1.-.84*smooth(np.abs(error)/np.maximum(.000001,radius),.57,.964)
        jac=np.einsum('ni,nij->nj',direction,np.concatenate((-m[a],m[b]),axis=2))
        matrix+=np.einsum('ni,nj,n->nij',jac,jac,scale)
        rhs-=jac*(scale*error)[:,None]
    # Tether each edge to the cut of the original garment and each
    # physical vertex to a small neighbourhood of its rest position.
    active=sum(i%4!=1 for i in range(len(samples)))
    pair=np.hstack((np.eye(3),-np.eye(3)))
    matrix+=active*.061*pair.T.dot(pair)[None]/(.001**2+.012**2)
    ids=(3*edges[:,:,None]+np.arange(3)).reshape(-1,6)
    rows=np.broadcast_to(ids[:,:,None],matrix.shape)
    cols=np.broadcast_to(ids[:,None,:],matrix.shape)
    count=3*len(p)
    M=coo_matrix((matrix.ravel(),(rows.ravel(),cols.ravel())),(count,count)).tocsc()
    M.setdiag(M.diagonal()+np.repeat(active*.076/((.024*w)**2+.000003**2),3))
    y=np.bincount(ids.ravel(),weights=rhs.ravel(),minlength=count)
    move=spsolve(M,y).reshape(-1,3)
    dist=np.linalg.norm(move,axis=1)
    move=move*((.0085*np.tanh(dist/.0085))/np.maximum(.00000001,dist))[:,None]
    return gain*move*w[:,None]


def guard(p,n,face,samples,move):
    records=[]
    for m,t in [(np.broadcast_to(np.eye(3),(len(p),3,3)),0.)]+samples:
        pos=project(m,p)+t
        base=triangles(pos,face)
        norm=unit(unit(project(m,n))[face].sum(axis=1))
        initial=dot(norm,base)
        records.append((pos,m,base,norm,initial))
    for _ in range(24):
        failed=np.zeros(len(face),bool)
        for pos,m,base,norm,initial in records:
            proposed=triangles(pos+project(m,move),face)
            failed|=dot(proposed,base)<.436*dot(base,base)
            failed|=dot(proposed,norm)<np.minimum(initial*.536,initial)-1.e-10
        if not failed.any():break
        repair=np.unique(face[failed])
        move[repair]*=.52
        if _>19:move[repair]=0.
    assert not failed.any()
    return move


def score(p,n,ids,samples):
    values=[]
    for k,(m,t) in enumerate(samples):
        if k%4!=1:continue
        actual=unit(triangles(project(m,p)+t,ids))
        estimate=unit(unit(project(m,n))[ids].mean(axis=1))
        values.extend(np.degrees(np.arccos(dot(actual,estimate).clip(-1,1))))
    values=np.asarray(values)
    return np.percentile(values,[50,85,95,99]).round(2),int((values>90).sum())


def match(p,n,ids,samples):
    edges=np.stack([ids,np.roll(ids,-1,axis=1)],axis=-1).reshape(-1,2)
    ii,jj=np.unique(np.sort(edges,axis=1),axis=0).T
    dist=np.linalg.norm(p[ii]-p[jj],axis=1)
    scales=.44+np.exp(-(dist/.02)**2)
    scales*=smooth(dot(n[ii],n[jj]),.15,.914)
    graph=csr_matrix((scales,(ii,jj)),shape=(len(p),len(p)))
    graph=graph+graph.T
    base=n.copy()
    q=n.copy()
    masks=region(p)[:,None]**.58
    for step in range(2):
        accum=3.*base
        for i,(m,t) in enumerate(samples):
            if i%4==1:continue
            pos=project(m,p)+t
            nn=unit(project(m,q))
            target=weighted_field(pos,ids,nn)
            inv=np.linalg.solve(m+np.eye(3)*.0001,target[:,:,None])[:,:,0]
            h=smooth(np.linalg.det(m),.09,.63)*smooth(dot(nn,target),-.032,.49)
            accum+=unit(inv)*h[:,None]
        final=unit(accum)
        avg=unit(graph@final+.04*base)
        blended=unit(.91*final+.09*avg)
        q=unit((1.-masks)*base+masks*blended)
    return q

def bound(p,n,q,ids,samples):
    # Match the shape in the open pose while protecting the deep folds.
    # Only damp a correction if it would turn a visible facet inside out.
    delta=q-n
    length=np.linalg.norm(delta,axis=1)
    delta/=np.maximum(1.,length/.534)[:,None]
    keep=[]
    for m,t in samples:
        base=unit(triangles(project(m,p)+t,ids))
        old=project(m,n)
        change=project(m,delta)
        dot0=dot(base,unit(old)[ids].sum(axis=1))
        keep.append((base,old,change,dot0))
    factor=np.ones(len(p))
    for k in range(23):
        bad=np.zeros(len(ids),bool)
        for base,old,change,dot0 in keep:
            result=dot(base,unit(old+change*factor[:,None])[ids].sum(axis=1))
            bad|=result<np.minimum(.31,np.minimum(dot0*.61,dot0))-.00001
        if not bad.any():break
        ix=np.unique(ids[bad])
        if k>14:factor[ix]=0.
        else:factor[ix]*=.584
    assert not bad.any()
    return unit(n+factor[:,None]*delta)


def generate(role,source,target,gain):
    name='promise-'+role+'.glb'
    s=Source(source/name)
    pr=dict(parts(s))['Skin']
    skin=Surface.read(s,pr)
    attr=pr['attributes']
    joints=s.array(attr['JOINTS_0']).astype(int)
    weights=s.array(attr['WEIGHTS_0']).astype(float)
    bones=[s.doc['nodes'][i]['name'] for i in s.doc['skins'][0]['joints']]
    poses=json.loads((CACHE/(role+'-poses.json')).read_text(encoding='utf8'))
    _,first,groups=np.unique(skin.p.round(6),axis=0,return_index=True,return_inverse=True)
    groups=groups.ravel()
    scope=region(skin.p[first])
    allfaces=groups[skin.tri]
    selected=allfaces[(scope[allfaces]>.0).any(axis=1)]
    subset,indices=np.unique(selected,return_inverse=True)
    take=first[subset]
    face=indices.reshape(-1,3)
    p=skin.p[take].astype(float)
    n=skin.n[take].astype(float)
    edges=np.stack([face,np.roll(face,-1,axis=1)],axis=-1).reshape(-1,2)
    edges=np.unique(np.sort(edges,axis=1),axis=0)
    samples=[]
    for row in poses:
        mats=np.array([row['bones'][key] for key in bones],float).transpose(0,2,1)
        combined=np.einsum('nkij,nk->nij',mats[joints[take]],weights[take])
        samples.append((combined[:,:,:3],combined[:,:,3]))
    raw=offsets(p,n,edges,samples,gain)
    fit=guard(p,n,face,samples,raw.copy())
    within=face[region(p[face].mean(axis=1))>.26]
    before=score(p,n,within,samples)
    nn=match(p+fit,n,face,samples)
    nn=bound(p+fit,n,nn,face,samples)
    after=score(p+fit,nn,within,samples)
    print(role,before,after,'mm',np.percentile(np.linalg.norm(fit,axis=1)*1000,[50,90,99,100]).round(2),flush=True)
    assert after[1]<=before[1]
    assert after[0][2]<before[0][2]
    delta=np.zeros_like(skin.p[first])
    delta[subset]=fit
    pos=skin.p+delta[groups]
    assert np.isfinite(pos).all()
    normals=skin.n.copy()
    matched=skin.n[first].copy()
    matched[subset]=nn
    active=scope[groups]>.0
    normals[active]=matched[groups[active]]
    assert np.allclose(np.linalg.norm(normals[active],axis=1),1.,atol=1.e-4)
    b=copy_scene(s)
    fields={attr['POSITION']:pos,attr['NORMAL']:normals}
    for key,v in fields.items():replace(s,b,key,v)
    b.write(target/name)
    result=Source(target/name)
    for i in range(len(s.doc['accessors'])):
        wanted=fields[i] if i in fields else s.array(i)
        assert np.array_equal(result.array(i),wanted)


def replace(s,b,key,pos):
    spec=s.doc['accessors'][key]
    buffer=s.doc['bufferViews'][spec['bufferView']]
    assert spec['componentType']==5126 and buffer.get('byteStride',12)==12
    start=spec.get('byteOffset',0)+buffer.get('byteOffset',0)
    packed=pos.astype('<f4').tobytes()
    b.binary[start:start+len(packed)]=packed
    item=b.doc['accessors'][key]
    item.update(min=pos.min(axis=0).tolist(),max=pos.max(axis=0).tolist())


if __name__=='__main__':
    parser=ArgumentParser()
    parser.add_argument('source',type=Path)
    parser.add_argument('target',type=Path)
    parser.add_argument('people',nargs='+')
    parser.add_argument('--gain',type=float,default=.92)
    args=parser.parse_args()
    assert args.source.resolve()!=args.target.resolve()
    args.target.mkdir(parents=True,exist_ok=True)
    for person in args.people:
        generate(person,args.source,args.target,args.gain)
