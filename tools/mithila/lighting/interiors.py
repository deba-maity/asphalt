"""Floor lighting for the chambers in Kosala and the assembly in Lanka.

Run collect.gd --rooms first. Each layer comes from the hall used by the
campaign, without an actor or a camera. The red channel is light through
the pierced windows, green is short-range occlusion. Blue stores local
furniture contact in four quarters (Kosala) or lamplight visibility (Lanka).
"""
import argparse
from pathlib import Path
import time

import numpy as np
from PIL import Image
from facets import geometry
from visibility import basis

TILE = 32
BATCH = 64
CENTRES = {
    "seat": (0., -2.31), "couch": (0., -2.51),
    "desk": (-1.272, -.433), "petals": (-1.473, -1.421)
}


def landing(points):
    # Walkable upper faces of the four plinths, including the return
    # behind each step. Both gold stripes lie on top of the runner.
    x, y, z = points.T
    y.fill(.025)
    for i in range(4):
        edge = -18.5-.337*i
        top = (np.abs(x) <= 4.-.33*i) & (z <= edge) & (z >= edge-5.133)
        y[top] = (i+1)*.181+.004


def window(scene, rays, cone, lanka):
    # Integrate through the interior tracery up to the exterior reveal.
    x, y, z = rays.T
    stop = ((-8.849 if lanka else -8.53)-x)/cone[:, 0]
    clear = scene.run(rays, cone, dists=np.maximum(stop, .001)) < 0
    if lanka:
        # Match the outer jamb limits in lanka_craft.gd.
        u = z+stop*cone[:, 2]
        h = y+stop*cone[:, 1]
        mid = -20.63+4.74*np.clip(np.round((u+20.63)/4.74), 0, 4)
        clear &= (np.abs(u-mid)<1.556) & (h>1.464) & (h<5.474)
    return clear


def torch(scene, rays, disc):
    x, y, z = rays.T
    row = -22.34+4.74*np.clip(np.round((z+22.34)/4.74), 0, 5)
    sign = np.sign(x)
    lamp = np.column_stack([6.1*sign, np.full_like(x, 1.764), row])
    dais = np.column_stack([2.73*sign, np.full_like(x, 2.38), np.full_like(x, -21.11)])
    delta, other = lamp-rays, dais-rays
    use = (other*other).sum(1) < (delta*delta).sum(1)
    delta[use] = other[use]
    delta += disc
    length = np.linalg.norm(delta, axis=1)
    # Stop above the lip of the lamp, near the wick.
    unit = delta / np.maximum(.0001, length[:, None])
    return scene.run(rays, unit, dists=np.maximum(.001, length-.285)) < 0


def field(folder, work, name, size, samples):
    lanka = name == "assembly"
    contact = name in CENTRES
    width, depth = (20., 30.) if lanka else ((5., 5.) if contact else (13., 13.))
    cx, cz = CENTRES.get(name, (0., -11. if lanka else 0.))
    scene, mesh, _, stamp = geometry(folder, name, (samples, size), interior=True)
    target = work / name / stamp
    target.mkdir(exist_ok=True, parents=True)
    offset, hemi, _ = basis(samples, width/size)
    offset[:, 2] *= depth/width
    # The downstage pillar remains visible against the shafts, even when
    # branches outside the screens break up the low afternoon sunlight.
    ray = np.array([-1., .362, -.393] if lanka else [-1., .283, -.636])
    ray /= np.linalg.norm(ray)
    axis = np.array([ray[2], 0., -ray[0]])
    axis /= np.linalg.norm(axis)
    cone = ray + (.009 if lanka else .007)*(hemi[:, :1]*axis + hemi[:, 2:]*np.cross(ray, axis))
    cone /= np.linalg.norm(cone, axis=1)[:, None]
    cone = np.tile(cone.astype("f"), (BATCH, 1))
    hemi = np.tile(hemi, (BATCH, 1))
    disc = hemi.copy()
    disc[:, 1] -= .46
    disc *= .162
    dx = (np.arange(size, dtype="f")+.5)/size-.5
    xs, zs = cx+dx*width, cz+dx*depth
    start = time.monotonic()
    limit = 1.18 if contact else (4.61 if lanka else 2.76)
    channels = 1 if contact else (3 if lanka else 2)
    parts = []
    for iz in range(0, size, TILE):
        part = target / f"{iz:04d}.npy"
        parts.append(part)
        if part.exists():
            continue
        result = np.zeros((TILE, size, channels), "f")
        for ix in range(0, size, TILE):
            tile = np.zeros((TILE*TILE, channels), "f")
            pixels = np.empty((TILE*TILE, 3), "f")
            pixels[:, 0] = np.tile(xs[ix:ix+TILE], TILE)
            pixels[:, 2] = np.repeat(zs[iz:iz+TILE], TILE)
            pixels[:, 1] = .004
            if lanka and (pixels[:, 0].min()>9. or pixels[:, 0].max() < -9.):
                continue
            for i in range(0, len(tile), BATCH):
                rays = (pixels[i:i+BATCH, None, :]+offset).reshape(-1, 3)
                if lanka:
                    landing(rays)
                hits = scene.run(rays, hemi, dists=np.full(len(rays), limit, "f"), output=1)
                distance = hits["tfar"]
                ao = (1.-distance/limit)**2
                out = tile[i:i+BATCH]
                out[:, 0 if contact else 1] = ao.reshape(BATCH, samples).mean(1)
                if not contact:
                    out[:, 0] = window(scene, rays, cone, lanka).reshape(BATCH, samples).mean(1)
                if lanka:
                    out[:, 2] = torch(scene, rays, disc).reshape(BATCH, samples).mean(1)
            result[:, ix:ix+TILE] = tile.reshape(TILE, TILE, channels)
        if not np.isfinite(result).all() or result.min()<0 or result.max()>1:
            raise ValueError(name)
        tmp = part.with_suffix(".part")
        with tmp.open("wb") as f:
            np.save(f, np.rint(result*255).astype("uint8"))
        tmp.replace(part)
        print(name, len(parts), "/", size//TILE, round(time.monotonic()-start, 1), "s", flush=True)
    return np.vstack([np.load(p) for p in parts])


def bake(folder, work, output, room, size, samples):
    pixels = field(folder, work, room, size, samples)
    if room == "audience":
        layers = [field(folder, work, name, size//2, samples) for name in CENTRES]
        quarters = np.vstack([np.hstack(layers[:2]), np.hstack(layers[2:])])
        pixels = np.dstack([pixels, quarters])
    if (pixels.max((0, 1))<32).any() or (pixels.min((0, 1))>216).any():
        raise ValueError("No contrast in interior light field")
    path = output/("kosala-lattice.webp" if room=="audience" else "lanka-gallery.webp")
    Image.fromarray(pixels).save(path, lossless=True, method=6)
    if not np.array_equal(pixels, np.asarray(Image.open(path))):
        raise ValueError("Interior light field changed on save")
    print(path, pixels.mean((0, 1)), flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("geometry", type=Path)
    parser.add_argument("cache", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("rooms", nargs="+", choices=["audience", "assembly"])
    parser.add_argument("--samples", type=int, default=2048)
    parser.add_argument("--size", type=int, default=1024)
    args = parser.parse_args()
    if args.size%(TILE*2) or args.size<2*TILE or args.samples<=0:
        parser.error("Positive sample count and positive multiple of 64 required")
    args.output.mkdir(parents=True, exist_ok=True)
    for room in args.rooms:
        bake(args.geometry, args.cache, args.output, room, args.size, args.samples)
