"""Transfer four restrained action-unit combinations from the licensed cast to their fitted chapter heads."""
import sys
from pathlib import Path
import bpy
import numpy as np
from mathutils.kdtree import KDTree
sys.path.insert(0,str(Path(__file__).resolve().parent))
from compile_performance_assets import ROOT,Builder,Source

ACTIONS={
    "Welcome":{"AU_01_InnerBrowRaiser":.20,"AU_02_OuterBrowRaiser":.15,"AU_05_UpperLidRaiser":.075,
               "AU_06_CheekRaiser":.25,"AU_12_LipCornerPuller":.43,"AU_12_L_LipCornerPuller":.065,"AU_14_Dimpler":.06},
    "Loss":{"AU_01_InnerBrowRaiser":.68,"AU_04_BrowLowerer":.14,"AU_15_LipCornerDepressor":.31,
            "AU_17_ChinRaiser":.29,"AU_41_LidDroop":.18,"AU_24_LipPressor":.12},
    "Steady":{"AU_02_R_OuterBrowRaiser":.27,"AU_07_LidTightener":.21,"AU_24_LipPressor":.29,"AU_17_ChinRaiser":.13},
    "Notice":{"AU_01_InnerBrowRaiser":.40,"AU_02_OuterBrowRaiser":.43,"AU_05_UpperLidRaiser":.56,"AU_25_LipsPart":.20},
}

def act(id):
    dest=ROOT/("ramayana/actors/"+id+"-head.glb")
    s=Source(dest)
    if s.doc["asset"].get("extras",{}).get("chapterActionUnits"):return
    file=(ROOT/"tools/cache/wayfarer-face/Male_Adult_04_facial.fbx" if id=="rama" else next((ROOT/"tools/cache/ramayana-cast"/id).glob("*.fbx")))
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=str(file),use_anim=False)
    mesh=next(o for o in bpy.context.scene.objects if o.type=="MESH" and "hipoly" in o.name.lower())
    rig=next(o for o in bpy.context.scene.objects if o.type=="ARMATURE")
    pivot=rig.matrix_world@next(x for x in rig.data.bones if x.name.lower().endswith(" head")).head_local
    geo=mesh.data;material=next(i for i,m in enumerate(geo.materials) if m.name.endswith("_head"))
    ids=sorted({v for p in geo.polygons if p.material_index==material for v in p.vertices})
    transform=mesh.matrix_world
    def point(pos):
        p=(transform@pos-pivot)*.92
        if id in ("kaikeyi","dasharatha","bharata"):
            bend=np.clip((-p.z-.048)/.046,0,1);bend=bend*bend*(3.-2.*bend)
            p.x*=1.-.50*bend;p.y=p.y*(1.-.53*bend)+.008*bend
        return np.array([p.x,p.z,-p.y])
    neutral=np.stack([point(geo.vertices[i].co) for i in ids])
    tree=KDTree(len(ids))
    for k,coord in enumerate(neutral):tree.insert(coord,k)
    tree.balance()
    b=Builder();b.doc=s.doc;b.binary=bytearray(s.buffers[0])
    shape=b.doc["meshes"][0];prim=shape["primitives"][0];v=s.array(prim["attributes"]["POSITION"])
    mapped=[tree.find(row) for row in v]
    closest=np.array([m[1] for m in mapped]);distance=np.array([m[2] for m in mapped])
    exposed=v[:,1]>.006
    if np.quantile(distance[exposed],.90)>.001:raise ValueError(id+" action topology diverged")
    weight=1.-np.clip((distance-.001)/.017,0,1)
    keys=geo.shape_keys.key_blocks
    deltas={}
    for key in set(k for action in ACTIONS.values() for k in action):
        deltas[key]=np.stack([point(keys[key].data[i].co) for i in ids])-neutral
    for name,config in ACTIONS.items():
        combined=sum(deltas[k]*value for k,value in config.items())
        out=combined[closest]*weight[:,None]
        prim["targets"].append({"POSITION":b.array(out,"VEC3")})
        shape["extras"]["targetNames"].append(name)
        if "weights" in shape:shape["weights"].append(0.)
    b.doc["asset"].setdefault("extras",{})["chapterActionUnits"]=1
    b.write(dest)
    print("CHAPTER_FACE",id,"ninetieth percentile correspondence, mm",np.quantile(distance[exposed],.90)*1000,flush=True)

if __name__=="__main__":
    for actor in ["rama","sita","lakshmana","vishvamitra","dasharatha","kaikeyi","bharata","janaka","ravana"]:act(actor)
