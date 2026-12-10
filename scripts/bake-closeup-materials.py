"""Compile the original MIT Rocketbox head maps for close dialogue shots.
Usage: python scripts/bake-closeup-materials.py PATH_TO_ROCKETBOX_SOURCE_AVATARS
"""
from pathlib import Path
import sys
import numpy as np
from PIL import Image, ImageOps

source=Path(sys.argv[1])
output=Path(__file__).resolve().parents[1]/"src/cinematic/faces"
output.mkdir(exist_ok=True)
skins=("f003","f004","f007","f009","f017","f018","m013","m014","m173")
for skin in skins:
    def load(channel):
        return Image.open(next(source.rglob(f"{skin}_head_{channel}.tga"))).convert("RGB")
    colour=load("color")
    colour.thumbnail((1024,1024),Image.Resampling.LANCZOS)
    colour.save(output/(skin+"-colour.webp"),quality=87,method=6)
    normal=load("normal").resize((512,512),Image.Resampling.LANCZOS)
    shine=np.asarray(ImageOps.grayscale(load("specular")).resize(normal.size,Image.Resampling.LANCZOS),dtype=float)/255
    # Pack the measured shine in the normal map's alpha as dielectric roughness.
    # The eyes and lips retain highlights while the cheeks remain diffuse.
    roughness=np.rint((.85-.53*np.sqrt(shine))*255).astype("uint8")
    normal.putalpha(Image.fromarray(roughness))
    normal.save(output/(skin+"-surface.webp"),quality=90,method=6,exact=True)
