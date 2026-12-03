"""Leave two damp toe impressions with enough transparency for the real riverbed to show through."""
from pathlib import Path
import numpy as np
from PIL import Image
from compile_performance_assets import ROOT

size=256
y,x=np.mgrid[-1:1:complex(size),-1:1:complex(size)]
rng=np.random.default_rng(52)
grain=rng.normal(0,.018,(size,size))
toe_fields=[]
for side in [-1,1]:
    v=(y+.04)/.78
    cross=.185+.045*(v+.5)+.055*np.sin(np.clip((v+1)*.5,0.,1.)*np.pi)
    centre=.070+cross+.060*v
    toe_fields.append(np.hypot((x*side-centre)/cross,v)-1.)
distance=np.minimum(*toe_fields)+grain
edge=np.exp(-((distance-.025)/.095)**2)
inside=np.clip(-distance*6.,0,1)
slope=np.gradient(distance,axis=0)*43+np.gradient(distance,axis=1)*18
near_edge=np.exp(-((distance+.095)/.16)**2)
# The rim catches light on the near slope of a hollow. Separate lobes fade into bare pebbles.
light=np.clip(.34+.16*np.tanh(slope)*near_edge+.14*edge+grain,0,1)
tones=np.stack((.29+.35*light,.22+.29*light,.15+.25*light),axis=2)
alpha=np.clip(inside*(.69+.12*near_edge)+edge*.23,0,.87)
rgba=np.uint8(np.clip(np.dstack((tones,alpha))*255,0,255))
Image.fromarray(rgba).save(ROOT/"ramayana/sets/chital-print.webp",quality=92,alpha_quality=100,method=4)
