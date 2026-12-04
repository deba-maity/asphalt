"""Fit MakeHuman's CC0 anatomical surface and native hand weights to the shared motion rig."""
from functools import lru_cache
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter
from fetch_ramayana_anatomy import CACHE

def normalized(v):
    return v/max(np.linalg.norm(v),1e-8)

def oriented(axis,guide):
    x=normalized(axis)
    z=guide-x*np.dot(x,guide)
    if np.linalg.norm(z)<.02:
        z=np.array([0.,1.,0.])-x*x[1]
    z=normalized(z)
    return np.stack((x,np.cross(z,x),z),axis=1)

@lru_cache(maxsize=1)
def geometry():
    co=[];uv=[];groups={};faces=[];selected=""
    for line in (CACHE/"base.obj").read_text().splitlines():
        row=line.split()
        if not row:continue
        if row[0]=="v":co.append([float(a) for a in row[1:4]])
        elif row[0]=="vt":uv.append([float(row[1]),1-float(row[2])])
        elif row[0]=="g":selected=row[1]
        elif row[0]=="f":
            corners=[tuple(int(k)-1 for k in v.split("/")[:2]) for v in row[1:]]
            groups.setdefault(selected,set()).update(v[0] for v in corners)
            if selected=="body":
                for i in range(1,len(corners)-1):faces.append([corners[0],corners[i],corners[i+1]])
    return np.array(co),np.array(uv),groups,np.array(faces)

def character_surface(target,sex="male",muscle=.42,*,registration=False,affine_frames=False):
    co,uv,groups,faces=geometry()
    co=co.copy()
    identity={"asian":.48,"african":.29,"caucasian":.23}
    paths=[(f"{ancestry}-{sex}-young",weight) for ancestry,weight in identity.items()]
    paths.append((f"universal-{sex}-young-maxmuscle-averageweight",muscle))
    for name,value in paths:
        offset=np.loadtxt(CACHE/(name+".target"),comments="#")
        if offset.size:co[offset[:,0].astype(int)]+=offset[:,1:]*value
    co*=.1
    rig=json.loads((CACHE/"rig.json").read_text())
    weight_file=json.loads((CACHE/"weights.json").read_text())["weights"]
    names=[target.doc["nodes"][i]["name"] for i in target.doc["skins"][0]["joints"]]
    inverse=target.array(target.doc["skins"][0]["inverseBindMatrices"]).reshape(-1,4,4).transpose(0,2,1)
    centres=np.linalg.inv(inverse)[:,:3,3]
    renamed=lambda n:{"head":"Head","Root":"root"}.get(n,n)
    joints={n:centres[i] for i,n in enumerate(names)}
    def landmark(description):
        if "cube_name" in description:return co[list(groups[description["cube_name"]])].mean(0)
        if "vertex_indices" in description:return co[description["vertex_indices"]].mean(0)
        x,y,z=description["default_position"]
        return np.array([x,z,-y])
    original={renamed(n):landmark(b["head"]) for n,b in rig.items()}
    matrix=np.zeros((len(co),len(names)),dtype=np.float32)
    frames=np.zeros((len(names),3,3)) if registration else None
    offsets=np.zeros((len(names),3)) if affine_frames else None
    positions=np.zeros_like(co)
    for label,items in weight_file.items():
        if not items:continue
        tag=renamed(label)
        j=names.index(tag)
        weights=np.array(items)
        idx=weights[:,0].astype(int)
        matrix[idx,j]=weights[:,1]
        a=original[tag];b=joints[tag]
        endings={"pelvis":"spine_01","spine_01":"spine_02","spine_02":"spine_03","spine_03":"neck_01","neck_01":"Head"}
        for side in ["l","r"]:
            for parent,child in [("clavicle","upperarm"),("upperarm","lowerarm"),("lowerarm","hand"),("hand","middle_01"),("thigh","calf"),("calf","foot"),("foot","ball")]:
                endings[parent+"_"+side]=child+"_"+side
            for digit in ["thumb","index","middle","ring","pinky"]:
                for k in range(1,3):endings[f"{digit}_0{k}_{side}"]=f"{digit}_0{k+1}_{side}"
        end=endings.get(tag)
        if end:
            arrow=original[end]-a;direction=joints[end]-b
        else:
            arrow=landmark(rig[label]["tail"])-a
            if tag=="Head":direction=np.array([0.,.19,.012])
            elif tag.startswith("ball"):direction=np.array([0.,-.018,.078])
            else:
                leaf=tag.replace("03","04_leaf")
                direction=joints.get(leaf,b+arrow)-b
        guide=np.array([0.,0.,1.])
        goal_guide=guide
        if tag.startswith(("foot","ball")):
            guide=goal_guide=np.array([1.,0.,0.])
        elif tag.startswith(("hand","thumb","index","middle","ring","pinky","lowerarm")):
            side=tag[-1]
            guide=normalized(original["index_01_"+side]-original["pinky_01_"+side])
            goal_guide=normalized(joints["index_01_"+side]-joints["pinky_01_"+side])
        elif tag.startswith("clavicle"):
            guide=goal_guide=np.array([0.,1.,0.])
        src=oriented(arrow,guide);dest=oriented(direction,goal_guide)
        ratio=np.clip(np.linalg.norm(direction)/max(.001,np.linalg.norm(arrow)),.46,1.53)
        width=.93 if tag.startswith(("clavicle","upperarm","lowerarm","hand")) else .99
        warp=dest@np.diag([ratio,width,width])@src.T
        if registration:frames[j]=warp
        if affine_frames:offsets[j]=b-warp@a
        # Neck, scalp and face are removed on Rama under his separately animated portrait.
        placed=(co[idx]-a)@warp.T+b
        positions[idx]+=placed*weights[:,1,None]
    total=matrix.sum(1)
    ok=total>.001
    positions[ok]/=total[ok,None]
    ids=np.argsort(-matrix,axis=1)[:,:4]
    mass=np.take_along_axis(matrix,ids,axis=1)
    mass/=np.maximum(.000001,mass.sum(1)[:,None])
    uvpairs,inv=np.unique(faces.reshape(-1,2),axis=0,return_inverse=True)
    tris=inv.reshape(-1,3)
    p_idx=uvpairs[:,0]
    if registration:
        result=(co[p_idx], positions[p_idx], uv[uvpairs[:,1]], matrix[p_idx], frames, tris)
        return (*result,offsets) if affine_frames else result
    normals=np.zeros_like(co)
    triples=faces[:,:,0]
    tri=positions[triples]
    cross=np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0])
    for i in range(3):np.add.at(normals,triples[:,i],cross)
    normals/=np.maximum(1e-8,np.linalg.norm(normals,axis=1,keepdims=True))
    return positions[p_idx],normals[p_idx],uv[uvpairs[:,1]],ids[p_idx],mass[p_idx],tris

def skin_maps(dest,sex="male",stem="skin"):
    path=next((CACHE/"system"/"skins"/("young_asian_"+sex)).glob("*.png"))
    im=Image.open(path).convert("RGB").resize((1536,1536),Image.Resampling.LANCZOS)
    im.save(dest/(stem+".webp"),quality=93,method=5)
    src=np.asarray(im.convert("L"),dtype=float)/255.
    fine=src-np.asarray(im.convert("L").filter(ImageFilter.GaussianBlur(3.0)),dtype=float)/255.
    dy,dx=np.gradient(fine*3.2)
    vectors=np.stack([-dx,dy,np.ones_like(dx)],axis=2)
    vectors/=np.linalg.norm(vectors,axis=2,keepdims=True)
    Image.fromarray(np.uint8((vectors*.5+.5)*255.)).save(dest/(stem+"-normal.webp"),quality=93)
