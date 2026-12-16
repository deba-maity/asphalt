"""Model the dental arches as part of the animated face surface.

Fit each arch to the original scan in millimetres. Keep the oral lining
behind the arch. The lower incisors follow a rigid fit to the existing
mandible performance, so the tongue retains independent articulation.
"""
from cast.surface import np, reader, unit
from scipy.sparse.csgraph import connected_components
from scipy.sparse import csr_matrix


def find_arch(uv, faces, lower):
    edges = csr_matrix((np.ones(faces.size), (faces.ravel(),np.roll(faces,-1,axis=1).ravel())),
                       shape=(len(uv),len(uv)))
    _,label = connected_components(edges,directed=False)
    anchor = [.023 if lower else .122,.811]
    index = np.argmin(np.linalg.norm(uv-anchor,axis=1))
    mask = label==label[index]
    if not 49 <= mask.sum() <= 250:
        raise ValueError("Could not isolate mouth at "+str(anchor))
    return mask


def dentition(p, lower, width):
    centre = np.abs(p[:,0])<.006
    old=p[centre]*1000.
    front = np.max(old[:,2]) + (-2.83 if lower else .16)
    tip = (np.quantile(old[:,1],.83)-3.42 if lower else np.quantile(old[:,1],.19)-4.74)
    if lower:
        tip = np.max(old[old[:,2]>front+1.,1])-3.94
    # Finer lateral incisors and a wider canine. The back teeth turn into
    # the shadow of the cheek, with a curved cutting edge in three planes.
    outlines = np.array([0.,5.43,11.42,17.49,22.60] if lower else [0.,7.94,14.32,20.0,24.12])*width
    end = np.array([0.,.27,-.32,.72] if lower else [0.,1.06,.24,1.35])
    rise = -1. if lower else 1.
    points, tags, faces = [],[],[]
    u=np.array([-1.,-.87,-.52,.0,.56,.88,1.])
    for i in range(4):
        h = (outlines[i+1]-outlines[i])*.5
        k = outlines[i]+h
        for side in [-1.,1.]:
            distance=side*.075+end[i]
            start=len(points)
            # Tag coordinates hold per-vertex access, including the contact
            # between neighbouring incisors and the tint near the gingiva.
            for height, taper, inset, shade in [(-.10,.853,1.73,.27),(.0,.945,.35,.81),
                                               (.63,1.,.0,1.),(4.45,1.,-.034,.91),
                                               (8.38,.946,.68,.51),(10.59,.77,1.37,.15)]:
                x=k+h*u*taper
                arch=((x/width/23.)**2*13.29+(x/width/23.)**4*5.46)*width
                z=front-arch-inset-.112*i-.603*u**6
                if lower:
                    z-=.27*max(height-2.01,0.)
                    height*=.542
                y=tip+rise*(height+distance+.766*u**6+.095*u+.03*x)
                if i==2:
                    y+=rise*.726*np.abs(u)
                y+=.048*side*u
                points.extend(np.column_stack([x*side,y,z]))
                tint=shade*(1.-.41*u**6)*(.96+.029*np.cos(4.8*k*side))
                tint*=np.exp(-.00203*x*x)*(1.-.37*lower)
                tags.extend(np.column_stack([np.full_like(u,-1.40 if lower else -1.30),tint]))
            w=len(u)
            for j in range(5):
                for h1 in range(w-1):
                    a=start+w*j+h1
                    faces.extend([(a,a+1,a+w),(a+1,a+w+1,a+w)] if side*rise>0
                                 else [(a,a+w,a+1),(a+1,a+w,a+w+1)])
    points=np.array(points)*.001
    tri=np.array(faces)
    n=np.zeros_like(points)
    a,b,c=points[tri].transpose(1,0,2)
    normals=unit(np.cross(b-a,c-a))
    for ix in tri.T:
        np.add.at(n,ix,normals)
    return points,unit(n),np.asarray(tags),tri


def rigid(a, delta, b):
    # Proper rotation, without shear. Weight points close to the front arch.
    mask = a[:,2]>a[:,2].max()-.014
    from_points,to_points = a[mask],(a+delta)[mask]
    src,dst = from_points.mean(0),to_points.mean(0)
    u,_,vt = np.linalg.svd((from_points-src).T@(to_points-dst))
    if np.linalg.det(u@vt)<0:
        u[:,-1]*=-1
    flex=(b-src)@(u@vt)+dst-b
    flex[:,1]-=.185*min(0.,(dst-src)[1])
    return flex


def round_lips(p,uv,tri):
    """Split both sides of the lip seam with the same moving cubic edge.

    Return a stencil into the original topology. The stencil is shared
    between all morphs and the rest pose, including the duplicated lining.
    """
    edges=np.sort(np.stack((tri.ravel(),np.roll(tri,1,axis=1).ravel()),axis=1),axis=1)
    ring,count=np.unique(edges,axis=0,return_counts=True)
    centre=np.argmin(np.linalg.norm(uv-[.499994,.403258],axis=1))
    candidates=ring[(count==1)&(np.abs(uv[ring[:,0],1]-.404)<.018)&(np.abs(uv[ring[:,0],0]-.50)<.071)]
    path=[centre]
    for _ in range(50):
        nxt=[i for a,b in candidates for i in ((a,) if b==path[-1] else (b,) if a==path[-1] else ()) if i not in path]
        if not nxt:break
        path.append(nxt[0])
    if len(path)<10 or not np.any(np.all(candidates==sorted((path[-1],path[0])),axis=1)):
        return None
    _,vertex=np.unique(np.rint(p*1.e6),axis=0,return_inverse=True)
    vertex=vertex.ravel()
    stencils={}
    for idx,a in enumerate(path):
        e,b,c=path[idx-1],path[(idx+1)%len(path)],path[(idx+2)%len(path)]
        step=np.linalg.norm(p[b]-p[a])
        if step<.00154:continue
        # Derivatives along the curve are weighted by the interval length.
        s=.22*step/max(.001,np.linalg.norm(p[b]-p[e]))
        t=.22*step/max(.001,np.linalg.norm(p[c]-p[a]))
        stencils[tuple(sorted((vertex[a],vertex[b])))]=([e,a,b,c],[-s,.5+t,.5+s,-t])
    spans,mid,coef,mesh={},{},[],[]
    for f in tri:
        ring=list(f)
        for a,b in zip(f,np.roll(f,-1)):
            key=tuple(sorted((vertex[a],vertex[b])))
            if key not in stencils:continue
            pair=tuple(sorted((a,b)))
            if pair not in mid:
                mid[pair]=len(p)+len(mid)
                coef.append(stencils[key])
                spans[pair]=len(spans)
            ring.insert(ring.index(a)+1,mid[pair])
        if len(ring)==3:mesh.append(ring)
        elif len(ring)==4:
            anchor=int(np.argmax(ring))
            a,b,c,d=np.roll(ring,-anchor)
            mesh.extend([(a,b,c),(c,d,a)])
        else:
            raise ValueError('Overlapping oral edge')
    indices,weights=map(np.array,zip(*coef))
    def curve(arr):
        return np.vstack([arr,(arr[indices]*weights[:,:,None]).sum(1)])
    def linear(arr):
        return np.vstack([arr,arr[np.array(list(spans))].mean(1)])
    return curve,linear,np.array(mesh)


def apply(builder, primitive, names, width=1.):
    src=reader(builder)
    attr=primitive['attributes']
    p,n,uv,rgba=[src.array(attr[k]).astype(float) for k in ('POSITION','NORMAL','TEXCOORD_0','COLOR_0')]
    tri=src.array(primitive['indices']).reshape(-1,3).astype(int)
    upper,lower=(find_arch(uv,tri,k) for k in (False,True))
    top,tn,tc,ti=dentition(p[upper],False,width)
    bot,bn,bc,bi=dentition(p[lower],True,width)
    lips=round_lips(p,uv,tri)
    if lips is not None: curve,linear,tri=lips
    for key,target in zip(names,primitive['targets']):
        motion=src.array(target['POSITION'])
        jaw=rigid(p[lower],motion[lower],bot) if np.any(motion[lower]) else np.zeros_like(bot)
        if lips is not None:motion=curve(motion)
        target['POSITION']=builder.array(np.vstack([motion,np.zeros_like(top),jaw]))
    # Displace the scan's shell behind the new surface. It seals the cheek
    # shadow between the rear of each arch and the turning tongue.
    uv[upper|lower]=[-2.,0.]
    p[upper,2]-=.0025
    p[lower,2]-=.00463
    if lips is not None:
        p,n,uv,rgba=curve(p),unit(linear(n)),linear(uv),linear(rgba)
    attr['POSITION']=builder.array(np.vstack([p,top,bot]))
    attr['NORMAL']=builder.array(np.vstack([n,tn,bn]))
    attr['TEXCOORD_0']=builder.array(np.vstack([uv,tc,bc]))
    attr['COLOR_0']=builder.array(np.vstack([rgba,np.ones((len(top)+len(bot),4))]))
    inds=np.concatenate([tri,ti+len(p),bi+len(p)+len(top)])
    primitive['indices']=builder.array(inds.ravel(),'SCALAR',5123)
