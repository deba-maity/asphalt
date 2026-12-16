"""Relax the join below Rama's jaw across the performed poses.

The ring cut from the shoulder scan doubles back slightly behind each ear.
A linearly interpolated strip can therefore turn inside out even though the
two end rings match exactly. Optimise the *signed* mean ratio of the triangles
in every skinned pose while keeping all UV duplicates welded and never moving
the already registered upper edge of the shirtless neck.
"""
import json
from hashlib import sha256
from time import monotonic
if not __package__:
    import sys
    from pathlib import Path
    sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from cast.surface import (ART, CACHE, Source, Surface, copy_scene, parts,
                     reader, save, np, unit, dot, norm_bytes)
from scipy.optimize import minimize


def pose_matrices(src, poses, primitive, ids):
    names = [src.doc['nodes'][i]['name'] for i in src.doc['skins'][0]['joints']]
    a = primitive['attributes']
    j = src.array(a['JOINTS_0'])[ids].astype(int)
    w = src.array(a['WEIGHTS_0'])[ids].astype(float)
    bind = np.tile(np.eye(4)[:3],(1,len(names),1,1))
    if not poses:
        return np.tile(np.eye(4)[:3],(1,len(ids),1,1))
    used = set(j[w>0].ravel())
    pose = np.array([[cue['bones'][n] if k in used else bind[0,k].T
                      for k,n in enumerate(names)] for cue in poses],float).transpose(0,1,3,2)
    return np.einsum('abkij,bk->abij',np.concatenate((bind,pose))[:,j],w)


def quality(a,b,c,n,with_grad=True,stabilize=0.):
    u, v = b-a,c-a
    normal = np.cross(u,v)
    # Project the signed area onto the intended normal. Normalize by edge
    # length to preserve the smaller triangles at the front of the throat.
    denom = np.maximum(1e-6,dot(u,u)+dot(v,v)-dot(u,v)) + stabilize
    gain = np.sqrt(3.)/denom
    ratio = dot(normal,n)*gain
    if not with_grad:return ratio
    db = np.cross(v,n)*gain[...,None] - (ratio/denom)[...,None]*(2.*u-v)
    dc = np.cross(n,u)*gain[...,None] - (ratio/denom)[...,None]*(2.*v-u)
    return ratio,-db-dc,db,dc


class Collar:
    def __init__(self,source,primitive,poses):
        self.geo=mesh=Surface.read(source,primitive)
        strip=mesh.uv[:,1]>.845
        upper=mesh.uv[:,1]>.995
        self.group_values,self.first,self.group=np.unique(np.round(mesh.p,6),axis=0,
                                                        return_index=True,return_inverse=True)
        free=np.setdiff1d(np.unique(self.group[strip]),np.unique(self.group[upper]))
        all_faces=self.group[mesh.tri]
        # Include the lower band of the shoulder mesh in the quality barrier.
        near=np.isin(all_faces,free).any(axis=1)
        face_groups=all_faces[near]
        active=np.r_[free,np.setdiff1d(np.unique(face_groups),free)]
        index=np.full(len(self.first),-1,dtype=int)
        index[active]=np.arange(len(active))
        self.remap=index[self.group]
        self.active=active
        self.faces=index[face_groups]
        self.is_strip=strip[mesh.tri[near]].all(1)
        self.count=len(free)
        ids=self.first[active]
        self.rest=mesh.p[ids].astype(float)*1000.
        matrices=pose_matrices(source,poses,primitive,ids)
        self.turn=matrices[:,:,:,:3]
        self.shift=matrices[:,:,:,3]*1000.
        lifted=np.einsum('avij,vj->avi',self.turn,mesh.n[ids])
        self.normal=unit(lifted[:,self.faces].mean(2))
        # Retain the donor shoulder topology and the anatomical centre line.
        seam_limit=mesh.uv[ids,1]<.845
        self.regular=np.where(seam_limit,.017,.0025)
        self.regular[len(free):]=0.
        self.pairs=np.unique(np.sort(np.concatenate([self.faces[:,[0,1]],self.faces[:,[1,2]],
                                                     self.faces[:,[2,0]]]),axis=1),axis=0)
        self.a,self.b,self.c=self.faces.T

    def deform(self,p):
        return np.einsum('avij,vj->avi',self.turn,p)+self.shift

    def report(self,p):
        pts=self.deform(p)
        ratio=quality(pts[:,self.a],pts[:,self.b],pts[:,self.c],self.normal,False)
        change=np.linalg.norm(p-self.rest,axis=1)
        return dict(poses=len(pts), triangles=int(self.is_strip.sum()),
                    inverted=int(np.count_nonzero(ratio[:,self.is_strip]<0)),
                    worst_pose=int(np.max(np.sum(ratio[:,self.is_strip]<0,axis=1))),
                    minimum=round(float(ratio.min()),5),
                    adjacent=round(float(ratio[:,~self.is_strip].min()),5),
                    p05=round(float(np.quantile(ratio,.05)),5),
                    max_change_mm=round(float(change.max()),4))

    def loss(self,x,threshold,indices,stabilize):
        delta=np.zeros_like(self.rest)
        delta[:self.count]=x.reshape(-1,3)
        p=self.rest+delta
        turn=self.turn[indices]
        pos=np.einsum('avij,vj->avi',turn,p)+self.shift[indices]
        ratio,da,db,dc=quality(pos[:,self.a],pos[:,self.b],pos[:,self.c],self.normal[indices],
                               stabilize=stabilize)
        below=np.minimum(ratio-threshold,0.)
        # Emphasise the worst pose of each face, not only the average.
        count=len(pos)
        penalty=below*(1./count)
        worst=below.argmin(0)
        columns=np.arange(len(self.faces))
        penalty[worst,columns]+=1.8*below[worst,columns]
        loss=np.sum(below*penalty)
        grad=np.zeros_like(delta)
        for ids,deriv in zip((self.a,self.b,self.c),(da,db,dc)):
            dg=np.einsum('afij,afi->fj',turn[:,ids],deriv*penalty[:,:,None])
            np.add.at(grad,ids,dg)
        loss+=np.sum(self.regular*dot(delta,delta))
        grad+=self.regular[:,None]*delta
        # Neighbouring vertices move together in a small deformation field.
        a,b=self.pairs.T
        diff=delta[a]-delta[b]
        loss+=.0017*float(np.sum(diff*diff))
        np.add.at(grad,a,.0017*diff)
        np.add.at(grad,b,-.0017*diff)
        return .5*loss,grad[:self.count].ravel()

    def solve(self,passes=((.19,64.),(.30,28.),(.39,6.),(.39,0.))):
        start=monotonic()
        x=np.zeros(3*self.count)
        for i,(target,stabilize) in enumerate(passes):
            indices=np.unique(np.linspace(0,len(self.turn)-1,
                              min([8,19,len(self.turn)][min(i,2)],len(self.turn))).astype(int))
            opt=minimize(self.loss,x,args=(target,indices,stabilize),method='L-BFGS-B',
                         jac=True,options={'maxiter':245,'gtol':2.e-6,'ftol':1.e-10})
            print('fit',target,opt.nit,round(float(opt.fun),5),round(monotonic()-start,2),'s',flush=True)
            x=opt.x
        result=self.rest.copy()
        result[:self.count]+=x.reshape(-1,3)
        return result

    def apply(self,b,primitive,result):
        geo=self.geo
        affected=(self.remap>=0)&(self.remap<self.count)
        points=geo.p.copy()
        points[affected]=result[self.remap[affected]]*.001
        a,bp,c=points[geo.tri].transpose(1,0,2)
        surface=np.cross(bp-a,c-a)
        sums=np.zeros((len(self.first),3))
        for corner in geo.tri.T:
            np.add.at(sums,self.group[corner],surface)
        # The jaw and all untouched faces keep their original normals.
        normal=geo.n.copy()
        normal[affected]=unit(.73*geo.n[affected]+.27*unit(sums[self.group[affected]]))
        primitive['attributes']['POSITION']=b.array(points)
        primitive['attributes']['NORMAL']=b.array(normal)


def tailor(b,poses=None,cache=True):
    if poses is None:
        path=CACHE/'rama-poses.json'
        if not path.exists():
            print('Initial fitting in bind pose. Capture Rama with poses.gd and rebuild for the final fit.')
        poses=json.loads(path.read_text(encoding='utf8')) if path.exists() else []
    src=reader(b)
    skin=dict(parts(src))['Skin']
    collar=Collar(src,skin,poses)
    before=collar.report(collar.rest)
    digest=sha256(b'collar5')
    for x in (collar.turn,collar.shift,collar.normal,collar.rest,collar.faces):
        digest.update(norm_bytes(x))
    filename=CACHE/('collar-'+digest.hexdigest()[:18]+'.npy')
    print('Before',before,flush=True)
    if cache and filename.exists():solution=np.load(filename)
    else:
        solution=collar.solve()
        np.save(filename,solution)
    after=collar.report(solution)
    print('After',after,flush=True)
    if after['inverted'] or after['minimum']<.001 or after['max_change_mm']>7.:
        raise RuntimeError('Unstable neckline, inspect the proposed fit')
    collar.apply(b,skin,solution)
    (CACHE/'collar-report.json').write_text(json.dumps(dict(before=before,after=after),indent=2))


if __name__=='__main__':
    source=Source(ART/'road-rama-body.glb')
    b=copy_scene(source)
    tailor(b)
    save(b,CACHE/'collar-preview.glb')
