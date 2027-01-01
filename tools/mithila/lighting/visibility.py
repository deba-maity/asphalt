"""Authoring-only CPU tracer for scenery. Packed data is identical in layout
to the reference Blender passes, with the same sampling and falloff.
"""
import argparse
from math import tau
from pathlib import Path
import time
import numpy as np
from facets import geometry
from trails import SITES

RANGE = 5.7
SQUARE = {"oldawnings", "opentothepeople", "whatsitasaid"}
STEP = 32


def basis(samples, size):
    i = np.arange(samples)
    phi = tau*i*.61803398875
    t = (i+.5)/samples
    sx, sz = np.cos(phi)*t**.5, np.sin(phi)*t**.5
    sky = np.array([sx,np.sqrt(1.-t),sz]).T
    sun = np.array([-.364, .743, .561])
    sun /= np.linalg.norm(sun)
    tx = np.array([sun[2],0.,-sun[0]])
    tx /= np.linalg.norm(tx)
    key = sun+.0185*(sx[:,None]*tx+sz[:,None]*np.cross(sun,tx))
    key /= np.linalg.norm(key,axis=1)[:,None]
    uv = np.array([((i*.754877666+.5)%1-.5), np.zeros(samples), ((i*.569840291+.5)%1-.5)]).T*size
    return tuple(np.ascontiguousarray(a,"f") for a in (uv,sky,key))


def render(folder, output, name, samples, first=0, last=None):
    film = name in ("janaka","road")
    garden = name in ("orchard","broken")
    site = name in SITES
    size = 1024 if garden or site or name in SQUARE or name == "shrine" else 2048
    span = 40 if site else (32 if garden else (48 if film else 192))
    if name == "shrine":
        span = 56
    if name in SQUARE:
        span = 64
    cx, cz = 0., 0.
    if site:
        cx, cz, span = SITES[name]
    spacing = span/size
    origin = time.monotonic()
    scene,mesh,soft,stamp = geometry(folder,name,samples)
    target = output/name/stamp
    target.mkdir(parents=True,exist_ok=True)
    print(name,stamp,"faces",len(soft),flush=True)
    # Reuse the direction buffers in coherent pencils over 32x32 tiles.
    offset, sky, key = basis(samples,spacing)
    coords = ((np.arange(size,dtype="f")+.5)*spacing-span/2)
    batch = 128
    sky = np.tile(sky,(batch,1))
    key = np.tile(key,(batch,1))
    for block in range(first, (size//STEP) if last is None else last):
        path = target / f"{block:02d}.npy"
        if path.exists():
            continue
        z0 = block*STEP
        values=np.zeros((STEP,size,2),np.float32)
        for x0 in range(0,size,STEP):
            pixels=np.empty((STEP*STEP,3),np.float32)
            pixels[:,0]=np.tile(coords[x0:x0+STEP],STEP)
            pixels[:,1]=.008 if film else .014
            pixels[:,2]=np.repeat(coords[z0:z0+STEP],STEP)
            if site:
                pixels[:,0] += cx
                pixels[:,2] += cz
            tile=np.empty((len(pixels),2),np.float32)
            for j in range(0,len(pixels),batch):
                rays = (pixels[j:j+batch,None,:]+offset).reshape(-1,3)
                if name == "road":
                    # The raised slabs beyond the first arch stand .0195 m
                    # above the bank, with inlaid trim up to .0265 m.
                    raised = (np.abs(rays[:, 0]) < 2.56) & (rays[:, 2] < -10.54)
                    rays[raised, 1] = .031
                if name == "siddhashrama":
                    # Project onto the walking plane of the raised western court.
                    x, z = rays[:,0], rays[:,2]
                    apron = (z >= 58.71) & (z <= 77.19) & (x >= -9.4)
                    rays[:,1] += apron*.97*np.clip((-1.92-x)/2.15,0.,1.)
                hits = scene.run(rays,sky,dists=np.full(len(rays),RANGE,"f"),output=1)
                idx = hits["primID"]
                alpha = np.where(soft[idx], .441 if film else .451, 1.).astype("f")
                alpha[idx<0]=0.
                distance = hits["tfar"]
                far = alpha*(1.-distance/RANGE)**2
                if film:
                    direct = alpha*np.maximum(0.,1.-distance/1.08)**2
                else:
                    which = scene.run(rays,key,dists=np.full(len(rays),59.,"f"))
                    direct = np.where(soft[which],.584,1.).astype("f")
                    direct[which<0] = 0.
                tile[j:j+batch,0] = direct.reshape(batch,samples).mean(axis=1)
                tile[j:j+batch,1] = far.reshape(batch,samples).mean(axis=1)
            values[:,x0:x0+STEP] = tile.reshape(STEP,STEP,2)
        if not np.isfinite(values).all() or values.min()<0 or values.max()>1:
            raise ValueError("Invalid light field")
        temp = path.with_suffix(".part")
        with temp.open("wb") as f:
            np.save(f,values)
        temp.replace(path)
        print(name,block+1,"/",size//STEP,round(time.monotonic()-origin,1),"s",flush=True)
    if all((target/f"{block:02d}.npy").exists() for block in range(size//STEP)):
        (output/name/"ready").write_text(stamp)


if __name__=="__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("geometry",type=Path)
    parser.add_argument("output",type=Path)
    parser.add_argument("locations",nargs="+")
    parser.add_argument("--samples",type=int,default=1024)
    parser.add_argument("--first",type=int,default=0)
    parser.add_argument("--last",type=int)
    args=parser.parse_args()
    if args.samples<=0:parser.error('Samples must be positive')
    for location in args.locations:
        render(args.geometry, args.output, location, args.samples, args.first, args.last)
