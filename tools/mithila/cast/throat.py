"""Resolve the clavicle and raised shoulder in the six speaking male rigs.

Input: meshes from musculature.py. An edge is split on both UV islands.
The attachment at the jaw, beads, wrist geometry and animations are unchanged.
"""
from pathlib import Path
from argparse import ArgumentParser
import json
import sys

if not __package__:
    sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from cast.surface import Source, Surface, CACHE, parts, copy_scene, unit, smooth, np, save, dot
from cast.musculature import weighted_field
from scipy.spatial import cKDTree

JOINTS='JOINTS_0'
WEIGHTS='WEIGHTS_0'


def region(p):
    x,y,z=p.T
    return (smooth(y,1.313,1.421)*(1.-smooth(y,1.534,1.579))
            *smooth(z,.005,.054)*(1.-smooth(abs(x),.082,.132)))


def influences(j,w,e):
    """Combine duplicate joint slots at each new point. Repacking the
    four strongest contributors keeps the existing vertex format."""
    dense=np.zeros((len(e),j.max()+1),float)
    for end in e.T:
        for key,value in zip(j[end].T,w[end].T):
            dense[np.arange(len(e)),key]+=.5*value
    choice=np.argsort(-dense,axis=1,kind='stable')[:,:4]
    weights=np.take_along_axis(dense,choice,axis=1)
    return choice,weights/weights.sum(axis=1,keepdims=True)


def refine(attr,tri):
    p=attr['POSITION']
    edges=np.stack([tri,np.roll(tri,-1,axis=1)],axis=-1).reshape(-1,2)
    unique,inv=np.unique(np.sort(edges,axis=1),axis=0,return_inverse=True)
    # Use position quantised to a micrometre for the decision, independent
    # of which UV island owns the winding. The two copies stay separate.
    a,b=np.round(p[unique],6).transpose(1,0,2)
    length=np.linalg.norm(a-b,axis=1)
    k=region((a+b)*.5)
    split=(k>.009)&(length>.014+.012*(1.-k))&(np.maximum(abs(a[:,0]),abs(b[:,0]))<.131)
    selected=unique[split]
    ids=np.where(split,len(p)+np.cumsum(split)-1,-1)[inv.ravel()].reshape(-1,3)
    new={key:v[selected].mean(axis=1) for key,v in attr.items()}
    new[JOINTS],new[WEIGHTS]=influences(attr[JOINTS],attr[WEIGHTS],selected)
    new['NORMAL']=unit(new['NORMAL'])
    for key,addition in new.items():
        attr[key]=np.vstack((attr[key],addition))
    # Split faces with one or two marked edges too. No hanging vertices.
    count=(ids>=0).sum(axis=1)
    faces=[tri[count==0]]
    for i in range(3):
        j=(i+1)%3
        k=(i+2)%3
        single=(count==1)&(ids[:,i]>=0)
        faces.extend([np.stack([tri[single,i],ids[single,i],tri[single,k]],axis=1),
                      np.stack([ids[single,i],tri[single,j],tri[single,k]],axis=1)])
        double=(count==2)&(ids[:,k]<0)
        a,b,c=tri[double][:,[i,j,k]].T
        m,n=ids[double][:,[i,j]].T
        o=attr['POSITION']
        short=np.linalg.norm(o[a]-o[n],axis=1)<np.linalg.norm(o[c]-o[m],axis=1)
        faces.append(np.column_stack((m,b,n)))
        faces.append(np.column_stack((a,m,np.where(short,n,c))))
        faces.append(np.column_stack((np.where(short,a,m),n,c)))
        full=count==3
        faces.append(np.stack([tri[full,i],ids[full,i],ids[full,k]],axis=1))
    faces.append(ids[count==3])
    result=np.concatenate(faces)
    assert result.min()>=0 and result.max()<len(attr['POSITION'])
    assert len(result)==len(tri)+count.sum()
    return result


def soften(attr,tri):
    # Work in physical space. Keep the shallow central notch and the
    # two ridges either side of it while removing abrupt planar bands.
    _,first,groups=np.unique(attr['POSITION'].round(6),axis=0,return_index=True,return_inverse=True)
    groups=groups.ravel()
    p=attr['POSITION'][first]
    n=attr['NORMAL'][first]
    mask=region(p)
    face=groups[tri]
    focus=np.where(mask>.0)[0]
    spatial=cKDTree(p)
    dist,idx=spatial.query(p[focus],k=36)
    cloud=p[idx]-p[focus,None,:]
    angle=dot(n[idx],n[focus,None,:])
    radius=.022
    weights=np.exp(-(dist/radius)**2)*smooth(angle,.47,.97)
    weights/=weights.sum(axis=1,keepdims=True)
    delta=(cloud*weights[:,:,None]).sum(axis=1)
    n0=n[focus]
    offset=dot(delta,n0)
    # Move along the original surface normal without sliding a painted
    # feature tangentially into a neighbouring texture chart.
    amount=.63*mask[focus]*.0031*np.tanh(offset/.0031)
    candidate=p.copy()
    candidate[focus]+=n0*amount[:,None]
    initial=p[face]
    org=np.cross(initial[:,1]-initial[:,0],initial[:,2]-initial[:,0])
    for _ in range(10):
        a,b,c=candidate[face].transpose(1,0,2)
        projected=dot(org,np.cross(b-a,c-a))
        bad=face[projected<.722*dot(org,org)]
        if len(bad)==0:break
        repair=np.unique(bad)
        candidate[repair]=.5*(candidate[repair]+p[repair])
    geometric=weighted_field(candidate,face,n)
    stable=unit(.82*n+.18*geometric)
    average=unit((stable[idx]*weights[:,:,None]).sum(axis=1))
    facing=n.copy()
    blend=mask[focus,None]*.84
    facing[focus]=unit((1.-blend)*stable[focus]+blend*average)
    # Preserve every other point and the entire seam under the jaw.
    take=mask[groups]>.0
    attr['POSITION'][take]=candidate[groups[take]]
    attr['NORMAL'][take]=facing[groups[take]]


def statistics(attr,tri,bones,poses):
    p=attr['POSITION']
    tri=tri[region(p[tri].mean(axis=1))>.48]
    take,remap=np.unique(tri,return_inverse=True)
    face=remap.reshape(-1,3)
    triangles=attr['POSITION'][tri]
    a,b,c=triangles.transpose(1,0,2)
    original=np.linalg.norm(np.cross(b-a,c-a),axis=1)
    errors=[]
    for record in poses:
        mats=np.array([record['bones'][name] for name in bones],float).transpose(0,2,1)
        m=np.einsum('nkij,nk->nij',mats[attr[JOINTS][take]],attr[WEIGHTS][take])
        xyz=np.einsum('nij,nj->ni',m[:,:,:3],p[take])+m[:,:,3]
        n=unit(np.einsum('nij,nj->ni',m[:,:,:3],attr['NORMAL'][take]))
        a,b,c=xyz[face].transpose(1,0,2)
        area=np.cross(b-a,c-a)
        share=dot(area,unit(n[face].mean(axis=1)))/np.maximum(original,1.e-10)
        errors.append(share)
    errors=np.asarray(errors)
    return int((errors<=.0).sum()),np.percentile(errors,[.1,1,50]).round(3).tolist()


def generate(source,target,role):
    name='promise-'+role+'.glb'
    src=Source(source/name)
    pr=dict(parts(src))['Skin']
    skin=Surface.read(src,pr)
    attr={k:src.array(i).astype(int if k==JOINTS else float) for k,i in pr['attributes'].items()}
    tri=skin.tri
    bones=[src.doc['nodes'][j]['name'] for j in src.doc['skins'][0]['joints']]
    poses=json.loads((CACHE/(role+'-poses.json')).read_text(encoding='utf8'))
    original=statistics(attr,tri,bones,poses)
    tri=refine(attr,tri)
    soften(attr,tri)
    result=statistics(attr,tri,bones,poses)
    print(role,len(skin.tri),'->',len(tri),original,'->',result,flush=True)
    assert result[0]<=original[0], 'Recheck collar movement'
    assert all(np.isfinite(v).all() for v in attr.values())
    assert len(attr['POSITION'])<65536
    assert np.allclose(attr[WEIGHTS].sum(axis=1),1.,atol=.0001)
    b=copy_scene(src)
    pr=dict(parts(b))['Skin']
    pr['attributes']={key:b.array(v,component=5123 if key==JOINTS else 5126) for key,v in attr.items()}
    pr['indices']=b.array(tri.ravel(),component=5123)
    save(b,target/name)


if __name__=='__main__':
    parser=ArgumentParser()
    parser.add_argument('source',type=Path)
    parser.add_argument('target',type=Path)
    parser.add_argument('people',nargs='+')
    cli=parser.parse_args()
    assert cli.source.resolve()!=cli.target.resolve()
    cli.target.mkdir(parents=True,exist_ok=True)
    for who in cli.people:generate(cli.source,cli.target,who)
