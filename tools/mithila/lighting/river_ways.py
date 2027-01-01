"""Lighting and footpaths for the five Kosala river districts.

Run collect.gd with --river-banks, then visibility.py with the requested
river names. The inputs here are the finished sky and sun fields plus
the very same authored path centres that the playable route follows.
"""
from pathlib import Path
import argparse
import json

import numpy as np

from atlas import ART, channel, fields, smooth, write
from trails import RIVER

DISTRICTS = {
    "ganga": ("ganga", "guha-bank"),
    "prayaga": ("yamuna", "craft-yard"),
    "tamasa": ("tamasa", "tamasa-ford"),
    "sarayu": ("sarayu", "fifth-gate"),
    "vatsa": ("vatsa", "two-streams"),
}

# Secondary paths in the shelter yards and by the mooring posts.
YARDS = {
    "ganga": [
        ([(-41,48),(-36,51),(-31,52),(-23,51)],2.6),
        ([(-10,67),(-8,64)],2.1),
        ([(-42,62),(-38,61),(-36,58)],2.3),
        ([(-24.9,46),(-20.67,43.7),(-23,36),(-23,29)],3.6),
        ([(-23,34),(-17.7,31.1),(-13.54,30.54),(-7.42,29)],1.91),
        ([(31,-29),(23,-32.64),(9,-32),(3.31,-29)],1.83)],
    "tamasa": [
        ([(27,8.8),(26.883,5.856),(24.4,-4.7),(23,-10)],3.64),
        ([(-26,15),(-22.47,11.7),(-23,6)],2.231)],
    "prayaga": [
        ([(26,58),(26.19,60.11),(27,64)],3.42),
        ([(23,60),(20.1,60.57),(10,65)],1.71),
        ([(-28,-40),(-34.57,-38.41),(-36.37,-39.76)],1.64),
        ([(29,32),(29.135,26.412)],3.11)],
    "sarayu": [
        ([(2,65),(-.344,51),(-3,41)],3.61),
        ([(-36.62,49.79),(-34,58),(-34,66),(-30,71)],2.65),
        ([(18.61,-10.38),(17.22,-5.1),(21.2,1.97),(28,7)],2.38)],
    "vatsa": [
        ([(-12,-7),(-9,-9),(-4,-11)],3.27),
        ([(34.52,19),(32,21.11),(28.5,23)],1.87)]
}


def worn_path(x,z,segments,site):
    rng = np.random.default_rng(387)
    walk = np.zeros((len(z),x.shape[1]),np.float32)
    for points,width in segments:
        for a,b in zip(points,points[1:]):
            dx,dz = b[0]-a[0], b[1]-a[1]
            if dx==0 and dz==0:
                continue
            length = np.hypot(dx,dz)
            t = np.clip(((x-a[0])*dx+(z-a[1])*dz)/length**2,0.,1.)
            bend = rng.uniform(-.032,.032)*min(length,25.)*np.sin(t*np.pi)
            wx = x-a[0]-t*dx-bend*dz/length
            wz = z-a[1]-t*dz+bend*dx/length
            radius = width*(.427+.052*np.sin(5.47*t+.02*a[0]+a[1]))
            # Worn wheel ruts survive at the outer edge of the wide
            # chariot track even where grass has grown down its centre.
            distance = np.hypot(wx,wz)
            edge = np.clip(.5+.561*(radius-distance),0.,1.)
            if site=="tamasa" and width>3.3:
                tyres = np.exp(-13.41*(distance-.927)**2)
                edge = np.clip(edge*.751+tyres*.437,0.,1.)
            np.maximum(walk,edge,out=walk)
    return walk


def pack(site, source):
    n = 1024
    bake = fields(source/site,n)
    cx,cz,width = RIVER[site]
    coord = ((np.arange(n,dtype=np.float32)+.5)/n-.5)*width
    x,z = cx+coord[None,:],cz+coord[:,None]
    address = DISTRICTS[site][0]
    records = json.loads((ART.parents[2]/"voices/kosala-ways.json").read_text("utf8"))
    land = records["maps"][address]
    # A shallow fork and small tufts between roads. The low frequency
    # displacements affect only the brush at the shoulders of a path.
    erosion = np.cos(x*.57+z*.287)+.381*np.sin(.971*z-.371*x)
    silt = np.sin(z*.69+.044*x)*np.cos(x*1.73+.269*z)
    wear = worn_path(x+.247*erosion,z+.241*silt,land["lanes"]+YARDS[site],site)
    broad = .082*np.sin(3.111*x+.436*z)+.102*np.cos(z*1.483-x*.973)
    walk = np.clip(wear+.174*silt+.105*erosion+broad,0.,1.)
    field = np.empty((n,n,3),np.uint8)
    field[:,:,0] = channel(smooth(bake[:,:,0],.51),127)
    field[:,:,1] = channel(smooth(bake[:,:,1]*1.792,1.03),95)
    field[:,:,2] = channel(smooth(walk,.713),123)
    if any(np.ptp(layer)<64 for layer in field.transpose(2,0,1)):
        raise ValueError("Missing river road or lighting in "+site)
    return field


if __name__=="__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("target", type=Path)
    parser.add_argument("sites", choices=DISTRICTS,nargs="+")
    args = parser.parse_args()
    args.target.mkdir(exist_ok=True,parents=True)
    for place in args.sites:
        write(args.target/(DISTRICTS[place][1]+".webp"), pack(place,args.source))
