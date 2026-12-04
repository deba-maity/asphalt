"""Sample the distance from each wedding bloom to the dressed, posed torso in Blender background."""
import json,sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
from verify_chapter_contacts import Source,ROOT,ACTORS,matrix,tree,np

def surfaces(src,materials,pose):
    nodes=[src.doc["nodes"][i]["name"] for i in src.doc["skins"][0]["joints"]]
    transforms=np.array([matrix(pose[name]) for name in nodes])
    vertices=[];faces=[];rest=[];offset=0
    for pr in src.doc["meshes"][0]["primitives"]:
        if src.doc["materials"][pr["material"]]["name"] not in materials:continue
        a=pr["attributes"];p=src.array(a["POSITION"]);j=src.array(a["JOINTS_0"]);w=src.array(a["WEIGHTS_0"])
        points=np.einsum('vbij,vj,vb->vi',transforms[j],np.c_[p,np.ones(len(p))],w)[:,:3]
        vertices.extend(points);rest.extend(p);faces.extend(src.array(pr["indices"]).reshape(-1,3)+offset);offset+=len(p)
    return np.asarray(vertices),np.asarray(faces),np.asarray(rest)

def test():
    takes=json.loads((ROOT/'tools/cache/ch123-surface-samples.json').read_text())['vow']
    report={}
    for id in ("sita","rama"):
        s=Source(ACTORS/(id+"-wedding.glb"))
        records=[]
        for sample in takes:
            body,f,_=surfaces(s,["Skin","Choli","Drape","Indigo","WovenBorder","WovenGold"],sample[id])
            geom=tree(body,f)
            flowers,_,rest=surfaces(s,["TiedFlowers"],sample[id])
            near=[]
            # Flower geometry is already weighted. Use regularly spaced surface samples to
            # include the individual petals as well as the outline near the shoulders.
            for v in flowers[::5]:
                q,n,_,d=geom.find_nearest(v)
                near.append(d if n.dot(v-q)>=0 else -d)
            near=np.asarray(near)*1000
            records.append({"seconds":round(sample["time"],2),"p05_mm":round(float(np.quantile(near,.05)),1),
                "p50_mm":round(float(np.median(near)),1),"p95_mm":round(float(np.quantile(near,.95)),1),"max_mm":round(float(near.max()),1)})
        report[id]=records
    out=ROOT/"tools/cache/ch123-wedding-flowers.json";out.write_text(json.dumps(report,indent=2))
    print("FLOWER_CONTACT",report)
    for identity,rows in report.items():
        if max(row["p95_mm"] for row in rows)>30 or max(row["max_mm"] for row in rows)>39:
            raise ValueError(identity+" has detached flowers in the vow")

if __name__=="__main__":test()
