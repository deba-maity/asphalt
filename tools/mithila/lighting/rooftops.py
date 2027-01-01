"""Cast shadows onto the seven different landing heights in Lanka.

After collect.gd --roofs, run this file with the extraction and output
directories. Red holds sky obstruction, green holds moon obstruction and
blue holds the light received from the nearby oil bowl. The play surface
is authored in metres, independent of the rooftop stage's vertical offset.
"""
import argparse
import json
from pathlib import Path
import time

import numpy as np

from atlas import ART, write
from facets import geometry
from visibility import basis

WIDTH = 16
LENGTH = 48
WEST = -8
NORTH = -40


def trace(folder, dest, samples, density):
    rows = json.loads((ART.parents[2]/"sets/rooftops.json").read_text(encoding="utf8"))
    scene, mesh, soft, stamp = geometry(folder,"roofs",samples,interior=True)
    print(stamp,len(soft),"faces",flush=True)
    spacing = 1./density
    pad = .235
    offset, sky, _ = basis(samples,spacing)
    moon = np.array([-.586,.69,-.428],"f")
    moon /= np.linalg.norm(moon)
    tx = np.array([moon[2],0.,-moon[0]],"f")
    tx /= np.linalg.norm(tx)
    # A finite source gives the drying racks a soft penumbra. Reuse the
    # same low-discrepancy disc for the much closer lamp emitter.
    disc = sky[:,:1]*tx + sky[:,2:]*np.cross(moon,tx)
    direct = moon+.034*disc
    direct /= np.linalg.norm(direct,axis=1,keepdims=True)
    wick = np.ascontiguousarray(.072*sky[::4],"f")
    stride = 128
    sky = np.tile(sky,(stride,1))
    direct = np.tile(direct,(stride,1))
    img = np.zeros((LENGTH*density,WIDTH*density,3),"u1")
    covered = np.zeros(img.shape[:2],bool)
    start = time.monotonic()

    for i,row in enumerate(rows["roofs"]):
        cx,cy,cz = (row[k] for k in ("x","y","z"))
        # The first emitter belongs to the cast oil bowl. The second
        # marks the fire sequence under the lip on the opposite side.
        lamp = np.array(rows["fires"][i*2][:3],"f")
        lamp[1] = cy+.528
        radius = row["w"]*.5+pad
        depth = row["d"]*.5+pad
        x = np.arange(int((cx-radius-WEST)*density),int((cx+radius-WEST)*density))
        z = np.arange(int((cz-depth-NORTH)*density),int((cz+depth-NORTH)*density))
        u,v = np.meshgrid(x,z)
        if (x.min()<0 or x.max()>=img.shape[1] or z.min()<0 or z.max()>=img.shape[0]
                or covered[v,u].any()):
            raise ValueError("Overlapping atlas regions at "+row["name"])
        covered[v,u] = True
        pixels = np.empty((u.size,3),"f")
        pixels[:,0] = WEST+(u.ravel()+.5)*spacing
        pixels[:,1] = cy+.011
        pixels[:,2] = NORTH+(v.ravel()+.5)*spacing
        light = np.empty_like(pixels)
        for j in range(0,len(pixels),stride):
            patch = pixels[j:j+stride]
            origins = patch[:,None]+offset
            rays = origins.reshape(-1,3)
            hit = scene.run(rays,sky[:len(rays)],dists=np.full(len(rays),6.4,"f"),output=1)
            dist = np.where(hit["primID"]<0,6.4,hit["tfar"])
            field = light[j:j+stride]
            field[:,0] = ((1.-dist/6.4)**2).reshape(len(patch),samples).mean(1)
            shadow = scene.run(rays,direct[:len(rays)],dists=np.full(len(rays),57.,"f"))
            field[:,1] = (shadow>=0).reshape(len(patch),samples).mean(1)
            a = np.ascontiguousarray(origins[:,::4].reshape(-1,3))
            delta = (lamp+wick-origins[:,::4]).reshape(-1,3)
            distance = np.linalg.norm(delta,axis=1)
            unit = np.ascontiguousarray(delta/distance[:,None],"f")
            clear = scene.run(a,unit,dists=distance)<0
            field[:,2] = (clear/(1.+1.26*distance**2)).reshape(len(patch),-1).mean(1)
        if not np.isfinite(light).all() or not light[:,2].max()>.18:
            raise ValueError("Invalid light for "+row["name"])
        img[v.ravel(),u.ravel()] = np.rint(255*np.clip(light,0.,1.)).astype("u1")
        print(row["name"],light.max(0),round(time.monotonic()-start,1),"s",flush=True)
    write(dest/"roof-moon.webp",img)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source",type=Path)
    parser.add_argument("output",type=Path)
    parser.add_argument("--samples",type=int,default=2048)
    parser.add_argument("--density",type=int,default=48)
    args = parser.parse_args()
    trace(args.source,args.output,args.samples,args.density)
