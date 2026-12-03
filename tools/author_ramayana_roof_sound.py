"""Build the rooftop air, dislodged tile, landing foley and looping smoke density offline."""
from pathlib import Path
from PIL import Image
import numpy as np
from author_ramayana_audio import score,save,scatter,SR,TAU,pluck,ROOT
rng=np.random.default_rng(1450)
length=14
t=np.arange(SR*length)/SR
air=np.convolve(rng.normal(0,.51,len(t)),np.ones(67)/67,mode="same")*(1.+.30*np.sin(t*.77))
burn=np.convolve(rng.normal(0,.31,len(t)),np.ones(13)/13,mode="same")
stereo=np.column_stack([air+burn*.23,air+np.roll(burn,121)*.24])
for _ in range(115):
    at=float(rng.uniform(.12,length-.2));f=float(rng.uniform(145,530));q=np.arange(int(SR*.11))/SR
    snap=(np.sin(TAU*f*q)*.25+rng.normal(0,.43,len(q)))*np.exp(-q*rng.uniform(72,160))
    scatter(stereo,snap,at,rng.uniform(.04,.21),rng.uniform(-.85,.85))
save("roof-air",stereo)
q=np.arange(int(.63*SR))/SR
impact=.53*np.sin(TAU*(62*q+7*(1-np.exp(-q*12))))*np.exp(-q*18)
impact+=np.convolve(rng.normal(0,.5,len(q)),np.ones(5)/5,mode="same")*np.exp(-q*28)
save("tile-land",impact)
tile=pluck(309,.71)*.21+pluck(417,.71)*.12
save("tile-slip",tile)
score("sea-of-tile",98,[(1,7,.8),(3.5,10,.5),(6,12,1.2),(10,7,.9),(13,14,1.3),(17,15,.9),(21,12,1.4),(25.5,7,2.1)],1,True)
noise=np.zeros((256,256),dtype=float)
for i,amplitude in [(4,1.),(8,.58),(16,.31),(32,.16),(64,.08)]:
    base=rng.integers(0,255,(i,i),dtype=np.uint8)
    seamless=np.tile(base,(3,3))
    frame=Image.fromarray(seamless).resize((768,768),Image.Resampling.BICUBIC).crop((256,256,512,512))
    noise+=amplitude*np.asarray(frame,dtype=float)
noise/=2.13
Image.fromarray(noise.clip(0,255).astype(np.uint8)).save(ROOT/"ramayana/sets/smoke.webp",quality=92)
