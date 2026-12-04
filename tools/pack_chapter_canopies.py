"""Make a mip-safe eight-angle foliage atlas, retaining color outside the cutout edges."""
from pathlib import Path
import json
import cv2
import numpy as np
from PIL import Image
ROOT=Path(__file__).resolve().parents[1]
CACHE=ROOT/"tools/cache/chapter-canopy"
OUT=ROOT/"ramayana/sets"

def main():
    framing=json.loads((CACHE/"framing.json").read_text())
    for species in ["banyan","sapling"]:
        sheet=Image.new("RGBA",(2048,1024))
        for view in range(8):
            rgba=np.array(Image.open(CACHE/f"{species}-{view}.png").convert("RGBA"))
            alpha=rgba[:,:,3]
            source=(alpha>32)
            # Pull edge RGB into the transparent margin before the GPU builds mip levels.
            _,labels=cv2.distanceTransformWithLabels((~source).astype(np.uint8),cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL)
            lookup=np.zeros((labels.max()+1,3),np.uint8)
            lookup[labels[source]]=rgba[:,:,:3][source]
            rgba[:,:,:3]=np.where(source[:,:,None],rgba[:,:,:3],lookup[labels])
            # Courtyard-style warm light should read as leaf green here, even as the dapple recedes.
            sheet.paste(Image.fromarray(rgba),(view%4*512,view//4*512))
        sheet.save(OUT/f"{species}-views.webp",quality=88,method=5,exact=True)
    (OUT/"canopy-framing.json").write_text(json.dumps(framing,separators=(",",":"))+"\n",encoding="utf-8")

if __name__=="__main__":main()
