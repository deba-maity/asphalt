"""Directional light, ambient contact and channel depth for return flights.

Export with warfield.gd -- OUTPUT_DIRECTORY glider first. All three channels
are linear. Every sample starts on the actual triangulated terrace, or the
water when the terrace goes under it. Stairs, the bridge, foliage and the
ridge shadows therefore continue across the waterline.
"""
import argparse
import json
from pathlib import Path
import struct
import time

import numpy as np
from embreex.rtcore_scene import EmbreeScene
from embreex.mesh_construction import TriangleMesh

from atlas import channel, smooth, write
from visibility import basis

SIZE = 512
SPAN = 96.
TILE = 16
HORIZON = {"DistantDivide", "FarPlateau"}
WATER = {"ValleySpray", "MemorySpring"}
SOFT = {"FruitCrown", "HillForest", "ValleyFerns", "MemoryFern", "DeltaBrush",
        "RiceHeads", "DeltaReeds", "LeafToran", "DeltaWetland", "InlandWetland"}
SITES = ("air-delta", "air-inland", "air-memory", "air-court", "air-passage")


def collect(folder, site):
    points, faces, soft, relief, count = [], [], [], [], 0
    for name, transforms in json.loads((folder/(site+".json")).read_text()):
        if name in HORIZON or name in WATER:
            continue
        data = (folder/(name+".tri")).read_bytes()
        nv, ni = struct.unpack_from("<II", data, 0)
        vertices = np.frombuffer(data, "<f4", nv*3, 8).reshape(-1, 3)
        indices = np.frombuffer(data, "<i4", ni, 8+nv*12).reshape(-1, 3)
        if 8+12*nv+4*ni != len(data):
            raise ValueError("Expected one indexed surface on "+name)
        for transform in transforms:
            matrix = np.asarray(transform, "f").reshape(4, 3)
            v = vertices @ matrix[:3]+matrix[3]
            if np.max(np.abs(v[:, 1])) > 70.:
                raise ValueError("Flight set must be relative to water level")
            f = indices+count
            points.append(v)
            faces.append(f)
            soft.append(np.full(len(f), name.endswith("Leaves") or name in SOFT, bool))
            if name.endswith("Terrace"):
                relief.append(f)
            count += len(v)
    terrain, scene = EmbreeScene(), EmbreeScene()
    vertices = np.ascontiguousarray(np.vstack(points), "f")
    ground = TriangleMesh(terrain, vertices, np.ascontiguousarray(np.vstack(relief), "i"))
    complete = TriangleMesh(scene, vertices, np.ascontiguousarray(np.vstack(faces), "i"))
    return terrain, scene, ground, complete, np.concatenate(soft)


def render(folder, site, samples):
    start = time.monotonic()
    terrain, scene, ground, complete, soft = collect(folder, site)
    pitch = SPAN/SIZE
    offset, sky, light = basis(samples, pitch)
    sky = np.tile(sky, (TILE*TILE, 1))
    light = np.tile(light, (TILE*TILE, 1))
    count = len(sky)
    down = np.zeros_like(sky)
    down[:, 1] = -1.
    coords = (np.arange(SIZE, dtype="f")+.5)*pitch-SPAN*.5
    grid = np.zeros((TILE*TILE, 3), np.float32)
    grid[:, 1] = 42.
    values = np.zeros((SIZE, SIZE, 3), np.float32)
    print(site, len(soft), "triangles", samples, "samples", flush=True)
    for z in range(0, SIZE, TILE):
        grid[:, 2] = np.repeat(coords[z:z+TILE], TILE)
        for x in range(0, SIZE, TILE):
            grid[:, 0] = np.tile(coords[x:x+TILE], TILE)
            p = (grid[:, None, :]+offset).reshape(-1, 3)
            hits = terrain.run(p, down, dists=np.full(count, 45., "f"), output=1)
            y = np.where(hits["primID"] < 0, -2., 42.-hits["tfar"])
            p[:, 1] = np.maximum(0., y)+.041
            hits = scene.run(p, sky, dists=np.full(count, 6., "f"), output=1)
            index = hits["primID"]
            contact = np.where(soft[index], .436, 1.)*(1.-hits["tfar"]/6.)**2
            contact[index < 0] = 0.
            direct = scene.run(p, light, dists=np.full(count, 54., "f"))
            cast = np.where(soft[direct], .644, 1.)
            cast[direct < 0] = 0.
            shelf = np.clip(.84+.573*y, 0., 1.)
            tile = values[z:z+TILE, x:x+TILE]
            for index, term in enumerate((cast, contact, shelf)):
                tile[:, :, index] = term.reshape(TILE, TILE, samples).mean(axis=2)
        if (z+TILE) % 128 == 0:
            print(site, z+TILE, "/", SIZE, round(time.monotonic()-start, 1), "s", flush=True)
    if not np.isfinite(values).all() or values.min() < 0 or values.max() > 1:
        raise ValueError("Invalid lighting values")
    result = np.empty_like(values, dtype=np.uint8)
    result[:, :, 0] = channel(smooth(values[:, :, 0], .39), 95)
    result[:, :, 1] = channel(smooth(values[:, :, 1], .77)*1.824, 95)
    shelf = values[:, :, 2]
    result[:, :, 2] = channel(.783*smooth(shelf, .697)+.217*smooth(shelf, 6.37), 127)
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("geometry", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("sites", nargs="+", choices=SITES)
    parser.add_argument("--samples", type=int, default=256)
    args = parser.parse_args()
    if not 1 <= args.samples <= 1024:
        parser.error("Expected 1–1024 samples")
    args.output.mkdir(parents=True, exist_ok=True)
    for site in args.sites:
        data = render(args.geometry, site, args.samples)
        write(args.output/(site+".webp"), data)


if __name__ == "__main__":
    main()
