"""Pack licensed architectural meshes for instancing. Pass the directory containing the original GLBs.

The buildings retain their stoops, canopies, fire escapes and stepped crowns. Nightshift applies
its own night windows and shop interiors in metre space. Source credits are in public/credits.html.
"""
import base64
import io
import json
import struct
import sys
from pathlib import Path

import numpy as np
from PIL import Image

source = Path(sys.argv[1])
target = Path(__file__).resolve().parents[1] / "src/models/meridian-blocks.json"
types = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
widths = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}
encode = lambda arr: base64.b64encode(arr.tobytes()).decode()
models = {
    "row": "brownstone-row-house", "deli": "corner-deli-building",
    "walkup": "brick-building-with-water-tower", "deco": "art-deco-setback-tower",
    "tower": "glass-curtain-wall-tower", "office": "limestone-office-building",
}


def room_uv(pos, index):
    # Recessed glazing in each row house is one connected pane. Map individual
    # rooms to lit or shuttered windows from the existing hotel photograph.
    parent=list(range(len(pos)))
    def root(i):
        while parent[i]!=i:
            parent[i]=parent[parent[i]]; i=parent[i]
        return i
    weld={}
    for i,p in enumerate(pos):
        key=tuple(np.round(p,4))
        if key in weld: parent[i]=weld[key]
        else: weld[key]=i
    for a,b,c in index.reshape(-1,3):
        r=root(a);parent[root(b)]=r;parent[root(c)]=r
    groups={}
    for i in range(len(pos)): groups.setdefault(root(i),[]).append(i)
    uv=np.zeros((len(pos),2)); windows=[(.036,.028,.108,.167),(.29,.032,.357,.165),(.164,.405,.231,.542),(.66,.405,.729,.54),(.536,.027,.608,.165)]
    for points in groups.values():
        xyz=pos[points];a=xyz.min(axis=0);size=np.maximum(xyz.max(axis=0)-a,.0001)
        axis=0 if size[0]>=size[2] else 2
        slot=int(abs(a[0]*3+a[1]*5+a[2]*7))%len(windows)
        u,top,right,bottom=windows[slot]
        uv[points,0]=u+(xyz[:,axis]-a[axis])/size[axis]*(right-u)
        uv[points,1]=1-bottom+(xyz[:,1]-a[1])/size[1]*(bottom-top)
    return uv


def cook(key, name):
    data = (source / (name + ".glb")).read_bytes()
    length = struct.unpack_from("<I", data, 12)[0]
    doc = json.loads(data[20:20+length])
    raw = data[28+length:]

    def read(n):
        a = doc["accessors"][n]
        view = doc["bufferViews"][a["bufferView"]]
        stride = widths[a["type"]]
        dt = np.dtype(types[a["componentType"]])
        return np.ndarray((a["count"], stride), dtype=dt, buffer=raw,
                          offset=view.get("byteOffset", 0)+a.get("byteOffset", 0),
                          strides=(view.get("byteStride", stride*dt.itemsize), dt.itemsize))

    def transform(n, parent):
        node = doc["nodes"][n]
        if "matrix" in node:
            m = np.array(node["matrix"]).reshape(4, 4).T
        else:
            x, y, z, w = node.get("rotation", [0, 0, 0, 1])
            m = np.eye(4)
            m[:3,:3] = np.array([[1-2*y*y-2*z*z, 2*x*y-2*w*z, 2*x*z+2*w*y],
                                 [2*x*y+2*w*z, 1-2*x*x-2*z*z, 2*y*z-2*w*x],
                                 [2*x*z-2*w*y, 2*y*z+2*w*x, 1-2*x*x-2*y*y]]) @ np.diag(node.get("scale", [1, 1, 1]))
            m[:3,3] = node.get("translation", [0, 0, 0])
        m = parent @ m
        for p in doc["meshes"][node["mesh"]]["primitives"] if "mesh" in node else []:
            yield p, m
        for child in node.get("children", []):
            yield from transform(child, m)

    pixels = {}
    def albedo(material, uv):
        pbr = material.get("pbrMetallicRoughness", {})
        tint = np.array(pbr.get("baseColorFactor", [1]*4)[:3])
        idx = pbr.get("baseColorTexture", {}).get("index")
        if idx is None:
            return np.tile(tint, (len(uv), 1))
        index = doc["textures"][idx]["source"]
        if index not in pixels:
            view = doc["bufferViews"][doc["images"][index]["bufferView"]]
            start = view.get("byteOffset", 0)
            with Image.open(io.BytesIO(raw[start:start+view["byteLength"]])) as im:
                pixels[index] = np.array(im.convert("RGB").resize((32, 32), Image.Resampling.BOX)) / 255
        rgb = pixels[index][(uv[:,1]*32).astype(int)%32, (uv[:,0]*32).astype(int)%32]
        return np.where(rgb <= .04045, rgb/12.92, ((rgb+.055)/1.055)**2.4) * tint

    parts = []
    flip = np.diag([-1, 1, -1, 1]) if key == "row" else np.eye(4)
    for node in doc["scenes"][doc.get("scene", 0)]["nodes"]:
        for p, m in transform(node, flip):
            material = doc["materials"][p["material"]]
            label = material["name"]
            if label in {"Sidewalk", "Base_Earth"}:
                continue
            tag = "detail"
            if label.startswith("Facade_"):
                tag = "office" if "Glass" in label or "Deco" in label else "stone" if "Limestone" in label else "brick"
            elif label == "Party_Brick":
                tag = "party"
            elif label.startswith("Shop_"):
                tag = "shop"
            elif label == "Res_Glass":
                tag = "room"
            a = p["attributes"]
            pos = read(a["POSITION"]) @ m[:3,:3].T + m[:3,3]
            normal = read(a["NORMAL"]) @ np.linalg.inv(m[:3,:3])
            uv = read(a["TEXCOORD_0"]) if "TEXCOORD_0" in a else np.zeros((len(pos), 2))
            parts.append((tag, pos, normal, uv, read(p["indices"]).ravel(), albedo(material, uv)))
    vertices = np.vstack([p[1] for p in parts])
    lo, hi = vertices.min(axis=0), vertices.max(axis=0)
    size = hi - lo
    origin = np.array([(lo[0]+hi[0])/2, lo[1], (lo[2]+hi[2])/2])
    result = {}
    for tag in sorted({p[0] for p in parts}):
        positions, normals, colors, texcoords, indices = [], [], [], [], []
        count = 0
        for t, position, normal, uv, index, rgb in parts:
            if t != tag: continue
            pos = (position-origin)/size
            positions.append(np.round(pos*32767).astype("<i2"))
            n = normal*size
            n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
            normals.append(np.round(n*127).astype("i1"))
            if tag == "detail":
                colors.append(np.round(np.clip(rgb,0,1)*255).astype("u1"))
            elif tag == "room":
                texcoords.append(np.round(room_uv(position,index)*65535).astype("<u2"))
            else:
                # Local U multiplied by the instance's actual wall width gives metre-scale projection.
                xface = np.abs(normal[:,0]) > np.abs(normal[:,2])
                u = np.where(xface, pos[:,2]*np.sign(normal[:,0]), -pos[:,0]*np.sign(normal[:,2]))+.5
                v = np.clip(uv[:,1],0,1) if tag in {"room","shop"} else pos[:,1]
                texcoords.append(np.round(np.clip(np.stack([u,v],axis=1),0,1)*65535).astype("<u2"))
            indices.append(index.astype("i4")+count)
            count += len(pos)
        arrays=[np.vstack(positions),np.vstack(normals),np.vstack(colors or texcoords)]
        fields=["p","n","c" if colors else "uv"]
        joined=np.hstack([a.copy().view("u1") for a in arrays])
        _,keep,remap=np.unique(joined,axis=0,return_index=True,return_inverse=True)
        wires=remap.ravel()[np.concatenate(indices)].astype("<u2")
        item={f:encode(arr[keep]) for f,arr in zip(fields,arrays)}
        item["i"]=encode(wires)
        result[tag]=item
    return result


bundle = {key:cook(key, name) for key,name in models.items()}
target.write_text(json.dumps(bundle,separators=(",",":"))+"\n",encoding="utf-8")
print(target.name, target.stat().st_size, "bytes")
