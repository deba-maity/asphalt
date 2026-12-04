"""Split arm twist and elbow bending across auxiliary joints without adding live mesh correction."""
import copy
import sys
import numpy as np
from compile_performance_assets import Builder, Source, ROOT
from bake_ramayana_court_fit import compact_body
from bake_ramayana_draw_form import ramp

BENDS = [("upperarm","clavicle"),("lowerarm","upperarm"),("hand","lowerarm")]

def rig(file):
    source=Source(file)
    if source.doc["asset"].get("extras",{}).get("chapterBendRig"):return
    build=Builder()
    build.doc=source.doc
    build.binary=bytearray(source.buffers[0])
    nodes=build.doc["nodes"]
    skin=build.doc["skins"][0]
    names=[nodes[n]["name"] for n in skin["joints"]]
    original=len(names)
    inverse=source.array(skin["inverseBindMatrices"])
    matrices=list(inverse)
    corrections=[]
    for side in ("l","r"):
        for child,parent in BENDS:
            j,k=names.index(child+"_"+side),names.index(parent+"_"+side)
            node=nodes[skin["joints"][j]]
            parent_id=next(i for i,v in enumerate(nodes) if skin["joints"][j] in v.get("children",[]))
            helper={key:copy.deepcopy(node[key]) for key in ("matrix","rotation","translation","scale") if key in node}
            helper["name"]="Bend_"+node["name"]
            nodes[parent_id].setdefault("children",[]).append(len(nodes))
            skin["joints"].append(len(nodes))
            nodes.append(helper)
            corrections.append((child,j,k,len(matrices),side))
            matrices.append(inverse[j])
    skin["inverseBindMatrices"]=build.array(matrices,"MAT4")
    remapped=0
    for prim in build.doc["meshes"][0]["primitives"]:
        attr=prim["attributes"]
        p=source.array(attr["POSITION"])
        jj=source.array(attr["JOINTS_0"])
        w=source.array(attr["WEIGHTS_0"])
        mass=np.zeros((len(p),len(matrices)),dtype=np.float32)
        np.add.at(mass,(np.arange(len(p))[:,None],jj),w)
        for label,j,k,helper,side in corrections:
            # The half-angle rotation preserves cross-section across flexion. Far from each joint
            # the original bones still drive the surface, including fingertips and the palm sockets.
            overlap=np.minimum(mass[:,j],mass[:,k])
            take=.93*overlap
            mass[:,j]-=take;mass[:,k]-=take;mass[:,helper]+=2.*take
            if label=="upperarm":
                arm_x=p[:,0]*(1. if side=="l" else -1.)
                region=ramp(arm_x,.119,.193)*(1.-ramp(arm_x,.235,.37))*ramp(p[:,1],1.29,1.41)*(1.-ramp(p[:,1],1.52,1.61))
                chest=names.index("spine_03")
                take=np.minimum(mass[:,j],mass[:,chest])*.65*region
                mass[:,j]-=take;mass[:,chest]-=take;mass[:,helper]+=2.*take
                # The superficial deltoid crosses the shoulder pivot while the humerus turns under it.
                shift=mass[:,j]*region*.23
                mass[:,j]-=shift;mass[:,helper]+=shift
        changed=mass[:,original:].sum(1)>.0001
        if not changed.any():continue
        remapped+=int(changed.sum())
        indices=np.argsort(-mass,axis=1,kind="stable")[:,:4]
        values=np.take_along_axis(mass,indices,axis=1)
        values/=np.maximum(1e-8,values.sum(1,keepdims=True))
        attr["JOINTS_0"]=build.array(indices,"VEC4",5123)
        attr["WEIGHTS_0"]=build.array(values,"VEC4")
    build.doc["asset"].setdefault("extras",{})["chapterBendRig"]=True
    compact_body(build)
    build.write(file)
    print(file.stem,remapped,"weighted vertices",flush=True)

if __name__=="__main__":
    for actor in (sys.argv[1:] or ["rama","rama-court","rama-wedding","sita","sita-wedding","lakshmana","bharata","kaikeyi","dasharatha","vishvamitra"]):
        rig(ROOT/"ramayana/actors"/(actor+".glb"))
