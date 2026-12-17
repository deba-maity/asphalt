"""Eroded river stones from the authored low resolution contour cages."""
import numpy as np
from math import sin


def unit(a):
    return a/np.maximum(1.e-8,np.linalg.norm(a,axis=-1,keepdims=True))


def round_bank(s):
    # Keep the original placement and scale. Close the openings in the
    # top and soften the shoulders where the current rubs against them.
    zone=s.zones[s.zone]
    points=zone.pop('mossrock')[0]
    cages=np.array(points).reshape(-1,3,8,6,3)
    for j,cage in enumerate(cages):
        rings=np.concatenate([cage[:,:,1],cage[2:,:,2]])
        low=rings[0].mean(0)
        high=rings[3].mean(0)
        scale=max(.16,high[1]-low[1])
        rings[3,:,1]=high[1]+(rings[3,:,1]-high[1])*.27
        y=low[1]
        rings[0,:,1]=y-.22*scale
        rings[0,:,:]=low+.919*(rings[0]-low)
        rings[2,:,:]=.91*rings[2]+.09*(high+[0,.17*scale,0])
        # Adjacent columns of the same coarse cage give a continuous
        # silhouette. A small ripple prevents a lathed, circular outline.
        if s.zone=='Rock':
            a,b,c,d=[np.roll(rings,k,axis=1) for k in [1,0,-1,-2]]
            mid=.5625*(b+c)-.0625*(a+d)
            mid[:,::2,:]+=.038*(mid[:,::2,:]-low)
            rings=np.stack([rings,mid],2).reshape(4,-1,3)
        lower=.25*rings[0]+.75*rings[1]
        lower+=.032*(lower-low)
        lo=.536*(rings[1]+rings[2])-.036*(rings[0]+rings[3])
        hi=.57*rings[2]+.43*rings[3]+[0,.024*scale,0]
        levels=[rings[0],lower,rings[1],lo,rings[2],hi,rings[3]]
        if s.zone=='Shoal': levels=[levels[k] for k in (0,2,3,4,6)]
        p=np.array(levels)
        across=np.roll(p,-1,axis=1)-np.roll(p,1,axis=1)
        start=np.vstack((p[:1],p[:-1]))
        end=np.vstack((p[1:],np.broadcast_to(high,p[:1].shape)))
        normal=unit(np.cross(end-start,across))
        n=len(p[0])
        for k in range(len(p)-1):
            for i in range(n):
                a=(i+1)%n
                row=[(k,a),(k,i),(k+1,i),(k+1,a)]
                q=[p[r] for r in row]
                axis=unit(np.cross(q[1]-q[0],q[2]-q[0]))
                normals=[unit(.12*axis+.88*normal[r]) for r in row]
                s.face('mossrock',q,shade=.83+.068*sin(i*.29+j*.739),normals=normals)
        for i in range(n):
            a=(i+1)%n
            s.face('mossrock',[p[-1,a],p[-1,i],high],
                   normals=[normal[-1,a],normal[-1,i],np.array([.0,1.,.0])])


def weir(s):
    # Each unit lowers independently. Turn the tile pattern across the
    # bridge so the seams agree with the moving joints under Rama's feet.
    s.box("deepstone",(0,-.285,0),(4.09,.41,.992),(3.1,1.))
    for i in range(5):
        s.box("causeway",((i-2)*.741,-.058,0),(.733,.107,.984),(.91,1.))
    for side in (-1,1):
        x=side*1.926
        s.box("stain",(x,-.094,0),(.141,.173,.99))
        s.box("ochre",(x,.001,0),(.048,.028,.971))
        x=side*2.081
        s.box("deepstone",(x,-.154,0),(.215,.419,.99))
        s.box("causeway",(x,.065,0),(.245,.07,.985))
        s.box("carving",(x+side*.112,-.046,0),(.018,.121,.84))
        for z in (-.378,.378):
            s.box("patina",(x,.102,z),(.22,.014,.067))
        s.box("ochre",(side*.599,-.002,0),(.026,.009,.986))
    # A recessed rosette marks the centre, inside the walking surface.
    s.lathe("inset",0,0,[(-.011,.232),(.001,.219),(.001,.01)],14,7)
    s.lathe("ochre",0,0,[(.002,.173),(.003,.15)],14,7)


def paints(art):
    art.SURFACES.update({
        "causeway": ("paving.webp","d1d1c7"),
        "deepstone": ("river-stone.webp","746258"),
        "inset": ("river-stone.webp","8d9a8a"),
    })
