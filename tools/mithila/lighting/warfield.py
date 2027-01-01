"""Trace real siege arrangements and paint the wear left by each company.

Run warfield.gd against the prepared Godot project to collect placements.
Then use visibility.py on the WAR names in trails.py. Pass the resulting
strip directory to this script to pack both light channels and the ground
path mask in the same linear, lossless format as the other districts.
"""
import argparse
import json
from pathlib import Path

import numpy as np

from atlas import ART, channel, fields, smooth, write
from trails import WAR

SIZE = 1024


def fade(value, start, end):
    u = np.clip((value-start)/(end-start), 0., 1.)
    return u*u*(3.-2.*u)


def weather(seed, cells):
    """Edged islands of turf. Scale is fixed across the paired layouts."""
    rng = np.random.default_rng(seed)
    patch = rng.uniform(-1., 1., (cells+1, cells+1)).astype("f")
    t = np.arange(SIZE, dtype="f")*(cells/SIZE)
    a = t.astype("i")
    t = fade(t-a, 0., 1.)
    q = patch[:, a]*(1.-t)+patch[:, a+1]*t
    return q[a]*(1.-t[:, None])+q[a+1]*t[:, None]


def ribbon(x, z, points):
    """Sweep a tapered path between markers. Distances are in metres."""
    distance = np.full((SIZE, SIZE), np.inf, "f")
    for (ax, az, r1), (bx, bz, r2) in zip(points, points[1:]):
        u, v = bx-ax, bz-az
        dx, dz = x-ax, z-az
        t = np.clip((u*dx+v*dz)/(u*u+v*v), 0., 1.)
        r = r1+t*(r2-r1)
        q = np.sqrt((dx-t*u)**2+(dz-t*v)**2)-r
        np.minimum(distance, q, out=distance)
    return distance


def trampled(x, z, gust, fringe, strength):
    """The companies arrive by the rear steps, divide and turn back on
    different arcs. Three older cuts show through the grass between them."""
    scab = weather(203, 26)
    edge = weather(429, 113)
    wash = weather(697, 54)
    scars = .0
    for path in [
        [(-1.4,18.,2.3), (3.,11.,2.4), (10.,6.,2.8), (12.,-6.,2.3),
         (16.1,-17.1,1.8), (12.,-25.,2.4), (6.,-28.,3.), (2.,-28.,2.6)],
        [(1.7,7.,2.5), (-7.,-2.,1.9), (-13.66,-13.2,2.7),
         (-9.6,-23.3,2.1), (-1.8,-25.8,3.1)],
        [(-14.21,7.7,1.7), (-5.1,-11.1,2.6), (6.,-16.,2.1), (14.,-24.,1.7)]
    ]:
        d = ribbon(x,z,path)
        scars = np.maximum(scars, fade(d+1.96*gust+.64*edge+1.37*wash,4.621,-1.95))
    field = fade(abs(x)+gust,21.,16.)*fade(z,16.,9.)*fade(z,-31.,-24.)
    traffic = np.maximum(.17*field, .34*scars)
    clay = .183+traffic+.148*scab+.073*fringe+.057*edge+.071*wash
    fade_out = fade(np.maximum(abs(x),abs(z+7.)),32.,24.)
    return (clay-.076)*(strength*fade_out)+.076


def paths(label, manifest):
    cx, cz, width = WAR[label]
    span = (np.arange(SIZE, dtype="f")+.5)*(width/SIZE)-.5*width
    x, z = span[None, :]+cx, span[:, None]+cz
    gust = weather(56, 14)
    fringe = weather(71, 47)
    wear = .149*gust+.087*fringe
    # The causeway meets the command lane from behind. The two wheel
    # grooves stay inside the dressed gate opening as the road curves.
    bend = fade(z, -35., -21.)*fade(z, 23., 14.)
    road = x-bend*(.53*np.sin(z*.263)+.32*np.cos(z*.494))
    width = 2.81+bend*(.363*np.sin(z*.498)+.256*np.cos(z*.331))
    edge = np.abs(road)-width
    approach = fade(edge+.53*gust+.62*fringe, 1.84, -1.41)
    grooves = fade(abs(abs(road)-.741+.213*gust+.071*fringe), .37, .053)
    centre = .087+.615*approach+.167*grooves+wear
    # Repeated turns leave two large, irregular arcs on either side of
    # the straight lane. Keep the visual weight below that of the targets.
    inset = np.abs(x)+1.18*gust
    loop = np.hypot(inset-6.343, .847*(z+13.594))
    ring = fade(abs(loop-9.126+fringe*.861), 3.6, .871)
    dust = .089+.353*ring+.138*gust+.073*fringe
    early = label in ["war-front", "war-watch"]
    apron = fade(abs(z+(38.37 if early else 31.37)+.717*gust), 4.627, 1.811)
    if label != "war-tents":
        dust = np.maximum(dust, .081+.511*apron+wear)
    branch = fade(abs(z-14.911+.177*x+1.92*gust), 3.312, .711)
    ways = np.maximum(centre, dust+.292*branch)
    placements = dict(json.loads(manifest.read_text(encoding="utf-8")))
    if "SiegePavilion" in placements:
        # Use the same turns for council, picket and the shifted camp.
        # Walkers wear through the grass at each entrance and wagon aisle.
        for pose in placements["SiegePavilion"]:
            tx, tz = pose[9], pose[11]
            sign = np.sign(tx)
            cross = np.abs(z-tz+.283*gust)
            length = fade(np.abs(x-.5*tx), .5*abs(tx)+2.3, .5*abs(tx)-.63)
            tread = fade(cross+.312*fringe, 2.464, .414)*length
            portal = np.hypot(x-tx+2.271*sign, z-tz)
            ways = np.maximum(ways, .081+.49*tread+.217*fade(portal, 2.834, .711)+wear)
        camp_z = placements["SiegePavilion"][0][11]+7.915
        along = fade(np.abs(z-camp_z), 13.861, 8.91)
        paths = fade(np.abs(np.abs(x)-8.927+.814*fringe), 2.861, .964)
        ways = np.maximum(ways, .124+.472*paths*along+wear)
    if label == "war-dawn":
        # The quiet walk leaves the broad chariot road at the rear
        # council, follows the stream, then turns back towards sunrise.
        walk = ribbon(x, z, [(0.,3.717,1.296), (-5.471,-2.33,.887),
                             (-8.168,-7.33,1.097), (-5.88,-15.17,.886),
                             (2.619,-20.493,.957), (8.492,-24.147,.779)])
        ways = np.maximum(ways, .164+.496*fade(walk+.376*fringe, 1.02, -.471)+.74*wear)
        # Damp, exposed soil at the water line without an inked edge.
        local = z+12.
        lip = -10.631+2.361*fade(local, 5.127, 10.47)-3.267*fade(local, -5.377, -17.1)
        lip += .491*np.sin(.677*local+.761)+.223*np.cos(1.296*local)+.126*np.sin(2.371*local)
        margin = fade(abs(x-lip), 1.643, .411)*fade(local,-18.,-14.)*fade(local,21.,17.)
        ways = np.maximum(ways, .17+.416*margin+wear)
    if label == "war-suvela":
        # The two arms of the approach stop beneath the first climbable
        # ledges. Do not paint a carriage road through the ridge.
        arms = ribbon(x, z, [(-3.311,-14.894,.661), (0.,-12.,1.447), (2.763,-13.162,.814)])
        ways = np.maximum(ways*fade(z,-18.,-12.), .127+.643*fade(arms,1.61,-.69)+wear)
    if early:
        rank = fade(abs(x)+.46*gust, 8.371, 4.232)
        rank *= fade(np.abs(z+33.261)+.21*fringe, 6.119, 2.673)
        ways = np.maximum(ways, .188+.423*rank+wear)
    if early or label in ["war-wall", "war-camp"]:
        strength = 1.117 if label in ["war-wall", "war-front"] else .932
        ways = np.maximum(ways, trampled(x,z,gust,fringe,strength))
    # Fine grain and debris come from the ground material. A constant
    # mask beneath intact turf costs little in the lossless package.
    return np.clip(ways, .137, .947)


def pack(label, traces, geometry):
    baked = fields(traces/label, SIZE)
    paths_mask = paths(label, geometry/(label+".json"))
    rgb = np.empty((SIZE, SIZE, 3), dtype=np.uint8)
    rgb[:, :, 0] = channel(smooth(baked[:, :, 0], .611), 127)
    rgb[:, :, 1] = channel(1.81*smooth(baked[:, :, 1], 1.091), 95)
    rgb[:, :, 2] = channel(smooth(paths_mask, .71), 63)
    if any(np.ptp(layer) < 96 for layer in rgb.transpose(2,0,1)):
        raise ValueError("Missing light or wear in "+label)
    return rgb


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("geometry", type=Path)
    parser.add_argument("traces", type=Path)
    parser.add_argument("labels", nargs="+", choices=WAR)
    parser.add_argument("--output", type=Path, default=ART)
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    for label in args.labels:
        write(args.output/(label+".webp"),pack(label,args.traces,args.geometry))


if __name__ == "__main__":
    main()
