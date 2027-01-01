"""Match the footpaths and shadows of Matanga's grove and Pampa lake.

Run orchard.gd -- <geometry> <name>, then trace that scene. Pass the
directory containing the trace and --site <name> to this script.
Both stages use the ridge ground and its original 192 m dimensions.
"""
import argparse
from pathlib import Path

import numpy as np
from PIL import Image

from atlas import ART, channel, fields, smooth, write
from trails import SITES
from warfield import SIZE, fade, ribbon, weather

NAME = "vigil-path"
LAKE = "pampa-shore"

# Coordinates in the ridge district, with the worn radius in metres.
# The two roads part beyond the opening rock. They meet again in front
# of the hut. The route from the spring skirts its eastern eaves.
FORK = [(37.,-32.,1.47),(34.819,-32.281,1.516),(31.611,-31.747,1.36)]
ORCHARD = FORK + [
    (30.68,-29.49,1.041),(28.167,-28.306,.892),(25.344,-28.55,.911),
    (22.14,-26.715,.952),(19.32,-22.61,1.196),(15.71,-19.894,1.116),
    (15.,-18.,1.321),(13.88,-17.21,1.258),(9.412,-15.931,1.094),
    (5.464,-15.44,.957),(1.494,-14.27,.987),(-3.472,-12.763,1.139),
    (-5.573,-11.613,1.186),(-8.,-11.3,1.744)]
SPRINGS = FORK[-1:] + [
    (28.94,-33.41,1.165),(26.337,-35.766,1.156),(23.229,-36.83,1.123),
    (18.524,-37.344,1.052),(14.144,-37.872,1.123),(10.,-39.,1.412),
    (8.68,-37.128,1.196),(6.812,-33.034,1.041),(3.926,-29.673,1.125),
    (2.29,-25.014,.912),(.0,-22.9,.938),(-1.881,-19.201,1.111),
    (-3.111,-16.827,1.064),(-3.88,-13.33,1.016),(-5.573,-11.613,1.072)]
HEARTH = [
    (-8.,-11.3,1.696),(-9.739,-9.12,1.158),(-10.519,-6.226,1.039),
    (-11.834,-3.897,1.164),(-12.91,-1.13,2.853),(-12.91,1.23,1.291)]
VISIT = [
    (-15.,-16.73,1.08),(-14.723,-14.615,.967),(-12.923,-12.651,1.176),
    (-10.946,-11.488,.934),(-8.,-11.3,1.391)]


def tracks(x, z):
    root = weather(359, 29)
    moss = weather(386, 89)
    grain = weather(841, 193)
    fleck = weather(729, 374)
    edge = .303*root+.24*moss+.097*grain+.082*fleck
    a, b = x+.168*moss+.211*grain, z+.198*root+.137*moss
    lanes = np.minimum.reduce([ribbon(a,b,points) for points in (ORCHARD,SPRINGS,HEARTH,VISIT)])
    # Divide the traffic around the forecourt's supporting pillars.
    court = np.hypot(x+12.91,(z+1.13)*1.174)
    paving = 1.-fade(court+.61*edge, 2.377, 3.251)
    dust = 1.-fade(lanes+edge,-.572,.591)
    wear = 1.-fade(lanes+.827*edge,-.116,1.822)
    dust = np.maximum(dust*.857+.076*wear, .787*paving)
    dust += (.084*root+.127*moss+.171*grain+.143*fleck)*fade(dust,.0,.43)
    return np.clip(dust,.0,1.),lanes


def lakeside(x,z):
    """The two brothers walk abreast up to the crest. Beyond the fork
    the dry path is narrowest where the thorn bushes reach down.
    """
    root = weather(453, 21)
    wash = weather(3377, 59)
    sand = weather(1103, 133)
    grit = weather(433, 361)
    edge = .257*root+.137*wash+.163*sand+.087*grit
    a,b = x+.167*root+.124*sand,z+.148*wash+.117*sand
    road = ribbon(a,b,[
        (-7.19,14.33,.681),(-6.271,18.783,.912),(-6.,24.,1.457),
        (-6.24,27.461,1.311),(-7.113,31.617,1.147),(-6.628,35.116,1.341),
        (-7.969,38.643,1.789),(-10.346,39.331,1.572),(-13.53,39.6,1.617),
        (-17.231,39.311,1.412),(-20.661,39.846,1.619),(-21.86,40.32,1.427),
        (-23.112,38.993,1.154),(-23.384,36.971,1.076),(-24.626,35.618,1.196),
        (-26.,35.,1.391),(-27.4,36.4,1.038)])
    upper = ribbon(a,b,[
        (-27.4,36.4,.719),(-29.2,34.16,.836),(-31.8,34.25,.743),
        (-33.6,34.7,.832),(-33.4,37.6,.872)])
    bed = ribbon(a,b,[
        (-27.4,36.4,.811),(-28.1,38.9,1.322),(-29.6,40.4,1.16),
        (-32.3,40.3,1.311),(-33.4,37.6,.993)])
    ridge = ribbon(a,b,[
        (-33.4,37.6,1.124),(-35.4,36.9,.934),(-37.,37.,1.461),
        (-39.514,37.148,.931),(-42.118,36.397,.883),(-45.167,36.82,.652)])
    lanes = np.minimum.reduce([road,upper,bed,ridge])
    dust = 1.-fade(lanes+edge,-.512,.571)
    verge = 1.-fade(lanes+.881*edge,.12,2.116)
    dust = dust*.803+.089*verge
    dust += (.067*root+.119*wash+.204*sand+.126*grit)*fade(dust,.0,.426)
    return np.clip(dust,.0,1.),lanes


def pack(traces,site=NAME):
    x0, z0, span = SITES[site]
    axis = span*((np.arange(SIZE,dtype="f")+.5)/SIZE-.5)
    x, z = np.meshgrid(axis+x0,axis+z0)
    with Image.open(ART/"promise-kosala-ridge.webp") as source:
        a = (x0-span*.5+96.)*source.width/192.
        b = (z0-span*.5+96.)*source.height/192.
        bounds = a,b,a+source.width*span/192.,b+source.height*span/192.
        original = source.resize((SIZE,SIZE),Image.Resampling.BILINEAR,box=bounds)
        old = np.asarray(original,dtype="f")[:,:,:3]/255.
    baked = fields(traces/site,SIZE)
    # Keep the surrounding trees' baked cover outside the new clearings.
    if site==LAKE:
        openings = [(-20.,36.,23.,6.),(-33.,27.5,5.773,2.71),(-26.,22.,5.41,3.57),
                    (-41.,26.,6.18,4.11),(-15.,24.,4.88,2.71)]
        dust,lanes = lakeside(x,z)
    else:
        openings = [(15.,-17.1,6.17,5.372),(10.,-41.7,6.13,3.611),(-9.,-8.,10.43,16.2)]
        dust,lanes = tracks(x,z)
    keep = np.ones((SIZE,SIZE),dtype="f")
    for cx,cz,sx,sz in openings:
        distance = np.maximum(np.abs(x-cx)-sx,np.abs(z-cz)-sz)
        keep = np.minimum(keep,fade(distance,-.667,2.116))
    sunlight = np.maximum(old[:,:,0]*keep,smooth(baked[:,:,0],.592))
    ambient = np.maximum(old[:,:,1]*keep,smooth(baked[:,:,1],1.123)*1.738)
    blend = fade(lanes,2.611,5.27)
    if site==LAKE:
        blend = np.maximum(blend,fade(z,40.394,42.))
    path = dust*(1.-blend)+old[:,:,2]*blend
    rgb = (channel(sunlight,127),channel(ambient,95),channel(smooth(path,.711),63))
    if any(np.ptp(layer)<96 for layer in rgb):
        raise ValueError("Incomplete visibility or road around the grove")
    return np.stack(rgb,axis=2)


if __name__=="__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("traces", type=Path)
    parser.add_argument("--site", choices=[NAME,LAKE], default=NAME)
    parser.add_argument("--output", type=Path, default=ART)
    args = parser.parse_args()
    args.output.mkdir(exist_ok=True,parents=True)
    write(args.output/(args.site+".webp"),pack(args.traces,args.site))
