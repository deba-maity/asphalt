"""Join clipped blouse panels and sew a narrow woven band to both cuffs and the neckline."""
from collections import defaultdict
from copy import deepcopy
import os
os.environ.setdefault("OPENBLAS_NUM_THREADS","1")
import numpy as np
from compile_performance_assets import ROOT, Source, Builder
from register_chapter_shoulders import sparse,cKDTree
from scipy.sparse.csgraph import connected_components
from bake_ramayana_court_fit import compact_body
from tailor_road_wrappings import WIDTHS

ACTORS=ROOT/"ramayana/actors"
def unit(x):
    return x/np.maximum(1e-9,np.linalg.norm(x,axis=-1,keepdims=True))

def read(s,prims):
    attrs=defaultdict(list);faces=[];start=0
    for pr in prims:
        if pr.get("targets"):raise ValueError("Unexpected shape on blouse")
        a=pr["attributes"]
        for key,v in a.items():attrs[key].append(s.array(v))
        tri=s.array(pr["indices"]).reshape(-1,3)
        faces.append(tri+start);start+=len(attrs["POSITION"][-1])
    return {k:np.concatenate(rows) for k,rows in attrs.items()},np.concatenate(faces)

def store(b,pr,attrs,faces):
    for k,val in attrs.items():
        ty,component=WIDTHS[k]
        if k=="COLOR_0" and val.shape[1]==3:ty="VEC3"
        pr["attributes"][k]=b.array(val,ty,component)
    pr["indices"]=b.array(faces.ravel(),"SCALAR",5123)

def boundary_loops(d,tri):
    p,uv=d["POSITION"],d["TEXCOORD_0"]
    # Both seam halves retain the same tailor's UV coordinates. Disambiguate the
    # front and back of the blouse at the same height before welding their borders.
    keys=np.c_[np.round(uv,4),np.round(p[:,2],2)]
    _,ids,weld=np.unique(keys,axis=0,return_index=True,return_inverse=True)
    welded=weld[tri]
    edges=np.sort(np.concatenate([welded[:,[0,1]],welded[:,[1,2]],welded[:,[2,0]]]),axis=1)
    e,n=np.unique(edges,axis=0,return_counts=True);e=e[n==1]
    u=np.unique(e)
    graph=sparse.coo_matrix((np.ones(len(e)),e.T),shape=(len(ids),)*2)
    _,labels=connected_components(graph,directed=False)
    loops=[ids[u[labels[u]==k]] for k in np.unique(labels[u])]
    return [q for q in loops if len(q)>33 and p[q,1].mean()>1.32]

def knit(d,ring,kind):
    p=d["POSITION"][ring];n=d["NORMAL"][ring];center=p.mean(0)
    angle=np.arctan2(p[:,0]-center[0],p[:,2]-center[2]) if kind=="neck" else np.arctan2(p[:,1]-center[1],p[:,2]-center[2])
    order=np.argsort(angle);p=p[order];n=n[order];angle=angle[order];ring=ring[order]
    count=80 if kind=="neck" else 56
    samples=np.linspace(-np.pi,np.pi,count,endpoint=False)
    # Average the original signed outline around each sample before stiff thread is added.
    difference=np.angle(np.exp(1j*(samples[:,None]-angle[None,:])))
    bary=np.exp(-.5*(difference/(.109 if kind=="neck" else .138))**2)
    bary/=bary.sum(1,keepdims=True)
    p=bary@p;n=unit(bary@n)
    tangent=unit(np.roll(p,-1,axis=0)-np.roll(p,1,axis=0))
    along=unit(np.cross(tangent,n))
    desired=np.array([0,-1,0]) if kind=="neck" else np.array([-np.sign(center[0]),0,0])
    along*=np.where((along*desired).sum(1)<0,-1.,1.)[:,None]
    # The edge bridges a few millimetres of skin and cloth. The wider part sits on fabric.
    rows=[(-.004,.0022),(-.002,.0044),(.001,.0047),(.003,.0030),(.009,.0031),(.012,.0042),(.014,.0032)] if kind!="neck" else [(-.002,.0020),(-.0003,.0037),(.002,.0034),(.007,.0028),(.009,.0037),(.0105,.0025)]
    pos=[];norm=[];uv=[];color=[];weights=[];joints=[];faces=[]
    joint_count=int(d["JOINTS_0"].max())+1
    mass=np.zeros((len(ring),joint_count))
    for k in range(4):np.add.at(mass,(np.arange(len(ring)),d["JOINTS_0"][ring,k]),d["WEIGHTS_0"][ring,k])
    mass=bary@mass
    j=np.argsort(-mass,axis=1,kind="stable")[:,:4]
    w=np.take_along_axis(mass,j,axis=1);w/=np.maximum(.001,w.sum(1,keepdims=True))
    for off,height in rows:
        q=p+along*off+n*height
        # Repeat a small figured border at the scale of hand weaving.
        groove=.64 if off<0 else (.82 if off>.010 else 1.)
        for k in range(count+1):
            h=k%count;pos.append(q[h]);norm.append(n[h]);joints.append(j[h]);weights.append(w[h])
            uv.append([k/count*2.0,(off+.004)/.018])
            color.append([groove,.94*groove,.78*groove,1.])
    for r in range(len(rows)-1):
        for k in range(count):
            a=r*(count+1)+k;b=a+count+1
            faces.extend([[a,b,a+1],[a+1,b,b+1]])
    return {"POSITION":pos,"NORMAL":norm,"TEXCOORD_0":uv,"COLOR_0":color,"JOINTS_0":joints,"WEIGHTS_0":weights},np.asarray(faces)

def build(name):
    file=ACTORS/(name+".glb");s=Source(file)
    if s.doc["asset"].get("extras",{}).get("chapterEmbroidery"):return
    b=Builder();b.doc=deepcopy(s.doc);b.binary=bytearray(s.buffers[0])
    prims=b.doc["meshes"][0]["primitives"];labels=b.doc["materials"];groups=defaultdict(list)
    for pr in prims:groups[labels[pr["material"]]["name"]].append(pr)
    blouse,tri=read(s,groups["Choli"]);edging,edge_tri=read(s,groups["WovenBorder"])
    p=blouse["POSITION"]
    loops=boundary_loops(blouse,tri);seen=set()
    for loop in sorted(loops,key=lambda q:-len(q)):
        middle=p[loop].mean(0)
        kind="neck" if abs(middle[0])<.15 else ("left" if middle[0]>0 else "right")
        if kind in seen:continue
        seen.add(kind);extra,faces=knit(blouse,loop,kind)
        faces=faces+len(edging["POSITION"])
        for key,values in extra.items():
            values=np.asarray(values)
            if key=="COLOR_0":values=values[:,:edging[key].shape[1]]
            edging[key]=np.vstack((edging[key],values))
        edge_tri=np.vstack((edge_tri,faces))
    if len(seen)!=3:raise RuntimeError("Unfinished neckline or cuff on "+name+" "+str(seen))
    store(b,groups["WovenBorder"][0],edging,edge_tri)
    for label in ["Skin","Choli"]:
        group=groups[label];d,indices=(blouse,tri) if label=="Choli" else read(s,group)
        store(b,group[0],d,indices)
        for extra in group[1:]:prims.remove(extra)
    b.doc["asset"].setdefault("extras",{})["chapterEmbroidery"]=1
    compact_body(b);b.write(file)
if __name__=="__main__":
    for id in ("sita","sita-wedding","kaikeyi"):build(id)
