"""Trace directional and ambient visibility for the four inhabited districts.

Run collect.gd against a prepared Godot project first. This authoring tool
uses Blender's CPU BVH. Each strip is checkpointed independently, so stopping
or changing the buildings never leaves half an atlas in a playable project.
"""
import argparse
import hashlib
import json
from math import cos, pi, sin, sqrt, tau
from pathlib import Path
import struct
import sys
import time

import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

SIZE = 2048
SPAN = 192.
STEP = SPAN/SIZE
STRIP = 32
SUN = Vector((-.364, .743, .561)).normalized()
TANGENT = Vector((SUN.z, 0, -SUN.x)).normalized()
BITANGENT = SUN.cross(TANGENT)
TREES = {"Fig", "Mango"}
SOFT = {"Hedge", "Bed", "Thicket", "ArchVine", "Climber", "Kans"}
RANGE = 5.7


def surfaces(data):
    at = 0
    while at < len(data):
        nv, ni = struct.unpack_from("<II", data, at)
        at += 8
        points = np.frombuffer(data, "<f4", nv*3, at).reshape(-1, 3)
        at += 12*nv
        faces = np.frombuffer(data, "<i4", ni, at).reshape(-1, 3)
        at += 4*ni
        yield points, faces


def read(directory, name, samples):
    description = (directory/(name+".json")).read_bytes()
    digest = hashlib.sha256(description+str(samples).encode()+Path(__file__).read_bytes())
    chunks = []
    for key, uses in json.loads(description):
        data = (directory/(key+".tri")).read_bytes()
        digest.update(data)
        for index, (points, faces) in enumerate(surfaces(data)):
            soft = key in SOFT or (key in TREES and index == 0)
            high = points[:, 1][faces].max(axis=1)
            solid = faces[high > .023]
            if len(solid) == 0:
                continue
            for pose in uses:
                a = np.asarray(pose, dtype=np.float32).reshape(4, 3)
                v = points @ a[:3]+a[3]
                lo, hi = v.min(axis=0), v.max(axis=0)
                if hi[1] < .025:
                    continue
                chunks.append((lo, hi, v, solid, soft))
    return digest.hexdigest()[:20], chunks


def hierarchy(chunks, z0, z1):
    points, faces = [], []
    leaf_first = 0
    total = 0
    # A peripheral building can still cast a shadow several metres
    # onto the street. The extents include the full disc of the key light.
    for foliage in (False, True):
        for lo, hi, v, f, soft in chunks:
            if soft != foliage or lo[2] > z1+max(RANGE, hi[1]*.84) or hi[2] < z0-RANGE:
                continue
            faces.append(f+total)
            total += len(v)
            points.append(v)
            if not soft:
                leaf_first += len(f)
    if not points:
        return None, 0
    tree = BVHTree.FromPolygons(np.concatenate(points).tolist(),
                                np.concatenate(faces).tolist(), all_triangles=True)
    return tree, leaf_first


def seeds(count):
    # Centre-stratified, repeatable cosine integral and soft sun disk.
    # The secondary angle walks the footprint independently of the ray.
    values = []
    for i in range(count):
        phi = tau*i*.61803398875
        t = (i+.5)/count
        r = sqrt(t)
        sx, sz = r*cos(phi), r*sin(phi)
        sky = Vector((sx, sqrt(1.-t), sz))
        key = (SUN+.0185*(sx*TANGENT+sz*BITANGENT)).normalized()
        uv = Vector((((i*.754877666+.5) % 1-.5)*STEP, 0, ((i*.569840291+.5) % 1-.5)*STEP))
        values.append((uv, sky, key))
    return values


def sample(tree, boundary, start, directions):
    hit = tree.ray_cast
    shadow, ambient = 0., 0.
    for offset, sky, sun in directions:
        origin = start+offset
        index = hit(origin, sun, 59.)[2]
        if index is not None:
            shadow += .584 if index >= boundary else 1.
        _, _, index, d = hit(origin, sky, RANGE)
        if index is not None:
            falloff = 1.-d/RANGE
            ambient += falloff*falloff*(.451 if index >= boundary else 1.)
    return shadow/len(directions), ambient/len(directions)


def trace(name, geometry, output, samples, first, last):
    begin = time.monotonic()
    stamp, chunks = read(geometry, name, samples)
    folder = output/name/stamp
    folder.mkdir(parents=True, exist_ok=True)
    print(name, stamp, samples, "samples", len(chunks), "instances", flush=True)
    directions = seeds(samples)
    # The world outside these extents has no receivers on the ground.
    # Use the full 192 m footprint including the area beyond both parapets.
    for block in range(first, last):
        dest = folder/f"{block:02d}.npy"
        if dest.is_file():
            continue
        z0 = block*STRIP*STEP-SPAN/2
        z1 = z0+STRIP*STEP
        tree, boundary = hierarchy(chunks, z0, z1)
        mask = np.zeros((STRIP, SIZE, 2), np.float32)
        if tree:
            ranges = []
            for lo, hi, *_ in chunks:
                if lo[2] <= z1+max(RANGE, hi[1]*.84) and hi[2] >= z0-RANGE:
                    ranges.append(((lo[0]-RANGE)/STEP+SIZE/2,
                                   (hi[0]+max(RANGE, hi[1]*.567))/STEP+SIZE/2))
            for col in range(SIZE):
                if not any(a-1 <= col <= b+1 for a, b in ranges):
                    continue
                x = (col+.5)*STEP-SPAN/2
                for row in range(STRIP):
                    point = Vector((x, .014, z0+(row+.5)*STEP))
                    mask[row, col] = sample(tree, boundary, point, directions)
        del tree
        temp = dest.with_suffix(".part")
        with temp.open("wb") as f:
            np.save(f, mask)
        temp.replace(dest)
        print(name, block+1, "/", SIZE//STRIP, round(time.monotonic()-begin, 2), "s", flush=True)
    # A stamp only becomes current once the entire matching field exists.
    if all((folder/f"{n:02d}.npy").exists() for n in range(SIZE//STRIP)):
        (output/name/"ready").write_text(stamp)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("geometry", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("locations", nargs="+", choices=["city", "court", "ayodhya", "ford"])
    parser.add_argument("--samples", type=int, default=256)
    parser.add_argument("--first", type=int, default=0)
    parser.add_argument("--last", type=int, default=SIZE//STRIP)
    args = parser.parse_args(sys.argv[sys.argv.index("--")+1:])
    if args.samples < 1 or not 0 <= args.first < args.last <= SIZE//STRIP:
        parser.error("Invalid sample or strip range")
    for name in args.locations:
        trace(name, args.geometry, args.output, args.samples, args.first, args.last)


if __name__ == "__main__":
    main()
