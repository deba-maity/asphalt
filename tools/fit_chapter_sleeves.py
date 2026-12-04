"""Fit the stitched blouse as an anatomical surface across the chapter cast's acted arm poses."""
import json
import os
os.environ.setdefault("OPENBLAS_NUM_THREADS","1")
import numpy as np
from compile_performance_assets import ROOT, OUT, Builder, Source
from fit_chapter_poses import Reference, matrix_array, deform, solve_fit, transport_normals
from register_chapter_shoulders import cKDTree
from bake_ramayana_draw_form import ramp
from bake_ramayana_court_fit import compact_body
from seat_chapter_cloth import components

DIR=ROOT/"ramayana/actors"
CACHE=ROOT/"tools/cache/ch123-tailoring"
FEMALE=["sita","sita-wedding","kaikeyi"]

def closest_cut(ref,p,uv):
    # The tailor recorded both horizontal coordinates and height in the procedural blouse UV.
    # They preserve original MakeHuman correspondences even where earlier fits moved its sleeve.
    lookup=np.c_[ref.bind[:,0]*2.2+.1*ref.bind[:,2],-2.*ref.bind[:,1],.26*ref.bind[:,2]]
    query=np.c_[uv,.26*p[:,2]]
    d,ids=cKDTree(lookup).query(query,k=7)
    w=(d+.0006)**-2.8
    return ids,w/w.sum(1)[:,None]

def weighted(samples,ids,weights):
    return (samples[:,ids]*weights[None,:,:,None]).sum(2)

def move_sleeve(name,ref,poses,goals):
    path=DIR/(name+".glb");s=Source(path)
    if s.doc["asset"].get("extras",{}).get("chapterSleeves"):return
    CACHE.mkdir(exist_ok=True,parents=True)
    (CACHE/path.name).write_bytes(path.read_bytes())
    b=Builder();b.doc=s.doc;b.binary=bytearray(s.buffers[0])
    names=[s.doc["nodes"][j]["name"] for j in s.doc["skins"][0]["joints"]]
    mats=np.stack([matrix_array(pose,names) for pose in poses])
    diffs=[];olds=[];effects=[]
    for pr in b.doc["meshes"][0]["primitives"]:
        mat=b.doc["materials"][pr["material"]]["name"]
        if mat not in ["Skin","Choli"]:continue
        a=pr["attributes"];p=s.array(a["POSITION"]).astype(float)
        j=s.array(a["JOINTS_0"]).astype(int);w=s.array(a["WEIGHTS_0"]).astype(float);n=s.array(a["NORMAL"])
        dose=ramp(abs(p[:,0]),.045,.108)*(1-ramp(abs(p[:,0]),.401,.49))*ramp(p[:,1],1.206,1.32)*(1-ramp(p[:,1],1.579,1.627))
        active=dose>.003
        if not active.any():continue
        uv=s.array(a["TEXCOORD_0"])[active];pp=p[active]
        if mat=="Choli":
            ids,coeff=closest_cut(ref,pp,uv)
        else:
            near,valid=ref.correspondence(pp,uv)
            active[np.where(active)[0][~valid]]=False
            if not active.any():continue
            ids=near[valid,None];coeff=np.ones_like(ids,float);pp=p[active]
        desired=weighted(goals,ids,coeff)
        if mat=="Choli":
            # The free fabric has two millimetres of ease over the arm, then rolls into the cuff.
            ease=.0024+.0019*np.exp(-((abs(pp[:,0])-.337)/.019)**2)
            desired+=n[active][None,:,:]*ease[None,:,None]
        raw=(ref.w[ref.split[ids]]*coeff[:,:,None]).sum(1)
        mass=np.zeros((len(pp),len(names)))
        for i,nm in enumerate(ref.names):mass[:,names.index(nm)]=raw[:,i]
        initial=np.zeros_like(mass);np.add.at(initial,(np.arange(len(pp))[:,None],j[active]),w[active])
        mass=.64*mass+.36*initial
        for side in ["r","l"]:
            arm=names.index("upperarm_"+side);support=names.index("Bend_upperarm_"+side);clavicle=names.index("clavicle_"+side)
            inside=(pp[:,0]<0) if side=="r" else (pp[:,0]>0)
            flank=ramp(abs(pp[:,0]),.09,.18)*(1.-ramp(abs(pp[:,0]),.25,.38))*inside
            borrowed=mass[:,arm]*(.24*flank)
            mass[:,arm]-=borrowed;mass[:,support]+=borrowed
        jnew=np.argsort(-mass,axis=1,kind="stable")[:,:4]
        wnew=np.take_along_axis(mass,jnew,axis=1);wnew/=np.maximum(.0001,wnew.sum(1,keepdims=True))
        base=deform(mats[:,j[active]],pp,w[active])
        adjusted,ww=solve_fit(mats[:,jnew],pp,wnew,desired)
        shade=dose[active,None];nextp=p.copy();nextp[active]+=(adjusted-pp)*shade
        nextw=initial*(1.-shade)
        np.add.at(nextw,(np.arange(len(pp))[:,None],jnew),ww*shade)
        ji=np.argsort(-nextw,axis=1,kind="stable")[:,:4];wi=np.take_along_axis(nextw,ji,axis=1)
        wi/=np.maximum(.001,wi.sum(1,keepdims=True))
        final=deform(mats[:,ji],nextp[active],wi)
        use=dose[active]>.8
        if use.any():
            olds.extend(np.linalg.norm((base-desired)[:,use],axis=2).ravel())
            diffs.extend(np.linalg.norm((final-desired)[:,use],axis=2).ravel())
        j[active]=ji;w[active]=wi
        tri=s.array(pr["indices"]).reshape(-1,3)
        effects.append((p[active],nextp[active]-pp,ji,wi))
        a["POSITION"]=b.array(nextp);a["NORMAL"]=b.array(transport_normals(p,nextp,tri,n));a["JOINTS_0"]=b.array(j,"VEC4",5123);a["WEIGHTS_0"]=b.array(w,"VEC4")
    # Bind the dress edge and flower strand to the corrected cloth beneath it.
    src,delta,ji,wi=[np.concatenate(value,axis=0) for value in zip(*effects)]
    near=cKDTree(src)
    for pr in b.doc["meshes"][0]["primitives"]:
        material=b.doc["materials"][pr["material"]]["name"]
        if material not in ["Drape","WovenBorder","TiedFlowers","Jewellery"]:continue
        a=pr["attributes"];p=s.array(a["POSITION"]).astype(float);n=s.array(a["NORMAL"])
        j=s.array(a["JOINTS_0"]).astype(int);w=s.array(a["WEIGHTS_0"]).astype(float)
        tri=s.array(pr["indices"]).reshape(-1,3)
        eligible=(p[:,1]>1.26)&(p[:,1]<1.575)&(abs(p[:,0])>.053)&(abs(p[:,0])<.38)
        if not eligible.any():continue
        points=p[eligible];dist,idx=near.query(points,k=5);coeff=(dist+.003)**-2;coeff/=coeff.sum(1)[:,None]
        alpha=((1.-ramp(dist[:,0],.014,.074))*ramp(points[:,1],1.26,1.36)*(1-ramp(points[:,1],1.54,1.575)))[:,None]
        q=p.copy();q[eligible]+=(delta[idx]*coeff[:,:,None]).sum(1)*alpha
        mass=np.zeros((len(points),len(names)))
        np.add.at(mass,(np.arange(len(points))[:,None],j[eligible]),w[eligible]*(1.-alpha))
        for k in range(idx.shape[1]):
            np.add.at(mass,(np.arange(len(points))[:,None],ji[idx[:,k]]),wi[idx[:,k]]*coeff[:,k,None]*alpha)
        rank=np.argsort(-mass,axis=1,kind="stable")[:,:4];wt=np.take_along_axis(mass,rank,axis=1)
        j[eligible]=rank;w[eligible]=wt/np.maximum(.001,wt.sum(1,keepdims=True))
        a["POSITION"]=b.array(q);a["NORMAL"]=b.array(transport_normals(p,q,tri,n));a["JOINTS_0"]=b.array(j,"VEC4",5123);a["WEIGHTS_0"]=b.array(w,"VEC4")
    b.doc["asset"].setdefault("extras",{})["chapterSleeves"]=1
    compact_body(b);b.write(path)
    print(name,"sleeve & adjoining skin p95",round(np.quantile(olds,.95)*1000,2),"->",round(np.quantile(diffs,.95)*1000,2),"mm")

if __name__=="__main__":
    samples=json.loads((ROOT/"tools/cache/ch123-posed-bodies.json").read_text())
    ref=Reference(Source(OUT/"rayan.glb"),"female",.14)
    poses=[x["bones"]for k in ["kaikeyi","sita-wedding","rama-wedding","janaka","bharata"] for x in samples[k]]
    goals=np.stack([ref.target(p)for p in poses])
    for id in FEMALE:move_sleeve(id,ref,poses,goals)
