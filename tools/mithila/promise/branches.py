"""Matched detail levels for the banyan and mango canopies.

Reuse the real limb stations on the distant trunk. Sun and skylight colours
are estimated over the full crown, then shared by both sets of leaf sprays.
"""
import numpy as np
from copy import deepcopy


def tree(s,art,scale):
    branch=s.bent_bough
    far=art.Set()
    far.zone=s.zone+'Far'
    sockets=[]

    def duplicate(stations,radii,sides):
        branch(stations,radii,sides)
        far.place(s.at,s.angle)
        # Decrease the radial resolution and use just the original four
        # stations along the limb beyond the transition to the near model.
        far.bent_bough(stations,radii,7 if sides>12 else (5 if sides>7 else 4))
        if radii[0]>.072*scale:
            sockets.extend(s.local(p) for p in stations if p[1]>1.21*scale)

    s.bent_bough=duplicate
    try:
        art.tree(s,0,0,scale)
    finally:
        s.bent_bough=branch
    s.zones[far.zone]=far.zones[far.zone]
    return np.asarray(sockets)


def connect(s,scale,base,sockets):
    branch=sockets[np.argmin(np.linalg.norm(sockets-base,axis=1))]
    length=np.linalg.norm(branch-base)
    if length>.14:
        s.limb('bark',branch,base,.034*scale,.0095*scale,4)


def shade(s,scale):
    data=s.zones[s.zone]['leaves']
    # Every spray has two quads. Folded geometry near the middle receives
    # less of the sky than the tips. Use a broad cone over each sample to
    # avoid baking a hard shadow in a canopy that will move in the wind.
    pts=np.array(data[0])/scale
    mid=pts.reshape(-1,6,3).mean(axis=1)
    field=np.empty(len(pts))
    for k in range(0,len(pts),64):
        d=mid[None,:,:]-pts[k:k+64,None,:]
        z=d[:,:,1]
        radius=.333+.26*np.maximum(z,.0)
        ray=(d[:,:,0]**2+d[:,:,2]**2)/(radius*radius)
        gain=np.exp(-ray)*np.clip((z+.01)/.39,.0,1.)/(1.+.54*z*z)
        field[k:k+64]=np.exp(-.38*gain.sum(axis=1))
    light=np.array(data[3])
    light[:,1]=np.clip(field,.096,.998)
    light[:,2]=.024
    data[3]=light.tolist()
    s.zones[s.zone+'Far']['leaves']=deepcopy(data)
