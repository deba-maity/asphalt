"""Locate each fitted sole's heel and toe in its actual inverse-bind coordinate frame."""
import json
import numpy as np
from compile_performance_assets import Source, ROOT

def main():
    out={}
    for actor in ("rama","hanuman"):
        body=Source(ROOT/f"ramayana/actors/{actor}.glb")
        skin=body.doc["skins"][0]
        names=[body.doc["nodes"][i]["name"] for i in skin["joints"]]
        inv=body.array(skin["inverseBindMatrices"]).reshape(-1,4,4).transpose(0,2,1)
        rows={}
        for side in ("l","r"):
            foot=names.index("foot_"+side)
            ball=names.index("ball_"+side)
            candidates=[]
            for prim in body.doc["meshes"][0]["primitives"]:
                att=prim["attributes"]
                pts=body.array(att["POSITION"])
                weights=body.array(att["WEIGHTS_0"])
                joints=body.array(att["JOINTS_0"])
                inside=(weights*np.isin(joints,[foot,ball])).sum(1)>.44
                candidates.extend(pts[inside])
            pts=np.unique(np.round(candidates,5),axis=0)
            for label,j,bottom in (("heel",foot,False),("toe",ball,True)):
                edge=pts[:,2]
                part=pts[edge>=np.quantile(edge,.8)] if bottom else pts[edge<=np.quantile(edge,.2)]
                base=part[part[:,1]<=np.quantile(part[:,1],.15)].mean(0)
                local=inv[j]@np.r_[base,1.]
                rows[label+"_"+side]=[names[j],local[:3].round(6).tolist()]
        out[actor]=rows
    (ROOT/"tools/cache/ramayana-human/soles.json").write_text(json.dumps(out,indent=2))
    print(json.dumps(out))

if __name__=="__main__":
    main()