"""Dress the two kings appearing in the first three chapters, using their own animated portraits."""
from copy import deepcopy
from pathlib import Path
import math
import numpy as np
from register_chapter_shoulders import cKDTree
from PIL import Image
from compile_performance_assets import ROOT, Builder, Source
from forge_trial_costumes import Part
from ramayana_tailoring import Torso
from bake_ramayana_court_fit import compact_body
from seat_chapter_cloth import components
from fit_chapter_collars import fit

DIR=ROOT/"ramayana/actors"
TAU=math.tau

def costume(actor):
    janaka=actor=="janaka"
    base=("dasharatha" if janaka else "bharata")+".glb"
    unjoined=ROOT/"tools/cache/ch123-seams"/base
    src=Source(unjoined if unjoined.exists() else DIR/base)
    b=Builder();b.doc=deepcopy(src.doc);b.binary=bytearray(src.buffers[0])
    b.doc["asset"]["generator"]="The Bow and the Bough: Videha court and Panchavati"
    mats=b.doc["materials"];prims=b.doc["meshes"][0]["primitives"]
    names=[b.doc["nodes"][n]["name"] for n in b.doc["skins"][0]["joints"]]
    inv=src.array(b.doc["skins"][0]["inverseBindMatrices"]).reshape(-1,4,4).transpose(0,2,1)
    head=np.linalg.inv(inv)[names.index("Head"),:3,3]
    scan=Source(DIR/(actor+"-head.glb"));mesh=scan.doc["meshes"][0]["primitives"][0]
    face=scan.array(mesh["attributes"]["POSITION"])+head
    outline=Torso(face,scan.array(mesh["indices"]).reshape(-1,3),np.ones(len(face),bool))
    def add_mat(label,rgb,metal=0.,rough=.72,texture=None):
        mat={"name":label,"doubleSided":True,"pbrMetallicRoughness":{"baseColorFactor":[*rgb,1],"metallicFactor":metal,"roughnessFactor":rough}}
        if texture:
            n=len(b.doc["images"]);b.doc["images"].append({"uri":texture});i=len(b.doc["textures"]);b.doc["textures"].append({"source":n})
            mat["pbrMetallicRoughness"]["baseColorTexture"]={"index":i}
        mats.append(mat);return len(mats)-1
    gold=add_mat("ChasedGold",(.57,.306,.102),.68,.37)
    chased=add_mat("Goldwork",(.91,.83,.66),.57,.48,"chapter-goldwork.webp")
    n=len(b.doc["images"]);b.doc["images"].append({"uri":"chapter-goldwork-normal.webp"})
    idx=len(b.doc["textures"]);b.doc["textures"].append({"source":n})
    mats[chased]["normalTexture"]={"index":idx,"scale":.72}
    stone=add_mat("CarvedStone",(.047,.31,.238) if janaka else (.46,.029,.056),.34,.31)
    offwhite=add_mat("Pearl",(.78,.65,.43),.26,.38)
    lining=add_mat("CrownLining",(.22,.048,.033) if janaka else (.089,.061,.097),.17,.70)
    wrap=add_mat("Drape",(.91,.95,.89),texture="chapter-regent-cotton.webp" if janaka else "chapter-queen-silk.webp")
    for prim in prims[:]:
        label=mats[prim["material"]]["name"]
        if label in ["Hair","GoldFiligree","Garnet"]:
            prims.remove(prim)
        elif label=="Drape":
            p=src.array(prim["attributes"]["POSITION"]);tri=src.array(prim["indices"]).reshape(-1,3)
            group=components(p,tri);shoulder=np.zeros(len(tri),bool)
            for g in np.unique(group[tri[:,0]]):
                if p[group==g,1].max()>1.39: shoulder|=group[tri[:,0]]==g
            top=deepcopy(prim);top["material"]=wrap;top["indices"]=b.array(tri[shoulder].ravel(),"SCALAR",5123)
            prim["indices"]=b.array(tri[~shoulder].ravel(),"SCALAR",5123);prims.append(top)
            mat=mats[prim["material"]]["pbrMetallicRoughness"];tex=b.doc["textures"][mat["baseColorTexture"]["index"]]
            b.doc["images"][tex["source"]]["uri"]="chapter-ivory-silk.webp" if janaka else "chapter-vermilion-silk.webp"
    shapes={m:Part() for m in [gold,chased,stone,offwhite,lining]}
    flesh=max((pr for pr in prims if mats[pr["material"]]["name"]=="Skin"),key=lambda pr:len(src.array(pr["indices"])))
    at=flesh["attributes"];body_points=src.array(at["POSITION"]);btri=src.array(flesh["indices"]).reshape(-1,3)
    surface=Torso(body_points,btri,(abs(body_points[:,0])<.222)&(body_points[:,1]>.92))
    body_tree=cKDTree(body_points)
    def emit(parts,bone):
        for mat,part in parts.items():
            if not part.verts:continue
            count=len(part.verts)
            if bone:
                j=np.tile([names.index(bone),0,0,0],(count,1));wt=np.tile([1.,0.,0.,0.],(count,1))
            else:
                _,near=body_tree.query(np.asarray(part.verts),k=1)
                j=src.array(at["JOINTS_0"])[near];wt=src.array(at["WEIGHTS_0"])[near]
            attrs={"POSITION":b.array(part.verts),"NORMAL":b.array(part.normals),"JOINTS_0":b.array(j,"VEC4",5123),"WEIGHTS_0":b.array(wt,"VEC4")}
            if mat==chased:attrs["TEXCOORD_0"]=b.array(part.uv,"VEC2")
            prims.append({"material":mat,"attributes":attrs,"indices":b.array(part.indices,"SCALAR",5123)})
    ring=np.linspace(0,TAU,65)
    base_y=1.771 if janaka else 1.775
    rim=np.array([outline.wrap(base_y+.005*(1.-math.cos(a)),a,.0031) for a in ring])
    def point(a,h=0.,rad=0.):
        count=len(rim)-1
        phase=((a%TAU)/TAU*count)%count
        i=int(phase);f=phase-i
        q=(rim[i]*(1.-f)+rim[i+1]*f).copy()
        xz=q[[0,2]]-np.array([0.,-.012]); unit=xz/max(.001,np.linalg.norm(xz))
        q[[0,2]]+=rad*unit;q[1]+=h
        return q
    def row(h,rad):return [point(a,h,rad) for a in ring]
    metal=shapes[gold];gems=shapes[stone];pearls=shapes[offwhite];cloth=shapes[lining]
    if janaka:
        cloth.grid([row(-.012,.0005),row(.001,.006),row(.030,.004),row(.043,-.001)],0,closed=True)
        shapes[chased].grid([row(-.004,.004),row(.004,.0066),row(.024,.0058)],0,closed=True)
        for h in [-.009,.027,.040]: metal.tube(row(h,.006),.0022,0,sides=6)
        for j in range(17):
            a=j*TAU/17
            metal.tube([point(a+v*.14,.020+.039*math.sin((v+1)*math.pi*.5)**1.35,.005-.008*abs(v)) for v in np.linspace(-1,1,13)],.0026,0,sides=6)
            gems.stud(point(a,.017,.007),(.004,.005,.0035))
        metal.stud(point(0,.015,.010),(.013,.017,.006))
        gems.stud(point(0,.016,.015),(.008,.012,.004))
        for sign in [-1,1]:
            metal.tube([point(sign*a,h,r) for a,h,r in [(0,.022,.016),(.12,.035,.012),(.15,.054,.010),(.07,.071,.006),(0,.088,.002)]],.0033,0,sides=7)
        gems.stud(point(0,.052,.012),(.009,.016,.005))
    else:
        # A stepped mukuta in beaten gold. Nine relief profiles circle the living tenth face.
        bands=[(-.012,.001),(-.004,.007),(.004,.008),(.011,.002),(.021,.001),(.029,.008),(.036,.004),
               (.068,-.003),(.081,.002),(.089,-.003),(.099,-.015),(.118,-.022),(.125,-.018),(.133,-.025),
               (.153,-.042),(.170,-.055),(.185,-.068)]
        shapes[chased].grid([row(h,r) for h,r in bands],0,closed=True)
        for h,rad in [(.014,.004),(.043,.004),(.078,.003),(.110,-.015),(.150,-.037)]:
            cloth.tube(row(h,rad),.0024,0,sides=7)
        for j in range(9):
            a=j*TAU/9
            mid=point(a,.049,.008)
            tangent=np.array([math.cos(a),0.,-math.sin(a)])
            normal=np.array([math.sin(a),0.,math.cos(a)])
            def relief(x,y,z):return mid+tangent*x+np.array([0.,y,0.])+normal*z
            # Brows, nose and jaw are one small repoussé mask panel on each facet.
            metal.tube([relief(x,y,.004) for x,y in [(-.014,.008),(-.006,.011),(0.,.006),(.006,.011),(.014,.008)]],.0021,0,sides=5)
            metal.tube([relief(0,.008,.006),relief(0,-.002,.010),relief(.003,-.004,.007)],.0024,0,sides=5)
            metal.tube([relief(-.012,.003,.003),relief(-.010,-.012,.003),relief(0,-.018,.004),relief(.010,-.012,.003),relief(.012,.003,.003)],.0018,0,sides=5)
            gems.stud(point(a,.093,-.005),(.005,.008,.004))
            for sign in [-1,1]:
                metal.tube([point(a+sign*.139*math.sin(v*math.pi),.086+.088*v,-.003-.051*v) for v in np.linspace(0,1,11)],.0024,0,sides=6)
            pearls.stud(point(a,.112,-.013),(.0034,.0046,.0034))
        gems.stud(point(0,.018,.014),(.014,.014,.007))
        metal.stud([0,base_y+.189,-.013],(.015,.022,.015))
    for side in [-1,1]:
        a=side*1.43
        ear=point(a,-.059,.007)
        pts=[ear+np.array([side*.004*math.cos(t),-.013+.021*math.cos(t),.013*math.sin(t)]) for t in np.linspace(0,TAU,23)]
        metal.tube(pts,.0023 if janaka else .0034,0,sides=6)
        pearls.stud(ear+[0,-.036,0],(.0049,.0064,.0049))
    emit(shapes,"Head")
    if not janaka:
        chest={m:Part() for m in [gold,stone,lining,chased]}
        # Fitted lamellar collar. Its front and back follow the actual torso sections and
        # inherit the nearest skin weights, including the clavicle as the king reaches.
        for tier in range(3):
            def plate(a,v):
                front=(1.+math.cos(a))*.5
                y=1.516-.032*tier-.035*v-.094*front**3
                return surface.wrap(y,a,.005+.003*tier+.004*math.sin(math.pi*v))
            angles=np.linspace(0,TAU,77)
            layer=chest[chased] if tier!=1 else chest[lining]
            layer.grid([[plate(a,v) for a in angles] for v in np.linspace(0,1,6)],0,closed=True)
            chest[gold].tube([plate(a,1.) for a in angles],.003,0,sides=6)
            if tier==1:
                for a in np.linspace(0,TAU,27,endpoint=False):
                    chest[stone].stud(plate(a,.52),(.006,.009,.004))
        emit(chest,None)
    b.doc["asset"].setdefault("extras",{})["chapterRegalia"]=actor
    compact_body(b)
    b.write(DIR/(actor+".glb"))
    print(actor,"regalia fitted",flush=True)

if __name__=="__main__":
    import sys
    for id in (sys.argv[1:] or ["janaka","ravana"]):
        fit(DIR/(id+"-head.glb"))
        costume(id)
        texture=next((ROOT/"tools/cache/ramayana-cast"/id).glob("*head_normal.tga"))
        Image.open(texture).convert("RGB").resize((512,512),Image.Resampling.LANCZOS).save(DIR/(id+"-normal.webp"),quality=92)
