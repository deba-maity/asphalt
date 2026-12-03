"""Build inexpensive mid- and near-field foliage on the actual scanned trunks."""
from pathlib import Path
import math
import random
import json
import numpy as np
from PIL import Image, ImageFilter, ImageOps
from compile_performance_assets import Source,ROOT
from author_ramayana_sets import Set,land
from fetch_ramayana_grove import CACHE

OUT=ROOT/"ramayana/sets"
rng=random.Random(6174)
TAU=math.tau
TYPES={"island_tree_01":"banyan","tree_small_02":"sapling","fern_02":"fern","shrub_02":"shrub","root_cluster_01":"roots","dead_tree_trunk":"fallen"}

def image_asset(source,target,limit=768,opacity=None):
    with Image.open(source) as image:
        image=image.convert("RGB")
        if opacity:
            image.putalpha(Image.open(opacity).convert("L").resize(image.size))
        image.thumbnail((limit,limit),Image.Resampling.LANCZOS)
        image.save(OUT/(target+".webp"),quality=90,method=5)
    return target+".webp"

def model(id,filename):
    source=Source(CACHE/id/"reduced.glb")
    full=Source(CACHE/id/(id+".gltf"))
    s=Set()
    for m in source.doc["materials"]:
        name=m["name"]
        if name.endswith("_leaves"):continue
        index=m["pbrMetallicRoughness"]["baseColorTexture"]["index"]
        im=source.doc["images"][source.doc["textures"][index]["source"]]["uri"]
        alpha=id in ("fern_02","shrub_02")
        tex=image_asset(CACHE/id/im,name,768,CACHE/id/"opacity.png" if alpha else None)
        s.material(name,(.82,.84,.76) if alpha else (.75,.72,.66),tex,alpha=alpha)
    part_set=source.doc["meshes"][0 if id!="fern_02" else 2]["primitives"]
    for p in part_set:
        a=p["attributes"]
        m=source.doc["materials"][p["material"]]
        uv=source.array(a["TEXCOORD_0"])
        transform=m["pbrMetallicRoughness"]["baseColorTexture"].get("extensions",{}).get("KHR_texture_transform",{})
        uv=uv*np.array(transform.get("scale",[1,1]))+np.array(transform.get("offset",[0,0]))
        s.emit(filename+"_"+m["name"],m["name"],source.array(a["POSITION"]),source.array(a["NORMAL"]),uv,source.array(p["indices"]))
    if id in ("island_tree_01","tree_small_02"):
        s.material("LeafSprays",(.71,.83,.69),"../art/sal-spray.webp",alpha=True)
        p=next(p for p in full.doc["meshes"][0]["primitives"] if full.doc["materials"][p["material"]]["name"].endswith("_leaves"))
        cloud=full.array(p["attributes"]["POSITION"])[::89]
        # One bent cluster per occupied spatial cell. Sampling the original crown
        # preserves its holes and branching shape instead of wrapping it in a sphere.
        bins={}
        cell=.52 if id=="island_tree_01" else .40
        for point in cloud:
            key=tuple(np.floor(point/cell).astype(int))
            bins.setdefault(key,[]).append(point)
        center=cloud.mean(axis=0)
        for group in bins.values():
            if len(group)<3:continue
            p=np.mean(group,axis=0)
            outward=p-center;outward[1]*=.35
            theta=math.atan2(outward[0],outward[2])+rng.uniform(-1.43,1.43)
            side=np.array([math.cos(theta),0,-math.sin(theta)])
            face=np.array([math.sin(theta),0,math.cos(theta)])
            height=rng.uniform(.22,.38); width=rng.uniform(.38,.53)
            if id=="tree_small_02":width*=.82;height*=.86
            lift=rng.uniform(-.25,.87)
            up=np.array([0,math.cos(lift),0])+face*math.sin(lift)
            normal=np.array([0,.65,0])+face*.35
            shade=np.clip(.68+(p[1]-center[1])*.14+rng.uniform(-.08,.12),.38,.99)
            colors=[[shade*.81,shade*.88,shade*.79,1]]*2+[[shade,shade,shade*.94,1]]*2
            uv=[(0,1),(1,1),(0,0),(1,0)]
            s.emit(filename+"_leaves","LeafSprays",[p-side*width-up*height,p+side*width-up*height,
                    p-side*width+up*height,p+side*width+up*height],[normal]*4,uv,[0,2,1,1,2,3],colors)
    s.save(filename+".glb")

def positions():
    groups={}
    def add(name,x,z,size,yaw=0,y=None):
        groups.setdefault(name,[]).append([round(x,3),round(float(land(x,z)) if y is None else y,3),round(z,3),round(size,3),round(yaw,3)])
    # Designed gaps frame the three sightings, the stream and the final fork.
    for x,z,size in [(-5.5,2.8,2.70),(6.3,3.3,2.12),(-5.8,-5.1,2.5),(6.65,-9.8,2.72),
                      (-6.6,-16.9,2.34),(6.1,-19.2,2.23),(-6.25,-23,2.15),(-6.6,-30.8,2.7),
                      (6.0,-28.05,2.48),(-5.4,-39.1,2.11),(4.35,-40.6,2.95)]:
        add("banyan",x,z,size,rng.uniform(-math.pi,math.pi))
    for k in range(28):
        add("sapling",rng.choice([-1,1])*rng.uniform(7.4,15),rng.uniform(-52,12),rng.uniform(1.0,2.1),rng.uniform(-math.pi,math.pi))
    # A depth break across the far clearing gives the final stag a clean silhouette.
    for k in range(11):add("sapling",rng.uniform(-14,14),rng.uniform(-60,-49),rng.uniform(1.1,2.30),rng.uniform(-3.,3.))
    for k in range(100):
        x=rng.choice([-1,1])*rng.uniform(3.3,14);z=rng.uniform(-48,14)
        name="fern" if k%3 else "shrub"
        if abs(z+25)<1:continue
        add(name,x,z,rng.uniform(.66,1.56),rng.uniform(-3.,3.))
    for k in range(54):
        x=rng.uniform(-12,12);z=rng.choice([-24.9,-2.3,-36.2])+rng.uniform(-1.0,.9)
        if abs(x)<3 and z<-31:continue
        add("reed",x,z,rng.uniform(.43,1.16),rng.uniform(-3.,3.))
    for x,z,s,yaw in [(-4.2,-2.7,.80,.41),(5.1,-15.4,.78,-.67),(-3.8,-25.8,.54,.25),(4.2,-38.8,.86,.10)]:
        add("roots",x,z,s,yaw)
    for x,z,s,yaw in [(3.7,0,1.04,-.38),(-3.42,-12.8,1.10,-.71),(4.74,-22.8,1.05,.80),(-3.45,-29.3,.92,1.03)]:
        add("fallen",x,z,s,yaw)
    return groups

def baked_light(groups):
    width,height=1024,1536
    # Domain used by the floor shader: x in [-24,24], z in [-60,12].
    raw=np.zeros((height,width),np.float32)
    yy,xx=np.mgrid[:height,:width]
    x=xx/width*48-24;z=yy/height*72-60
    canopy=Image.open(ROOT/"ramayana/art/sal-canopy.webp").convert("RGBA").getchannel("A")
    for name in ("banyan","sapling"):
        for px,y,pz,scale,yaw in groups[name]:
            base=1.77*scale
            # Each crown casts a sloping swathe; light streams in from the right bank.
            cx=px-1.25*scale;cz=pz+.9*scale
            sw=max(12,int(base*.094*width));sh=max(12,int(base*.066*height))
            im=canopy.transpose(Image.Transpose.FLIP_TOP_BOTTOM).resize((sw,sh),Image.Resampling.BILINEAR)
            im=im.rotate(12+math.degrees(yaw)*.13,resample=Image.Resampling.BILINEAR)
            sx=int((cx+24)/48*width-sw/2);sy=int((cz+60)/72*height-sh/2)
            x0=max(sx,0);x1=min(sx+sw,width);y0=max(sy,0);y1=min(sy+sh,height)
            if x1<=x0 or y1<=y0:continue
            layer=np.asarray(im,dtype=float)[y0-sy:y1-sy,x0-sx:x1-sx]/255
            raw[y0:y1,x0:x1]=np.maximum(raw[y0:y1,x0:x1],layer)
    soft=np.asarray(Image.fromarray(np.uint8(raw*255)).filter(ImageFilter.GaussianBlur(4.2)),dtype=float)/255
    fine=np.asarray(Image.fromarray(np.uint8(raw*255)).filter(ImageFilter.GaussianBlur(1.0)),dtype=float)/255
    ambient=.73+.10*np.sin(.36*x-.21*z)+.06*np.cos(.91*x+.35*z)
    light=ambient-.38*soft-.20*fine
    for cx,cz,r in [(-3.6,-6.8,1.9),(4.2,-14.8,1.35),(.65,-40.2,1.65)]:
        light+=.27*np.exp(-((x-cx)**2+(z-cz)**2)/r**2)
    Image.fromarray(np.uint8(np.clip(light,.15,1)*255)).save(OUT/"grove-light.webp",quality=93)

if __name__=="__main__":
    for id,name in TYPES.items():model(id,name)
    for id,name in [("forest_floor","humus"),("brown_mud_leaves_01","trail")]:
        image_asset(CACHE/id/"Diffuse.jpg",name,1024)
        image_asset(CACHE/id/"nor_gl.jpg",name+"-normal",768)
    groups=positions()
    (OUT/"planting.json").write_text(json.dumps(groups,separators=(",",":")),encoding="utf-8")
    baked_light(groups)
