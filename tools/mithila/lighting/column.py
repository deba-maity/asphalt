"""Paint the southward march from the controller's distance samples.

Run orchard.gd -- <geometry> column-road, trace column-road in
visibility.py, then use column.py <traces> <geometry>. The new spring,
woodland and cape all share one texture with these three route masks.
"""
import argparse
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image

from atlas import ART, channel, fields, smooth, write
from trails import SITES
from warfield import SIZE, fade, ribbon, weather

NAME = "column-road"


def route(data):
    # The leading files swing to the clear side of each rock. The second
    # company stays right at narrow points, then opens out past the byres.
    # The last company follows the undisturbed track behind the spring.
    out = []
    branch = []
    for mode in ("vanguard", "detour", "rear"):
        for j, (s, x, z, nx, nz) in enumerate(data[mode]):
            if j == 0 and out:
                continue
            shift = .0
            width = 1.94+.18*math.cos(.677*s)
            if mode == "vanguard":
                for station, lane, radius in data["rocks"]:
                    scale = max(.0, 1.-abs(s-station+.81)/5.147)
                    weight = scale*scale*(3.-2.*scale)
                    shift -= math.copysign(min(2.53, .938*radius), lane)*weight
                    width -= .411*weight
            elif mode == "detour":
                for index, station in enumerate(data["pinches"]):
                    # The third opening is where the file fans out again.
                    if index == 2:
                        continue
                    scale = max(.0, 1.-abs(s-station)/3.376)
                    weight = scale*scale*(3.-2.*scale)
                    shift += 1.197*weight
                    width -= .687*weight
            else:
                width *= .828
            out.append((x+nx*shift, z+nz*shift, width))
            branch.append((x+nx*shift*.58, z+nz*shift*.58, width+.79))
    return out, branch


def tracks(x, z, data):
    centres, margins = route(data)
    roots = weather(4271, 29)
    grit = weather(32, 83)
    chips = weather(2476, 161)
    seed = weather(7274, 384)
    rim = .427*roots+.289*grit+.153*chips+.129*seed
    a, b = x+.383*grit+.171*roots, z+.217*chips+.227*roots
    lane = ribbon(a, b, centres)
    trampled = ribbon(a, b, margins)
    herds = ribbon(a, b, [
        (-17.78, 13.73, .713), (-15.414, 14.972, .861), (-10.72, 15.114, .981),
        (-5.671, 15.183, .913), (-1.136, 15.016, .823), (4.471, 15.087, .784),
        (8.71, 17.48, .527), (14.16, 20.071, .274)])
    for path in [
        [(-8.214,21.289,1.64),(-12.316,19.216,1.39),(-16.181,16.054,1.1),
         (-16.13,11.927,.647),(-19.861,7.717,.696),(-20.326,5.233,.274)],
        [(-8.216,65.396,.917),(-4.386,65.831,.831),(.16,64.331,2.46),
         (4.467,63.881,1.427),(7.313,61.947,.941)],
        [(.173,63.411,2.193),(.347,67.467,2.711),(.211,70.311,3.177),(.0,71.717,3.769)],
        [(8.441,-12.89,2.918),(8.196,-15.21,2.344),(10.481,-17.476,.367)],
        [(8.221,-12.677,1.691),(5.913,-15.31,1.126),(5.274,-18.147,.614)],
    ]:
        lane = np.minimum(lane, ribbon(a, b, path))

    dust = 1.-fade(lane+rim, -.742, .517)
    dust = np.maximum(dust, .872*(1.-fade(herds+rim*.564, -.437, .306)))
    scuffed = 1.-fade(trampled+rim, -.685, .988)
    dust = np.maximum(.874*dust, .331*scuffed)
    dust += ((.086*roots+.161*grit+.194*chips+.116*seed)*fade(dust,.0,.42))
    return np.clip(dust, .0, 1.)


def pack(traces, geometry):
    data = json.loads((geometry/(NAME+"-travel.json")).read_text())
    baked = fields(traces/NAME, SIZE)
    cx, cz, span = SITES[NAME]
    axis = span*((np.arange(SIZE, dtype="f")+.5)/SIZE-.5)
    x, z = np.meshgrid(axis+cx, axis+cz)
    rgb = np.empty((SIZE,SIZE,3), dtype="f")
    rgb[:,:,0] = smooth(baked[:,:,0], .571)
    rgb[:,:,1] = smooth(baked[:,:,1], .916)*1.768
    rgb[:,:,2] = smooth(tracks(x,z,data), .661)
    # The existing district still supplies light outside the cut through
    # the forest. Preserve it and its distant paths beyond the new groves.
    with Image.open(ART/"promise-kosala-rain.webp") as source:
        a = (cx-span*.5+96.)*source.width/192.
        b = (cz-span*.5+96.)*source.height/192.
        rect = a,b,a+source.width*span/192.,b+source.height*span/192.
        tile = source.convert("RGB").resize((SIZE,SIZE), Image.Resampling.BILINEAR, box=rect)
        old = np.asarray(tile, dtype="f")/255.
    west = fade(z,.0,8.)*(1.-fade(z,23.,36.))
    edge = np.maximum(-x-25.-5.*west,x-23.)
    blend = fade(edge,-2.427,3.871)[:,:,None]
    final = old*blend+rgb*(1.-blend)
    layers = [channel(final[:,:,i], q) for i,q in enumerate((127,95,63))]
    if any(np.ptp(c)<96 for c in layers):
        raise ValueError("Missing shadows or tracks along the route")
    return np.stack(layers, axis=2)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("traces", type=Path)
    parser.add_argument("geometry", type=Path)
    parser.add_argument("--output", type=Path, default=ART)
    args = parser.parse_args()
    args.output.mkdir(exist_ok=True, parents=True)
    write(args.output/(NAME+".webp"), pack(args.traces, args.geometry))
