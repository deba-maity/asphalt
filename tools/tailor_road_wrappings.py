"""Fit the two travelling companions with divided cotton, complete shins and a moving front fold."""
import os
os.environ.setdefault("OPENBLAS_NUM_THREADS","1")
from copy import deepcopy
import numpy as np
from compile_performance_assets import ROOT, OUT, Builder, Source
from fit_ramayana_anatomy import character_surface
from bake_ramayana_court_fit import compact_body
from seat_chapter_cloth import components
from forge_trial_costumes import Part
from register_chapter_shoulders import cKDTree

ACTORS=ROOT/"ramayana/actors"
WIDTHS={"POSITION":("VEC3",5126),"NORMAL":("VEC3",5126),"TEXCOORD_0":("VEC2",5126),"COLOR_0":("VEC4",5126),"JOINTS_0":("VEC4",5123),"WEIGHTS_0":("VEC4",5126)}

def build(id):
    elder=id=="vishvamitra"
    file=ACTORS/(id+".glb")
    s=Source(file)
    if s.doc["asset"].get("extras",{}).get("travellingCotton"):return
    b=Builder();b.doc=deepcopy(s.doc);b.binary=bytearray(s.buffers[0])
    skin=b.doc["skins"][0];nodes=b.doc["nodes"]
    names=[nodes[n]["name"] for n in skin["joints"]]
    rest=list(np.linalg.inv(s.array(skin["inverseBindMatrices"]).reshape(-1,4,4).transpose(0,2,1)))
    anatomy=Source(OUT/"rayan.glb")
    v,n,uv,j,w,f=character_surface(anatomy,"male",.14 if elder else .42)
    orig=[anatomy.doc["nodes"][i]["name"] for i in anatomy.doc["skins"][0]["joints"]]
    j=np.asarray([names.index(k) for k in orig])[j]
    nearest=cKDTree(v)
    def hem_bone(side):
        name="TravelHem"+side.upper();parent=names.index("calf_"+side)
        global_rest=rest[parent].copy()
        local=np.linalg.inv(rest[parent])@global_rest
        i=len(nodes);nodes.append({"name":name,"matrix":local.T.ravel().tolist()})
        nodes[skin["joints"][parent]].setdefault("children",[]).append(i)
        skin["joints"].append(i);names.append(name);rest.append(global_rest)
        return len(names)-1
    hems={s:hem_bone(s) for s in ("l","r")}
    skin["inverseBindMatrices"]=b.array(np.linalg.inv(np.stack(rest)).transpose(0,2,1).reshape(-1,16),"MAT4")
    def extract(pr,mask):
        a=pr["attributes"];tri=s.array(pr["indices"]).reshape(-1,3)
        ids,ind=np.unique(tri[mask].ravel(),return_inverse=True)
        return {k:s.array(ix)[ids] for k,ix in a.items()},ind.reshape(-1,3)
    def write(pr,d,faces):
        for key,array in d.items():
            typ,component=WIDTHS[key]
            if key=="COLOR_0" and array.shape[1]==3:typ="VEC3"
            pr["attributes"][key]=b.array(array,typ,component)
        pr["indices"]=b.array(np.asarray(faces).ravel(),"SCALAR",5123)
    def append(d,first,extra,faces):
        off=len(d["POSITION"])
        for k in d:
            x=extra[k]
            if k=="COLOR_0" and d[k].shape[1]==3:x=x[:,:3]
            d[k]=np.concatenate((d[k],x))
        return np.concatenate((first,faces+off))
    materials=b.doc["materials"];prims=b.doc["meshes"][0]["primitives"]
    part_by_name={materials[p["material"]]["name"]:p for p in prims}
    body=part_by_name["Skin"];p=s.array(body["attributes"]["POSITION"]);tri=s.array(body["indices"]).reshape(-1,3)
    part,faces=extract(body,p[tri,1].mean(1)>.50)
    # Replace the original feet and the hidden gap above them with one continuous
    # anatomical surface. The cut edge is inside each gathered cuff.
    keep=v[f,1].mean(1)<(.344 if elder else .407)
    ids,ind=np.unique(f[keep].ravel(),return_inverse=True)
    sample={"POSITION":v[ids],"NORMAL":n[ids],"TEXCOORD_0":uv[ids],"JOINTS_0":j[ids],"WEIGHTS_0":w[ids],
            "COLOR_0":np.tile([.94,.94,.94,1.],(len(ids),1))}
    faces=append(part,faces,sample,ind.reshape(-1,3));write(body,part,faces)
    base=.238 if elder else .332
    fabrics={"Drape":Part(),"WovenBorder":Part()}
    for sign in [-1,1]:
        def ring(u,margin=0.):
            y=base+(.997-base)*u
            cx=sign*np.interp(y,[base,.56,.80,1.0],[.180,.174,.153,.112])
            rx=np.interp(u,[0,.10,.30,.52,.77,1],[.063,.087,.108,.135,.139,.119])
            rz=np.interp(u,[0,.12,.40,.65,.86,1],[.073,.093,.108,.145,.162,.140])
            points=[]
            for a in np.linspace(0,np.pi*2,49):
                slope=sign*(3.4*u+1.3*np.sin(np.pi*u))
                gather=.012*np.sin(8*a+slope)+.005*np.sin(13*a-2*u)
                gather*=.35+.65*np.sin(.2+np.pi*.79*u)
                tuck=.018*max(0,np.cos(a))**5*np.sin(np.pi*u)
                edge=(.022*np.sin(a+sign*.6)+.009*np.cos(2*a))*(1-u)
                points.append([cx+(rx+gather+margin)*np.sin(a),y+edge,-.024+(rz+gather+tuck+margin)*np.cos(a)])
            return points
        fabrics["Drape"].grid([ring(u) for u in np.linspace(0,1,24)],0,closed=True)
        for a,c in ((.019,.043),(.060,.069)):
            fabrics["WovenBorder"].grid([ring(a,.0016),ring(c,.0016)],0,closed=True)
    # A gathered waist remains continuous above the separate leg wraps.
    def waistband(y):
        return [[(.209+.006*np.sin(11*a))*np.sin(a),y+.004*np.sin(a+.3),
                -.018+(.153+.008*np.sin(14*a))*np.cos(a)] for a in np.linspace(0,np.pi*2,61)]
    fabrics["Drape"].grid([waistband(y) for y in [.922,.945,.974,1.010,1.046]],0,closed=True)
    # The diagonal folded end crosses the thigh, with narrow ribs that catch grazing light.
    def pleats(t):
        y=(.484 if elder else .526)+(1.027-(.484 if elder else .526))*t
        half=.046+.060*np.sin(np.pi*.74*t)
        cx=.078-.166*t+.018*np.sin(t*np.pi)
        return [[cx+half*u,y+.027*(1-t)*np.cos(u*2.4),
                 .128+.042*np.sin(t*np.pi*.81)-.024*u*u+.009*np.cos((u+1)*np.pi*4.5)*(.46+.54*t)] for u in np.linspace(-1,1,23)]
    fabrics["Drape"].grid([pleats(t) for t in np.linspace(0,1,21)],0,outward=(0,0,1))
    fabrics["WovenBorder"].grid([(np.array(pleats(t))+[0,0,.0013]).tolist() for t in [.012,.033]],0,outward=(0,0,1))
    for mat,cloth in fabrics.items():
        pr=part_by_name[mat];a=pr["attributes"];p=s.array(a["POSITION"]);tri=s.array(pr["indices"]).reshape(-1,3)
        labels=components(p,tri)
        low={u for u in np.unique(labels) if p[labels==u,1].min()<.37 and p[labels==u,1].max()<1.09}
        part,old=extract(pr,~np.isin(labels[tri[:,0]],list(low)))
        pos=np.asarray(cloth.verts);_,match=nearest.query(pos,k=1)
        joint=j[match].copy();weight=w[match].copy()
        # The hanging hem gets a small inertial component on the corresponding calf.
        dist=np.clip((.59-pos[:,1])/.32,0,1)
        influence=np.zeros((len(pos),len(names)))
        for k in range(4):np.add.at(influence,(np.arange(len(pos)),joint[:,k]),weight[:,k])
        gain=.68*dist
        influence*=1.-gain[:,None]
        influence[np.arange(len(pos)),np.where(pos[:,0]>0,hems['l'],hems['r'])]+=gain
        joint=np.argsort(-influence,axis=1,kind="stable")[:,:4]
        weight=np.take_along_axis(influence,joint,1);weight/=np.maximum(.001,weight.sum(1,keepdims=True))
        weave=.92+.06*np.cos(np.asarray(cloth.uv)[:,0]*np.pi*12)
        extra={"POSITION":pos,"NORMAL":np.asarray(cloth.normals),"TEXCOORD_0":np.asarray(cloth.uv),"JOINTS_0":joint,
               "WEIGHTS_0":weight,"COLOR_0":np.c_[weave,weave,weave,np.ones(len(pos))]}
        faces=append(part,old,extra,np.asarray(cloth.indices).reshape(-1,3));write(pr,part,faces)
    b.doc["asset"].setdefault("extras",{})["travellingCotton"]=1
    compact_body(b);b.write(file)
if __name__=="__main__":
    for identity in ("lakshmana","vishvamitra"):build(identity)
