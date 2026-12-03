"""Build small depth atlases offline for the camera and focus changes in the illustrated shots."""
from pathlib import Path
import json
import hashlib
import urllib.request
import shutil
import numpy as np
import onnxruntime as ort
from PIL import Image
ROOT=Path(__file__).resolve().parents[1]
CACHE=ROOT/"tools/cache/ramayana-depth"
ART=ROOT/"ramayana/art"
REV="4472b7362082ad9968fee890ca0f1e5aca36b93d"
URL=f"https://huggingface.co/onnx-community/depth-anything-v2-small/resolve/{REV}/onnx/model_quantized.onnx"
def model():
    CACHE.mkdir(parents=True,exist_ok=True);path=CACHE/"relative-depth.onnx"
    if not path.exists():
        with urllib.request.urlopen(URL,timeout=70) as stream,path.with_suffix(".partial").open("wb") as out:shutil.copyfileobj(stream,out)
        path.with_suffix(".partial").replace(path)
    with path.open("rb") as f:digest=hashlib.file_digest(f,"sha256").hexdigest()
    (ROOT/"source_assets/ramayana-film-depth.json").write_text(json.dumps({"tool":"Depth Anything V2 Small (Apache-2.0)","source":"https://huggingface.co/depth-anything/Depth-Anything-V2-Small","url":URL,"sha256":digest},indent=2))
    options=ort.SessionOptions();options.intra_op_num_threads=1;options.inter_op_num_threads=1
    options.add_session_config_entry("session.intra_op.allow_spinning","0")
    return ort.InferenceSession(str(path),sess_options=options,providers=["CPUExecutionProvider"])
def main():
    net=model()
    for stem in ["mithila","exile","panchavati","witness"]:
        color=Image.open(ART/(stem+".webp")).convert("RGB")
        atlas=Image.new("L",(768,512));w,h=color.size
        for i in range(4):
            x,y=i%2,i//2
            region=color.crop((x*w//2+2,y*h//2+2,(x+1)*w//2-2,(y+1)*h//2-2))
            # Preserve the panel's field of view, using multiples of the ViT patch.
            width=518;height=round((region.height/region.width*width)/14)*14
            scaled=np.array(region.resize((width,height),Image.Resampling.BICUBIC),dtype=np.float32)/255.
            scaled=(scaled-np.array([.485,.456,.406],np.float32))/np.array([.229,.224,.225],np.float32)
            z=net.run(None,{net.get_inputs()[0].name:scaled.transpose(2,0,1)[None].copy()})[0].squeeze()
            lo,hi=np.percentile(z,[1.5,98.5])
            depth=Image.fromarray(np.uint8(np.clip((z-lo)/(hi-lo+.00001),0,1)*255))
            atlas.paste(depth.resize((384,256),Image.Resampling.LANCZOS),(x*384,y*256))
        atlas.save(ART/(stem+"-depth.webp"),lossless=True,method=5)
        print(stem,"depth baked",flush=True)
if __name__=="__main__":main()
