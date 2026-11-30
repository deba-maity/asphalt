"""Prepare the Wayfarer's headless armor and facial maps from their licensed sources.

The existing Warden model supplies the unchanged Knight rig and closed armor.
Use --fetch to retrieve the five pinned original Rocketbox files for Blender.
"""
import argparse
import copy
import hashlib
import json
import urllib.request
from pathlib import Path

import numpy as np
from PIL import Image
from compile_performance_assets import Builder, OUT, ROOT, Source
from forge_trial_costumes import add_travel_baldric, travel_sleeves


CACHE = ROOT / "tools/cache/wayfarer-face"


def fetch():
    entry = json.loads((OUT / "character_sources.json").read_text(encoding="utf-8"))["face"]
    base = f'https://raw.githubusercontent.com/microsoft/Microsoft-Rocketbox/{entry["commit"]}/{entry["folder"]}'
    CACHE.mkdir(parents=True, exist_ok=True)
    for path, digest in entry["files"].items():
        local = CACHE / Path(path).name
        data = local.read_bytes() if local.is_file() else urllib.request.urlopen(f"{base}/{path}", timeout=90).read()
        if hashlib.sha1(f"blob {len(data)}\0".encode("ascii") + data).hexdigest() != digest:
            raise ValueError(f"Rocketbox source differs from pinned Git object: {path}")
        if not local.is_file():
            local.write_bytes(data)


class Cuirass:
    """Project the baldric onto the curved breastplate and borrow its weights."""

    def __init__(self, points, faces):
        triangle=points[faces]
        chest=(triangle[:,:,1].max(axis=1)>1.10) & (triangle[:,:,1].min(axis=1)<1.61)
        chest &= np.abs(triangle[:,:,0]).min(axis=1)<.22
        self.faces=faces[chest]
        self.xyz=points[self.faces]
        self.a=self.xyz[:,0,:2]
        self.ab=self.xyz[:,1,:2]-self.a
        self.ac=self.xyz[:,2,:2]-self.a
        self.det=self.ab[:,0]*self.ac[:,1]-self.ab[:,1]*self.ac[:,0]
        self.valid=np.abs(self.det)>1e-9
        self.det=np.where(self.valid,self.det,1)

    def sample(self, xy):
        delta=xy-self.a
        b=(delta[:,0]*self.ac[:,1]-delta[:,1]*self.ac[:,0])/self.det
        c=(self.ab[:,0]*delta[:,1]-self.ab[:,1]*delta[:,0])/self.det
        weights=np.stack((1-b-c,b,c),axis=1)
        present=self.valid & (weights.min(axis=1)>-1e-5)
        if not np.any(present):
            # At the raised collar the shield cut can end at an open boundary.
            tri,corner=np.unravel_index(np.linalg.norm(self.xyz[:,:,:2]-xy,axis=2).argmin(),self.xyz.shape[:2])
            return self.xyz[tri,corner,2],self.faces[tri],np.eye(3)[corner]
        heights=(self.xyz[:,:,2]*weights).sum(axis=1)
        tri=np.where(present,heights,-np.inf).argmax()
        return heights[tri],self.faces[tri],weights[tri]


def remove_collar_scraps(points, faces):
    # Cutting the two pauldrons can leave disconnected tips outside the new
    # collar. Weld coincident UV seams for this topology check only.
    _, welded = np.unique(np.round(points, 5), axis=0, return_inverse=True)
    welded = welded.ravel()
    parents = np.arange(welded.max()+1)
    def root_of(vertex):
        while parents[vertex] != vertex:
            parents[vertex] = parents[parents[vertex]]
            vertex = parents[vertex]
        return vertex
    for a, b, c in welded[faces]:
        parents[root_of(a)] = root_of(b)
        parents[root_of(b)] = root_of(c)
    islands = np.array([root_of(v) for v in welded[faces[:, 0]]])
    components, inverse = np.unique(islands, return_inverse=True)
    bottoms = np.full(len(components), np.inf)
    np.minimum.at(bottoms, inverse, points[faces, 1].min(axis=1))
    return faces[bottoms[inverse] < 1.50]


def fit_travel_armor():
    base = Source(OUT / "warden.glb")
    part = base.doc["meshes"][0]["primitives"][0]
    points = base.array(part["attributes"]["POSITION"])
    faces = base.array(part["indices"]).reshape(-1, 3)
    # The fitted cloth replaces the helmet and both rigid shoulder shells.
    # Retain the articulated elbow plates and the central cuirass.
    helmet = (np.abs(points[:, 0]) < .175) & (points[:, 1] > 1.555)
    x = np.abs(points[:,0])
    shoulders = (x>.170) & (x<.490) & (points[:,1]>1.300)
    keep = remove_collar_scraps(points, faces[~(helmet|shoulders)[faces].any(axis=1)])
    ids, remap = np.unique(keep.flatten(), return_inverse=True)
    b = Builder()
    for key in ("asset", "scenes", "scene", "nodes", "skins", "meshes", "materials", "textures", "images", "samplers"):
        if key in base.doc:
            b.doc[key] = copy.deepcopy(base.doc[key])
    for skin in b.doc["skins"]:
        skin["inverseBindMatrices"] = b.array(base.array(skin["inverseBindMatrices"]), "MAT4")
    result = b.doc["meshes"][0]["primitives"][0]
    result["indices"] = b.array(remap.astype(np.uint16), "SCALAR", 5123)
    for semantic, index in part["attributes"].items():
        original = base.doc["accessors"][index]
        # Source.array returns floating point for normalized attributes.
        component = 5126 if original.get("normalized") else original["componentType"]
        result["attributes"][semantic] = b.array(base.array(index)[ids], original["type"], component)
    garment = travel_sleeves()
    sleeve_count=len(garment.verts)
    shell=Cuirass(points,keep)
    add_travel_baldric(garment,lambda xy:shell.sample(xy)[0])
    garment.emit(b,"TravelSleeves")
    source_node = next(i for i,node in enumerate(base.doc["nodes"]) if node.get("mesh")==0)
    cloth_node = len(b.doc["nodes"])-1
    b.doc["nodes"][cloth_node]["skin"] = base.doc["nodes"][source_node]["skin"]
    parent = next((node for node in b.doc["nodes"] if source_node in node.get("children",[])),None)
    if parent is not None: parent["children"].append(cloth_node)
    else: b.doc["scenes"][b.doc["scene"]]["nodes"].append(cloth_node)
    joints = {base.doc["nodes"][node]["name"]:i for i,node in enumerate(base.doc["skins"][0]["joints"])}
    weights, bones = [],[]
    def blend(low, high, value):
        t=np.clip((value-low)/(high-low),0.,1.)
        return t*t*(3.-2.*t)
    base_joints=base.array(part["attributes"]["JOINTS_0"])
    base_weights=base.array(part["attributes"]["WEIGHTS_0"])
    for i,vertex in enumerate(garment.verts):
        if i>=sleeve_count:
            _,face,barycentric=shell.sample(vertex[:2])
            skin=np.zeros(len(joints))
            np.add.at(skin,base_joints[face].ravel(),(base_weights[face]*barycentric[:,None]).ravel())
            selected=np.argsort(skin)[-4:]
            values=np.maximum(0,skin[selected])
            bones.append(selected)
            weights.append(values/values.sum())
            continue
        side="l" if vertex[0]>0 else "r"
        x=abs(vertex[0]);c=blend(.147,.248,x);a=blend(.206,.331,x);f=blend(.462,.53,x)
        weights.append([1-c,c*(1-a),c*a*(1-f),c*a*f])
        bones.append([joints["spine_03"],joints["clavicle_"+side],joints["upperarm_"+side],joints["lowerarm_"+side]])
    attrs=b.doc["meshes"][-1]["primitives"][0]["attributes"]
    attrs["JOINTS_0"]=b.array(bones,"VEC4",5123)
    attrs["WEIGHTS_0"]=b.array(weights,"VEC4")
    b.write(OUT / "rayan.glb")
    print(f"Traveler armor: {len(keep):,} triangles, {len(faces)-len(keep):,} helm and shoulder triangles removed.")


def prepare_maps():
    # Hair under the cards is part of the head UV atlas. Matching its dry
    # response prevents broad skin highlights appearing between individual curls.
    color = np.asarray(Image.open(CACHE / "m006_head_color.tga").convert("RGB").resize((512,512)),dtype=float)/255
    spec = np.asarray(Image.open(CACHE / "m006_head_specular.tga").convert("L").resize((512,512)),dtype=float)/255
    y,x = np.mgrid[:512,:512] / 511.
    luminance = color @ np.array([.25,.60,.15])
    scalp_region = np.maximum(np.clip((.33-y)*8,0,1),np.clip((np.abs(x-.50)-.13)*8,0,1))
    hair = np.clip((.38-luminance)/.25,0,1) * scalp_region * np.clip((.72-y)*12,0,1)
    eye = ((y>.85) & (x>.17) & (x<.35)).astype(float)
    surface = np.stack((hair,spec,eye),axis=2)
    Image.fromarray(np.rint(surface*255).astype(np.uint8)).save(OUT / "textures/wayfarer-surface.webp", quality=90, method=6)
    for source, output, size in [
        ("head_color", "skin", 768), ("head_normal", "skin-normal", 512), ("opacity_color", "hair", 512)
    ]:
        image = Image.open(CACHE / f"m006_{source}.tga")
        image = image.convert("RGBA" if output == "hair" else "RGB")
        image = image.resize((size, size), Image.Resampling.LANCZOS)
        image.save(OUT / "textures" / f"wayfarer-{output}.webp", quality=92, method=6)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--fetch", action="store_true")
    args = parser.parse_args()
    if args.fetch:
        fetch()
    fit_travel_armor()
    prepare_maps()
