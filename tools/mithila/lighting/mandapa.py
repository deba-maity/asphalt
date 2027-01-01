"""Trace the wedding canopy, stair edges and sacred fire onto Mithila's marble.

Run collect.gd --wedding and sunlight.gd with the wedding set. The outer
garden shares its ambient light with Janaka's courtyard. Only the inner
court needs new contact rays.
The blue channel stores occlusion between the pavement and the flame,
leaving the fluctuating strength and foot shadows to the runtime shader.
"""
import argparse
import hashlib
from pathlib import Path
import time

import numpy as np
from PIL import Image

from atlas import ART, SIZE, channel, smooth, sunlight, write
from facets import geometry
from visibility import basis, RANGE

SIDE = 896
STEP = 32


def trace(source, cache, samples):
    scene, mesh, soft, stamp = geometry(source, "wedding", samples)
    stamp = hashlib.sha256(stamp.encode() + Path(__file__).read_bytes()).hexdigest()[:20]
    target = cache/"wedding"/stamp
    target.mkdir(parents=True, exist_ok=True)
    off, sky, _ = basis(samples, 48./SIZE)
    # Sample a broad flame near its luminous base, above the stacked logs.
    flame = sky[::4]*np.array([.235, .649, .235], "f") + np.array([0., .579, -1.25], "f")
    sky = np.tile(sky, (STEP, 1))
    coord = (np.arange(SIDE, dtype="f") + .5 - SIDE*.5)*(48./SIZE)
    start = time.monotonic()
    paths = []
    for z in range(0, SIDE, STEP):
        path = target/f"{z:04d}.npy"
        paths.append(path)
        if path.exists():
            continue
        field = np.zeros((STEP, SIDE, 3), "f")
        for x in range(0, SIDE, STEP):
            strip = np.empty((STEP, 3), "f")
            strip[:, 0] = coord[x:x+STEP]
            strip[:, 1] = .012
            for row in range(STEP):
                strip[:, 2] = coord[z+row]
                origins = strip[:, None] + off
                rays = origins.reshape(-1, 3)
                hits = scene.run(rays, sky, dists=np.full(len(rays), RANGE, "f"), output=1)
                index = hits["primID"]
                strength = np.where(soft[index], .441, 1.).astype("f")
                strength[index < 0] = 0.
                distance = np.minimum(hits["tfar"], RANGE)
                near = strength*np.maximum(0., 1.-distance/1.08)**2
                ambient = strength*(1.-distance/RANGE)**2
                tile = field[row, x:x+STEP]
                tile[:, 0] = near.reshape(STEP, -1).mean(1)
                tile[:, 1] = ambient.reshape(STEP, -1).mean(1)
                points = np.ascontiguousarray(origins[:, ::4].reshape(-1, 3))
                delta = (flame-origins[:, ::4]).reshape(-1, 3)
                extent = np.linalg.norm(delta, axis=1)
                hit = scene.run(points, delta/extent[:, None], dists=extent)
                tile[:, 2] = (hit >= 0).reshape(STEP, -1).mean(1)
        if not np.isfinite(field).all() or field.max() > 1. or field.min() < 0.:
            raise ValueError("Invalid wedding light")
        tmp = path.with_suffix(".part")
        with tmp.open("wb") as f:
            np.save(f, field)
        tmp.replace(path)
        print("wedding", len(paths), "/", SIDE//STEP, round(time.monotonic()-start, 1), "s", flush=True)
    return np.vstack([np.load(path, allow_pickle=False) for path in paths])


def combine(field, projections):
    with Image.open(ART/"courtyard-light.webp") as base:
        if base.size != (SIZE, SIZE) or base.mode != "RGB":
            raise ValueError("Missing the original marble light field")
        rgb = np.array(base)
    rgb[:, :, 0] = channel(smooth(sunlight(projections/"wedding"), .81), 127)
    # Fade into the original garden in a two metre margin.
    span = np.abs(np.arange(SIDE, dtype="f") + .5 - SIDE*.5)
    distance = np.maximum(span[:, None], span[None, :])
    blend = np.clip((SIDE*.5-distance)/88., 0., 1.)
    blend = blend*blend*(3.-2.*blend)
    pad = (SIZE-SIDE)//2
    region = rgb[pad:-pad, pad:-pad]
    contact = 1.54*smooth(field[:, :, 1], 1.68)+.85*smooth(field[:, :, 0], .88)
    shade = channel(contact, 127)
    region[:, :, 1] = np.rint(region[:, :, 1]*(1.-blend)+shade*blend).astype("u1")
    region[:, :, 2] = channel(smooth(field[:, :, 2], .73)*blend, 127)
    if (np.ptp(region, axis=(0, 1)) < 64).any():
        raise ValueError("Missing fire or canopy")
    return rgb


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("cache", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--sun", type=Path, required=True)
    parser.add_argument("--samples", type=int, default=3072)
    args = parser.parse_args()
    if args.samples < 4:
        parser.error("Use at least four samples")
    write(args.output/"mandapa-light.webp", combine(trace(args.source, args.cache, args.samples), args.sun))
