"""Fit articulated braids and the Mithila flower garlands on the chapter performers."""
from pathlib import Path
import numpy as np
from compile_performance_assets import ROOT, Builder, Source
from bake_ramayana_court_fit import compact_body
from bake_ramayana_draw_form import ramp
from author_ramayana_wedding import front_depth
from seat_chapter_cloth import Skin
from forge_trial_costumes import Part

ACTORS=ROOT/"ramayana/actors"
def build(id):
    file=ACTORS/(id+".glb");s=Source(file)
    if s.doc["asset"].get("extras",{}).get("chapterTrimmings"):return
    b=Builder();b.doc=s.doc;b.binary=bytearray(s.buffers[0])
    skin=b.doc["skins"][0];nodes=b.doc["nodes"]
    names=[nodes[n]["name"] for n in skin["joints"]]
    rest=list(np.linalg.inv(s.array(skin["inverseBindMatrices"]).reshape(-1,4,4).transpose(0,2,1)).astype(float))
    def bone(name,parent,at):
        i=names.index(parent)
        global_rest=np.eye(4);global_rest[:3,3]=at
        local=np.linalg.inv(rest[i])@global_rest
        index=len(nodes)
        nodes[skin["joints"][i]].setdefault("children",[]).append(index)
        nodes.append({"name":name,"matrix":local.T.ravel().tolist()});skin["joints"].append(index)
        rest.append(global_rest);names.append(name)
        return len(names)-1
    prims=b.doc["meshes"][0]["primitives"];mats=b.doc["materials"]
    hair=next((p for p in prims if mats[p["material"]]["name"]=="Hair"),None)
    if hair and id.startswith(("sita","kaikeyi")):
        a=hair["attributes"];p=s.array(a["POSITION"])
        select=(p[:,1]<1.654)&(p[:,2]<-.026)
        if select.sum()>25:
            ids=[];previous="Head"
            low,high=np.quantile(p[select,1],[.012,.94])
            anchors=[min(1.639,high+.023),*np.linspace(high-.043,low+.058,2)]
            for name,y in zip(["BraidNape","BraidMiddle","BraidEnd"],anchors):
                subset=p[select&(abs(p[:,1]-y)<.035)]
                if not len(subset):subset=p[select]
                center=np.median(subset,axis=0);center[1]=y
                ids.append(bone(name,previous,center));previous=name
            joints=s.array(a["JOINTS_0"]).astype(int);weights=s.array(a["WEIGHTS_0"]).astype(float)
            v=p[select];influence=np.zeros((len(v),len(names)))
            np.add.at(influence,(np.arange(len(v))[:,None],joints[select]),weights[select])
            for joint,y in zip(ids,anchors):
                gain=(1-ramp(v[:,1],y-.059,y+.017))*(1-ramp(v[:,2],-.030,-.012))
                influence*=1.-gain[:,None];influence[:,joint]+=gain
            rank=np.argsort(-influence,axis=1,kind="stable")[:,:4];mass=np.take_along_axis(influence,rank,axis=1)
            joints[select]=rank;weights[select]=mass/np.maximum(.001,mass.sum(1,keepdims=True))
            a["JOINTS_0"]=b.array(joints,"VEC4",5123);a["WEIGHTS_0"]=b.array(weights,"VEC4")
    if id.endswith("-wedding"):
        flowers=next(pr for pr in prims if mats[pr["material"]]["name"]=="TiedFlowers")
        prims.remove(flowers)
        # Project onto the dressed front, including the sewn-over fold at each collarbone.
        tris=[]
        for pr in prims:
            if mats[pr["material"]]["name"] not in ["Skin","Drape","Choli","Indigo","WovenBorder","WovenGold"]:continue
            p=s.array(pr["attributes"]["POSITION"]);tri=s.array(pr["indices"]).reshape(-1,3)
            xyz=p[tri];c=xyz.mean(1);tris.extend(xyz[(c[:,1]>1.19)&(c[:,1]<1.59)&(abs(c[:,0])<.19)&(c[:,2]>0)])
        tris=np.asarray(tris)
        body=Skin(s)
        path=[]
        for t in np.linspace(-1,1,123):
            x=.108*np.sin(t*np.pi*.61);y=1.242+.310*abs(t)**1.63
            path.append([x,y,front_depth(tris,x,y)+.0086])
        path=np.array(path)
        for _ in range(3):path[1:-1,2]=path[1:-1,2]*.48+(path[:-2,2]+path[2:,2])*.26
        tail=[]
        for ang in np.linspace(0,np.pi,57)[1:-1]:
            t=ang/np.pi;x=path[-1,0]*np.cos(ang)
            z=path[-1,2]*(1.-t)+path[0,2]*t-.106*np.sin(ang)
            y=1.552+.018*np.sin(ang)
            tail.append([x,y,z])
        closed=np.vstack([path,tail,path[0]])
        length=np.r_[0,np.cumsum(np.linalg.norm(np.diff(closed,axis=0),axis=1))]
        locations=np.linspace(0,length[-1],69,endpoint=False)
        centers=np.stack([np.interp(locations,length,closed[:,i]) for i in range(3)],axis=1)
        chain=bone("GarlandEnd","spine_03",(0.,1.511,.080))
        pts=[];norm=[];cols=[];index=[];sites=[]
        def add(part,color,center):
            start=len(pts);positions=np.asarray(part.verts)
            pts.extend(positions);norm.extend(part.normals);index.extend(np.asarray(part.indices)+start)
            rgb=np.asarray(color)
            tint=.71+.29*ramp(positions[:,1],positions[:,1].min(),positions[:,1].max()+.00001)
            cols.extend(rgb[None,:]*tint[:,None]);sites.extend(np.tile(center,(len(positions),1)))
        yarn=Part();yarn.tube(closed,.0033,0,sides=5)
        pts.extend(yarn.verts);norm.extend(yarn.normals);index.extend(yarn.indices);cols.extend([(.42,.22,.079)]*len(yarn.verts));sites.extend(yarn.verts)
        for i,c in enumerate(centers):
            radial=np.linspace(0,2*np.pi,15)
            marigold=i%13 in [3,4,5] or i in [23,24,25]
            color=(.84,.285,.032) if marigold else (.91,.819,.640)
            size=.0142 if marigold else .0117
            rows=[]
            for h in [-.94,-.41,.19,.71,.98]:
                petals=(1.+(.17 if marigold else .13)*np.cos(7*radial+i*.72+h*.65))
                ring=size*np.sqrt(1.-h*h)*petals
                rows.append(np.c_[c[0]+np.cos(radial)*ring,c[1]+.82*h*size+np.sin(7*radial+i)*.0017,
                                   c[2]+np.sin(radial)*ring])
            bud=Part();bud.grid(rows,0,closed=True);add(bud,color,c)
            if i%4==0:
                leaf=Part();sgn=1 if i%8 else -1
                leaf.grid([[c+[-.002,0,.003],c+[.002,0,.003]],[c+[sgn*.008,-.012,-.001],c+[sgn*.016,-.007,.001]],
                           [c+[sgn*.019,-.018,0],c+[sgn*.020,-.018,0]]],0,outward=[0,0,1])
                add(leaf,(.098,.233,.085),c)
        # For each flower all petals receive one attachment. They can turn together without
        # tearing apart when the bride tilts her shoulders or Rama lowers his chin.
        spots,rev=np.unique(np.round(sites,5),axis=0,return_inverse=True)
        _,_,verts,bary=body.nearest(spots)
        mass=np.zeros((len(spots),len(names)))
        np.add.at(mass,(np.arange(len(spots))[:,None,None],body.j[verts]),body.w[verts]*bary[:,:,None])
        portion=(1-ramp(spots[:,1],1.263,1.455))*.74
        mass*=1.-portion[:,None];mass[:,chain]+=portion
        ranks=np.argsort(-mass,axis=1,kind="stable")[:,:4];ww=np.take_along_axis(mass,ranks,axis=1);ww/=np.maximum(.001,ww.sum(1,keepdims=True))
        attrs={"POSITION":b.array(pts),"NORMAL":b.array(norm),"COLOR_0":b.array(np.clip(cols,0,1)),
               "JOINTS_0":b.array(ranks[rev],"VEC4",5123),"WEIGHTS_0":b.array(ww[rev],"VEC4")}
        prims.append({"material":flowers["material"],"attributes":attrs,"indices":b.array(index,"SCALAR",5123)})
    skin["inverseBindMatrices"]=b.array(np.linalg.inv(np.stack(rest)).transpose(0,2,1).reshape(-1,16),"MAT4")
    b.doc["asset"].setdefault("extras",{})["chapterTrimmings"]=1
    compact_body(b);b.write(file)
if __name__=="__main__":
    for name in ["sita","sita-wedding","kaikeyi","rama-wedding"]:build(name)
