"""Bake shoulder volume from dual-quaternion skinning at Rama's fully drawn pose."""
import json
import os
from pathlib import Path
import numpy as np
from compile_performance_assets import ROOT, Source, Builder

def multiply(a,b):
    v=a[...,:3]*b[...,3:]+b[...,:3]*a[...,3:]+np.cross(a[...,:3],b[...,:3])
    return np.concatenate((v,a[...,3:]*b[...,3:]-(a[...,:3]*b[...,:3]).sum(-1,keepdims=True)),axis=-1)

def quaternion(r):
    # Largest eigenvector is stable at half turns as well as near the identity.
    k=np.empty((4,4))
    k[:3,:3]=r+r.T-np.eye(3)*r.trace()
    k[3,:3]=k[:3,3]=[r[2,1]-r[1,2],r[0,2]-r[2,0],r[1,0]-r[0,1]]
    k[3,3]=r.trace()
    return np.linalg.eigh(k)[1][:,-1]

def ramp(x,a,b):
    t=np.clip((x-a)/(b-a),0,1)
    return t*t*(3-2*t)

def main():
    path=ROOT/"ramayana/actors/rama.glb"
    src=Source(path)
    mesh=src.doc["meshes"][0]
    if mesh.get("extras",{}).get("targetNames"):
        raise ValueError("Rebuild the neutral Rama mesh before baking its draw corrective")
    pose=json.loads((Path(os.environ["APPDATA"])/"RamayanaBowAndBough/pose-deformation.json").read_text())["WoodlandShot_1.62"]
    mats=np.asarray([pose[src.doc["nodes"][j]["name"]] for j in src.doc["skins"][0]["joints"]]).transpose(0,2,1)
    qr=np.asarray([quaternion(m[:,:3]) for m in mats])
    qd=multiply(np.c_[mats[:,:,3],np.zeros(len(mats))],qr)*.5
    build=Builder()
    build.doc=src.doc
    build.binary=bytearray(src.buffers[0])
    results=[]
    for prim in mesh["primitives"]:
        attr=prim["attributes"]
        p=src.array(attr["POSITION"])
        j=src.array(attr["JOINTS_0"])
        w=src.array(attr["WEIGHTS_0"])[:,:,None]
        transform=(mats[j]*w[:,:,:,None]).sum(1)
        linear=np.einsum("nij,nj->ni",transform[:,:,:3],p)+transform[:,:,3]
        signs=np.sign(np.einsum("nij,nj->ni",qr[j],qr[j[np.arange(len(j)),w[:,:,0].argmax(1)]]))
        signed=w*np.where(signs[:,:,None]<0,-1,1)
        real=(qr[j]*signed).sum(1)
        norm=np.linalg.norm(real,axis=1)[:,None]
        real/=norm
        dual=(qd[j]*signed).sum(1)/norm
        dual-=real*(dual*real).sum(1,keepdims=True)
        con=real*[-1,-1,-1,1]
        rigid=multiply(multiply(real,np.c_[p,np.zeros(len(p))]),con)[:,:3]+2*multiply(dual,con)[:,:3]
        ax=abs(p[:,0])
        region=ramp(ax,.075,.17)*(1-ramp(ax,.38,.54))*ramp(p[:,1],1.18,1.33)*(1-ramp(p[:,1],1.54,1.63))
        # Keep hand sockets, the arrow, waist and cord binding in their original frames.
        if prim["material"] not in (0,1,2,3):region[:]=0
        dif=(rigid-linear)*region[:,None]
        dif*=np.minimum(1.,.023/np.maximum(1e-8,np.linalg.norm(dif,axis=1)))[:,None]
        delta=np.einsum("nij,nj->ni",np.linalg.pinv(transform[:,:,:3]),dif)
        prim["targets"]=[{"POSITION":build.array(delta)}]
        tri=src.array(prim["indices"]).ravel().reshape(-1,3)
        focus=region[tri].mean(1)>.48
        if focus.any():
            tri=tri[focus]
            def area(points):
                a,b,c=points[tri].transpose(1,0,2)
                return np.linalg.norm(np.cross(b-a,c-a),axis=1)*.5
            ref=area(p);valid=ref>.000004
            corrected=linear+dif
            results.append({"material":src.doc["materials"][prim["material"]]["name"],"triangles":int(valid.sum()),
                            "area_ratio_p10_linear":round(float(np.percentile(area(linear)[valid]/ref[valid],10)),4),
                            "area_ratio_p10_corrected":round(float(np.percentile(area(corrected)[valid]/ref[valid],10)),4),
                            "area_ratio_p90_linear":round(float(np.percentile(area(linear)[valid]/ref[valid],90)),4),
                            "area_ratio_p90_corrected":round(float(np.percentile(area(corrected)[valid]/ref[valid],90)),4),
                            "max_offset_mm":round(float(np.linalg.norm(dif,axis=1).max()*1000),2)})
    mesh["extras"]={"targetNames":["DrawForm"]}
    mesh["weights"]=[0.]
    build.write(path)
    (ROOT/"source_assets/ramayana-draw-form.json").write_text(json.dumps({"pose":"WoodlandShot 1.62 s","surfaces":results},indent=2))
    print(json.dumps(results))

if __name__=="__main__":main()