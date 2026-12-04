"""Preserve local chest and shoulder shape as the source A-pose is fitted to the story rig."""
import argparse
import os
from pathlib import Path
import sys
os.environ.setdefault("OPENBLAS_NUM_THREADS", "1")
import numpy as np
from compile_performance_assets import Source, Builder, ROOT, OUT
from fit_ramayana_anatomy import character_surface
from bake_ramayana_court_fit import compact_body
from bake_ramayana_draw_form import ramp
try:
    from scipy import sparse
    from scipy.sparse.linalg import spsolve
    from scipy.spatial import cKDTree
except ModuleNotFoundError:
    sys.path.insert(0, str(ROOT / "tools/cache/ch123-numerics"))
    from scipy import sparse
    from scipy.sparse.linalg import spsolve
    from scipy.spatial import cKDTree

def normalise(v):
    return v / np.maximum(1e-9, np.linalg.norm(v, axis=-1, keepdims=True))

def registration(sex, muscle):
    source, previous, uv, weights, frames, tri = character_surface(Source(OUT / "rayan.glb"), sex, muscle, registration=True)
    # Weld UV seams for the shape solve, then transfer the result back to split rendering vertices.
    _, ids, welded = np.unique(np.round(source,7), axis=0, return_index=True, return_inverse=True)
    rest, old, weights = source[ids], previous[ids], weights[ids]
    tri = welded[tri]
    edges = np.unique(np.sort(np.concatenate([tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]]),axis=1),axis=0)
    a,b = edges[edges[:,0]!=edges[:,1]].T
    delta = rest[a]-rest[b]
    stiffness = np.clip(.014/np.maximum(.001,np.linalg.norm(delta,axis=1)),.28,4.)
    count = len(rest)
    adjacency = sparse.coo_matrix((np.r_[stiffness,stiffness],(np.r_[a,b],np.r_[b,a])),shape=(count,count)).tocsr()
    degree = np.asarray(adjacency.sum(axis=1)).ravel()
    mass = weights / np.maximum(1e-8,weights.sum(1,keepdims=True))
    field = np.einsum("ij,jkl->ikl",mass,frames)
    # Extract the local rotation so neighboring bones with different twist axes cannot cancel volume.
    u,scales,vt = np.linalg.svd(field)
    handed=np.linalg.det(u@vt)
    u[:,:,-1]*=np.where(handed<0.,-1.,1.)[:,None]
    field=(u*np.clip(scales,.89,1.26)[:,None,:])@vt
    desired = np.einsum("nij,nj->ni",(field[a]+field[b])*.5,delta)
    rhs = np.zeros_like(rest)
    np.add.at(rhs,a,desired*stiffness[:,None])
    np.add.at(rhs,b,-desired*stiffness[:,None])
    x,y,z=old.T
    region = ramp(abs(x),.046,.135)*(1.-ramp(abs(x),.50,.635))*ramp(y,1.13,1.31)*(1.-ramp(y,1.54,1.635))
    anchor = np.maximum(.01,degree) * (.018+(1.-region)**2*1.8)
    matrix=sparse.diags(degree+anchor)-adjacency
    new=spsolve(matrix.tocsc(),rhs+anchor[:,None]*old)
    displacement=(new-old)*region[:,None]
    return previous,displacement[welded],uv

def update(file,ref):
    src=Source(file)
    if src.doc["asset"].get("extras",{}).get("continuousShoulders"):return
    old,delta,uv=ref
    near=cKDTree(old)
    uv_tree=cKDTree(np.c_[old,.095*uv])
    build=Builder()
    build.doc=src.doc
    build.binary=bytearray(src.buffers[0])
    largest=0.
    for prim in build.doc["meshes"][0]["primitives"]:
        mat=build.doc["materials"][prim["material"]]["name"]
        if mat not in {"Skin","Indigo","WovenGold","Drape","WovenBorder","Choli","Beads","Jewellery","TiedFlowers"}:continue
        attr=prim["attributes"]
        p=src.array(attr["POSITION"]).astype(float)
        active=(abs(p[:,0])>.04)&(abs(p[:,0])<.65)&(p[:,1]>1.11)&(p[:,1]<1.645)
        if not active.any():continue
        cloth=mat!="Skin"
        if cloth or "TEXCOORD_0" not in attr:dist,idx=near.query(p[active],k=6)
        else:dist,idx=uv_tree.query(np.c_[p[active],.095*src.array(attr["TEXCOORD_0"])[active]],k=5)
        coeff=1./(.001+dist)**2
        shift=(delta[idx]*coeff[:,:,None]).sum(1)/coeff.sum(1)[:,None]
        shift*= (1.-ramp(dist[:,0],.026,.097))[:,None]
        fitted=p.copy()
        fitted[active]+=shift
        largest=max(largest,np.linalg.norm(shift,axis=1).max())
        tri=src.array(prim["indices"]).reshape(-1,3)
        prior=src.array(attr["NORMAL"])
        # Differential normal transport keeps tailored and anatomical smoothing across their UV seams.
        def geometric(points):
            joined,ix=np.unique(np.round(p,5),axis=0,return_inverse=True)
            faces=points[tri]
            face=np.cross(faces[:,1]-faces[:,0],faces[:,2]-faces[:,0])
            summed=np.zeros_like(joined)
            for i in range(3): np.add.at(summed,ix[tri[:,i]],face)
            return normalise(summed[ix])
        before,after=geometric(p),geometric(fitted)
        orientation=np.where((before*prior).sum(1)<0.,-1.,1.)[:,None]
        normals=normalise(prior+(after-before)*orientation)
        attr["POSITION"]=build.array(fitted)
        attr["NORMAL"]=build.array(normals)
    build.doc["asset"].setdefault("extras",{})["continuousShoulders"]=True
    compact_body(build)
    build.write(file)
    print(file.name,round(largest*1000,2),"mm",flush=True)

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("actors",nargs="*",default=["rama","rama-court","rama-wedding","sita","sita-wedding","lakshmana","bharata","kaikeyi","dasharatha","vishvamitra"])
    args=parser.parse_args()
    refs={}
    for actor in args.actors:
        key=("female",.14) if actor in {"sita","sita-wedding","kaikeyi"} else ("male",.14 if actor in {"vishvamitra","dasharatha"} else .42)
        if key not in refs:refs[key]=registration(*key)
        update(ROOT/"ramayana/actors"/(actor+".glb"),refs[key])

if __name__=="__main__":main()
