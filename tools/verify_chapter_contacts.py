"""Measure the visible skinned surfaces in the first three chapters (run in background Blender)."""
from pathlib import Path
import json
import sys
import numpy as np
from mathutils.bvhtree import BVHTree
sys.path.insert(0,str(Path(__file__).resolve().parent))
from compile_performance_assets import ROOT, Source
from author_forest_pitcher import PROFILE

DATA=ROOT/"tools/cache/ch123-surface-samples.json"
ACTORS=ROOT/"ramayana/actors"
def matrix(value):
    out=np.eye(4)
    out[:3]=np.asarray(value).T
    return out

class Skin:
    def __init__(self,name,side="r",part="hand"):
        s=Source(ACTORS/(name+".glb"));self.names=[s.doc["nodes"][j]["name"] for j in s.doc["skins"][0]["joints"]]
        tags={"hand","thumb","index","middle","pinky","ring"} if part=="hand" else {part}
        chosen=[i for i,n in enumerate(self.names) if n.split("_")[0] in tags and n.endswith("_"+side)]
        self.p=[];self.j=[];self.w=[];self.tri=[];offset=0
        for pr in s.doc["meshes"][0]["primitives"]:
            if s.doc["materials"][pr["material"]]["name"]!="Skin":continue
            a=pr["attributes"];j=s.array(a["JOINTS_0"]);w=s.array(a["WEIGHTS_0"])
            inside=(np.isin(j,chosen)*w).sum(1)>.48
            faces=s.array(pr["indices"]).reshape(-1,3);faces=faces[np.all(inside[faces],axis=1)]
            if not len(faces):continue
            ids,ix=np.unique(faces.ravel(),return_inverse=True)
            self.tri.extend(ix.reshape(-1,3)+offset)
            self.p.extend(s.array(a["POSITION"])[ids]);self.j.extend(j[ids]);self.w.extend(w[ids]);offset+=len(ids)
        self.p=np.c_[self.p,np.ones(len(self.p))]
        self.j=np.asarray(self.j,dtype=int);self.w=np.asarray(self.w)
        self.tri=np.asarray(self.tri,dtype=int)
    def posed(self,frame):
        mats=np.stack([matrix(frame[n]) for n in self.names])
        return (np.einsum("nkij,nj->nki",mats[self.j],self.p)*self.w[:,:,None]).sum(1)[:,:3]

def tree(v,f):
    return BVHTree.FromPolygons(v.tolist(),f.tolist(),all_triangles=True)
def proximity(points,surface):
    rows=[]
    for v in points:
        p,n,_,d=surface.find_nearest(v)
        if p is None:continue
        rows.append((d,np.dot(v-np.asarray(p),np.asarray(n))))
    return np.array(rows)
def interior_distances(points,distances,surface):
    # The wrist is a cropped boundary on these hand meshes. Rays in several
    # directions reject exterior fingers whose nearest triangle faces away.
    rays=np.asarray([[.311,.889,.337],[-.771,.413,.485],[.618,-.572,.540]])
    rays/=np.linalg.norm(rays,axis=1,keepdims=True)
    depths=[]
    for vertex,dist in zip(points,distances):
        if dist<1e-7 or dist>.016:continue
        votes=0
        for direction in rays:
            here=vertex;hits=0
            for _ in range(20):
                hit,_,_,_=surface.ray_cast(here,direction)
                if hit is None:break
                hits+=1;here=np.asarray(hit)+direction*.000025
            votes+=hits%2
        if votes>=2:depths.append(dist)
    return depths

def compare(a,fa,b,fb,both_hands=False):
    A=tree(a,fa);B=tree(b,fb);ab=proximity(a,B);ba=proximity(b,A)
    near=np.vstack((ab,ba));near=near[near[:,0]<.016]
    overlap=len(A.overlap(B))
    result={"gap_mm":0. if overlap else round(1000*min(ab[:,0].min(),ba[:,0].min()),2),
        "crossing_triangles":overlap,"within_6mm":int((near[:,0]<.006).sum()),
        "local_intrusion_mm":round(1000*max(0.,-near[:,1].min()),2) if len(near) and overlap else 0.}
    if both_hands:
        confirmed=(interior_distances(a,ab[:,0],B)+interior_distances(b,ba[:,0],A)) if overlap else []
        result["interior_depth_mm"]=round(max(confirmed,default=0.)*1000,2)
    return result
def prop():
    s=Source(ACTORS/"sandals.glb");v=[];f=[]
    for pr in s.doc["meshes"][0]["primitives"]:
        start=len(v);v.extend(s.array(pr["attributes"]["POSITION"]))
        f.extend(s.array(pr["indices"]).reshape(-1,3)+start)
    return np.c_[v,np.ones(len(v))],np.asarray(f)

def clay_envelope(points):
    # Distance to the outer wheel profile, including its foot and rim plane.
    # This also catches a finger that has passed all the way through the hollow wall.
    profile=np.array(PROFILE[:22])
    outline=np.vstack(([0.,0.],profile,[profile[-1,0],0.]))
    section=np.stack((points[:,1],np.hypot(points[:,0],points[:,2])),axis=1)
    segments=np.diff(outline,axis=0)
    offset=section[:,None,:]-outline[:-1]
    at=np.clip((offset*segments).sum(2)/np.maximum(1e-12,(segments**2).sum(1)),0.,1.)
    nearest=np.sqrt(((offset-at[:,:,None]*segments)**2).sum(2).min(1))
    y=section[:,0]
    inside=(y>0)&(y<profile[-1,0])&(section[:,1]<np.interp(y,profile[:,0],profile[:,1]))
    return np.where(inside,-nearest,nearest)
def main():
    data=json.loads(DATA.read_text());results={}
    for scene in ["vow","promise"]:
        married=scene=="vow";other="sita" if married else "bharata"
        hero=Skin("rama-wedding" if married else "rama-court",part="hand" if married else "index")
        partner=Skin("sita-wedding" if married else "bharata")
        pv,pf=prop()
        records=[]
        for t in data[scene]:
            a=hero.posed(t["rama"])
            if married:
                b=partner.posed(t[other]);f=partner.tri
            else:
                b=(pv@matrix(t["prop"]).T)[:,:3];f=pf
            records.append({"seconds":round(t["time"],2),**compare(a,hero.tri,b,f,both_hands=married)})
        results[scene]=records
    for scene in ["grove","court"]:
        hand=Skin("rama-court" if scene=="court" else "rama",side="l")
        mesh=data[scene+"_handle"]
        vertices=np.asarray(mesh["vertices"])
        faces=np.asarray(mesh["indices"]).reshape(-1,3)
        surface=tree(vertices,faces)
        triangles=vertices[faces]
        normals=np.cross(triangles[:,1]-triangles[:,0],triangles[:,2]-triangles[:,0])
        valid=np.linalg.norm(normals,axis=1)>1e-10
        normals=normals[valid]
        centers=triangles[valid].mean(axis=1)
        normals/=np.linalg.norm(normals,axis=1,keepdims=True)
        normals*=np.sign(((centers-vertices.mean(axis=0))*normals).sum(axis=1))[:,None]
        planes=(centers*normals).sum(axis=1)
        records=[]
        for f in data[scene]:
            x=hand.posed(f["rama"]);m=np.linalg.inv(matrix(f["grip"]))
            local=(np.c_[x,np.ones(len(x))]@m.T)[:,:3]
            # Test all outward planes for the sign. At a bevel or cap edge the normal of
            # only one of the equally close triangles can misclassify an exterior point.
            dist=proximity(local,surface)
            signed=np.where((local@normals.T<=planes+1e-8).all(axis=1),-dist[:,0],dist[:,0])
            records.append({"seconds":round(f["time"],3),"minimum_mm":round(signed.min()*1000,2),
                            "on_grip":int((abs(signed)<.006).sum()),"interior":int((signed<-.006).sum())})
        results[scene]=records
    sole,faces=prop()
    palms=[Skin("bharata",side=side) for side in ("l","r")]
    regency=[]
    for f in data["regent"]:
        seat=matrix(f["prop"]);wood=(sole@seat.T)[:,:3]
        row={"seconds":round(f["time"],2),"sole_above_rails_mm":round((wood[:,1].min()-.775)*1000,2)}
        for side,skin in zip(("l","r"),palms):
            hand=skin.posed(f["bharata"])
            full=compare(hand,skin.tri,wood,faces)
            over=(abs(hand[:,0])<.412)&(abs(hand[:,2]-.565)<.235)
            row[side]={"hand_gap_mm":full["gap_mm"],"crossing":full["crossing_triangles"],"within_6mm":full["within_6mm"],
                       "lowest_over_seat_mm":round((hand[over,1].min()-.722)*1000,2) if np.any(over) else None}
        regency.append(row)
    results["regent"]=regency
    jar=Source(ACTORS/"forest-pitcher.glb")
    primitive=jar.doc["meshes"][0]["primitives"][0]
    clay=jar.array(primitive["attributes"]["POSITION"])
    indices=jar.array(primitive["indices"]).reshape(-1,3)
    palms=[Skin("sita",side=side) for side in ("l","r")]
    support=[]
    for f in data["pitcher"]:
        transform=matrix(f["prop"])
        vessel=(np.c_[clay,np.ones(len(clay))]@transform.T)[:,:3]
        surface=tree(vessel,indices)
        row={"seconds":round(f["time"],2)}
        for side,skin in zip(("l","r"),palms):
            points=skin.posed(f["sita"])
            distances=proximity(points,surface)
            depth=distances[:,0]*np.sign(distances[:,1])
            local=(np.c_[points,np.ones(len(points))]@np.linalg.inv(transform).T)[:,:3]
            outside=clay_envelope(local)*np.linalg.norm(transform[:3,0])
            row[side]={"nearest_gap_mm":round(float(1000*max(0,depth.min())),2),
                       "deepest_crossing_mm":round(float(-1000*min(0,depth.min())),2),
                       "outer_envelope_crossing_mm":round(float(-1000*min(0,outside.min())),2),
                       "within_6mm":int((abs(depth)<.006).sum())}
        support.append(row)
    results["pitcher"]=support
    tip=Skin("rama",side="r",part="index")
    read=[]
    for f in data["read"]:
        v=tip.posed(f["rama"])
        contact=v[v[:,1].argmin()]
        read.append({"seconds":round(f["time"],3),"lowest_index_mm":round(contact[1]*1000,2),
                     "index_xz_m":np.round(contact[[0,2]],4).tolist()})
    results["read"]=read
    out=ROOT/"tools/cache/ch123-surface-contacts.json"
    out.write_text(json.dumps(results,indent=1))
    for scene in ("grove","court"):
        if min(r["minimum_mm"] for r in results[scene]) < -6.:
            raise ValueError(scene+" bow grip passes through the hand by more than 6 mm")
    joined=[row for row in results["vow"] if row["seconds"]>=1.61]
    if max(r["gap_mm"] for r in joined)>4 or max(r["interior_depth_mm"] for r in joined)>4:
        raise ValueError("Wedding hand contact changed during the held gesture")
    for sample in support:
        for side in ("l","r"):
            contact=sample[side]
            if contact["nearest_gap_mm"]>4. or contact["outer_envelope_crossing_mm"]>5.:
                raise ValueError(f"Pitcher hand contact changed at {sample['seconds']} s on the {side} side")
    for scene in ["vow","promise","grove","court"]:
        q=results[scene]
        print(scene,[(row["seconds"],round(row.get("gap_mm",row.get("minimum_mm",0)),1),row.get("within_6mm",row.get("on_grip")),row.get("local_intrusion_mm",row.get("interior"))) for row in q[::3]])
    print("regent",regency[24:30:2],"reading",read[14:18:2])
if __name__=="__main__":main()
