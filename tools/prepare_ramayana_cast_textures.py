"""Encode commissioned UV paintings, palace facade panels and the loopable oil-fire sheet."""
from pathlib import Path
import argparse
import json
import numpy as np
from PIL import Image
ROOT=Path(__file__).resolve().parents[1]

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("source_map",type=Path,help="JSON mapping original PNG paths by art name")
    parser.add_argument("--palace",action="store_true",help="Pack the Ayodhya character portraits")
    args=parser.parse_args()
    inputs=json.loads(args.source_map.read_text(encoding="utf-8"))
    actors=ROOT/"ramayana/actors"
    sets=ROOT/"ramayana/sets"
    cast=["kaikeyi","bharata","dasharatha"] if args.palace else ["sita","lakshmana","vishvamitra"]
    for name in cast:
        image=Image.open(inputs[name]).convert("RGB").resize((1024,1024),Image.Resampling.LANCZOS)
        if args.palace:
            original=Image.open(ROOT/"tools/cache/ramayana-cast"/name/"layout.png").convert("RGB")
            for box in [(0,847,367,1024),(0,720,180,847)]:
                image.paste(original.crop(box),box[:2])
        image.save(actors/(name+"-face.webp"),quality=93,method=4 if args.palace else 6)
        source=next((ROOT/"tools/cache/ramayana-cast"/name).glob("*_normal.tga"))
        Image.open(source).convert("RGB").resize((512,512),Image.Resampling.LANCZOS).save(actors/(name+"-normal.webp"),quality=92 if args.palace else 93)
    if args.palace:return
    facade=Image.open(inputs["facade"]).convert("RGB")
    w,h=facade.width//2,facade.height//2
    for i,name in enumerate(["lattice-window","cedar-shutter","dyer-cloth","island-plaster"]):
        x,y=i%2*w,i//2*h
        facade.crop((x+2,y+2,x+w-2,y+h-2)).resize((512,512),Image.Resampling.LANCZOS).save(sets/(name+".webp"),quality=90)
    original=Image.open(inputs["fire"]).convert("RGB").resize((1024,1024),Image.Resampling.LANCZOS)
    # Turn the photographed-on-black flame into a straight-alpha texture for compositing on dusk skies.
    rgb=np.asarray(original,dtype=np.float32)/255
    alpha=np.clip(rgb.max(axis=2)*1.35,0,1)
    straight=np.minimum(1,rgb/np.maximum(.02,alpha[:,:,None]))
    pixels=np.rint(np.dstack((straight,alpha))*255).astype(np.uint8)
    Image.fromarray(pixels).save(sets/"oil-fire.webp",quality=94,alpha_quality=100,method=6)
if __name__=="__main__":main()