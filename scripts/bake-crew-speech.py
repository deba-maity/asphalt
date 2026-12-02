"""Bake the six original cast portraits and time their mouth poses to the shipped dialogue."""
from pathlib import Path
import json
import subprocess
import sys

import cv2
import numpy as np
from PIL import Image

root=Path(__file__).resolve().parents[1]/"src/cinematic"
ffmpeg=sys.argv[1] if len(sys.argv)>1 else "ffmpeg"
# Artist landmarks in a 160-pixel-wide reference. Coordinates follow each face's tilt.
faces={
    "mira": ((92,46),(109,50),(97,66)),
    "vega": ((84,34),(101,40),(88,52)),
    "hana": ((63,28),(76,22),(72,37)),
    "sable":((66,29),(83,23),(80,40)),
    "jules":((62,45),(79,40),(76,60)),
    "noor": ((73,30),(84,25),(83,40)),
}
cv2.setNumThreads(1)
def expression_sheet(name,landmarks):
    with Image.open(root/f"walk-{name}.webp") as source:
        img=source.convert("RGBA")
        # Only replace the upper half in game. The warp reaches zero before the seam.
        img=img.crop((0,0,img.width,img.height//2))
    width=240
    img=img.resize((width,round(img.height*width/img.width)),Image.Resampling.LANCZOS)
    src=np.asarray(img.convert("RGBa"),dtype=np.float32)
    height=img.height
    yy,xx=np.mgrid[:height,:width].astype(np.float32)
    ref=width/160
    x,y=xx/ref,yy/ref
    sheet=Image.new("RGBA",(width*5,height))
    left,right,mouth=landmarks
    slope=(right[1]-left[1])/(right[0]-left[0])
    for frame,(opening,roundness,blink) in enumerate([(0,0,0),(.50,.18,0),(1,.38,0),(.67,-.55,0),(0,0,1)]):
        dx,dy=np.zeros_like(x),np.zeros_like(y)
        mx,my=mouth
        u=x-mx
        v=y-my-slope*u
        lips=np.exp(-((u/6.2)**4+(v/6.5)**2))
        # Part the lips and carry the chin down a little. The dark inner lip
        # occupies the opening while each performer's own lips and teeth stay visible.
        dy-=opening*lips*(.52+1.16*np.tanh(v/.65))
        dx+=roundness*u*.17*lips
        dy-=opening*.74*np.exp(-((u/9.0)**2+((v-6.3)/6)**2))
        for ex,ey in (left,right):
            eye_x=x-ex
            eye_y=y-ey-slope*eye_x
            lid=np.exp(-((eye_x/3.7)**4+(eye_y/2.5)**2))
            dy-=blink*1.85*lid
        remap=cv2.remap(src,(xx+dx*ref).astype("float32"),(yy+dy*ref).astype("float32"),cv2.INTER_LINEAR,borderMode=cv2.BORDER_REPLICATE)
        opening_shadow=opening*.40*np.exp(-((u/5.4)**4+((v-.46)/.82)**2))
        remap[:,:,:3]*=1-opening_shadow[:,:,None]
        cell=Image.fromarray(np.uint8(np.clip(remap,0,255)),"RGBa").convert("RGBA")
        sheet.paste(cell,(frame*width,0))
    sheet.save(root/f"speech-{name}.webp",quality=88,method=5)

def phrasing(stem):
    audio=subprocess.check_output([ffmpeg,"-v","error","-i",str(root/"voices"/(stem+".mp3")),"-ac","1","-ar","8000","-f","f32le","pipe:1"])
    pcm=np.frombuffer(audio,dtype="<f4")
    frames=[]
    for start in np.arange(0,len(pcm),8000/14):
        buf=pcm[int(start):int(start+8000/14)]
        frames.append(float(np.sqrt(np.mean(buf*buf))))
    db=np.asarray(frames)/(np.percentile(frames,90)+.0001)
    return "".join("0" if value<.11 else "1" if value<.49 else "2" if value>.91 else "3" for value in db)

lines={"driver-question":phrasing("driver-question")}
for person,landmarks in faces.items():
    expression_sheet(person,landmarks)
    for cue in ("intro","brief"):
        stem=person+"-"+cue
        lines[stem]=phrasing(stem)
(root/"crew-phrasing.json").write_text(json.dumps(lines,indent=2)+"\n",encoding="utf8")
