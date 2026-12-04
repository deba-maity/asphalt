"""Match the rotating skull and neck at their shared contour on the chapter cast."""
import json
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from compile_performance_assets import ROOT, Source, Builder
from fit_chapter_poses import transport_normals
from bake_ramayana_draw_form import ramp
from bake_ramayana_court_fit import compact_body
from ramayana_tailoring import Torso

ACTORS=ROOT/"ramayana/actors"
CACHE=ROOT/"tools/cache/ch123-seams"
CAST=["rama","rama-court","rama-wedding","sita","sita-wedding","lakshmana","kaikeyi","dasharatha","bharata","vishvamitra","janaka","ravana"]

def radial(section,y,x,z):
    a,b=section.section(y)
    ray=np.array([x,z+.012])
    old=max(.001,np.linalg.norm(ray))
    ray/=old
    if not len(a):return old
    cross=np.array([-ray[1],ray[0]])
    fa,fb=a@cross,b@cross
    point=(a+(b-a)*(fa/(fa-fb+1e-12))[:,None])@ray
    hit=(fa*fb<=0)&(abs(fa-fb)>1e-7)&(point>.018)&(point<.11)
    return float(point[hit].max()) if hit.any() else old

def sample(pic,uv):
    h,w=pic.shape[:2]
    return pic[(uv[:,1]*h).astype(int)%h,(uv[:,0]*w).astype(int)%w]

def pixels(path):
    return np.asarray(Image.open(path).convert("RGB"),dtype=float)/255.

def retained(path):
    CACHE.mkdir(parents=True,exist_ok=True)
    spare=CACHE/path.name
    if not spare.exists():spare.write_bytes(path.read_bytes())
    return spare

def calibrate_face(id,head,body,body_prim,dye):
    file=ACTORS/(("portrait-skin" if id=="rama" else id+"-face")+".webp")
    image=pixels(retained(file));model=head.doc["meshes"][0]["primitives"][0]
    attrs=model["attributes"];p=head.array(attrs["POSITION"]);uv=head.array(attrs["TEXCOORD_0"])
    tri=head.array(model["indices"]).reshape(-1,3)
    body_mat=body.doc["materials"][body_prim["material"]]["pbrMetallicRoughness"]
    uri=body.doc["images"][body.doc["textures"][body_mat["baseColorTexture"]["index"]]["source"]]["uri"]
    body_tex=pixels(ACTORS/uri)
    a=body_prim["attributes"];v=body.array(a["POSITION"]);tex=body.array(a["TEXCOORD_0"])
    upper=(v[:,1]>1.51)&(v[:,1]<1.61)&(abs(v[:,0])<.13)&(v[:,2]>-.059)
    body_rgb=np.quantile(sample(body_tex,tex[upper]),.55,axis=0)*np.power(dye,1/2.2)
    under=(p[:,1]>-.047)&(p[:,1]<-.006)&(p[:,2]>.003)&(abs(p[:,0])<.047)
    face_rgb=np.median(sample(image,uv[under]),axis=0)
    ratio=np.clip(body_rgb/np.maximum(.04,face_rgb),.66,1.58)
    # Preserve the actor's beard and scanned detail. Only the lower collar of the UV island
    # receives colour compensation. Mouth, eyes and the rest of the hair are disjoint islands.
    weight=(1-ramp(p[:,1],-.016,.041))*(1-ramp(p[:,2],.061,.105))
    mask=Image.new("L",(512,512))
    draw=ImageDraw.Draw(mask)
    for ids in tri:
        amount=weight[ids].mean()
        if amount<.003:continue
        q=uv[ids]*511
        if np.ptp(q,axis=0).max()>140:continue
        draw.polygon([tuple(k) for k in q],fill=round(255*amount))
    blend=np.asarray(mask.filter(ImageFilter.GaussianBlur(2.5)).resize((image.shape[1],image.shape[0]),Image.Resampling.BILINEAR),dtype=float)[:,:,None]/255.
    final=np.clip(image*(1+.87*blend*(ratio-1)),0,1)
    Image.fromarray(np.rint(final*255).astype("uint8")).save(file,quality=94,method=5)
    return [round(float(x),3) for x in ratio]

def fit_actor(name):
    id=name.split("-")[0]
    dest=ACTORS/(name+".glb");s=Source(dest)
    if s.doc["asset"].get("extras",{}).get("chapterNeckJoin"):return None
    retained(dest)
    b=Builder();b.doc=s.doc;b.binary=bytearray(s.buffers[0])
    sk=s.doc["skins"][0];nodes=[s.doc["nodes"][n]["name"] for n in sk["joints"]]
    head_i=nodes.index("Head");neck_i=nodes.index("neck_01")
    center=np.linalg.inv(s.array(sk["inverseBindMatrices"]).reshape(-1,4,4).transpose(0,2,1))[head_i,:3,3]
    face=Source(ACTORS/(id+"-head.glb"));shape=face.doc["meshes"][0]["primitives"][0]
    face_p=face.array(shape["attributes"]["POSITION"])+center
    section=Torso(face_p,face.array(shape["indices"]).reshape(-1,3),np.ones(len(face_p),dtype=bool))
    offsets=[];color=None
    skin_prims=[pr for pr in b.doc["meshes"][0]["primitives"] if b.doc["materials"][pr["material"]]["name"]=="Skin"]
    for pr in skin_prims:
        a=pr["attributes"];p=s.array(a["POSITION"]).astype(float)
        tri=s.array(pr["indices"]).reshape(-1,3)
        j=s.array(a["JOINTS_0"]).astype(int);wt=s.array(a["WEIGHTS_0"])
        candidates=(p[:,1]>1.562)&(abs(p[:,0])<.077)&(p[:,2]>-.080)&(p[:,2]<.071)
        ids=np.where(candidates)[0]
        if not len(ids):continue
        next_p=p.copy()
        for k in ids:
            x,y,z=p[k]
            radius=np.hypot(x,z+.012)
            if radius<.012:continue
            # All cast heads share the rest reference. The upper edge follows the same bone
            # as the scan at every angle. Lower vertices ease into the shoulder's neck weight.
            fade=ramp(y,1.564,1.631)
            r=radial(section,y,x,z)-.0015
            correction=np.clip(r-radius,-.018,.012)*fade
            next_p[k,0]+=x/radius*correction
            next_p[k,2]+=(z+.012)/radius*correction
            offsets.append(abs(float(correction)))
            inherited=np.zeros(len(nodes));np.add.at(inherited,j[k],wt[k])
            target=np.zeros(len(nodes));target[head_i]=ramp(y,1.566,1.624);target[neck_i]=1.-target[head_i]
            mass=inherited*(1.-fade)+target*fade
            most=np.argsort(mass)[-4:][::-1]
            j[k]=most;wt[k]=mass[most]/max(.001,mass[most].sum())
        a["POSITION"]=b.array(next_p)
        a["NORMAL"]=b.array(transport_normals(p,next_p,tri,s.array(a["NORMAL"])))
        a["JOINTS_0"]=b.array(j,"VEC4",5123);a["WEIGHTS_0"]=b.array(wt,"VEC4")
    if name==id:
        pr=max(skin_prims,key=lambda x:len(s.array(x["indices"])))
        pbr=s.doc["materials"][pr["material"]]["pbrMetallicRoughness"]
        # The original attributes are indexed in the retained pre-fit buffer.
        pristine=Source(retained(dest))
        mat=pr["material"]
        old=max((x for x in pristine.doc["meshes"][0]["primitives"] if x["material"]==mat),key=lambda x:len(pristine.array(x["indices"])))
        color=calibrate_face(id,face,pristine,old,np.array(pbr["baseColorFactor"][:3]))
    b.doc["asset"].setdefault("extras",{})["chapterNeckJoin"]=1
    compact_body(b);b.write(dest)
    return {"fitted_vertices":len(offsets),"maximum_adjustment_mm":round(max(offsets,default=0)*1000,2),"lower_face_rgb_gain":color}

if __name__=="__main__":
    import sys
    result={id:fit_actor(id) for id in (sys.argv[1:] or CAST)}
    print(json.dumps(result,indent=1))
