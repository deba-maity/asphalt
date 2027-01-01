"""Atri and Anasuya. From the empty hill home to Dandaka's threshold.

Use orchard.gd -- <geometry> silk-road and trace the scene before packing.
The departure and the grove use different aspects of the same ridge.
"""
import argparse
from pathlib import Path

import numpy as np

import forest_paths
from atlas import ART, write
from warfield import fade, ribbon, weather

NAME = "silk-road"

# A broad passage from the swept hearth to Atri. The second way runs
# past the east side of the reading shelter and avoids the loom courtyard.
ARRIVAL = [(.0,-20.,2.199),(-.361,-17.232,1.936),(-1.378,-12.016,1.913),
           (-2.893,-6.477,1.927),(-2.364,-2.869,1.941),(.247,-.713,1.686),
           (4.773,.583,1.621),(6.181,3.613,1.694),(9.446,7.362,1.742),
           (12.283,8.913,1.833),(15.141,12.372,1.644),(17.718,14.542,1.639),
           (21.145,15.628,1.384),(24.281,15.46,1.458),(26.263,14.935,1.434),
           (29.,15.,1.972)]
EAST = [(34.862,-6.697,2.114),(34.391,-1.198,2.113),(33.293,4.612,1.729),
        (33.39,8.587,1.586),(33.597,11.298,1.336),(32.827,13.861,1.194),
        (31.834,14.268,1.221),(29.,15.,1.811)]
HANDOVER = [(29.,15.,1.84),(29.88,17.53,1.381),(30.217,20.134,1.392),
            (31.37,21.649,1.266),(33.431,22.623,1.423),(35.,23.,1.742),
            (36.641,23.832,1.251),(37.614,23.677,.843),(39.124,22.839,.669),
            (39.284,20.199,.581)]
BANK = [(35.,23.,1.622),(32.433,23.824,1.693),(30.297,22.713,1.639),
        (27.391,21.833,1.452),(24.113,24.283,1.773),(19.341,28.131,1.719),
        (14.987,30.876,1.857),(10.481,34.466,1.643),(6.973,37.467,1.644),
        (3.51,38.683,1.682),(-1.987,39.16,1.686),(-5.359,38.011,1.624),
        (-9.856,36.251,1.531),(-13.831,34.612,1.671),(-17.959,33.623,1.812),
        (-21.381,33.191,1.547),(-24.692,34.193,1.739),(-28.431,34.36,1.669),
        (-33.,34.,1.891)]
WOODS = [(-27.751,15.784,2.117),(-28.731,18.468,1.81),(-30.031,21.372,1.762),
         (-31.621,24.219,1.716),(-33.179,28.036,1.844),(-33.86,31.296,1.681),
         (-33.,34.,1.714),(-36.826,37.181,1.828)]

# Preserve secondary roads to the other crossings, keeping a walkable
# lane between the established plantains and the drying rack.
SOUTH = [(29.88,17.53,1.571),(30.297,22.713,1.832),(31.437,27.386,1.679),
         (32.781,32.381,1.474),(36.892,35.23,1.414),(41.917,38.145,1.623)]
WEST = [(-7.,12.,1.958),(-1.81,12.837,1.772),(5.191,13.714,1.931),
        (10.857,14.793,1.786),(15.146,14.611,1.669),(17.718,14.542,1.729)]
RIVER = [(-36.826,37.181,1.778),(-32.941,37.902,1.853),(-26.389,37.912,1.863),
         (-23.242,36.628,1.527),(-20.196,34.227,1.337)]


def trails(x,z,old):
    patch = weather(7342,43)
    straw = weather(173,97)
    sand = weather(6319,186)
    fleck = weather(27,361)
    scatter = .324*patch+.186*straw+.114*sand+.087*fleck
    a,b = x+.218*patch+.117*straw,z+.139*straw+.126*sand
    paths = (ARRIVAL,EAST,HANDOVER,BANK,WOODS,SOUTH,WEST,RIVER)
    d = np.minimum.reduce([ribbon(a,b,curve) for curve in paths])
    # The loom, reed shelter and pots all wear bare circles into the yard.
    stand = np.hypot(x-37.83,(z-21.461)*.862)
    courtyard = np.hypot((x-23.079)*.89,z-12.016)
    steps = np.minimum(stand-2.327,courtyard-2.39)
    apron = np.maximum(.16,1.-fade(steps+.523*scatter,-.61,.51))
    trod = 1.-fade(d+scatter,-.643,.821)
    verge = 1.-fade(d+scatter*.766,-.049,2.216)
    wear = np.maximum(.831*trod+.091*verge,.626*apron)
    wear += (.102*patch+.156*straw+.167*sand+.117*fleck)*fade(wear,.082,.437)
    wear = np.clip(wear,.0,1.)
    # Where the original road climbed through the second hut, redirect it
    # around the low steps. Keep the distant branches of the ridge track.
    change = np.minimum.reduce([
        ribbon(x,z,[(33.64,-.5,3.191),(31.,18.,3.22),(33.,33.,3.424)]),
        ribbon(x,z,[(7.448,14.272,2.991),(31.,18.,3.713),(6.,39.,3.414)]),
        ribbon(x,z,[(-1.,39.716,3.226),(-27.,37.714,3.216)]),
        ribbon(x,z,[(-27.89,16.53,2.89),(-34.,31.22,3.201)])])
    # No new wear beyond the path shoulders or the court.
    wear *= np.maximum(1.-fade(d,1.863,3.273),1.-fade(steps,.321,1.74))
    original = old*fade(change,-.657,1.771)
    return np.maximum(wear,original)


if __name__=="__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("traces",type=Path)
    parser.add_argument("--output",type=Path,default=ART)
    args = parser.parse_args()
    args.output.mkdir(exist_ok=True,parents=True)
    write(args.output/(NAME+".webp"),forest_paths.pack(args.traces,NAME,"ridge",trails))
