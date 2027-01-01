"""The flagstones of Kumbhakarna's gallery.

Extract placements with collect.gd --drums. The red channel holds the
visible fraction of the moon through the vault, green is ambient contact,
blue is the visibility of the nearest swinging lamp, sampled over its arc.
The lamps and moving occupants are intentionally absent from the blockers.
"""
import argparse
import hashlib
from pathlib import Path
import time

import numpy as np

from atlas import write
from facets import geometry
from visibility import basis


def cast(source,work,output,size,samples):
    scene, mesh, _, stamp = geometry(source,"drums",(samples,size),interior=True)
    stamp = hashlib.sha256(stamp.encode()+Path(__file__).read_bytes()).hexdigest()[:20]
    folder = work/"drums"/stamp
    folder.mkdir(exist_ok=True,parents=True)
    spacing = 120./size
    off, sky, _ = basis(samples,spacing)
    # A narrow shaft enters from above the northeast quarter. Its rays pass
    # the actual metal rings, bosses and rafters of the central opening.
    moon = np.array([-.17,1.,-.098],"f")
    beam = moon[None,:]+.023*sky
    beam /= np.linalg.norm(beam,axis=1,keepdims=True)
    start = time.monotonic()
    stride = 32
    arc = sky[::4]*np.array([.214,.123,.906],"f")
    sky = np.tile(sky,(stride,1))
    beam = np.tile(beam,(stride,1))
    coord = (np.arange(size,dtype="f")+.5)*spacing-60.
    tiles = []
    for z in range(0,size,32):
        path = folder/f"{z:04d}.npy"
        tiles.append(path)
        if path.exists():
            continue
        field = np.zeros((32,size,3),"f")
        for x in range(0,size,32):
            p = np.empty((32*32,3),"f")
            p[:,0] = np.tile(coord[x:x+32],32)
            p[:,2] = np.repeat(coord[z:z+32],32)-12.
            if (np.abs(p[:,0])>55.).all() or (np.abs(p[:,2]+12.)>57.5).all():
                continue
            # The weave spans exactly the rectangular bed in giant_wake.
            bed = (np.abs(p[:,0])<=18.365)&(np.abs(p[:,2]+12.)<=29.1925)
            p[:,1] = np.where(bed,.091,.023)
            for ix in range(0,len(p),stride):
                a=p[ix:ix+stride]
                origins=a[:,None]+off
                points=origins.reshape(-1,3)
                target=field[ix//32,x:x+32]
                hits=scene.run(points,sky,dists=np.full(len(points),11.,"f"),output=1)
                distance=np.where(hits["primID"]<0,11.,hits["tfar"])
                target[:,1]=((1.-distance/11.)**2).reshape(stride,-1).mean(1)
                visible=scene.run(points,beam,dists=np.full(len(points),82.,"f"))<0
                target[:,0]=visible.reshape(stride,-1).mean(1)
                # Ignore remote lamps once their entire footprint has faded.
                lamp=np.empty_like(a)
                lamp[:,0]=np.sign(a[:,0])*15.93
                lamp[:,1]=3.97
                lamp[:,2]=-11.-9.15*np.clip(np.round((-11.-a[:,2])/9.15),0.,3.)
                if ((lamp-a)**2).sum(1).min()<16.**2:
                    rays=np.ascontiguousarray(origins[:,::4].reshape(-1,3))
                    vec=(lamp[:,None]+arc-origins[:,::4]).reshape(-1,3)
                    extent=np.linalg.norm(vec,axis=1)
                    unlit=scene.run(rays,vec/extent[:,None],dists=extent)>=0
                    target[:,2]=1.-unlit.reshape(stride,-1).mean(1)
        if not np.isfinite(field).all() or field.max()>1. or field.min()<0.:
            raise ValueError("Invalid chamber light")
        tmp=path.with_suffix(".part")
        with tmp.open("wb") as f:
            np.save(f,np.rint(field*255.).astype("u1"))
        tmp.replace(path)
        print("drums",len(tiles),"/",size//32,round(time.monotonic()-start,1),"s",flush=True)
    field=np.vstack([np.load(t) for t in tiles])
    if (field.max((0,1))<56).any():
        raise ValueError("Flat light in the vault")
    write(output/"vault-moon.webp",field)


if __name__ == "__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source",type=Path)
    parser.add_argument("cache",type=Path)
    parser.add_argument("output",type=Path)
    parser.add_argument("--size",type=int,default=1536)
    parser.add_argument("--samples",type=int,default=2048)
    args=parser.parse_args()
    if args.size<64 or args.size%32 or args.samples<4:
        parser.error("Use 32 pixel rows and at least four samples")
    cast(args.source,args.cache,args.output,args.size,args.samples)
