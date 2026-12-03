"""Cache the offline dialogue model. The released game includes the recorded performances only."""
from pathlib import Path
import hashlib
import urllib.request
import shutil
from concurrent.futures import ThreadPoolExecutor
ROOT=Path(__file__).resolve().parents[1]
CACHE=ROOT/"tools/cache/ramayana-dialogue"
FILES={"kokoro-v1.0.int8.onnx":"ae315a79b623f244700e4afb9246c46a26066782e049ba174bf3ba433970ee9c",
       "voices-v1.0.bin":"bca610b8308e8d99f32e6fe4197e7ec01679264efed0cac9140fe9c29f1fbf7d"}
PREFIX="https://github.com/thewh1teagle/kokoro-onnx/releases/download/model-files-v1.1/"
def fetch(entry):
    filename,expected=entry
    path=CACHE/filename
    if not path.is_file():
        req=urllib.request.Request(PREFIX+filename,headers={"User-Agent":"RamayanaOfflineDialogue"})
        with urllib.request.urlopen(req,timeout=90) as source,path.with_suffix(".partial").open("wb") as dest:shutil.copyfileobj(source,dest)
        path.with_suffix(".partial").replace(path)
    with path.open("rb") as f:
        if hashlib.file_digest(f,"sha256").hexdigest()!=expected:raise ValueError(filename)
    return filename
if __name__=="__main__":
    CACHE.mkdir(parents=True,exist_ok=True)
    with ThreadPoolExecutor(max_workers=2) as ex:print(list(ex.map(fetch,FILES.items())))
