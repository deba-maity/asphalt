"""Pack the woodland cast's authored pigment and material dyes into one texture per performer."""
from pathlib import Path
import numpy as np
from PIL import Image
from compile_performance_assets import Source, ROOT

def to_linear(c): return np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
def to_srgb(c): return np.where(c<=.0031308,12.92*c,1.055*np.maximum(c,0.)**(1./2.4)-.055)

def bake(id):
    folder=ROOT/"ramayana/actors"
    gl=Source(folder/(id+".glb")).doc
    mats=gl["materials"]
    rows=2 if len(mats)<=8 else 4
    size=512
    border=12
    atlas=Image.new("RGB",(4*size,rows*size))
    for i,m in enumerate(mats):
        pbr=m["pbrMetallicRoughness"]
        tint=pbr.get("baseColorFactor",[1.,1.,1.,1.])[:3]
        if "baseColorTexture" in pbr:
            tex=gl["textures"][pbr["baseColorTexture"]["index"]]
            im=Image.open(folder/gl["images"][tex["source"]]["uri"]).convert("RGB")
            texel=np.asarray(im.resize((size-2*border,)*2,Image.Resampling.LANCZOS),dtype=np.float32)/255.
        else: texel=np.ones((size-2*border,size-2*border,3),np.float32)
        rgb=to_srgb(np.clip(to_linear(texel)*tint,0.,1.))
        padded=np.pad(rgb,((border,border),(border,border),(0,0)),mode="wrap")
        atlas.paste(Image.fromarray(np.uint8(np.round(padded*255.))),(i%4*size,i//4*size))
    atlas.save(folder/(id+"-field.webp"),quality=94,method=6)
    print(id,atlas.size,flush=True)

if __name__=="__main__":
    for actor in ("rama","maricha"):bake(actor)
