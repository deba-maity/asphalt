"""Project the original fur and skin sources into the UV layout used by Hanuman's rig."""
import json
import numpy as np
from PIL import Image, ImageDraw, ImageOps, ImageFilter
from fit_ramayana_anatomy import character_surface
from compile_performance_assets import ROOT,Source,OUT

DEST=ROOT/"ramayana/actors"
meta=json.loads((ROOT/"source_assets/ramayana-vanara-art.json").read_text())
source=Image.open(ROOT/meta["source"]).convert("RGB")
w,h=source.size
source.resize((1024,1024),Image.Resampling.LANCZOS).save(DEST/"vanara-face.webp",quality=94)
fur=source.crop((int(w*.14),int(h*.10),int(w*.34),int(h*.31))).resize((384,384),Image.Resampling.LANCZOS)
# Mirrored sides form a continuous repeat in both directions.
tile=Image.new("RGB",(768,768))
tile.paste(fur,(0,0));tile.paste(ImageOps.mirror(fur),(384,0))
tile.paste(ImageOps.flip(tile.crop((0,0,768,384))),(0,384))
tile.save(DEST/"vanara-fur.webp",quality=92)
size=1536
skin=Image.open(DEST/"skin.webp").convert("RGB").resize((size,size))
repeated=Image.new("RGB",skin.size)
staple=tile.resize((256,256),Image.Resampling.LANCZOS)
for y in range(0,size,256):
    for x in range(0,size,256):repeated.paste(staple,(x,y))
v,n,uv,j,wt,tris=character_surface(Source(OUT/"rayan.glb"),muscle=.78)
mask=Image.new("L",skin.size,160)
draw=ImageDraw.Draw(mask)
for f in tris:
    ground=v[f].mean(0)
    x,y,z=ground
    hands=np.clip((abs(x)-.71)*14,0,1)
    sole=np.clip((.19-y)*9,0,1)
    front=np.clip((z-.021)*8,0,1)
    belly=np.clip(1-abs(y-1.22)/.32,0,1)*np.clip(1-abs(x)/.19,0,1)*front
    strength=np.clip(.88-.61*max(hands*.8,sole*.95,belly*.85),.2,.9)
    corners=[tuple(map(float,p)) for p in uv[f]*size]
    draw.polygon(corners,fill=int(strength*255))
mask=mask.filter(ImageFilter.GaussianBlur(3))
Image.composite(repeated,skin,mask).save(DEST/"vanara-body.webp",quality=92)
