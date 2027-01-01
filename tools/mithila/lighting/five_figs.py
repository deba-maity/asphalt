"""The shared Panchavati district from the first walk to the empty cottage.

Use orchard.gd -- <geometry> five-figs and trace its permanent scenery.
The choice of water route and the broken doorway change during the story,
so neither side of the riverbank is privileged in this map.
"""
import argparse
from pathlib import Path

import numpy as np

import forest_paths
from atlas import ART, write
from warfield import fade, ribbon, weather

NAME = "five-figs"

WEST = [(-9.,-9.,2.341),(-11.076,-12.371,1.791),(-14.182,-14.41,1.893),(-18.16,-15.731,1.796),
        (-23.,-19.,1.832),(-28.31,-23.34,1.961),(-34.,-26.,1.813),
        (-35.723,-32.871,1.596),(-36.714,-39.128,1.894),(-36.972,-43.721,1.831),
        (-34.,-47.,1.876),(-34.26,-50.241,1.416),(-33.89,-54.32,1.529),
        (-34.,-57.,1.81)]
EAST = [(32.,22.,2.071),(32.667,16.27,1.827),(31.218,9.779,1.996),
        (31.842,3.611,1.621),(32.639,-4.132,1.729),(31.224,-10.21,1.627),
        (32.174,-16.742,1.843),(34.232,-23.916,1.917),(35.581,-30.664,1.744),
        (34.219,-35.117,1.681),(33.776,-41.817,1.732),(35.,-49.,1.984),
        (34.86,-52.174,2.037),(35.,-57.,2.091)]
BANK = [(-36.972,-43.721,1.692),(-34.,-47.,1.876),(-30.197,-47.891,1.791),
        (-24.698,-48.12,1.712),(-18.741,-50.319,1.992),(-11.233,-51.727,1.528),
        (-6.069,-52.189,1.566),(.0,-53.,2.371),(3.421,-48.416,1.613),
        (9.673,-47.274,1.723),(16.196,-47.18,1.817),(22.619,-48.793,1.476),
        (29.397,-48.617,1.911),(35.,-49.,1.984)]
MORNING = [(.0,-57.,1.486),(.0,-53.,2.378),(.663,-48.48,1.697),
           (.0,-44.,1.666),(-.694,-37.346,1.172),(-1.481,-32.665,1.217),
           (-.59,-26.832,1.231),(.0,-20.285,1.484),(-.342,-14.732,1.42),(.0,-9.,1.481)]

# Suppress lamp and tree shadows inherited from the older Vatsa district
# in the new openings. Preserve the trees on both sides of the steps.
OPEN = [(-34.7,-56.041,6.831,2.016),(35.,-56.019,4.576,2.221),
        (.0,-51.91,5.37,6.611),(-9.,-13.,3.46,3.514),
        (.0,-.37,5.42,4.46),(-8.65,4.631,1.713,1.749)]
FORD = [[(2.718*side,3.776,1.477),(2.69*side,-2.43,1.31),
         (-2.961,-6.73,1.233),(-6.804,-10.214,1.316),(-8.,-11.,1.826)]
        for side in (1.,-1.)]


def trails(x,z,old):
    patch = weather(5341,57)
    loam = weather(3304,111)
    sand = weather(454,197)
    flake = weather(670,338)
    scatter = .317*patch+.129*loam+.134*sand+.079*flake
    a = x+.183*patch+.13*loam
    b = z+.202*loam-.103*sand
    path = np.minimum.reduce([ribbon(a,b,line) for line in (WEST,EAST,BANK,MORNING)])
    # A narrow pair of tracks leads to the two ends of the raised ford.
    # Old leaf litter shows through at their verge and at the game trails.
    fork = np.minimum.reduce([ribbon(a,b,line) for line in FORD])
    yard = np.hypot((x+8.)*.837,z+11.614)-2.138
    centre = 1.-fade(path+scatter,-.576,.743)
    rim = 1.-fade(path+scatter*.86,-.147,1.931)
    feet = 1.-fade(fork+scatter,-.37,.616)
    wear = np.maximum(.812*centre+.129*rim,.639*feet)
    wear = np.maximum(wear,.728*(1.-fade(yard+.377*patch,-.277,.716)))
    wear += (.172*patch+.131*loam+.136*sand+.092*flake)*fade(wear,.036,.373)
    # The Vatsa path used to end at the wrong section of bank. Bend it
    # towards the smooth stepping stones and away from the hollow fig.
    bend = ribbon(x,z,[(-37.,-44.,3.222),(-18.,-50.,3.417),(.0,-41.,3.221),
                       (18.,-48.,3.113),(39.,-54.,3.128)])
    original = old*fade(bend,-.873,1.929)
    return np.maximum(np.clip(wear,.0,1.),original)


if __name__=="__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("traces",type=Path)
    parser.add_argument("--output",type=Path,default=ART)
    args = parser.parse_args()
    args.output.mkdir(exist_ok=True,parents=True)
    write(args.output/(NAME+".webp"),forest_paths.pack(args.traces,NAME,"vatsa",trails,OPEN))
