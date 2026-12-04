"""Seat the upper drapes, hems and neck ornaments on the refitted chapter actors."""
import numpy as np
from register_chapter_shoulders import cKDTree, normalise
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from bake_ramayana_court_fit import compact_body
from bake_ramayana_draw_form import ramp
from compile_performance_assets import ROOT, Source, Builder
from fit_chapter_poses import CAST, transport_normals

def components(points,tris):
    welded,ix=np.unique(np.round(points,5),axis=0,return_inverse=True)
    t=ix[tris]
    pairs=np.concatenate([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]])
    count,labels=connected_components(coo_matrix((np.ones(len(pairs)),pairs.T),shape=(len(welded),)*2),directed=False)
    return labels[ix]

class Skin:
    def __init__(self,source):
        pts=[];normals=[];joints=[];weights=[];indices=[]
        n=0
        for prim in source.doc["meshes"][0]["primitives"]:
            name=source.doc["materials"][prim["material"]]["name"]
            if name not in ["Skin","Choli"]:continue
            a=prim["attributes"]; p=source.array(a["POSITION"]); tri=source.array(prim["indices"]).reshape(-1,3)
            center=p[tri].mean(1)
            tri=tri[(center[:,1]>.925)&(center[:,1]<1.64)&(abs(center[:,0])<.37)]
            indices.append(tri+n); n+=len(p)
            pts.append(p);normals.append(source.array(a["NORMAL"]))
            joints.append(source.array(a["JOINTS_0"]));weights.append(source.array(a["WEIGHTS_0"]))
        self.p=np.concatenate(pts); self.n=np.concatenate(normals)
        self.j=np.concatenate(joints);self.w=np.concatenate(weights)
        self.tri=np.concatenate(indices)
        self.tree=cKDTree(self.p[self.tri].mean(1))

    def nearest(self,points):
        _,cand=self.tree.query(points,k=20)
        tri=self.tri[cand]; f=self.p[tri]
        p=points[:,None,:]
        a,b,c=f[:,:,0],f[:,:,1],f[:,:,2]
        ab=b-a;ac=c-a;ap=p-a
        dot=lambda l,r:(l*r).sum(-1)
        v00,v01,v11,v02,v12=dot(ab,ab),dot(ab,ac),dot(ac,ac),dot(ab,ap),dot(ac,ap)
        det=np.maximum(1e-14,v00*v11-v01*v01)
        v=(v11*v02-v01*v12)/det;w=(v00*v12-v01*v02)/det;u=1.-v-w
        bary=np.stack([u,v,w],axis=-1)
        q=(f*bary[:,:,:,None]).sum(2)
        dist=np.where(bary.min(-1)>=0.,dot(q-p,q-p),np.inf)
        for i,k in [(0,1),(1,2),(2,0)]:
            start=f[:,:,i];d=f[:,:,k]-start
            t=np.clip(dot(p-start,d)/np.maximum(1e-14,dot(d,d)),0,1)
            q=start+d*t[:,:,None];error=dot(q-p,q-p)
            better=error<dist
            bv=np.zeros_like(bary);bv[:,:,i]=1.-t;bv[:,:,k]=t
            bary=np.where(better[:,:,None],bv,bary)
            dist=np.minimum(dist,error)
        row=np.arange(len(points));best=np.argmin(dist,axis=1)
        bary=bary[row,best];ids=tri[row,best]
        hit=(self.p[ids]*bary[:,:,None]).sum(1)
        n=normalise((self.n[ids]*bary[:,:,None]).sum(1))
        return hit,n,ids,bary

def seat(file):
    source=Source(file)
    if source.doc["asset"].get("extras",{}).get("seatedUttariya"):return
    body=Skin(source)
    b=Builder();b.doc=source.doc;b.binary=bytearray(source.buffers[0])
    nskin=len(b.doc["skins"][0]["joints"])
    fixed=0;prior=[];final=[]
    surfaces=b.doc["meshes"][0]["primitives"]
    for prim in surfaces[:]:
        name=b.doc["materials"][prim["material"]]["name"]
        if file.stem=="rama-court" and name in ["Leather","Fletching"]:
            surfaces.remove(prim)
            continue
        if name not in ["Drape","Indigo","WovenGold","WovenBorder","Jewellery","Beads"]:continue
        a=prim["attributes"];p=source.array(a["POSITION"]).astype(float);tri=source.array(prim["indices"]).reshape(-1,3)
        labels=components(p,tri)
        if file.stem=="rama-court" and name=="WovenGold":
            # The travel quiver and its four bronze fittings are set aside in the hall.
            keep=np.ones(len(tri),dtype=bool)
            for part in np.unique(labels[tri[:,0]]):
                points=p[labels==part]
                if points[:,2].max()<-.057 and points[:,2].min()<-.168 and np.ptp(points[:,1])<.15:
                    keep&=labels[tri[:,0]]!=part
            tri=tri[keep]
            prim["indices"]=b.array(tri.ravel(),"SCALAR",5123)
        original_j=source.array(a["JOINTS_0"]);original_w=source.array(a["WEIGHTS_0"])
        j,w=original_j.copy(),original_w.copy();q=p.copy()
        for label in np.unique(labels[tri[:,0]]):
            select=labels==label;co=p[select];lo,hi=co.min(0),co.max(0)
            sash=(name in ["Drape","Indigo","WovenGold","WovenBorder"] and lo[1]<1.20 and hi[1]>1.34 and lo[0]<-.09 and hi[0]>.078)
            ornament=(name in ["Jewellery","Beads"] and lo[1]>1.40 and hi[1]<1.59 and max(abs(lo[0]),abs(hi[0]))<.15)
            if not (sash or ornament):continue
            tiny=ornament and (hi-lo).max()<.031
            probe=co.mean(0,keepdims=True) if tiny else co.copy()
            if sash:
                top=ramp(probe[:,1],1.446,1.602)
                probe[:,0]+=.054*top
                probe[:,1]-=.020*top
            hit,normal,ids,t=body.nearest(probe)
            gap=np.linalg.norm(hit-probe,axis=1)
            if sash:
                sel_uv=source.array(a["TEXCOORD_0"])[select]
                clearance=.0125+.003*np.cos(sel_uv[:,1]*np.pi*10)
                if name in ["WovenGold","WovenBorder"]:clearance+=.003
            else:clearance=np.full(len(probe),.007 if tiny else .0041)
            correction=hit+normal*clearance[:,None]-(co.mean(0,keepdims=True) if tiny else co)
            if not tiny:
                _,near=cKDTree(co).query(co,k=min(9 if ornament else 5,len(co)))
                correction=correction*.47+correction[near].mean(1)*.53
            gain=1. if ornament else (.86*ramp(co[:,1],1.03,1.15)+.12)
            q[select]+=correction*(gain if np.isscalar(gain) else gain[:,None])
            mass=np.zeros((len(probe),nskin))
            np.add.at(mass,(np.arange(len(probe))[:,None,None],body.j[ids]),body.w[ids]*t[:,:,None])
            if tiny: mass=np.tile(mass,(select.sum(),1))
            existing=np.zeros_like(mass)
            np.add.at(existing,(np.arange(len(mass))[:,None],j[select]),w[select])
            amount=.94 if ornament else (.77+.19*ramp(co[:,1],1.40,1.56))[:,None]
            mass=existing*(1.-amount)+mass*amount
            rank=np.argsort(-mass,axis=1,kind="stable")[:,:4];m=np.take_along_axis(mass,rank,axis=1)
            j[select]=rank;w[select]=m/np.maximum(1e-8,m.sum(1,keepdims=True))
            fixed+=len(co);prior.extend(gap)
            new_hit,_,_,_=body.nearest(q[select]);final.extend(np.linalg.norm(q[select]-new_hit,axis=1))
        if np.all(q==p):continue
        a["POSITION"]=b.array(q);a["NORMAL"]=b.array(transport_normals(p,q,tri,source.array(a["NORMAL"])))
        a["JOINTS_0"]=b.array(j,"VEC4",5123);a["WEIGHTS_0"]=b.array(w,"VEC4")
    b.doc["asset"].setdefault("extras",{})["seatedUttariya"]=True
    compact_body(b);b.write(file)
    print(file.stem,fixed,"fabric/ornament vertices, median separation mm",round(float(np.median(prior)*1000),1),round(float(np.median(final)*1000),1),flush=True)

if __name__=="__main__":
    import sys
    for id in (sys.argv[1:] or CAST): seat(ROOT/"ramayana/actors"/(id+".glb"))
