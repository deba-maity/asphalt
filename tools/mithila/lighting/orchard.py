"""Paint the harvest tracks onto traced Madhuvana ground.

Use orchard.gd to export the shared canopy. Trace honey-run with
visibility.py, then pass the trace directory to this script.
"""
import argparse
from pathlib import Path

import numpy as np
from PIL import Image

from atlas import ART, channel, fields, smooth, write
from trails import SITES
from warfield import SIZE, fade, ribbon, weather

NAME = "honey-run"


def lane():
    x0, z0, span = SITES[NAME]
    points = span*((np.arange(SIZE, dtype="f")+.5)/SIZE-.5)
    x, z = np.meshgrid(points+x0, points+z0)
    scale = np.float32(1./np.sqrt(5.))
    distance = ((x+37.)*2.-(z-37.))*scale
    side = ((x+37.)+(z-37.)*2.)*scale
    roots = weather(489, 18)
    furrow = weather(853, 49)
    scuff = weather(746, 139)
    fleck = weather(897, 279)
    grit = .287*roots+.241*furrow+.174*scuff+.068*fleck
    d = distance+grit
    s = side+.297*roots+.186*scuff

    # Both approaches reunite at the keeper's mark. The path continues
    # between the fence posts, out past the pots and into the district.
    road = ribbon(d, s, [
        (-7.1, .192, .438), (-.427, .062, 1.37), (3.69, -.27, 1.02),
        (7.58, .119, 1.213), (12.44, -.28, 1.191), (15.652, .0, 1.677),
        (21.11, -.37, 1.15), (24.5, -.16, .936), (27.573, .0, 1.12),
        (30.71, .071, .912), (33., 1.028, .483)])
    outbound = ribbon(d, s, [
        (1.16,.06,.32), (3.53,-2.212,.785), (5.31,-1.83,.622),
        (9.768,1.982,.496), (10.611,2.212,.877), (13.,1.416,.461), (15.33,.0,.294)])
    returning = ribbon(d, s, [
        (1.33,.088,.283), (3.521,1.411,.334), (6.327,2.342,.71),
        (7.97,1.561,.422), (11.944,-2.342,.661), (14.,-1.973,.419), (15.6,.0,.442)])
    worn = 1.-fade(road+grit, -.532, .624)
    branches = 1.-fade(np.minimum(outbound,returning)+grit*.68, -.21, .51)
    dust = np.maximum(.887*worn,.731*branches)
    dust += (.046*roots+.131*furrow+.176*scuff+.109*fleck)*fade(dust, .0, .44)
    dust = np.clip(dust, .0, 1.)

    # Preserve the existing ridge footpaths outside the planted hollow.
    # The original map is 192 metres square and centred on the origin.
    with Image.open(ART/"promise-kosala-ridge.webp") as source:
        a = (x0-span*.5+96.)*source.width/192.
        b = (z0-span*.5+96.)*source.height/192.
        bounds = a,b,a+source.width*span/192.,b+source.height*span/192.
        old = source.getchannel("B").resize((SIZE,SIZE), Image.Resampling.BILINEAR, box=bounds)
        blue = np.asarray(old, dtype="f")/255.
    parcel = 1.-fade(np.maximum(np.abs(side),np.abs(distance-12.)-11.5), 6.1, 10.2)
    return blue*(1.-parcel)+dust*parcel


def orchard(folder):
    baked = fields(folder/NAME, SIZE)
    direct = smooth(baked[:,:,0], .718)
    ambient = smooth(baked[:,:,1], 1.16)
    rgb = np.empty((SIZE,SIZE,3), dtype=np.uint8)
    rgb[:,:,0] = channel(direct, 127)
    rgb[:,:,1] = channel(ambient*1.73, 95)
    rgb[:,:,2] = channel(smooth(lane(), .713), 63)
    if any(np.ptp(layer)<96 for layer in rgb.transpose(2,0,1)):
        raise ValueError("Missing shadows or paths in Madhuvana")
    return rgb


if __name__=="__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("traces", type=Path)
    parser.add_argument("--output", type=Path, default=ART)
    args = parser.parse_args()
    args.output.mkdir(exist_ok=True, parents=True)
    write(args.output/(NAME+".webp"), orchard(args.traces))
