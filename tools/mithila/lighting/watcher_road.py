"""Project Agastya's forest path under the actual hut, tree and stair kit.

Use orchard.gd -- <geometry> watcher-road and trace the scene before
packing. The rain district supplies the remaining paths and tree cover.
"""
import argparse
from math import sin
from pathlib import Path

import numpy as np

import forest_paths
from atlas import ART, write
from warfield import fade, ribbon, weather

NAME = "watcher-road"

# Points are (x, z, half-width) in metres. The eastern lane passes
# through the gate in line with the central lintel. It then divides in
# front of Agastya's tools, leaving a clear line to the gift stand.
APPROACH = [
    (36.,73.,1.971),(36.,69.,1.946),(35.051,66.47,1.852),
    (33.15,62.11,1.937),(32.091,59.417,1.772),(30.692,55.612,1.931),
    (29.,52.,2.246),(25.42,52.16,1.643),(22.36,51.76,1.231),
    (20.,51.,1.524),(18.317,52.61,1.362),(17.31,54.,1.391),
    (15.847,56.68,1.436),(13.,58.,1.577),(8.5,57.35,1.59),
    (4.116,56.117,1.847),(-.191,54.191,1.896),(-5.,53.,1.711)]
BRANCH = [
    (-5.,53.,1.711),(-12.6,47.79,1.831),(-17.85,42.56,1.671),
    (-23.,39.,2.031),(-27.86,35.627,1.74),(-30.165,32.753,1.661),
    (-31.113,30.2,1.571),(-33.211,26.993,1.583),(-37.,22.,1.771),
    (-37.341,15.27,1.512),(-36.763,9.114,1.649),(-37.362,3.64,1.823),
    (-37.,-2.,1.766),(-36.29,-7.373,1.892),(-34.192,-12.446,1.641),
    (-34.,-17.,2.166),(-33.,-22.5,1.479),(-31.,-25.5,1.357),
    (-27.,-28.1,1.481),(-23.,-30.22,1.642),(-19.,-31.,1.697)]
STAIR = [(-33.211,26.993,1.142),(-30.326,25.968,.921),
         (-27.921,25.316,.813),(-25.919,26.294,1.031)]
SHINGLE = [(25.42,52.16,1.277),(25.172,49.747,.833),
           (25.172,47.48,.641),(24.966,46.83,.713),(24.131,44.592,.932)]
SHINGLE.extend((19.69+.291*t+1.242*sin(.321*t),29.58+t,1.049+.108*sin(.779*t))
               for t in (12.69,11.43,10.,8.,6.,4.,2.,0.,-2.,-4.,-6.,-8.,-10.,-11.43,-12.69))
SHINGLE.extend([(18.431,16.911,.941),(20.83,17.661,1.136)])
# Access from the stone lane to the cross-country trail around the forest.
FORK = [(24.131,44.592,.944),(21.541,42.412,1.167),(18.648,41.212,1.267),
        (16.19,39.271,1.517),(12.8,35.724,1.673)]
CROSSING = [(-31.62,45.844,1.339),(-27.619,42.512,1.297),
            (-23.,39.,1.691),(-18.123,36.429,1.297),(-13.727,34.363,1.441)]


def trails(x,z,old):
    root = weather(361,57)
    straw = weather(483,111)
    sand = weather(639,213)
    grit = weather(711,435)
    edge = .277*root+.212*straw+.158*sand+.128*grit
    a,b = x+.133*root+.113*straw,z+.147*root+.178*sand
    tracks = (APPROACH,BRANCH,SHINGLE,STAIR,FORK,CROSSING)
    walk = np.minimum.reduce([ribbon(a,b,lane) for lane in tracks])
    road = 1.-fade(walk+edge,-.572,.619)
    verge = 1.-fade(walk+.863*edge,-.112,1.782)
    dust = .827*road+.107*verge
    dust += (.061*root+.127*straw+.147*sand+.116*grit)*fade(dust,.0,.438)

    # Retire only the old route that crossed the herb garden, the eastern
    # eaves and the broken stair. Keep the other approaches to the river.
    change = np.minimum.reduce([
        ribbon(x,z,[(35.,72.,3.),(25.,62.,3.6),(-5.,53.,3.34)]),
        ribbon(x,z,[(29.,52.,3.141),(20.,43.,3.02),(16.,39.,2.719)]),
        ribbon(x,z,[(-8.,50.82,3.402),(-23.,39.,3.),(-37.,22.,3.234)]),
        ribbon(x,z,[(-34.,-16.6,3.063),(-32.,-25.,3.22),(-23.,-30.16,2.118)])])
    original = old*fade(change,-.741,1.529)
    return np.maximum(np.clip(dust,.0,1.),original)


def pack(traces):
    # Drop the old fig and boulder under the two revised approaches.
    clear = [(-29.55,-12.64,4.39,4.18),(19.81,55.8,2.7,2.61),(-17.79,-35.4,4.42,1.077)]
    return forest_paths.pack(traces,NAME,"rain",trails,clear)


if __name__=="__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("traces",type=Path)
    parser.add_argument("--output",type=Path,default=ART)
    args = parser.parse_args()
    args.output.mkdir(exist_ok=True,parents=True)
    write(args.output/(NAME+".webp"),pack(args.traces))
