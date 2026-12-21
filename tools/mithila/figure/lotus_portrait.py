"""Reshape Mithila's female portraits and all speech and listening poses.

Use the original 28-channel heads as input, never the last export. The camera
can move to either side, so all changes to the mouth, cheek, brow and lashes
are made in the meshes before lighting and before the web expression bake.
"""
from functools import partial
from scipy.spatial import cKDTree
from study import (ART, PIVOT, WORK, np, copy_scene, reader, parts, Source,
                   Surface, head_name, body_name, save, warp, smooth, gauss,
                   shape_quality, unit, dot, gradient)
from portrait import expression_delta
from drape_balance import source_path, retain_seams


def comb(p):
    # Bring the roll into the crown and establish a centre parting. The
    # hairline, hair mesh, chain, pendants and silk veil use the same fit.
    x, y, z = p.T
    top = smooth(y, 119., 190.)
    part = gauss(x/7.3)*smooth(z, -44., 47.)*smooth(y, 140., 177.)
    q = p.copy()
    q[:, 0] -= .044*top*x
    q[:, 1] -= 15.3*top+6.8*part
    q[:, 2] -= top*(1.1+1.86*smooth(z, -4., 65.)) + 2.6*part
    return q


def features(p, sita=True):
    x,y,z = p.T
    u=abs(x)
    s=np.tanh(x/10.)
    scale=1. if sita else .91
    def zone(cx,cy,rx,ry):
        return gauss((u/scale-cx)/rx)*gauss((y/scale-cy)/ry)
    front=smooth(z,26.,83.)
    face=smooth(y,-23.,1.)*(1.-smooth(y,115.,141.))
    # Blend the corner of the cheek over the masseter, then turn under the
    # jaw. Keep the delicate point of the chin within a soft lower contour.
    cheek=zone(57.,59.,24.,22.)*smooth(z,14.,62.)
    jaw=zone(49.,29.,20.,21.)*smooth(z,9.,55.)
    chin=zone(13.,5.,26.,16.)*front
    lower=zone(25.,34.,26.,18.)*front
    cheek_pad=zone(41.,63.,19.,18.)*front
    temple=zone(60.,86.,14.,19.)*smooth(z,28.,74.)
    dx=s*((-2.19 if sita else -3.05)*cheek+(.39 if sita else .97)*jaw-(1.65 if sita else 2.68)*chin-.65*temple)
    dy=.71*chin+1.19*cheek_pad-.68*jaw
    dz=-2.2*cheek+1.85*jaw+1.79*lower-1.49*chin-.83*cheek_pad
    # Shape a longer almond along the lid, carrying the actual eye sphere
    # and both lash rims. Support the lower lid and relax the brow arch.
    eyes=zone(31.,93.,28.,13.)*smooth(z,49.,78.)
    socket=zone(29.,79.,19.,10.)*front
    brow=zone(32.,112.,27.,11.)*front
    dx+=s*(u-31.*scale)*(.036 if sita else .055)*eyes
    dy+=((u-31.*scale)*-.026-(y-93.*scale)*(.041 if sita else -.165))*eyes
    dy+=(1.04-.145*(u-26.))*brow
    dz+=(1.62 if sita else 2.66)*socket+1.26*eyes-.94*brow
    # The upper edge of the lips and the corners move together. The mouth
    # lining and all phoneme targets pass through this same smooth map.
    lip=zone(12.,29.,21.,12.)*smooth(z,77.,105.)
    corner=zone(24.,29.,11.,11.)*smooth(z,77.,102.)
    wing=zone(11.,57.,12.,12.)*smooth(z,96.*scale,108.*scale)
    bridge=zone(7.,73.,9.,19.)*smooth(z,97.*scale,112.*scale)
    dx+=s*((-.67 if sita else -2.05)*lip-(.65 if sita else 1.22)*wing-.35*bridge)
    dy+=(1.80 if sita else 1.28)*corner-.11*lip+.79*wing
    dz+=.79*lip-.74*corner-(.49 if sita else 1.04)*wing+.79*bridge
    if sita:
        # A soft arc from the lower lip to the chin and a longer transition
        # from the upper cheek into the jaw. Keep the outer edge of her smile
        # mobile instead of baking the strongest smile into every consonant.
        contour=zone(16.,9.,34.,19.)*smooth(z,54.,91.)
        dimple=zone(23.,36.,19.,21.)*smooth(z,66.,96.)
        dx+=s*(-1.42*contour+.99*dimple)
        dz+=-2.57*contour+.96*dimple+.46*lip
        dy+=-.97*contour-.85*corner+.32*lip
    if not sita:
        # The piper's mouth used to sit low between two rigid corners.
        # Move the philtrum with the upper lip and make a continuous curve
        # to either corner. The same displacement applies inside the mouth.
        centre=gauss(x/14.)*gauss((y-23.)/12.)*smooth(z,63.,96.)
        at_side=gauss((u-23.)/12.)*gauss((y-27.)/14.)*smooth(z,63.,91.)
        tip=gauss(x/14.)*gauss((y-49.)/13.)*smooth(z,92.,111.)
        dy+=3.17*centre-2.84*at_side+1.3*tip
        dz+=1.67*centre+1.19*at_side-2.11*tip
        dx+=s*(-1.95*tip-.89*corner)
        # Return volume below the eyes and along the upper lip. Lift the
        # outside edge of the lid into a softer cheekbone, taper the chin.
        orbit=gauss((u-30.)/25.)*gauss((y-70.)/17.)*smooth(z,59.,88.)
        dy+=orbit*(1.13+.012*(u-29.))+.84*brow-1.59*chin
        dz+=orbit*2.47+.74*cheek_pad+1.81*lower
        dx+=s*(-2.6*cheek-2.23*jaw-.62*orbit)
    fit=np.column_stack((dx,dy,dz))*(scale*face)[:,None]
    return (comb(p) if sita else p)+fit


class Contours:
    """Round long silhouette edges while retaining authored lids and mouth.

    Only insert an edge once, even across two triangles. Protected seams
    and expression landmarks keep their original positions and indices.
    A cubic Hermite midpoint bends towards the endpoint tangents. Evaluate
    the same patch for each speech shape in its own deformed coordinates.
    """
    def __init__(self,g,poses,exclude=()):
        tri=g.tri.astype(int)
        sides=np.stack([tri,tri[:,[1,2,0]]],axis=2)
        edges,inverse,count=np.unique(np.sort(sides.reshape(-1,2),axis=1),axis=0,
                                      return_inverse=True,return_counts=True)
        by_face=inverse.reshape(-1,3)
        a,b=edges.T
        delta=np.linalg.norm(g.p[b]-g.p[a],axis=1)
        x,y,z=((g.p[a]+g.p[b])*.5).T
        u,v=g.uv.T
        surface=(u>.01)&(v<.69)
        eligible=(count==2)&surface[a]&surface[b]&(y>-.011)&(y<.153)&(z>.019)
        eligible&=(dot(g.n[a],g.n[b])>.64)&(delta>.0061)
        # Gaze is additive to a blink. Keep the original curved strip in
        # the lid, where the two controls meet in mid-closure.
        eligible&=~((abs(abs(x)-.031)<.024)&(abs(y-.089)<.017)&(z>.068))
        # Omit thread-sized faces in the waterline and folded inner lip.
        weak=shape_quality(g.p,g.n,tri)<.155
        for p,n in poses:
            weak|=shape_quality(p,n,tri)<.132
        if len(exclude):weak[exclude]=True
        eligible[by_face[weak]]=False
        self.a,self.b=edges[eligible].T
        idx=np.full(len(edges),-1)
        idx[eligible]=len(g.p)+np.arange(len(self.a))
        new=[]
        for face,mo in zip(tri,by_face):
            # Bisect the longest edge first so a partially divided patch
            # makes a conforming transition to the original resolution.
            if eligible[mo].all():
                a,b,c=face.tolist()
                i,j,k=idx[mo].tolist()
                new.extend([[a,i,k],[i,b,j],[k,j,c],[i,j,k]])
                continue
            pieces=[face.tolist()]
            for e in sorted(mo,key=lambda i:-delta[i]):
                mid=idx[e]
                if mid<0:continue
                i,j=edges[e]
                for k,pts in enumerate(pieces):
                    if i not in pts or j not in pts:continue
                    p=pts.index(i)
                    if pts[(p+1)%3]!=j:p=pts.index(j)
                    x,y,z=pts[p:]+pts[:p]
                    pieces[k]=[x,int(mid),z]
                    pieces.append([int(mid),y,z])
                    break
            new.extend(pieces)
        self.tri=np.array(new)
        self.parents=np.repeat(np.arange(len(tri)),1+eligible[by_face].sum(1))
        assert len(self.tri)==len(tri)+2*len(self.a)

    def channel(self,values):
        return np.vstack([values,(values[self.a]+values[self.b])*.5])

    def sample(self,p,n):
        a,b=self.a,self.b
        d=p[b]-p[a]
        u,v=unit(n[a]),unit(n[b])
        shift=(dot(d,v)[:,None]*v-dot(d,u)[:,None]*u)*.115
        factor=np.minimum(1.,.00071/np.maximum(1.e-9,np.linalg.norm(shift,axis=1)))
        mid=(p[a]+p[b])*.5+shift*factor[:,None]
        return np.vstack([p,mid]),np.vstack([n,unit(u+v)])


def portrait(role):
    sita=role=='sita'
    src=Source(source_path('videha').parent / head_name(role))
    out=copy_scene(src)
    pr=next(parts(reader(out)))[1]
    g=Surface.read(src,pr)
    body=Source(source_path('videha' if sita else 'malini'))
    collar=Surface.read(body,dict(parts(body))['Skin'])
    seam=cKDTree(collar.p).query(g.p+PIVOT)[0]<1.e-5
    assert seam.sum()==23
    mapping=partial(features,sita=sita)

    def change(p,n):
        q,m=warp(mapping,p,n)
        q[seam]=g.p[seam]
        m[seam]=g.n[seam]
        return q,m

    p,n=change(g.p,g.n)
    retain_seams(g,g.p,g.n,p,n)
    poses=[]
    channels=src.doc['meshes'][0]['extras']['targetNames']
    for name,target in zip(channels,pr['targets']):
        dp=expression_delta(src,target['POSITION'])
        dn=expression_delta(src,target['NORMAL'])
        if sita and name in ('Smile','Welcome'):
            # A smile lifts the cheek and rolls the corner of the mouth
            # backwards. Limit the old sideways stretch on the left lip,
            # keeping both lips closed during a silent response.
            x,y,z=g.p.T*1000.
            front=smooth(z,52.,94.)
            cheek=gauss((abs(x)-34.)/20.)*gauss((y-54.)/19.)*front
            corner=gauss((abs(x)-24.)/11.)*gauss((y-33.)/14.)*front
            width=gauss((y-33.)/24.)*front
            weight=1. if name=='Smile' else .28
            dp=dp.copy()
            dp[:,0]*=1.-.59*width
            dp[:,1]+=(.0067*corner+.0034*cheek)*weight
            dp[:,2]+=(.00138*cheek-.00283*corner)*weight
        q,m=change(g.p+dp,g.n+dn)
        still=(np.abs(dp).max(1)==0)&(np.abs(dn).max(1)==0)
        q[still]=p[still]
        m[still]=n[still]
        poses.append((q,m))
    # Do not retopologize any eyelid edge whose curvature reverses when
    # blinking or squinting. Check the transition triangles at half closure
    # as well as the final shape, then leave that region at its native size.
    reserved=[]
    for attempt in range(5):
        patch=Contours(g,poses,reserved)
        ids=(patch.tri>=len(g.p)).any(1)
        split=patch.tri[ids]
        if len(split)==0:raise ValueError('No usable contour edges')
        base,normal=patch.sample(p,n)
        bad=shape_quality(base,normal,split)<.009
        for q,m in poses:
            frame,axis=patch.sample(q,m)
            bad|=shape_quality(frame,axis,split)<.009
            bad|=shape_quality((base+frame)*.5,unit(normal+axis),split)<.009
        if not bad.any():break
        reserved=np.unique(np.r_[reserved,patch.parents[ids][bad]]).astype(int)
    else:
        raise ValueError('Unstable subdivision on eyelids')
    pr['indices']=out.array(patch.tri.ravel(),component=5123)
    for key in ('TEXCOORD_0','COLOR_0'):
        pr['attributes'][key]=out.array(patch.channel(src.array(pr['attributes'][key])))
    p,n=patch.sample(p,n)
    pr['attributes']['POSITION']=out.array(p)
    pr['attributes']['NORMAL']=out.array(n)
    assert len(pr['targets'])==28
    for target,(q,m) in zip(pr['targets'],poses):
        q,m=patch.sample(q,m)
        assert np.isfinite(m).all() and np.max(np.linalg.norm(q-p,axis=1))<.085
        target['POSITION']=out.array(q-p)
        target['NORMAL']=out.array(m-n)
    save(out, ART/head_name(role))


def original_heads():
    # Portrait sources predate the changes to the actors' lower costumes.
    from drape_balance import BASE
    from study import ROOT
    import subprocess
    for role in ['sita','malini']:
        path=source_path('videha').parent/head_name(role)
        if not path.exists():
            name=BASE+':ramayana/mithila/space/art/'+path.name
            path.write_bytes(subprocess.check_output(['git','show',name],cwd=ROOT,
                             creationflags=getattr(subprocess,'CREATE_NO_WINDOW',0)))


if __name__=='__main__':
    original_heads()
    for identity in ('sita','malini'):
        portrait(identity)
