"""Bake compact correspondence maps for the painted performances.

Run with Python, NumPy, OpenCV and Pillow. All inputs are committed game artwork
and hand-placed anatomical landmarks. Runtime playback only samples the maps.
"""

from pathlib import Path
import argparse
import json

import cv2
import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
ART = HERE.parents[1] / "ramayana/mithila/art"
TIMES = [0.0, .34, .82, 1.36, 1.92, 2.65, 3.22, 3.49, 4.96]
RITUAL = ["neutral", "gather", "reach", "rise", "latch", "pull", "draw", "release", "latch"]
SOCKETS = ["palm_n", "palm_f", "elbow_n", "elbow_f", "ankle_n", "ankle_f", "toe_n", "toe_f", "heel_n", "heel_f", "neck", "waist_n", "shoulder_n", "ear"]
STEP = 3.5
BAKE_SCALE = 1.65
# Pixel coordinates in the maps represent UV pairs as high-byte/low-byte integers.
# Linear filtering would corrupt a carry between the two bytes.
BONES = [
    ("neck", "eye", 1.0), ("ear", "crown", 1.0), ("ear", "chin", 1.0),
    ("waist_n", "shoulder_n", .78), ("waist_f", "shoulder_f", .82),
    ("hip_n", "knee_n", .9), ("hip_f", "knee_f", .9),
    ("knee_n", "ankle_n", .82), ("knee_f", "ankle_f", .82),
    ("heel_n", "toe_n", .9), ("heel_f", "toe_f", .9),
    ("shoulder_n", "elbow_n", .85), ("shoulder_f", "elbow_f", .85),
    ("elbow_n", "wrist_n", .8), ("elbow_f", "wrist_f", .8),
    ("wrist_n", "palm_n", 1.0), ("wrist_f", "palm_f", 1.0),
]


def turning_half(a, b):
    """Preserve projected length as a limb swings around its joint."""
    lengths = np.linalg.norm(a), np.linalg.norm(b)
    angle_a, angle_b = np.arctan2(a[1], a[0]), np.arctan2(b[1], b[0])
    turn = np.arctan2(np.sin(angle_b-angle_a), np.cos(angle_b-angle_a))
    angle = angle_a + turn * .5
    return np.array([np.cos(angle), np.sin(angle)]) * np.mean(lengths)


def midway(a, b):
    mid = {name: (v + b[name]) * .5 for name, v in a.items()}
    for root, child in [("shoulder_n","elbow_n"),("elbow_n","wrist_n"),("wrist_n","palm_n"),
                        ("shoulder_f","elbow_f"),("elbow_f","wrist_f"),("wrist_f","palm_f"),
                        ("shoulder","elbow"),("elbow","wrist"),("wrist","palm"),("knee","ankle"),("ankle","toe")]:
        if root not in mid or child not in mid:continue
        arc = mid[root] + turning_half(a[child]-a[root], b[child]-b[root])
        mid[child] = mid[child] * .55 + arc * .45
    return mid


def controls(first, second, bones=BONES):
    mid = midway(first, second)
    a, b, m = [], [], []
    for name in first:
        a.append(first[name]); b.append(second[name]); m.append(mid[name])
    # A pair of points on each side specifies local rotation and preserves volume.
    for root, tip, amount in bones:
        for t, r in ((.28, 7.), (.72, 5.5)):
            for side in (-1., 1.):
                for pose, result in ((first,a), (second,b), (mid,m)):
                    ray = pose[tip] - pose[root]
                    normal = np.array([-ray[1], ray[0]]) / max(.001, np.linalg.norm(ray))
                    result.append(pose[root]+ray*t+normal*r*amount*side)
    return np.array(a), np.array(b), np.array(m), mid


def displacement(points, source, dest):
    """Local affine moving least squares with smooth weights around registered contours."""
    shape = points.shape
    flat = points.reshape(-1,2)
    output = np.empty_like(flat)
    for start in range(0,len(flat),1200):
        p = flat[start:start+1200]
        delta = p[:,None,:] - source
        weight = 1. / (np.sum(delta*delta,axis=-1)+2.5)**1.34
        weight /= weight.sum(axis=1,keepdims=True)
        a = weight @ source
        b = weight @ dest
        u = source[None,:,:]-a[:,None,:]
        v = dest[None,:,:]-b[:,None,:]
        # Regularize the least-squares fit towards a rigid similarity where landmarks
        # are collinear (notably at long forearms and toes).
        utu = np.einsum("mni,mn,mnj->mij",u,weight,u)
        utv = np.einsum("mni,mn,mnj->mij",u,weight,v)
        length = np.maximum(1.e-8,utu[:,0,0]+utu[:,1,1])
        cs = (utv[:,0,0]+utv[:,1,1])/length
        sn = (utv[:,0,1]-utv[:,1,0])/length
        sim = np.stack((cs,sn,-sn,cs),axis=-1).reshape(-1,2,2)
        utu += np.eye(2)*14.
        model = np.linalg.solve(utu,utv+sim*14.)
        output[start:start+len(p)] = b + np.einsum("mi,mij->mj",p-a,model)
    return output.reshape(shape)


def remap(img, p, mode=cv2.BORDER_REPLICATE):
    p = p.astype(np.float32)
    return cv2.remap(img,p[:,:,0],p[:,:,1],cv2.INTER_LINEAR,borderMode=mode)


def read_key(prefix, name, records):
    row = records[name]
    path = ART/(prefix+"-"+name+".webp")
    if not path.exists(): path=HERE/"paint"/path.name
    image = np.array(Image.open(path).convert("RGBA"))
    return image, np.array(row["rect"]), {k:np.array(v,dtype=float) for k,v in row["points"].items()}


def uv_coordinates(world, rect):
    return (world-rect[:2])/rect[2:]


def correspondence(key_a, key_b, domain, grid_shape,bones=BONES):
    image_a, rect_a, pts_a = key_a
    image_b, rect_b, pts_b = key_b
    ca, cb, cm, mid = controls(pts_a,pts_b,bones)
    W,H = grid_shape
    lo = domain[:2]
    yy,xx = np.indices((H,W),dtype=np.float32)
    grid = np.dstack((xx,yy))*STEP+lo
    coarse_a=displacement(grid,cm,ca).astype("float32")
    coarse_b=displacement(grid,cm,cb).astype("float32")
    height,width=np.ceil(domain[2:][::-1]*BAKE_SCALE).astype(int)
    yy,xx=np.indices((height,width),dtype=np.float32)
    query=np.dstack((xx,yy))/(BAKE_SCALE*STEP)
    rest_a=remap(coarse_a,query)
    rest_b=remap(coarse_b,query)

    def luminance(image, world, rect):
        uv=uv_coordinates(world,rect)
        pixels=remap(image,uv*np.array(image.shape[1::-1])-.5,cv2.BORDER_CONSTANT)
        # Alpha edges strongly constrain silhouettes even where both limbs bear gold cloth.
        return np.rint((.54*cv2.cvtColor(pixels[:,:,:3],cv2.COLOR_RGB2GRAY)+90.)*(pixels[:,:,3]/255.)).astype(np.uint8)

    gray_a=luminance(image_a,rest_a,rect_a)
    gray_b=luminance(image_b,rest_b,rect_b)
    flow=cv2.DISOpticalFlow_create(cv2.DISOPTICAL_FLOW_PRESET_MEDIUM)
    flow.setFinestScale(0)
    ab=flow.calc(gray_a,gray_b,None)
    ba=flow.calc(gray_b,gray_a,None)
    # Preserve the hand-painted contact, eye and ankle registration during residual flow.
    distance=np.full((H,W),100.,dtype="float32")
    for name in ["eye","chin","palm_n","palm_f","toe_n","toe_f","ankle_n","ankle_f","palm","toe","heel","ankle"]:
        if name not in mid:continue
        distance=np.minimum(distance,np.linalg.norm(grid-mid[name],axis=2))
    residual=np.clip((distance-1.4)/6.5,0.,1.)[:,:,None]
    sample=(grid-lo)*BAKE_SCALE
    shift_a=remap(ba,sample)*.47*residual
    shift_b=remap(ab,sample)*.47*residual
    # Clamp outliers at occlusions. Most registered residuals are less than 5 px.
    shift_a=np.clip(shift_a,-14.*BAKE_SCALE,14.*BAKE_SCALE)
    shift_b=np.clip(shift_b,-14.*BAKE_SCALE,14.*BAKE_SCALE)
    world_a=remap(rest_a,sample+shift_a)
    world_b=remap(rest_b,sample+shift_b)
    return (np.clip(uv_coordinates(world_a,rect_a),0.,1.),
            np.clip(uv_coordinates(world_b,rect_b),0.,1.),mid)


def encode(uv):
    p=np.rint(uv*65535.).astype(np.uint16)
    return np.stack((p[:,:,0]>>8,p[:,:,0]&255,p[:,:,1]>>8,p[:,:,1]&255),axis=-1).astype(np.uint8)


def bake(prefix, names, times, records):
    keys={name:read_key(prefix,name,records) for name in dict.fromkeys(names)}
    rects=np.array([v[1] for v in keys.values()])
    lo=np.floor((rects[:,:2].min(axis=0)-7.)/STEP)*STEP
    hi=(rects[:,:2]+rects[:,2:]).max(axis=0)+7.
    grid_shape=np.ceil((hi-lo)/STEP).astype(int)+1
    domain=np.r_[lo,(grid_shape-1)*STEP]
    strips=[]; spans=[]
    for a,b in zip(names,names[1:]):
        if prefix=="oath":
            pa,pb,mid=correspondence(keys[a],keys[b],domain,grid_shape)
            strips.append(np.concatenate([encode(pa),encode(pb)],axis=1))
        else:
            mid=midway(keys[a][2],keys[b][2])
        spans.append([np.round(mid[s],3).tolist() for s in SOCKETS])
    if strips:Image.fromarray(np.concatenate(strips,axis=0)).save(ART/(prefix+"-maps.png"),optimize=True)
    data={"keys":names,"times":times,"domain":domain.tolist(),"grid":grid_shape.tolist(),
          "rects":[np.round(keys[n][1],5).tolist() for n in names],
          "sockets":[[np.round(keys[n][2][s],3).tolist() for s in SOCKETS] for n in names],"mid":spans}
    if prefix=="oath": data["rests"]=[0,2,4,6,8]
    else: data["walk"]=True
    gd=ART.parent/(prefix.replace("-","_")+"_data.gd")
    gd.write_text("extends RefCounted\n\n# Generated from the registered drawings by tools/mithila/bake_motion.py.\nconst TRACK:="
                  +json.dumps(data,separators=(",",":"))+"\n",encoding="utf-8")
    print(prefix,len(names),"drawings;",grid_shape.tolist(),"chart samples",flush=True)


if __name__=="__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("--track",default="oath")
    args=parser.parse_args()
    cv2.setNumThreads(2)
    if args.track=="oath":
        bake("oath",RITUAL,TIMES,json.loads((HERE/"drawings.json").read_text()))
    else:
        spec=json.loads((HERE/(args.track+".json")).read_text())
        bake(args.track,spec["order"],spec["times"],spec["drawings"])
        from bake_walk import bake as bake_walk
        bake_walk(args.track.removeprefix("walk-"))
