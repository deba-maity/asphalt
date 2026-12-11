"""Fit the MIT Rocketbox Sports_Female_01 and Female_Party_01/02 outfits to the six crew rigs.

Pass a directory of the three Assimp glb2 conversions and their original body
colour and normal TGA maps, then a directory of the original animated crew
GLBs (from bake-street-life.mjs --crew). Requires NumPy, Pillow and OpenCV.
"""
from io import BytesIO
from pathlib import Path
import argparse
import json
import struct

import cv2
import numpy as np
from crew_collar import match_collar
from PIL import Image, ImageDraw, ImageFilter

SPORT, DENIM, LACE = "Sports_Female_01", "Female_Party_01", "Female_Party_02"
FILES = {SPORT: "f021", DENIM: "f010", LACE: "f022"}
# Cloth colour, print highlight, secondary fabric colour, garment sections.
LOOKS = {
    "mira":  ("Carmine halter", "#a51f43", "#ffbda8", "#3a292d", "swim"),
    "jules": ("Petrol and denim", "#105350", "#a3ded0", "#31424a", "shorts"),
    "vega":  ("Marigold racer", "#d4831b", "#fff0b6", "#503441", "shorts"),
    "hana":  ("Mint cropped cami", "#83bdb1", "#f3e3a7", "#61768b", "cami"),
    "sable": ("Plum lace and leather", "#38243b", "#e2b9bb", "#302932", "lace"),
    "noor":  ("Lagoon halter", "#087c8c", "#ffe0a6", "#836335", "swim"),
}
DTYPE = {5126: "<f4", 5125: "<u4", 5123: "<u2", 5121: "u1"}
WIDTH = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
# Rows store position, normal, UV, then a dense offline blend-weight vector.
WEIGHT = 8


class Model:
    def __init__(self, path):
        raw = path.read_bytes()
        n = struct.unpack_from("<I", raw, 12)[0]
        self.doc = json.loads(raw[20:20+n])
        self.binary = raw[28+n:]
        self.joints = [self.doc["nodes"][i]["name"] for i in self.doc["skins"][0]["joints"]]
        self.views = []
        for view in self.doc["bufferViews"]:
            start = view.get("byteOffset", 0)
            self.views.append(self.binary[start:start+view["byteLength"]])

    def array(self, index):
        a = self.doc["accessors"][index]
        v = self.doc["bufferViews"][a["bufferView"]]
        dt = np.dtype(DTYPE[a["componentType"]])
        size = WIDTH[a["type"]]
        return np.ndarray((a["count"], size), dtype=dt, buffer=self.views[a["bufferView"]],
                          offset=a.get("byteOffset", 0), strides=(v.get("byteStride", size*dt.itemsize), dt.itemsize))

    def triangles(self, primitive, joints):
        p = self.doc["meshes"][0]["primitives"][primitive]
        a = {key: self.array(value) for key, value in p["attributes"].items()}
        weights = np.zeros((len(a["POSITION"]), len(joints)), dtype="<f4")
        joint_map = [joints.index(j) if j in joints else -1 for j in self.joints]
        indices = np.asarray(joint_map)[a["JOINTS_0"]]
        assert np.all((indices >= 0) | (a["WEIGHTS_0"] == 0)), "Incompatible skeleton"
        np.add.at(weights, (np.arange(len(weights))[:, None], indices), a["WEIGHTS_0"])
        rows = np.column_stack((a["POSITION"], a["NORMAL"], a["TEXCOORD_0"], weights))
        return rows[self.array(p["indices"]).reshape(-1, 3)]

    def view(self, data, target=None):
        info = {"buffer": 0, "byteLength": len(data)}
        if target:
            info["target"] = target
        self.doc["bufferViews"].append(info)
        self.views.append(data)
        return len(self.views)-1

    def replace_array(self, index, values, ctype, shape, target, bounds=False):
        values = np.ascontiguousarray(values, dtype=DTYPE[ctype])
        data = dict(bufferView=self.view(values.tobytes(), target), componentType=ctype, count=len(values), type=shape)
        if bounds:
            data.update(min=values.min(0).tolist(), max=values.max(0).tolist())
        self.doc["accessors"][index] = data

    def geometry(self, primitive, triangles):
        p = self.doc["meshes"][0]["primitives"][primitive]
        rows = triangles.reshape(-1, triangles.shape[-1])
        normal = rows[:, 3:6]
        normal = normal / np.maximum(.00001, np.linalg.norm(normal, axis=1)[:, None])
        indices = np.argsort(-rows[:, WEIGHT:], axis=1, kind="stable")[:, :4]
        weights = np.take_along_axis(rows[:, WEIGHT:], indices, 1)
        weights = weights / np.maximum(.00001, weights.sum(1)[:, None])
        compact = np.column_stack((rows[:, :3], normal, rows[:, 6:8], indices, weights)).astype("<f4")
        _, keep, remap = np.unique(compact.view("u1"), axis=0, return_index=True, return_inverse=True)
        compact = compact[keep]
        attrs = p["attributes"]
        for key, a, b, ctype, ty in [("POSITION",0,3,5126,"VEC3"),("NORMAL",3,6,5126,"VEC3"),
                ("TEXCOORD_0",6,8,5126,"VEC2"),("JOINTS_0",8,12,5121,"VEC4"),("WEIGHTS_0",12,16,5126,"VEC4")]:
            self.replace_array(attrs[key], compact[:, a:b], ctype, ty, 34962, key=="POSITION")
        self.replace_array(p["indices"], remap.ravel(), 5123, "SCALAR", 34963)
        p["attributes"] = {k:v for k,v in attrs.items() if k in ("POSITION","NORMAL","TEXCOORD_0","JOINTS_0","WEIGHTS_0")}

    def save(self, path):
        # Compact replaced images and attributes. Retain the authored head,
        # hair, inverse bind matrices, all animation channels and samplers.
        d = self.doc
        used = sorted({a["bufferView"] for a in d["accessors"]} | {i["bufferView"] for i in d["images"]})
        order = {old:new for new,old in enumerate(used)}
        pool, views = bytearray(), []
        for index in used:
            pool.extend(b"\0" * (-len(pool)%4))
            views.append({**d["bufferViews"][index], "byteOffset": len(pool)})
            pool.extend(self.views[index])
        for a in [*d["accessors"], *d["images"]]:
            a["bufferView"] = order[a["bufferView"]]
        d["bufferViews"] = views
        d["buffers"] = [{"byteLength": len(pool)}]
        pool.extend(b"\0" * (-len(pool)%4))
        desc = json.dumps(d, separators=(",",":")).encode()
        desc += b" " * (-len(desc)%4)
        path.write_bytes(struct.pack("<4sIIII", b"glTF",2,28+len(desc)+len(pool),len(desc),0x4e4f534a)
                         +desc+struct.pack("<II",len(pool),0x004e4942)+pool)


def clip(tris, height, above, torso=False):
    distance = tris[:, :, 2] - height
    # The resting fingers sit at waist height. A waist splice changes the
    # torso only and leaves each arm and all finger weights on its own rig.
    if torso:
        distance = distance + np.clip((abs(tris[:, :, 0])-25)/9, 0, 1)*110
    if not above:
        distance = -distance
    whole = np.all(distance >= 0, axis=1)
    parts = []
    for tri, ds in zip(tris[~whole & np.any(distance > 0, axis=1)], distance[~whole & np.any(distance > 0, axis=1)]):
        polygon = []
        for i in range(3):
            j = (i+1)%3
            if ds[i] >= 0:
                polygon.append(tri[i])
            if (ds[i] < 0) != (ds[j] < 0):
                polygon.append(tri[i] + (tri[j]-tri[i])*(ds[i]/(ds[i]-ds[j])))
        for i in range(1, len(polygon)-1):
            parts.append([polygon[0],polygon[i],polygon[i+1]])
    return np.concatenate([tris[whole], np.asarray(parts, dtype=tris.dtype)]) if parts else tris[whole].copy()


def join(lower, upper, height, span, centre=0, radius=26):
    """Fit both circumference and blend weights, feathering into the lower section."""
    lo = lower.reshape(-1,lower.shape[-1])
    hi = upper.reshape(-1,upper.shape[-1])
    def boundary(rows):
        return rows[(abs(rows[:,2]-height)<.002) & (abs(rows[:,0]-centre)<radius)]
    ring = np.unique(boundary(hi).round(5),axis=0)
    base = np.unique(boundary(lo).round(5),axis=0)
    if len(ring)<3 or len(base)<3:
        return
    origin = (ring[:,:2].min(0)+ring[:,:2].max(0))*.5
    def polar(rows):
        xy=rows[:,:2]-origin
        return np.arctan2(xy[:,1],xy[:,0]),np.linalg.norm(xy,axis=1)
    theta, radii=polar(ring)
    angles, inds=np.unique(theta,return_index=True)
    ring=ring[inds]
    a,b=polar(base)
    use=(abs(lo[:,2]-height)<span)&(abs(lo[:,0]-centre)<radius)
    rows=lo[use];ang,r=polar(rows)
    source=np.interp(ang,a,b,period=np.pi*2)
    target=np.interp(ang,angles,radii[inds],period=np.pi*2)
    weight=np.clip(1-abs(rows[:,2]-height)/span,0,1)
    rows[:,:2]=origin+(rows[:,:2]-origin)*(1+(target-source)*weight/np.maximum(r,.01))[:,None]
    for j in np.flatnonzero(ring[:,WEIGHT:].max(0)+rows[:,WEIGHT:].max(0)):
        dest=np.interp(ang,angles,ring[:,WEIGHT+j],period=np.pi*2)
        rows[:,WEIGHT+j]+=weight*(dest-rows[:,WEIGHT+j])
    lo[use]=rows


def rgb(code):
    return np.frombuffer(bytes.fromhex(code[1:]), dtype=np.uint8).astype(float)


def sample_skin(model, material, triangles):
    index=model.doc["materials"][material]["pbrMetallicRoughness"]["baseColorTexture"]["index"]
    view=model.doc["images"][model.doc["textures"][index]["source"]]["bufferView"]
    image=np.asarray(Image.open(BytesIO(model.views[view])).convert("RGB"))
    c=triangles.mean(1)
    points=c[(c[:,2]<161)&(c[:,2]>152.5)&(c[:,1]<3)&(abs(c[:,0])>2)]
    uv=np.clip(points[:,6:8],0,.999)
    p=image[(uv[:,1]*len(image)).astype(int),(uv[:,0]*image.shape[1]).astype(int)].astype(float)
    skin=p[(p[:,0]>p[:,1]*1.05)&(p[:,1]>p[:,2]*1.02)&(p[:,0]>65)]
    return np.median(skin,axis=0)


def region(triangles, select, size):
    mask=Image.new("L",(size,size))
    painter=ImageDraw.Draw(mask)
    for uv in triangles[select,:,6:8]*size:
        painter.polygon([tuple(p) for p in uv],fill=255)
    return np.asarray(mask.filter(ImageFilter.MaxFilter(5)),dtype=float)/255


def atlas(source, donor, triangles, look, skin, size):
    colour=np.asarray(Image.open(source/(FILES[donor]+"_body_color.tga")).convert("RGB").resize((size,size),Image.Resampling.LANCZOS),dtype=float)
    normal=Image.open(source/(FILES[donor]+"_body_normal.tga")).convert("RGB").resize((size,size),Image.Resampling.LANCZOS)
    base,print_colour,secondary=map(rgb,look[1:4])
    r,g,b=colour.transpose(2,0,1)
    yy,xx=np.indices(r.shape)/size
    val=.28*r+.56*g+.16*b
    def mix(mask,tone):
        nonlocal colour
        f=np.clip(mask,0,1)[:,:,None]
        colour=colour*(1-f)+tone*f
    centre=triangles.mean(1)
    arm=(abs(centre[:,0])>32)&(abs(centre[:,0])<44)&(centre[:,1]<5)
    uv=np.clip(centre[arm,6:8],0,.999)
    swatch=colour[(uv[:,1]*size).astype(int),(uv[:,0]*size).astype(int)]
    pixels=swatch[(swatch[:,0]>swatch[:,1]*1.055)&(swatch[:,1]>swatch[:,2]*1.025)&(swatch[:,0]>75)]
    ref=np.median(pixels,axis=0)
    skin_mask=np.clip((r-g-4)/14,0,1)*np.clip((g-b+1)/8,0,1)*np.clip((val-30)/25,0,1)
    ratio=np.clip(.98*skin/np.maximum(ref,1),.65,1.55)
    mix(skin_mask,colour*ratio)
    if donor==SPORT:
        # Original halter, patterned briefs and matching ties share magenta
        # yarn. Preserve highlights and weave while changing the two yarns.
        fabric=np.clip((b-g+3)/16,0,1)*np.clip((r-g-3)/12,0,1)
        highlight=np.clip((g-28)/142,0,1)**1.40
        shade=np.clip((val+42)/112,.36,1.35)
        dyed=(base[None,None,:]*(1-highlight[:,:,None])+print_colour[None,None,:]*highlight[:,:,None])*shade[:,:,None]
        if look[0]!="Carmine halter":
            # The top and the central brief panels have their own UV islands.
            # Reweave their bright motifs as well as their coloured ground.
            panel=(xx>.298)&(xx<.704)&(yy>.751)
            fabric=np.maximum(fabric,panel*np.clip((val-9)/16,0,1))
            weave=(1+.018*np.sin(xx*1950)*np.sin(yy*1650))[:,:,None]
            lighting=(.84+.24*np.clip(val/126,.15,1.45))[:,:,None]
            if look[0]=="Petrol and denim":
                rib=.86+.115*np.cos(2*np.pi*(xx*31+yy*5))**6
                dyed=base*lighting*weave*rib[:,:,None]+np.clip((val-166)/90,0,1)[:,:,None]*14
            elif look[0]=="Marigold racer":
                lanes=(xx*2.6+yy*1.1)%1
                flash=np.clip((.13-abs(lanes-.48))*130,0,1)
                dyed=(base*(1-flash[:,:,None])+np.array([49,34,40])*flash[:,:,None])*lighting*weave
            else:
                wave=(xx*3.7+yy*2.1+np.sin(xx*15+yy*3)*.13)%1
                line=np.clip((.044-abs(wave-.53))*135,0,1)
                dyed=(base*(1-line[:,:,None])+print_colour*line[:,:,None])*lighting*weave
        mix(fabric,dyed)
    elif donor==DENIM:
        jeans=(((xx<.34)|(xx>.66))&(yy>.52)&(yy<.69)&(g>r*.87)&(b>r*.84))
        mix(jeans,secondary[None,None,:]*np.clip((val+8)/112,.25,1.7)[:,:,None])
        top=(xx>.332)&(xx<.668)&(((yy<.258)|(yy>.485))&(yy<.775))
        mix(top,base[None,None,:]*np.clip((val+11)/187,.14,1.42)[:,:,None])
        trim=((xx>.40)&(xx<.60)&(yy>.31)&(yy<.53)&(b>r*1.025))
        mix(trim,print_colour[None,None,:]*np.clip((val+20)/150,.2,1.40)[:,:,None])
        boots=region(triangles,centre[:,2]<39,size)
        leather=secondary if look[4]=="shorts" else np.array([222,210,191])
        mix(boots,leather[None,None,:]*np.clip((val+4)/177,.14,1.4)[:,:,None])
    elif donor==LACE:
        panel=(xx>.33)&(xx<.67)&(np.minimum(np.minimum(r,g),b)>13)
        highlights=np.clip((val-42)/118,0,1)
        lace=base[None,None,:]*(.55+val[:,:,None]/163)+print_colour[None,None,:]*highlights[:,:,None]*.55
        mix(panel,lace)
    return Image.fromarray(np.uint8(np.clip(colour,0,255))),normal


def fit_band(tris, low, high, colour, accent, maps, size, buckle=False):
    # A raised fabric edge follows the existing rib cage or waistband through
    # every pose. Its original joint influences are interpolated at both hems.
    torso=tris[np.max(abs(tris[:,:,0]),axis=1)<25]
    band=clip(clip(torso,low,True),high,False)
    band[:,:,:3]+=band[:,:,3:6]*.23
    angle=np.arctan2(band[:,:,0],-(band[:,:,1]-2))/(2*np.pi)+.5
    crossing=angle.max(1)-angle.min(1)>.5
    angle[crossing]=np.where(angle[crossing]<.5,angle[crossing]+1,angle[crossing])
    angle=np.minimum(angle,1)
    strip_w,strip_h=520,64
    uu,vv=np.meshgrid(np.linspace(0,1,strip_w),np.linspace(0,1,strip_h))
    threads=.94+.033*np.cos(uu*1655)*np.cos(vv*113)+.026*np.sin(vv*100)
    edge=np.exp(-((vv-.075)/.024)**2)+np.exp(-((vv-.92)/.024)**2)
    if buckle:
        dx=abs(uu-.5)
        metal=((dx<.033)&((dx>.026)|(vv<.21)|(vv>.78))).astype(float)
        edge=np.maximum(edge*.16,metal)
    dye=np.clip(colour[None,None,:]*threads[:,:,None]*(1-edge[:,:,None])+accent[None,None,:]*edge[:,:,None],0,255)
    x,y=size+6,size+size//2+8
    strip=Image.fromarray(np.uint8(dye))
    maps[0].paste(strip,(x,y))
    maps[1].paste(Image.new("RGB",(strip_w,strip_h),(128,128,255)),(x,y))
    band[:,:,6]=(x+2+angle*(strip_w-4))/(size*2)
    band[:,:,7]=(y+2+(1-np.clip((band[:,:,2]-low)/(high-low),0,1))*(strip_h-4))/(size*2)
    return band


def pack_sheets(tris,sheets):
    # Keep every used texel at its original resolution. Store just the
    # connected islands used by the fitted body, neck, soles and cloth.
    width,height=sheets[0].size
    uv=tris[:,:,6:8]
    mask=np.zeros((height//3,width//3),np.uint8)
    for patch in np.rint(uv*([mask.shape[1]-1,mask.shape[0]-1])).astype(np.int32):
        cv2.fillConvexPoly(mask,patch,255)
    mask=cv2.dilate(mask,np.ones((3,3),np.uint8))
    _,labels=cv2.connectedComponents(mask)
    mid=np.clip(uv.mean(1),0,.999999)*[mask.shape[1]-1,mask.shape[0]-1]
    label=labels[np.rint(mid[:,1]).astype(int),np.rint(mid[:,0]).astype(int)]
    pixel=uv*[width,height]
    boxes=[]
    for name in np.unique(label):
        group=pixel[label==name]
        x,y=np.maximum(0,np.floor(group.min(axis=(0,1)))-5).astype(int)
        r,b=np.minimum([width,height],np.ceil(group.max(axis=(0,1)))+5).astype(int)
        boxes.append((name,x,y,r-x,b-y))
    boxes.sort(key=lambda rect:max(rect[3:]),reverse=True)
    def fit(w,h):
        free=[(0,0,w,h)]
        result=[]
        for name,x,y,rw,rh in boxes:
            fits=[r for r in free if r[2]-r[0]>=rw and r[3]-r[1]>=rh]
            if not fits:return None
            a,b,_,_=min(fits,key=lambda r:min(r[2]-r[0]-rw,r[3]-r[1]-rh))
            c,d=a+rw,b+rh
            result.append((name,x,y,rw,rh,a,b))
            spare=[]
            for l,t,r,btm in free:
                if c<=l or r<=a or d<=t or btm<=b:
                    spare.append((l,t,r,btm));continue
                if l<a:spare.append((l,t,a,btm))
                if c<r:spare.append((c,t,r,btm))
                if t<b:spare.append((l,t,r,b))
                if d<btm:spare.append((l,d,r,btm))
            free=[v for v in set(spare) if not any(v!=o and o[0]<=v[0] and o[1]<=v[1] and o[2]>=v[2] and o[3]>=v[3] for o in spare)]
        return result
    dims=[512,640,768,896,1024,1152,1280,1408,1536]
    sizes=sorted(((w,h) for w in dims for h in dims if w*h<width*height),key=lambda s:(s[0]*s[1],abs(s[0]-s[1])))
    for w,h in sizes:
        layout=fit(w,h)
        if layout is None:continue
        result=[Image.new("RGB",(w,h),c) for c in [(42,38,40),(128,128,255)]]
        for name,x,y,rw,rh,a,b in layout:
            use=label==name
            uv[use]=(pixel[use]+[a-x,b-y])/[w,h]
            for source,dest in zip(sheets,result):
                dest.paste(source.crop((x,y,x+rw,y+rh)),(a,b))
        return result
    return sheets


def trim_donor_collar(triangles, collar):
    """Keep the collar attached to the shoulders and discard donor hair below the cut."""
    xyz = triangles[:, :, :3].round(3)
    vertices, inverse = np.unique(xyz.reshape(-1, 3), axis=0, return_inverse=True)
    corners = inverse.reshape(-1, 3)
    attached = (xyz[:, :, 2].min(axis=1) < collar - 7)
    while True:
        used = np.zeros(len(vertices), dtype=bool)
        used[corners[attached].ravel()] = True
        spreading = used[corners].any(axis=1)
        if np.array_equal(spreading, attached):
            return triangles[attached]
        attached = spreading


def bake(source, original, output, donors, role, look):
    character=Model(original/(role+".glb"))
    target_head=character.triangles(1,character.joints)
    skin=sample_skin(character,1,target_head)
    style=look[4]
    top = DENIM if style=="cami" else LACE if style=="lace" else SPORT
    bottom = LACE if style in ("swim","lace") else DENIM
    fabrics=list(dict.fromkeys([top,SPORT,bottom]))
    painted={name:donors[name].triangles(0,character.joints) for name in fabrics}
    # Use a two-by-two atlas so all dressed body sections still share one
    # material and draw call. Keep the original source texel density per tile.
    tiles=2
    size=768
    maps=[Image.new("RGB",(tiles*size,tiles*size),fill) for fill in [(37,35,41),(128,128,255)]]
    for i,name in enumerate(fabrics):
        group=painted[name]
        x,y=i%tiles,i//tiles
        images=atlas(source,name,group,look,skin,size)
        group[:,:,6]=(group[:,:,6]+x)/tiles
        group[:,:,7]=(group[:,:,7]+y)/tiles
        for sheet,img in zip(maps,images):
            sheet.paste(img,(x*size,y*size))
    if style=="swim":
        # Sandals lie on two independent ankle rings.
        upper=clip(painted[SPORT],11.5,True)
        lower=clip(painted[LACE],11.5,False)
        for side in (-1,1):
            join(lower,upper,11.5,3.5,side*12,9)
        body=np.concatenate([lower,upper])
    else:
        waist=91.6 if style!="lace" else 88.4
        lower=clip(painted[bottom],waist,False,True)
        rise=100.4-waist
        lower[:,:,2]+=rise*np.clip((lower[:,:,2]-60)/(waist-60),0,1)**2
        waist+=rise
        upper=clip(painted[SPORT],waist,True,True)
        if style in ("cami","lace"):
            hem=111.0 if style=="cami" else 113.0
            mid=clip(upper,hem,False,True)
            upper=clip(painted[top],hem,True,True)
            join(mid,upper,hem,4.0)
            upper=np.concatenate([mid,upper])
        join(lower,upper,waist,4.0)
        body=np.concatenate([lower,upper])
    # Keep the head and expressions of the selected driver. The donor's neck
    # meets its own neckline, then blends into the driver's jaw below the chin.
    collar=150.1
    neck=clip(donors[top].triangles(1,character.joints),collar,False)
    face=clip(target_head,collar,True)
    join(neck,face,collar,2.8,radius=15)
    # The six original head atlases have different necklines. Put the new
    # collar on its donor's UV map and match its colour to the face above.
    uv=np.clip(neck[:,:,6:8],0,.9999)
    uv_min=uv.min(axis=(0,1))
    uv_max=uv.max(axis=(0,1))
    headstem=FILES[top]+"_head_"
    source_head=Image.open(source/(headstem+"color.tga")).convert("RGB")
    box=tuple((np.r_[uv_min,uv_max]*source_head.width).astype(int))
    colour=np.asarray(source_head.crop(box).resize((size,size),Image.Resampling.LANCZOS),dtype=float)
    rr,gg,bb=colour.transpose(2,0,1)
    # Sample only the low collar polygons, excluding the donor's hair, straps
    # and the unused parts of its face map that happen to share the rectangle.
    pts=neck.mean(1)
    uv_probe=pts[(pts[:,2]>143)&(pts[:,2]<149)&(pts[:,1]<7),6:8]
    norm_uv=np.clip((uv_probe-uv_min)/(uv_max-uv_min),0,.999)
    samples=colour[(norm_uv[:,1]*size).astype(int),(norm_uv[:,0]*size).astype(int)]
    samples=samples[(samples[:,0]>samples[:,1]*1.06)&(samples[:,1]>samples[:,2]*1.025)&(samples[:,0]>95)]
    tint=np.clip(.97*skin/np.median(samples,axis=0),.63,1.55)
    skinmask=np.clip((rr-gg-3)/18,0,1)*np.clip((gg-bb+1)/9,0,1)
    colour*=1+(tint-1)*skinmask[:,:,None]
    collar_tile=(size,size)
    collar_size=(size,size//2)
    maps[0].paste(Image.fromarray(np.uint8(np.clip(colour,0,255))).resize(collar_size,Image.Resampling.LANCZOS),collar_tile)
    head_normal=Image.open(source/(headstem+"normal.tga")).convert("RGB")
    maps[1].paste(head_normal.crop(box).resize(collar_size,Image.Resampling.LANCZOS),collar_tile)
    neck[:,:,6:8]=(1+(uv-uv_min)/(uv_max-uv_min)*[1,.5])/tiles
    parts=[trim_donor_collar(np.concatenate([body,neck]),collar)]
    if role=="jules":
        parts.append(fit_band(painted[SPORT],119.7,124.7,rgb(look[1]),rgb(look[2]),maps,size))
    if role in ("vega","sable"):
        parts.append(fit_band(lower,96.75,99.35,rgb(look[3]),np.array([211,165,88]),maps,size,True))
    dressed=np.concatenate(parts)
    maps=pack_sheets(dressed,maps)
    portrait_name=character.doc["materials"][1]["name"].removesuffix("_head")+"-colour.webp"
    portrait=Path(__file__).resolve().parents[1]/"src/cinematic/faces"/portrait_name
    maps[0]=match_collar(dressed,face,maps[0],Image.open(portrait))
    character.geometry(0,dressed)
    character.geometry(1,face)
    d=character.doc
    material=d["materials"][0]
    material["name"]=role+"_racewear"
    material["extras"]={"outfit":look[0]}
    color_index=material["pbrMetallicRoughness"]["baseColorTexture"]["index"]
    image_id=d["textures"][color_index]["source"]
    for i,sheet in enumerate(maps):
        encoded=BytesIO()
        sheet.save(encoded,"JPEG",quality=88 if i==0 else 84,optimize=True)
        image={"mimeType":"image/jpeg","bufferView":character.view(encoded.getvalue())}
        if i==0:
            d["images"][image_id]=image
        else:
            material["normalTexture"]={"index":len(d["textures"]),"scale":.38}
            d["textures"].append({"source":len(d["images"])})
            d["images"].append(image)
    character.save(output/(role+".glb"))
    print(role,look[0],len(dressed),"body triangles",maps[0].size,flush=True)


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("donors",type=Path)
    parser.add_argument("original_crew",type=Path)
    parser.add_argument("--out",type=Path,default=Path(__file__).resolve().parents[1]/"src/models/crew")
    args=parser.parse_args()
    if args.original_crew.resolve()==args.out.resolve():
        parser.error("Choose a separate source directory for the original crew.")
    args.out.mkdir(exist_ok=True,parents=True)
    templates={name:Model(args.donors/(name+".glb")) for name in FILES}
    for key,look in LOOKS.items():
        bake(args.donors,args.original_crew,args.out,templates,key,look)
