"""Pack the original commissioned handloom and hair material atlases into mip-ready surfaces."""
import sys
from pathlib import Path
import json
from PIL import Image
OUT=Path(__file__).resolve().parents[1]/"ramayana/actors"
inputs=json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
for source,names in [("cloth",["sari-cotton","forest-uttariya","ascetic-cotton","woven-selvage"]),
                     ("hair",["straight-fibre","knotted-fibre","grey-fibre"])]:
    im=Image.open(inputs[source]).convert("RGB")
    w,h=im.width//2,im.height//2
    for i,name in enumerate(names):
        x,y=i%2*w,i//2*h
        tile=im.crop((x+3,y+3,x+w-3,y+h-3))
        tile.resize((512,512),Image.Resampling.LANCZOS).save(OUT/(name+".webp"),quality=92,method=5)