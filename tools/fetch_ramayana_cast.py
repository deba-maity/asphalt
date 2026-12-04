"""Pin only the facial meshes and two maps per principal in the original motion scenes."""
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import hashlib,json,urllib.request
from PIL import Image
from compile_performance_assets import ROOT

REV="0943055db6ec570bcef9f2c8b41c9e5467c808f9"
CACHE=ROOT/"tools/cache/ramayana-cast"
CAST={"sita":"Female_Adult_05","lakshmana":"Male_Adult_08","vishvamitra":"Male_Adult_13",
      "bharata":"Male_Adult_15","kaikeyi":"Female_Adult_09","dasharatha":"Male_Adult_05",
      "janaka":"Male_Adult_14","ravana":"Male_Adult_09"}
BASE="https://raw.githubusercontent.com/microsoft/Microsoft-Rocketbox/"+REV+"/"
def fetch(row):
    who,file,oid=row
    folder=CACHE/who;folder.mkdir(exist_ok=True,parents=True)
    dest=folder/Path(file).name
    if not dest.exists():
        request=urllib.request.Request(BASE+file,headers={"User-Agent":"BowAndBoughCast"})
        with urllib.request.urlopen(request,timeout=60) as stream:blob=stream.read()
        if hashlib.sha1(b"blob "+str(len(blob)).encode()+b"\0"+blob).hexdigest()!=oid:raise ValueError(file)
        dest.write_bytes(blob)
    digest=hashlib.sha256(dest.read_bytes()).hexdigest()
    if dest.name.endswith("head_color.tga"):
        img=Image.open(dest).convert("RGB");img.thumbnail((1024,1024));img.save(folder/"layout.png")
    return {"actor":who,"source":BASE+file,"git_blob":oid,"sha256":digest}
def main():
    tree=json.load(urllib.request.urlopen(urllib.request.Request("https://api.github.com/repos/microsoft/Microsoft-Rocketbox/git/trees/"+REV+"?recursive=1",headers={"User-Agent":"BowAndBoughCast"})))["tree"]
    jobs=[]
    for who,source in CAST.items():
        prefix="Assets/Avatars/Adults/"+source+"/"
        jobs += [(who,e["path"],e["sha"]) for e in tree if e["path"].startswith(prefix) and e["path"].endswith(("_facial.fbx","head_color.tga","head_normal.tga"))]
    with ThreadPoolExecutor(max_workers=3) as pool:records=list(pool.map(fetch,jobs))
    (ROOT/"source_assets/ramayana-cast-sources.json").write_text(json.dumps({"publisher":"Microsoft Rocketbox Avatar Library","license":"MIT","commit":REV,"files":records},indent=2))
    print(len(records),"pinned cast inputs")
if __name__=="__main__":main()
