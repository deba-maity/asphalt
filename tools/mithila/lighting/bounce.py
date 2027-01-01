"""Trace indirect sky visibility and small-scale contact in the film sets.

The first channel is the near field. The wider field uses the same hemisphere
as the district bakes, but with the closer 48 m camera footprint. Direct sun
is sampled separately to honour the cutouts on the flowering branches.
"""
from pathlib import Path
from hashlib import sha256
import argparse
import json
import sys
import time

import numpy as np
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import ground

SPAN = 48.
SIZE = 2048
STEP = SPAN / SIZE
STRIP = ground.STRIP


def trace(name, geometry, output, samples):
    start = time.monotonic()
    labels = json.loads((geometry/(name+".json")).read_bytes())
    ground.SOFT.update(key for key, _ in labels if key.endswith("Leaves"))
    identity, chunks = ground.read(geometry, name, samples)
    stamp = sha256(identity.encode()+Path(__file__).read_bytes()).hexdigest()[:20]
    folder = output/name/stamp
    folder.mkdir(parents=True, exist_ok=True)
    directions = [(offset*(STEP/ground.STEP), ray) for offset, ray, sun in ground.seeds(samples)]
    print(name, stamp, samples, "samples", len(chunks), "instances", flush=True)
    for block in range(SIZE//STRIP):
        path = folder/f"{block:02d}.npy"
        if path.exists():
            continue
        z0 = block*STRIP*STEP-SPAN/2
        z1 = z0+STRIP*STEP
        tree, first_soft = ground.hierarchy(chunks, z0, z1)
        field = np.zeros((STRIP, SIZE, 2), np.float32)
        if tree:
            cast = tree.ray_cast
            intervals = [(lo[0]-ground.RANGE, hi[0]+ground.RANGE) for lo, hi, *_ in chunks
                         if hi[2]+ground.RANGE >= z0 and lo[2]-ground.RANGE <= z1]
            for col in range(SIZE):
                x = (col+.5)*STEP-SPAN/2
                if not any(a <= x <= b for a, b in intervals):
                    continue
                for row in range(STRIP):
                    p = Vector((x, .008, z0+(row+.5)*STEP))
                    near, far = 0., 0.
                    for offset, ray in directions:
                        _, _, index, d = cast(p+offset, ray, ground.RANGE)
                        if index is None:
                            continue
                        density = .441 if index >= first_soft else 1.
                        far += density*(1.-d/ground.RANGE)**2
                        if d < 1.08:
                            near += density*(1.-d/1.08)**2
                    field[row, col] = (near/samples, far/samples)
            del cast
        del tree
        temp = path.with_suffix(".part")
        with temp.open("wb") as stream:
            np.save(stream, field)
        temp.replace(path)
        print(name, block+1, "/", SIZE//STRIP, round(time.monotonic()-start, 1), "s", flush=True)
    (output/name/"ready").write_text(stamp)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("geometry", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("locations", nargs="+", choices=("road", "janaka"))
    parser.add_argument("--samples", type=int, default=1024)
    args = parser.parse_args(sys.argv[sys.argv.index("--")+1:])
    if args.samples < 1:
        parser.error("Samples must be positive")
    for location in args.locations:
        trace(location, args.geometry, args.output, args.samples)


if __name__ == "__main__":
    main()
