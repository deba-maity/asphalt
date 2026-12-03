"""Bake the layered wood, ceremonial inlay and wrapped grip at their final UV scale."""
from PIL import Image
import numpy as np
from compile_performance_assets import ROOT
out=ROOT/"ramayana/actors"
rn=np.random.default_rng(470)
y,x=np.mgrid[:768,:256];t=y/768.;u=x/256.;tau=2*np.pi
wood=.76+.13*np.sin(t*14.+11.*np.sin(u*tau)+.7*np.sin(t*33.))+.058*np.sin(79*u*tau+4*np.sin(t*19.))+rn.normal(0,.019,x.shape)
tone=np.stack([wood*145,wood*76,wood*37],axis=2)
for position,width in [(.103,.009),(.132,.005),(.158,.005),(.697,.006),(.744,.012),(.775,.007),(.849,.008),(.901,.010),(.941,.023)]:
    stripe=np.abs(t-position)<width
    color=.82+.18*np.cos((t-position)/width*1.7)
    tone[stripe]=np.stack([color*184,color*132,color*66],axis=2)[stripe]
leaf=np.abs(t-(.829+.031*np.sin(4*u*tau)))<.0038
tone[leaf]=[170,120,55]
Image.fromarray(tone.clip(0,255).astype(np.uint8)).save(out/"bow-laminate.webp",quality=94)
y,x=np.mgrid[:384,:256];phase=(y/384.*13+x/256.)%1
grain=.61+.36*np.sin(np.pi*phase)**.63+rn.normal(0,.027,x.shape)
tone=grain[:,:,None]*np.array([178,142,99])
tone[phase<.035]*=.64
Image.fromarray(tone.clip(0,255).astype(np.uint8)).save(out/"bow-grip.webp",quality=92)
