"""Seat the lower edge of each scanned portrait inside the articulated costume collar."""
from pathlib import Path
import numpy as np
from bake_ramayana_draw_form import ramp
from compile_performance_assets import ROOT, Builder, Source
from fit_chapter_poses import transport_normals

def fit(file):
    source=Source(file)
    if source.doc["asset"].get("extras",{}).get("chapterThroat"):return
    b=Builder();b.doc=source.doc;b.binary=bytearray(source.buffers[0])
    m=b.doc["meshes"][0]
    id=m["primitives"][0]["attributes"]["POSITION"]
    p=source.array(id).astype(float)
    x,y,z=p.T
    under=(1-ramp(y,-.052,.009))*(1.-ramp(z,.073,.108))
    # The scan includes its model's neck. Taper only the lower collar edge so the separately
    # rigged, blushing face retains its jaw, chin and all expression targets above it.
    center_z=.001
    radius=np.hypot(x/.044,(z-center_z)/.042)
    compress=np.minimum(1.,.91/np.maximum(.001,radius))
    scale=1.-under*(1.-compress)
    fitted=p.copy();fitted[:,0]=x*scale;fitted[:,2]=center_z+(z-center_z)*scale
    acc=b.doc["accessors"][id]
    view=b.doc["bufferViews"][acc["bufferView"]]
    start=view.get("byteOffset",0)+acc.get("byteOffset",0)
    raw=fitted.astype("<f4").tobytes()
    b.binary[start:start+len(raw)]=raw
    acc["min"]=fitted.min(0).tolist();acc["max"]=fitted.max(0).tolist()
    prim=m["primitives"][0]
    normal_id=prim["attributes"]["NORMAL"]
    normal=transport_normals(p,fitted,source.array(prim["indices"]).reshape(-1,3),source.array(normal_id))
    entry=b.doc["accessors"][normal_id];view=b.doc["bufferViews"][entry["bufferView"]]
    start=view.get("byteOffset",0)+entry.get("byteOffset",0)
    raw=normal.astype("<f4").tobytes()
    b.binary[start:start+len(raw)]=raw
    b.doc["asset"].setdefault("extras",{})["chapterThroat"]=1
    b.write(file)

if __name__=="__main__":
    for id in ["rama-head","sita-head","bharata-head","kaikeyi-head","dasharatha-head","vishvamitra-head","lakshmana-head","portrait"]:
        fit(ROOT/"ramayana/actors"/(id+".glb"))
