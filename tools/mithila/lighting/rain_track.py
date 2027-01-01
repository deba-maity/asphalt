"""The high-water line and choice of ford in the monsoon.

Use orchard.gd -- <geometry> rain-track, trace the 12 batches, then
pack the output here. The ford itself, rain pools and awning are separate
meshes. The handrail and loose rock routes converge at the fallen tree.
"""
import argparse
from pathlib import Path

import numpy as np

import forest_paths
from atlas import ART, write
from warfield import fade, ribbon, weather

NAME = "rain-track"

# Removed district trees, boulders and their canopies.
OPEN = [(30.1,.0,1.88,1.41),(29.1,-6.,1.91,1.446),(-24.678,-7.056,1.89,1.82),
        (-32.525,-68.724,3.77,3.14),(32.62,36.26,3.41,3.27),(27.645,28.933,1.813,1.91),
        (-39.606,-56.307,3.17,3.26),(38.507,29.621,3.61,3.44),(5.61,45.47,4.41,3.71),
        (-33.277,-75.824,3.67,3.11),(-3.315,-16.91,3.63,3.411),(-13.885,-10.772,2.66,2.96),
        (-19.454,-46.231,2.371,2.408),(-19.032,-11.695,2.48,2.16),
        (-4.741,-72.389,1.991,1.62),(2.873,-37.241,3.11,3.14)]

ENTRY = [(.0,78.,2.18),(.0,73.,2.19),(5.721,66.13,1.69),(13.616,58.17,1.47),
         (21.,51.,1.93),(17.91,47.37,1.416),(17.61,43.52,1.096),
         (12.447,42.697,1.071),(9.431,39.37,1.414),(-.623,31.324,1.692),(-5.,25.,1.831)]
BRIDGE = [(-5.,25.,1.84),(-10.311,22.1,1.481),(-16.,19.872,1.316),
          (-19.872,17.671,1.317),(-21.414,14.411,1.317),(-23.,10.,1.767),(-23.,5.1,1.342)]
FORD = [(-5.,25.,1.47),(.071,22.241,1.424),(7.141,21.774,1.539),(14.313,21.879,1.236),
        (20.733,19.211,1.228),(22.019,15.447,1.211),(29.,10.,1.922),(29.,5.14,1.324)]
WEST = [(-23.45,-5.13,1.431),(-23.,-8.73,1.643),(-18.312,-10.411,1.45),
        (-12.526,-12.656,1.667),(-5.633,-15.297,1.416),(.0,-17.,1.823)]
EAST = [(29.61,-5.14,1.346),(29.,-8.73,1.781),(22.51,-10.444,1.312),
        (15.117,-12.687,1.741),(8.619,-14.431,1.511),(.0,-17.,1.937)]
ROAD = [(.0,-17.,1.86),(-3.316,-21.31,1.146),(-3.302,-28.898,.997),
        (-8.152,-32.779,1.416),(-14.611,-37.69,1.617),(-19.288,-44.86,1.397),
        (-27.,-56.,1.83),(-17.,-62.,1.711)]
SIDE = [(-31.64,-56.96,1.127),(-27.,-56.,1.963),(-28.,-60.311,1.481)]
SHELTER = [(-28.,-60.311,1.34),(-24.961,-59.331,1.594),(-22.381,-63.378,1.334),
           (-18.,-64.,1.741),(-15.181,-61.976,1.316)]
MARKS = [(-5.,25.,1.686),(-4.93,22.21,1.13),(-4.86,18.97,.953),
         (-4.21,15.73,1.163),(-2.87,12.49,1.231),(-1.713,9.25,1.016),(-.69,5.18,1.21)]


def trails(x,z,old):
    scatter = weather(117,33)
    patch = weather(367,82)
    silt = weather(267,197)
    grain = weather(83,383)
    rim = .43*scatter+.29*patch+.186*silt+.084*grain
    a,b = x+.331*patch+.124*silt,z-.217*scatter+.238*silt
    travel = [ENTRY,BRIDGE,FORD,WEST,EAST,ROAD,SIDE,SHELTER]
    outer = np.minimum.reduce([ribbon(a,b,path) for path in travel])
    track = 1.-fade(outer+rim,-.274,.84)
    fringe = 1.-fade(outer+rim*.737,-.483,2.241)
    road = track*.697+fringe*.161

    # Silt dries under the broken rafters and along the trickle running
    # out of the high-water marks. It also stains the roots of the jam.
    pool = np.hypot((a-25.)*.814,b-39.)-6.739
    wreck = np.hypot((a-21.884)*.741,b-45.632)-2.36
    tree = np.hypot((a+.281)*.317,b+24.274)-3.677
    runoff = np.minimum.reduce([pool,wreck,tree,ribbon(a,b,MARKS)])
    wash = 1.-fade(runoff+.89*rim,-.411,1.377)
    path = np.maximum(road,(.689+.13*silt)*wash)

    # The higher houses share one trampled yard. A faint scuff leads
    # round the drying rack, which stands clear of the seated camera.
    yard = np.hypot(.411*(a+22.367),b+60.748)
    path = np.maximum(path,(1.-fade(yard+rim,3.118,5.612))*.727)
    path += (.147*scatter+.211*patch+.169*silt+.104*grain)*fade(path,.048,.391)
    # Leave the original road where it joins the far Tamasa boundary.
    cut = np.maximum(np.abs(x)-38.,np.abs(z)-71.)
    keep = .127+.873*fade(cut,-1.12,5.63)
    return np.maximum(np.clip(path,.0,1.),old*keep)


if __name__=="__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("traces",type=Path)
    parser.add_argument("--output",type=Path,default=ART)
    args = parser.parse_args()
    args.output.mkdir(exist_ok=True,parents=True)
    write(args.output/(NAME+".webp"),forest_paths.pack(args.traces,NAME,"tamasa",trails,OPEN))
