"""Bake material selections into the opaque architecture.

Each rigid foreground building uses one draw per visible set of instances.
Keep the original UVs for every textile and stone tile. The small flat
surfaces share one slot and retain the per-vertex light from the authoring
pass. Leaves, water, stitched fabric moving in the wind and glass stay separate.
"""
import numpy as np
from collections import defaultdict

PIGMENTS=[None,"sandstone.webp","palace-relief.webp","lotus-frieze.webp",
          "mango-bark.webp","saffron-silk.webp","jade-brocade.webp",
          "pomegranate.webp","paving.webp","river-stone.webp","lotus-screen.webp"]

def batch(scene,materials):
    materials['facade']=(None,'ffffff')
    for kind, group in scene.zones.items():
        if kind in ('Step','DistantHillPainting','Bed','Grass','Spring','Pad','Fig','Mango','Rock','Shoal','Ring'):
            continue
        chosen=[]
        for key in group:
            tex,hexcode=materials[key]
            if tex not in PIGMENTS or key in ['water','horizon','leaves','herbs','banner','paintedsilk','rushes']:continue
            chosen.append(key)
        if len(chosen)<2:continue
        slot=[[],[],[],[]]
        for key in chosen:
            tex,hexcode=materials[key]
            p,n,uv,col=group.pop(key)
            colors=np.asarray(col,dtype=np.float32)
            rgb=np.asarray([int(hexcode[i:i+2],16) for i in [0,2,4]])/255.
            # Quantize once at export. The selector is flat across each triangle.
            colors[:,:3]*=rgb
            colors[:,3]=(PIGMENTS.index(tex)*20+4+int(key in ('gold','edgegold','ochre','brass','darkgold','patina'))*10)/255.
            for dst,src in zip(slot,(p,n,uv,colors.tolist())):dst.extend(src)
        group['facade']=slot

def street_silhouette(s,fabric,high):
    # At a distance the architrave, coloured awnings, openings and roof keep
    # the original proportions. Assemble the fine lattice only in the near copy.
    s.box("stone",(0,1.85,0),(6.8,3.7,6.8),(3,2))
    s.box("relief",(0,.61,0),(6.94,.7,6.94),(4,1))
    s.box("terracotta",(0,3.64,0),(7.64,.23,7.64))
    s.box("ivory",(0,3.45,0),(7.39,.15,7.39))
    s.box("carving",(0,3.98,0),(6.92,.41,6.92),(5,1))
    if high:
        s.box("stone",(0,5.21,0),(5.1,2.70,5.1),(3,2))
        s.box("carving",(0,6.55,0),(5.85,.46,5.85),(4,1))
        s.box("terracotta",(0,6.83,0),(6.18,.15,6.18))
        s.lathe("stone",0,0,[(6.91,2.29),(7.14,2.6),(8.2,1.6),(8.63,.24)],12,4)
        s.lathe("gold",0,0,[(8.6,.18),(8.84,.27),(9.51,.001)],6)
    for side in range(4):
        s.place(angle=side*np.pi*.5)
        for xx in [-2.16,2.16]:
            s.box("jali",(xx,1.98,3.46),(1.07,1.55,.128))
            s.box("carving",(xx,1.16,3.50),(1.27,.13,.21))
        s.box("bluewood",(0,1.29,3.45),(1.86,2.58,.2))
        s.box(fabric,(0,3.01,3.76),(3.05,.18,1.05))
        if high:
            for xx in [-1.62,0,1.62]:
                s.box("jali",(xx,5.2,2.61),(.93,1.41,.1))
        else:
            for xx in [-3.24,0,3.24]:
                s.lathe("ivory",xx,3.27,[(3.97,.16),(4.42,.18),(4.68,.005)],5)
    s.place()
