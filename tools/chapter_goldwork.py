"""Paint and emboss repeats for Janaka's coronet and the king of Lanka's mukuta."""
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from compile_performance_assets import ROOT

OUT=ROOT/"ramayana/actors"
W,H=1152,320
def make():
    mask=Image.new("L",(W,H))
    ink=ImageDraw.Draw(mask)
    def line(pts,size=4,gray=218):
        ink.line([(int(x),int(y)) for x,y in pts],fill=gray,width=size,joint="curve")
    for y in [9,18,36,111,121,176,185,278,298,311]:
        line([(0,y),(W,y)],3 if y in [18,121,278,298] else 2,205)
    for j in range(-1,19):
        x=j*64
        # Pierced lotus petals and rosettes centred on the brow band.
        for side in [-1,1]:
            line([(x,111),(x+side*7,93),(x+side*19,77),(x+side*20,57),(x+side*13,41),(x+side*8,65),(x,89)],3,224)
            line([(x,112),(x+side*16,103),(x+side*28,85),(x+side*31,69),(x+side*22,77)],3,183)
        for k in range(8):
            a=k*math.tau/8
            xx=x+14*math.cos(a);yy=149+14*math.sin(a)
            ink.ellipse((xx-4,yy-6,xx+4,yy+6),fill=205)
        ink.ellipse((x-6,143,x+6,155),fill=242)
        for i in range(4):
            xc=x+16*i
            ink.ellipse((xc-2,24,xc+2,30),fill=235)
        for side in [-1,1]:
            line([(x,270),(x+side*25,241),(x+side*25,213),(x+side*17,204),(x+side*9,210),(x+side*11,222),(x+side*18,224)],4,201)
            line([(x,263),(x+side*12,243),(x+side*9,229),(x,210)],3,229)
    relief=np.asarray(mask.filter(ImageFilter.GaussianBlur(1.65)),float)/255.
    dy,dx=np.gradient(relief)
    light=np.clip(.44+1.66*(-dx-dy),.05,.97)
    rng=np.random.default_rng(22)
    brushed=np.asarray(Image.fromarray(rng.integers(56,194,(80,288),dtype=np.uint8)).resize((W,H),Image.Resampling.BICUBIC),float)/255.-.5
    # Copper under the yellow metal gives chased depressions a legible warm shadow.
    brown=np.array([103.,54.,31.]);yellow=np.array([235.,176.,80.])
    t=np.clip(.07+.48*relief+.35*light+.24*brushed,0,1)
    rgb=brown+(yellow-brown)*t[:,:,None]+np.maximum(0.,light-.54)[:,:,None]*np.array([64.,54.,37.])
    rgb+=rng.normal(0,1.25,(H,W,1))
    Image.fromarray(np.clip(rgb,0,255).astype("uint8")).save(OUT/"chapter-goldwork.webp",quality=94,method=6)
    normal=np.dstack((-dx*4.9,dy*4.9,np.ones_like(relief)))
    normal/=np.linalg.norm(normal,axis=2)[:,:,None]
    Image.fromarray(np.uint8(np.clip(128+127*normal,0,255))).save(OUT/"chapter-goldwork-normal.webp",quality=96,method=6)

if __name__=="__main__":make()
