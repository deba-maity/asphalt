"""Kabandha's trail. A fork at the briars and a ford between the sal.

Collect orchard.gd -- <geometry> thorn-road, then trace the 14 batches.
The paired swipe marks are bare earth, independent of the active attack.
"""
import argparse
from pathlib import Path

import numpy as np

import forest_paths
from atlas import ART, write
from warfield import fade, ribbon, weather

NAME = "thorn-road"
OPEN = [(-5.529,22.434,3.27,3.78),(.708,20.914,2.83,3.14),
        (-8.178,15.241,3.16,3.39),(18.107,8.974,3.411,3.17),(.58,40.52,1.8,1.716)]
ENTRY = [(17.381,56.474,1.41),(16.,53.,1.677),(13.861,49.201,1.581),
         (10.264,46.255,1.091),(10.,44.,1.366)]
LEFT = [(10.,44.,1.067),(8.327,42.73,.733),(7.86,41.34,.693),(7.974,38.62,.771),
        (7.151,36.114,.983),(7.249,33.744,1.194),(6.,31.,1.457)]
RIGHT = [(10.,44.,.984),(11.69,42.27,.754),(12.217,41.766,.713),
         (12.071,39.083,.637),(12.32,37.147,.923),(9.428,34.671,.936),(6.,31.,1.221)]
WEST = [(6.,31.,1.67),(2.214,30.333,1.172),(-.744,29.023,1.163),(-3.716,29.16,1.334),
        (-7.447,26.561,1.116),(-11.316,25.814,1.413),(-15.463,24.741,.947),
        (-17.162,24.111,.969),(-20.957,23.017,1.694),(-24.176,21.341,1.083)]
SWEEPS = [[(6.+side*3.878,26.413,.661),(6.+side*4.643,28.317,.783),
           (6.+side*3.918,30.556,.677),(6.+side*1.72,32.681,.557)]
          for side in [-1.,1.]]


def trails(x,z,old):
    tufts = weather(620,51)
    coarse = weather(719,96)
    grit = weather(447,216)
    grain = weather(117,511)
    rough = .257*tufts+.084*coarse+.119*grit+.061*grain
    a,b = x+.211*coarse-.141*grit,z+.141*tufts+.114*grit
    distance = np.minimum.reduce([ribbon(a,b,path) for path in [ENTRY,LEFT,RIGHT,WEST]])
    track = 1.-fade(distance+rough,-.31,.632)
    fringe = 1.-fade(distance+.811*rough,-.41,1.487)
    clear = np.hypot(.743*(a-6.),b-28.67)
    yard = 1.-fade(clear+tufts+.63*coarse,2.16,4.944)
    scorch = np.hypot(.693*(a-6.),b-26.314)
    ring = np.abs(scorch-2.471)
    ash = 1.-fade(scorch+rough,.963,2.616)
    arm = np.minimum.reduce([ribbon(x,z,path) for path in SWEEPS])
    gash = 1.-fade(arm+rough*.631,-.316,.421)
    path = np.maximum(track*.719+fringe*.191,yard*(.463+.116*grit))
    path = np.maximum(path,.817*gash)
    path = np.maximum(path,.931*ash+.581*(1.-fade(ring+rough,.124,.681)))
    # Scattered banks below the ledge and the wash above the ford.
    wash = np.minimum(np.hypot((x+11.864)*.617,z-25.916)-.997,
                      np.hypot((x-4.631)*.211,z-19.573)-2.9)
    path = np.maximum(path,.634*(1.-fade(wash+tufts*.71+grit*.423,-.561,1.783)))
    path += (.173*tufts+.239*coarse+.154*grit+.146*grain)*fade(path,.084,.461)
    # Suppress the original straight road into what is now the cliff.
    region = np.maximum(np.abs(x)-23.,np.abs(z-32.871)-20.431)
    keep = .113+.887*fade(region,-1.103,4.1)
    return np.maximum(np.clip(path,.0,1.),old*keep)


if __name__=="__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("traces",type=Path)
    parser.add_argument("--output",type=Path,default=ART)
    args = parser.parse_args()
    args.output.mkdir(exist_ok=True,parents=True)
    write(args.output/(NAME+".webp"),forest_paths.pack(args.traces,NAME,"rain",trails,OPEN))
