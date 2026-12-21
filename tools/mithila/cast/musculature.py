"""Transport smooth surface normals across the recorded court and road poses.

The head and travelling rig share an attachment ring. Leave the ring, joints,
and both the painted skin and hand charts intact. The exposed shoulder
gets a fuller cap and a gentle diffuse transition at the armpit.
The pose files are the same captures used in the collar fit.
"""
from pathlib import Path
from argparse import ArgumentParser
import json
import sys

if not __package__:
    sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from cast.surface import Source, Surface, CACHE, parts, copy_scene, unit, smooth, np
from scipy.sparse import csr_matrix


def weighted_field(p, triangles, prior):
    """Average incident facets by corner angle, including across texture seams."""
    a,b,c = (p[i] for i in triangles.T)
    cross = np.cross(b-a,c-a)
    length = np.linalg.norm(cross, axis=1)
    face = cross / np.maximum(1e-12,length[:,None])
    side = (face*prior[triangles].mean(axis=1)).sum(axis=1)
    valid = smooth(side,.04,.47)*smooth(length,1e-8,6.e-6)
    out = np.zeros_like(p)
    for j in range(3):
        s,t,r = (p[triangles[:,i%3]] for i in (j,j+1,j+2))
        angle = np.arctan2(length, ((t-s)*(r-s)).sum(axis=1))
        weights = (angle*valid)[:,None]*face
        for k in range(3):
            out[:,k]+=np.bincount(triangles[:,j], weights[:,k], minlength=len(p))
    return unit(out+.14*prior)


def contour(skin, secondary):
    """Round the upper edge of the axilla, retaining the fold underneath.

    The chest and the arm turn away from one another in the rest pose.
    Carry the shoulder cap a little farther over the crease. Compress the
    depth there monotonically to avoid flipping the facing of either wall.
    The spare torso chart stores a front mask to scatter a little light
    into this fold, which had been baked with the arm pressed to the ribs.
    """
    p=skin.p.copy()
    x,y,z=p.astype(float).T
    x=np.abs(x)
    width=smooth(x,.155,.191)*(1.-smooth(x,.232,.275))
    cap=smooth(y,1.403,1.454)*(1.-smooth(y,1.464,1.505))
    target=.112-.25*(x-.204)-.32*(y-1.454)
    gap=np.maximum(.0,target-z)
    lift=.766*width*cap*smooth(z,.008,.074)*gap
    lift=.032*np.tanh(lift/.032)
    p[:,2]+=lift
    arm=smooth(x,.141,.192)*(1.-smooth(x,.244,.314))
    front=smooth(z,.021,.087)
    chest=(1.-smooth(x,.113,.179))*smooth(y,1.379,1.481)
    sleeve=arm*smooth(y,1.347,1.447)*(1.-smooth(y,1.499,1.551))
    light=sleeve*front
    neck=chest*smooth(z,.0,.045)*(1.-smooth(y,1.531,1.563))
    # TEXCOORD_1 outside the existing finger charts is unused.
    mask=(neck+light)>.0
    assert np.all(secondary[mask]==.0)
    secondary[mask,0]=light[mask]
    secondary[mask,1]=neck[mask]
    assert lift.max()<=.032
    print('  Axilla:',np.count_nonzero(lift),'moved. Highest rise',round(1000*lift.max(),1),'mm')
    return p, secondary


def solve(source, pr, poses, factor):
    skin=Surface.read(source,pr)
    a=pr['attributes']
    skin.p,secondary=contour(skin,source.array(a['TEXCOORD_1']).copy())
    joints=source.array(a['JOINTS_0']).astype(int)
    weights=source.array(a['WEIGHTS_0']).astype(float)
    bones=[source.doc['nodes'][j]['name'] for j in source.doc['skins'][0]['joints']]
    # Texture seams may duplicate a vertex across four or more UV islands.
    # Index the control net by physical location before solving for a normal.
    _,first,lookup=np.unique(np.round(skin.p,6),axis=0,return_index=True,return_inverse=True)
    lookup=lookup.ravel()
    coords=skin.p[first].astype(float)
    x,y,z=coords.T
    neck=(1.-smooth(np.abs(x),.084,.136))*smooth(y,1.536,1.577)
    area=smooth(y,1.017,1.319)*(1.-smooth(abs(x),.42,.581))*(1.-neck)
    global_faces=lookup[skin.tri]
    indices,faces=np.unique(global_faces[(area[global_faces]>.0).any(axis=1)],return_inverse=True)
    faces=faces.reshape(-1,3)
    take=first[indices]
    p=coords[indices]
    n=skin.n[take].astype(float)
    j=joints[take]
    w=weights[take]
    x,y,z=p.T
    q=area[indices]
    # Keep the narrow crease on the rear surface of the upper arm. Smooth the
    # illuminated clavicle and the fan of muscle above the armpit more gently.
    keep=smooth(abs(x),.136,.258)*(1.-smooth(abs(x),.285,.355))
    q*=1.-.36*keep*(1.-smooth(y,1.34,1.415))
    upper=np.unique(np.sort(np.concatenate([faces[:,[0,1]],faces[:,[1,2]],faces[:,[2,0]]]),axis=1),axis=0)
    u,v=upper.T
    dist=np.linalg.norm(p[u]-p[v],axis=1)
    coherence=smooth((n[u]*n[v]).sum(axis=1),.61,.985)
    density=coherence*(.125+.875*np.exp(-dist**2/(.023**2)))
    graph=csr_matrix((density,(u,v)),shape=(len(take),len(take)))
    graph=graph+graph.T
    total=graph@np.ones((len(take),1))
    # Fit a single bind normal. For each sample, measure the surface after
    # its blended joint motion, then carry the surface orientation back
    # through the inverse of that same blend. No per-frame CPU work in game.
    base=weighted_field(p,faces,n)
    accum=3.2*base+1.44*n
    tests=[]
    for index,pose in enumerate(poses):
        mats=np.array([pose['bones'][name] for name in bones],float).transpose(0,2,1)
        m=np.einsum('nkij,nk->nij',mats[j],w)
        axes=m[:,:,:3]
        move=m[:,:,3]
        pos=np.einsum('nij,nj->ni',axes,p)+move
        normal=unit(np.einsum('nij,nj->ni',axes,n))
        goal=weighted_field(pos,faces,normal)
        if index%4==1:
            tests.append((axes,goal))
            continue
        # A fold at the elbow should not dominate every other pose.
        reliability=smooth(np.linalg.det(axes),.34,.822)
        reliability*=smooth((goal*normal).sum(axis=1),.349,.88)
        inverse=np.linalg.solve(axes+np.eye(3)*1.e-5,goal[:,:,None])[:,:,0]
        accum+=unit(inverse)*reliability[:,None]
    proposed=unit(accum)
    # Restrict outliers in an undersampled pose, then transport only the
    # low-frequency change into the final per-corner normals.
    delta=proposed-n
    max_turn=.323+.472*secondary[take,0]
    delta/=np.maximum(1.,np.linalg.norm(delta,axis=1)/max_turn)[:,None]
    curvature=unit(n+.695*delta+.305*(graph@delta)/np.maximum(.001,total))
    shape=unit(.805*curvature+.195*unit(graph@curvature+.16*curvature))
    candidate=unit(n+factor*q[:,None]*(shape-n))
    keep=(q>.58)
    def report(target):
        values=[]
        for axes,goal in tests:
            posed=unit(np.einsum('nij,nj->ni',axes,target))
            cosine=(goal*posed).sum(axis=1)[keep]
            values.append(np.degrees(np.arccos(np.clip(cosine,-1.,1.))))
        data=np.concatenate(values)
        return np.percentile(data,[50,90,99])
    before,after=report(n),report(candidate)
    print('Held out:',len(tests),'poses;',keep.sum(),'vertices. Degrees (median / P90 / P99):',
          before.round(2),'->',after.round(2))
    assert np.isfinite(candidate).all()
    assert after[1]<before[1]+.1
    ret=skin.n.copy()
    all_normal=skin.n[first].copy()
    all_normal[indices]=candidate
    update=area[lookup]>.0
    ret[update]=all_normal[lookup][update]
    assert np.max(np.abs(np.linalg.norm(ret[update],axis=1)-1.))<1e-4
    return {"POSITION":skin.p,"NORMAL":ret,"TEXCOORD_1":secondary}


def generate(who, source_dir, target_dir, gain):
    src_file=source_dir/(who+'.glb')
    if not src_file.exists():src_file=source_dir/('promise-'+who+'.glb')
    s=Source(src_file)
    print(src_file.name,flush=True)
    poses=json.loads((CACHE/(who+'-poses.json')).read_text(encoding='utf-8'))
    pr=dict(parts(s))['Skin']
    fields=solve(s,pr,poses,gain)
    # Preserve the rest of the buffer exactly, including bone indices, all
    # ornaments and the contact/brocade atlas charts.
    b=copy_scene(s)
    for semantic,data_array in fields.items():
        item=b.doc['accessors'][pr['attributes'][semantic]]
        view=b.doc['bufferViews'][item['bufferView']]
        assert item['componentType']==5126 and item['type']=='VEC'+str(data_array.shape[1]) and item['count']==len(data_array)
        assert view.get('byteStride',data_array.strides[0])==data_array.shape[1]*4 and view['buffer']==0
        at=view.get('byteOffset',0)+item.get('byteOffset',0)
        data=np.ascontiguousarray(data_array,dtype='<f').tobytes()
        b.binary[at:at+len(data)]=data
        item['min']=data_array.min(axis=0).tolist()
        item['max']=data_array.max(axis=0).tolist()
    out=target_dir/('promise-'+who+'.glb')
    b.write(out)
    rebuilt=Source(out)
    affected={pr['attributes'][semantic]:field for semantic,field in fields.items()}
    for i in range(len(s.doc['accessors'])):
        if i in affected:
            assert np.array_equal(rebuilt.array(i),affected[i])
        else:
            assert np.array_equal(rebuilt.array(i),s.array(i))


if __name__=='__main__':
    parser=ArgumentParser()
    parser.add_argument('source',type=Path)
    parser.add_argument('target',type=Path)
    parser.add_argument('people',nargs='+')
    parser.add_argument('--gain',default=.89,type=float)
    cli=parser.parse_args()
    assert cli.source.resolve()!=cli.target.resolve()
    cli.target.mkdir(parents=True,exist_ok=True)
    for who in cli.people:
        generate(who,cli.source,cli.target,cli.gain)
