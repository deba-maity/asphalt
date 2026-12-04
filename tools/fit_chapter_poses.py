"""Fit ordinary four-weight chapter skins to a continuous anatomical surface in acted poses.

The source anatomy is in an A-pose and the action skeleton rests with horizontal arms.
Transforming through those two binds in succession pinches the anterior deltoid. Instead,
map the original surface straight into each sampled acting pose, integrate its local shape,
then fit the shipped bind positions and influences to those solved examples offline.
"""
import argparse
import json
import os
os.environ.setdefault("OPENBLAS_NUM_THREADS","1")
import numpy as np
from compile_performance_assets import ROOT, OUT, Source, Builder
from register_chapter_shoulders import sparse, spsolve, cKDTree, normalise
from fit_ramayana_anatomy import character_surface
from bake_ramayana_court_fit import compact_body
from bake_ramayana_draw_form import ramp

ACTORS=ROOT/"ramayana/actors"
EXAMPLES=ROOT/"tools/cache/ch123-posed-bodies.json"
CAST=["rama","rama-court","rama-wedding","bharata","sita-wedding","sita","kaikeyi","vishvamitra","dasharatha","lakshmana"]

def region(xyz):
    x,y,z=xyz.T
    return (ramp(abs(x),.040,.112)*(1.-ramp(abs(x),.49,.64))*
            ramp(y,1.15,1.31)*(1.-ramp(y,1.57,1.645)))

def unit_frames(frames):
    u,scale,vt=np.linalg.svd(frames)
    u[:,:,-1]*=np.where(np.linalg.det(u@vt)<0.,-1.,1.)[:,None]
    return (u*np.clip(scale,.88,1.22)[:,None,:])@vt

def matrix_array(pose,names):
    return np.asarray([pose[n] for n in names],dtype=float).transpose(0,2,1)

class Reference:
    def __init__(self,body,sex,muscle):
        raw,self.bind,self.uv,w,frames,tri,offsets=character_surface(body,sex,muscle,registration=True,affine_frames=True)
        _,ix,self.split=np.unique(np.round(raw,7),axis=0,return_index=True,return_inverse=True)
        self.raw=raw[ix]
        self.neutral=self.bind[ix]
        self.w=w[ix]/np.maximum(.000001,w[ix].sum(1,keepdims=True))
        self.names=[body.doc["nodes"][j]["name"] for j in body.doc["skins"][0]["joints"]]
        self.frames=frames
        self.off=offsets
        self.n=len(self.raw)
        tri=self.split[tri]
        edges=np.unique(np.sort(np.concatenate([tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]]),axis=1),axis=0)
        self.a,self.b=edges[edges[:,0]!=edges[:,1]].T
        a,b=self.a,self.b
        self.edge=self.raw[a]-self.raw[b]
        self.stiff=np.clip(.015/np.maximum(.001,np.linalg.norm(self.edge,axis=1)),.28,4.)
        g=sparse.coo_matrix((np.tile(self.stiff,2),(np.r_[a,b],np.r_[b,a])),shape=(self.n,self.n)).tocsr()
        deg=np.asarray(g.sum(1)).ravel()
        self.active=region(self.neutral)
        self.anchor=np.maximum(.01,deg)*(.011+1.6*(1.-self.active)**2)
        self.system=(sparse.diags(deg+self.anchor)-g).tocsc()
        self.uv_lookup=cKDTree(self.uv)
        self.tree=cKDTree(self.bind)

    def target(self,pose):
        m=matrix_array(pose,self.names)
        r=m[:,:,:3]@self.frames
        off=np.einsum("nij,nj->ni",m[:,:,:3],self.off)+m[:,:,3]
        average=(self.w@r.reshape(-1,9)).reshape(-1,3,3)
        direct=np.einsum("nij,nj->ni",average,self.raw)+self.w@off
        field=unit_frames(average)
        edge=np.einsum("nij,nj->ni",(field[self.a]+field[self.b])*.5,self.edge)
        rhs=np.zeros_like(self.raw)
        np.add.at(rhs,self.a,edge*self.stiff[:,None])
        np.add.at(rhs,self.b,-edge*self.stiff[:,None])
        integrated=spsolve(self.system,rhs+self.anchor[:,None]*direct)
        return (direct+(integrated-direct)*self.active[:,None])[self.split]

    def correspondence(self,p,uv):
        # The base OBJ's unique UVs survive fitting and simplification on the bare skin.
        dist,ind=self.uv_lookup.query(uv,k=8)
        cost=dist*65.+np.linalg.norm(self.bind[ind]-p[:,None,:],axis=2)
        take=cost.argmin(1)
        near=ind[np.arange(len(p)),take]
        reliable=(dist[np.arange(len(p)),take]<.002)&(np.linalg.norm(self.bind[near]-p,axis=1)<.12)
        return near,reliable

def simplex(v):
    u=np.sort(v,axis=1)[:,::-1]
    shifted=(np.cumsum(u,axis=1)-1.)/np.arange(1,v.shape[1]+1)
    k=(u>shifted).sum(1).clip(1)-1
    return np.maximum(0.,v-shifted[np.arange(len(v)),k,None])

def deform(mat,pts,weights):
    transforms=np.einsum("tnkij,nk->tnij",mat,weights)
    return np.einsum("tnij,nj->tni",transforms[:,:,:,:3],pts)+transforms[:,:,:,3]

def solve_fit(mat,p0,w0,goals):
    p=p0.copy()
    w=w0.copy()
    identity=np.eye(3)
    for _ in range(4):
        a=np.einsum("tnkij,nk->tnij",mat,w)
        basis=a[:,:,:,:3]
        gram=np.einsum("tnij,tnik->njk",basis,basis)
        rhs=np.einsum("tnij,tni->nj",basis,goals-a[:,:,:,3])
        p=np.linalg.solve(gram+.23*identity,(rhs+.23*p0)[:,:,None])[:,:,0]
        displacement=p-p0
        p=p0+displacement*np.minimum(1.,.088/np.maximum(.00001,np.linalg.norm(displacement,axis=1)))[:,None]
        sites=np.einsum("tnkij,nj->tnki",mat[:,:,:,:,:3],p)+mat[:,:,:,:,3]
        sites-=goals[:,:,None,:]
        normal=np.einsum("tnki,tnji->nkj",sites,sites)
        # Projected least squares with a prior for nearly coincident guides.
        penalty=.008
        lip=np.maximum(.001,np.linalg.norm(normal,axis=(1,2))+penalty)
        for _ in range(18):
            grad=np.einsum("nij,nj->ni",normal,w)+penalty*(w-w0)
            w=simplex(w-grad/lip[:,None])
    return p,w

def transport_normals(xyz,fitted,tri,prior):
    _,ix=np.unique(np.round(xyz,5),axis=0,return_inverse=True)
    def surface(points):
        x=points[tri]
        normal=np.cross(x[:,1]-x[:,0],x[:,2]-x[:,0])
        shared=np.zeros((ix.max()+1,3))
        for k in range(3):np.add.at(shared,ix[tri[:,k]],normal)
        return normalise(shared[ix])
    a,b=surface(xyz),surface(fitted)
    return normalise(prior+(b-a)*np.where((a*prior).sum(1)<0.,-1.,1.)[:,None])

def solve_actor(id,ref,examples,target_shapes,report):
    file=ACTORS/(id+".glb")
    source=Source(file)
    if source.doc["asset"].get("extras",{}).get("chapterPoseFit"):return
    build=Builder()
    build.doc=source.doc
    build.binary=bytearray(source.buffers[0])
    names=[build.doc["nodes"][j]["name"] for j in build.doc["skins"][0]["joints"]]
    matrices=np.stack([matrix_array(pose,names) for pose in examples])
    before,after=[],[]
    body_samples=[]
    for primitive in build.doc["meshes"][0]["primitives"]:
        name=build.doc["materials"][primitive["material"]]["name"]
        if name not in {"Skin","Choli","Drape","WovenBorder","Indigo","WovenGold","Jewellery"}:continue
        a=primitive["attributes"]
        p=source.array(a["POSITION"]).astype(float)
        gain=region(p)
        active=gain>.005
        if not active.any():continue
        fitted=p.copy()
        j=source.array(a["JOINTS_0"])
        w=source.array(a["WEIGHTS_0"]).astype(float)
        w0=w.copy()
        if name=="Skin":
            near,valid=ref.correspondence(p,source.array(a["TEXCOORD_0"]))
            active&=valid
            if not active.any():continue
            m=matrices[:,j[active]]
            base=deform(m,p[active],w[active])
            goal=target_shapes[:,near[active]]
            difference=goal-base
            length=np.linalg.norm(difference,axis=2)
            # Keep the measured correspondence close to its anatomical neighborhood.
            goal=base+difference*np.minimum(1.,.13/np.maximum(.00001,length))[:,:,None]
            new,weights=solve_fit(m,p[active],w[active],goal)
            alpha=gain[active,None]
            fitted[active]+=(new-p[active])*alpha
            w[active]+=(weights-w[active])*alpha
            final=deform(m,fitted[active],w[active])
            before.extend(np.linalg.norm(base-goal,axis=2)[:,alpha[:,0]>.45].ravel())
            after.extend(np.linalg.norm(final-goal,axis=2)[:,alpha[:,0]>.45].ravel())
            body_samples.append((p[active],fitted[active]-p[active],j[active],w[active]-w0[active]))
        elif body_samples:
            original,shift,bodyj,dw=[np.concatenate(s,axis=0) for s in zip(*body_samples)]
            dist,near=cKDTree(original).query(p[active],k=6)
            coeff=1/(dist+.004)**2
            coeff/=coeff.sum(1,keepdims=True)
            mix=(1.-ramp(dist[:,0],.030,.105))*gain[active]
            fitted[active]+=(shift[near]*coeff[:,:,None]).sum(1)*mix[:,None]
            # Duplicate tailored vertices on a sleeve edge should inherit the same weight adjustment.
            for corner in range(4):
                bound=j[active,corner]
                delta=np.where(bound[:,None,None]==bodyj[near],dw[near],0.).sum(2)
                w[active,corner]+=(delta*coeff).sum(1)*mix
            w[active]=simplex(w[active])
        else:continue
        tri=source.array(primitive["indices"]).reshape(-1,3)
        a["POSITION"]=build.array(fitted)
        a["NORMAL"]=build.array(transport_normals(p,fitted,tri,source.array(a["NORMAL"])))
        a["WEIGHTS_0"]=build.array(w,"VEC4")
    if not before:raise ValueError("No skin correspondences on "+id)
    print(id,"median / 95th skin residual mm:",np.round(np.quantile(before,[.5,.95])*1000,2),"->",np.round(np.quantile(after,[.5,.95])*1000,2),flush=True)
    if report:return
    build.doc["asset"].setdefault("extras",{})["chapterPoseFit"]=1
    compact_body(build)
    build.write(file)

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("cast",nargs="*",default=CAST)
    parser.add_argument("--measure",action="store_true")
    args=parser.parse_args()
    takes=json.loads(EXAMPLES.read_text())
    source=Source(OUT/"rayan.glb")
    groups={}
    for id in args.cast:
        if id=="rama": sample=[*takes["rama"],*takes["rama-court"][2:6]]
        elif id in {"sita","sita-wedding","kaikeyi"}:sample=[*takes["sita-wedding"],*takes["bharata"][0:2],*takes["rama-court"][5:]]
        else:sample=[*takes["bharata"],*takes["rama-court"],*takes["rama-wedding"]]
        male=id not in {"sita","sita-wedding","kaikeyi"}
        key=(male,.14 if not male or id in {"dasharatha","vishvamitra"} else .42,tuple((s["take"],s["time"]) for s in sample))
        if key not in groups:
            reference=Reference(source,"male" if male else "female",key[1])
            poses=[c["bones"] for c in sample]
            goals=np.stack([reference.target(p) for p in poses])
            groups[key]=reference,poses,goals
        solve_actor(id,*groups[key],args.measure)

if __name__=="__main__":main()
