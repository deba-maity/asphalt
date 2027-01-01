"""Dandaka. One district spanning a sequence of seasonal encounters.

Collect with orchard.gd -- <geometry> sage-path, then trace the 27
permanent meshes. The road mask joins both crossings of the watch stream.
Keep the grass at the stream and the prints readable from tracking height.
"""
import argparse
from pathlib import Path

import numpy as np

import forest_paths
from atlas import ART, write
from warfield import fade, ribbon, weather

NAME = "sage-path"

ENTRY = [(-31.,76.,2.431),(-26.671,71.097,2.149),(-21.566,67.437,1.917),
         (-16.343,64.637,1.731),(-11.87,58.189,1.916),(-6.,53.,2.149)]
HUTS = [(-6.,53.,2.12),(-.011,50.643,1.831),(4.436,48.242,1.093),(10.73,47.38,1.517),
        (13.021,42.412,1.659),(17.812,41.12,1.529),(22.731,39.857,1.661),
        (25.679,34.173,1.439),(30.383,29.541,1.224),(35.,21.,2.011)]
RESCUE = [(35.,21.,1.78),(30.021,19.479,1.93),(25.241,20.074,1.793),
          (16.416,22.817,1.417),(9.623,23.418,1.751),(3.662,21.942,1.772),
          (-3.661,20.932,2.076),(-10.781,20.097,1.671),(-19.984,17.91,1.76),
          (-24.672,17.667,1.461),(-31.477,19.414,1.823),(-36.,19.,2.231)]
WATCH = [(-36.,19.,1.864),(-36.084,14.13,1.734),(-35.926,10.418,1.617),
         (-33.576,5.184,1.476),(-32.441,-.461,1.99),(-31.,-4.611,2.121)]
WEST = [(-31.,-4.611,1.331),(-35.03,-6.61,1.32),(-35.7,-6.46,1.337),
        (-34.6,-13.15,1.51),(-35.,-16.,2.117)]
EAST = [(-31.,-4.611,1.331),(-27.211,-6.283,1.32),(-26.6,-6.49,1.337),
        (-27.67,-8.35,1.153),(-25.98,-9.81,1.116),(-27.14,-11.49,1.192),
        (-27.318,-13.38,1.317),(-29.518,-16.393,1.877),(-35.,-16.,2.123)]
MANGO = [(-35.,-16.,1.746),(-29.518,-16.393,1.739),(-24.431,-18.682,1.61),
         (-20.211,-20.414,1.434),(-15.431,-23.199,1.639),(-12.176,-28.729,1.313),
         (-5.413,-32.173,1.611),(-.932,-34.817,1.349),(7.113,-37.419,1.473),
         (12.836,-44.98,1.611),(20.,-46.,2.106)]
TRACE = [(20.,-46.,1.346),(12.948,-45.091,1.416),(5.,-44.,1.871),(5.,-45.,1.972),
         (-3.137,-38.628,1.681),(-11.62,-45.423,1.614),(-17.374,-43.117,1.47),
         (-23.,-42.,1.883),(-23.461,-46.167,1.797)]
HARVEST = [(-23.,-42.,1.751),(-18.826,-37.214,1.374),(-13.481,-34.124,1.431),
           (-6.371,-30.671,1.417),(-.087,-27.159,1.349),(4.234,-23.361,1.628),
           (7.269,-18.372,1.561),(13.946,-14.784,1.317),(18.479,-10.692,1.673),
           (19.146,-4.813,1.341),(20.61,.932,1.361),(20.917,5.037,1.539),
           (24.761,6.671,1.539),(30.,3.,1.891)]
RETURN = [(30.,3.,2.046),(27.381,6.619,1.713),(22.54,9.783,1.537),
          (18.617,14.181,1.666),(14.176,19.649,1.544),(10.452,24.317,1.327),
          (6.372,29.713,1.691),(.0,34.,2.123)]
TRAILS = [ENTRY,HUTS,RESCUE,WATCH,WEST,EAST,MANGO,TRACE,HARVEST,RETURN]

# Only remove the old Vatsa shadows beneath the replaced district props.
OPEN = [(34.,21.,3.78,3.061),(-27.531,-6.89,2.919,3.431),(36.39,-5.63,2.34,2.37),
        (-3.87,-55.59,1.91,2.12),(.97,31.59,3.091,2.661),(-6.86,-49.35,3.014,2.76),
        (-30.49,-18.02,3.06,3.013),(6.44,-50.7,2.03,2.13),(1.01,24.96,2.91,3.11),
        (23.09,-.75,2.91,3.17),(6.06,35.73,2.19,2.076),(3.61,-47.16,3.813,2.78),
        (-6.2,-37.59,2.44,2.74),(-22.55,-23.4,3.03,3.11),(1.86,-49.44,3.74,2.716),
        (-11.17,-35.79,3.67,3.31),(16.24,-55.22,3.16,2.63),
        (.53,-55.12,3.074,2.793),(29.26,-.06,2.91,3.623)]

# Several short local paths have no associated story mark.
PORCHES = [[(-12.73,49.336,1.019),(-7.,50.419,1.326),(-6.,53.,1.834),(-4.726,51.064,1.217)],
           [(31.921,16.946,1.031),(32.607,18.666,1.517),(36.861,18.357,1.361),
            (39.747,17.936,1.232),(40.631,17.109,.86)],
           [(36.011,18.34,1.641),(35.,21.,1.661)],
           [(-35.,-16.,1.71),(-36.,-18.341,1.477),(-30.482,-18.713,1.123)],
           [(-26.,-21.641,1.148),(-27.219,-19.64,1.374),(-29.518,-16.393,1.777)]]


def trails(x,z,old):
    patch = weather(429,51)
    loose = weather(363,122)
    sand = weather(521,236)
    print_grain = weather(131,356)
    scatter = .284*patch+.223*loose+.112*sand+.073*print_grain
    a,b = x+.216*patch+.144*sand,z-.217*loose+.086*print_grain
    route = np.minimum.reduce([ribbon(a,b,path) for path in TRAILS])
    small = np.minimum.reduce([ribbon(a,b,path) for path in PORCHES])
    width = np.minimum(route,small+.131)
    worn = 1.-fade(width+scatter,-.415,.782)
    verge = 1.-fade(width+scatter*.667,-.517,1.741)
    # The pursuer comes in from the west. Dampen the lower approach,
    # leaving the three imprints and their alternatives unobscured.
    marks = np.minimum.reduce([np.hypot(.781*(a-xx),b-zz) for xx,zz,_ in TRACE[3:6]])
    tracking = 1.-fade(marks+scatter*.36,1.583,3.17)
    print_zone = np.maximum(np.abs(x+5.716)-18.1,np.abs(z+42.89)-6.616)
    weight = .811-.226*(1.-fade(print_zone,-.73,1.091))
    path = np.maximum(worn*weight+.151*verge,.806*tracking)
    # The drill rows are separate low ridges. Keep the soil between
    # them dark and varied before the seedlings push through.
    field = np.maximum(np.abs(a-30.)-6.413,np.abs(b+1.861)-4.287)
    apron = np.hypot(.541*(x-30.),z-3.317)-2.09
    till = 1.-fade(np.minimum(field,apron)+scatter,-.21,1.616)
    path = np.maximum(path,.911*till)
    # Flood stains around both oxbows and the sheltered rescue step.
    water = np.minimum(np.hypot(.219*(a+24.536),b+52.768)-2.511,
                       np.hypot(.184*(a-2.343),b+51.923)-2.612)
    stain = .693*(1.-fade(water+scatter,-.716,1.447))
    path = np.maximum(path,stain)
    path += (.173*patch+.188*loose+.137*sand+.124*print_grain)*fade(path,.076,.39)
    # Preserve the forest's outer network and fade its previous straight
    # road where it would cut across the bank or the new clearings.
    opening = np.maximum(np.abs(x)-39.,np.abs(z-4.5)-60.3)
    keep = .29+.71*fade(opening,-1.38,4.63)
    return np.maximum(np.clip(path,.0,1.),old*keep)


if __name__=="__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("traces",type=Path)
    parser.add_argument("--output",type=Path,default=ART)
    args = parser.parse_args()
    args.output.mkdir(exist_ok=True,parents=True)
    write(args.output/(NAME+".webp"),forest_paths.pack(args.traces,NAME,"vatsa",trails,OPEN))
