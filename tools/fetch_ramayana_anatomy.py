"""Fetch the CC0 MakeHuman surface, shape targets and rig landmarks for the actors."""
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import hashlib
import json
import shutil
from urllib.request import Request, urlopen
from zipfile import ZipFile
from compile_performance_assets import ROOT

CACHE=ROOT/"tools/cache/ramayana-human"
MH="https://raw.githubusercontent.com/makehumancommunity/makehuman/a8bc2d54ff0ac92e78ff71431b1023eda42bf482/"
MPFB="https://raw.githubusercontent.com/makehumancommunity/mpfb2/d9648f3257a0b9712281d466245f30d656250154/"
PACK="https://files.makehumancommunity.org/asset_packs/makehuman_system_assets/makehuman_system_assets_cc0.zip"

def fetch(entry):
    local,url=entry
    dest=CACHE/local
    if not dest.exists():
        temporary=dest.with_suffix(dest.suffix+".download")
        request=Request(url,headers={"User-Agent":"BowAndBough-AssetBuild/1"})
        with urlopen(request,timeout=60) as stream,temporary.open("wb") as out:
            shutil.copyfileobj(stream,out)
        temporary.replace(dest)
    with dest.open("rb") as f:
        digest=hashlib.file_digest(f,"sha256").hexdigest()
    return {"local":local,"url":url,"sha256":digest}

def main():
    CACHE.mkdir(exist_ok=True,parents=True)
    files=[("base.obj",MH+"makehuman/data/3dobjs/base.obj"),("LICENSE.md",MH+"LICENSE.md"),
           ("weights.json",MPFB+"src/mpfb/data/rigs/standard/weights.game_engine.json"),
           ("rig.json",MPFB+"src/mpfb/data/rigs/standard/rig.game_engine.json"),("system.zip",PACK)]
    for sex in ["male","female"]:
        names=[f"{source}-{sex}-young" for source in ["asian","african","caucasian"]]
        names += [f"universal-{sex}-young-{muscle}-averageweight" for muscle in ["averagemuscle","maxmuscle"]]
        files += [(name+".target",MH+"makehuman/data/targets/macrodetails/"+name+".target") for name in names]
    with ThreadPoolExecutor(max_workers=3) as pool: records=list(pool.map(fetch,files))
    keep=("skins/young_asian_male/","skins/young_asian_female/","eyes/high-poly/","eyes/materials/brown","packs/makehuman_system")
    with ZipFile(CACHE/"system.zip") as pack:
        for item in pack.namelist():
            if item.startswith(keep) and not item.endswith("/"):
                dest=CACHE/"system"/item
                dest.parent.mkdir(parents=True,exist_ok=True)
                with pack.open(item) as stream,dest.open("wb") as out: shutil.copyfileobj(stream,out)
    (ROOT/"source_assets/ramayana-anatomy-sources.json").write_text(json.dumps({"license":"CC0 1.0 (MakeHuman assets)","files":records},indent=2),encoding="utf-8")
    print(len(records),"verified inputs")

if __name__=="__main__": main()
