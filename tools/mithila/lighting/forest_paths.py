"""Ground light and painted paths for sites that reuse a forest district.

Use the same 192 m projection and mask channels as promise/avenue.gdshader.
Openings erase the footprints of district props removed for a given site.
"""

import numpy as np
from PIL import Image

from atlas import ART, channel, fields, smooth
from trails import SITES
from warfield import SIZE, fade


def pack(traces,site,district,paint,openings=()):
    cx,cz,span = SITES[site]
    axis = span*((np.arange(SIZE,dtype="f")+.5)/SIZE-.5)
    x,z = np.meshgrid(axis+cx,axis+cz)
    with Image.open(ART/f"promise-kosala-{district}.webp") as source:
        a = (cx-span*.5+96.)*source.width/192.
        b = (cz-span*.5+96.)*source.height/192.
        rect = a,b,a+source.width*span/192.,b+source.height*span/192.
        tile = source.convert("RGB").resize((SIZE,SIZE),Image.Resampling.BILINEAR,box=rect)
        old = np.asarray(tile,dtype="f")/255.
    keep = np.ones((SIZE,SIZE),dtype="f")
    for tx,tz,sx,sz in openings:
        d = np.maximum(np.abs(x-tx)-sx,np.abs(z-tz)-sz)
        keep = np.minimum(keep,fade(d,-.436,1.94))
    baked = fields(traces/site,SIZE)
    sun = np.maximum(old[:,:,0]*keep,smooth(baked[:,:,0],.478))
    ambient = np.maximum(old[:,:,1]*keep,smooth(baked[:,:,1],.833)*1.721)
    road = smooth(paint(x,z,old[:,:,2]),.57)
    rgb = (channel(sun,127),channel(ambient,95),channel(road,63))
    if any(np.ptp(layer)<96 for layer in rgb):
        raise ValueError(f"Incomplete visibility or path at {site}")
    return np.stack(rgb,axis=2)
