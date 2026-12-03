"""Cache verified CC0 scans offline and record provenance for the playable grove."""
import concurrent.futures
import hashlib
import json
from pathlib import Path
import urllib.request
from fetch_court_assets import ROOT, HEADERS, metadata

CACHE=ROOT/"tools/cache/ramayana-flora"
MODEL_IDS=("island_tree_01","tree_small_02","fern_02","shrub_02","root_cluster_01","dead_tree_trunk")
SURFACE_IDS=("forest_floor","brown_mud_leaves_01","bark_brown_02")
PIN=ROOT/"source_assets/ramayana-grove-sources.json"

def download(asset,key,record):
    folder=(CACHE/asset).resolve()
    local=(folder/key).resolve()
    if not local.is_relative_to(folder): raise ValueError(key)
    local.parent.mkdir(parents=True,exist_ok=True)
    if not local.is_file() or hashlib.md5(local.read_bytes()).hexdigest()!=record["md5"]:
        with urllib.request.urlopen(urllib.request.Request(record["url"],headers=HEADERS),timeout=120) as r: data=r.read()
        if hashlib.md5(data).hexdigest()!=record["md5"]: raise ValueError("Download integrity "+key)
        local.write_bytes(data)
    return {"asset":asset,"file":key,"url":record["url"],"sha256":hashlib.sha256(local.read_bytes()).hexdigest()}

def main():
    entries=[]
    for id in MODEL_IDS:
        m=metadata(id)["gltf"]["1k"]["gltf"]
        entries.append((id,id+".gltf",m))
        entries.extend((id,k,v) for k,v in m["include"].items())
    for id in ("fern_02","shrub_02"):
        entries.append((id,"opacity.png",metadata(id)["Alpha"]["1k"]["png"]))
    for id in SURFACE_IDS:
        m=metadata(id)
        entries.extend((id,k+".jpg",m[k]["1k"]["jpg"]) for k in ("Diffuse","nor_gl","arm") if k in m and "jpg" in m[k].get("1k",{}))
    with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
        rows=list(pool.map(lambda entry:download(*entry),entries))
    if PIN.exists():
        previous=json.loads(PIN.read_text(encoding="utf-8"))
        by_key={(r["asset"],r["file"]):r["sha256"] for r in previous["files"]}
        if any(by_key.get((r["asset"],r["file"]),r["sha256"])!=r["sha256"] for r in rows):
            raise ValueError("Source pin changed; review the downloaded revision.")
    PIN.write_text(json.dumps({"publisher":"Poly Haven","license":"CC0 1.0","license_url":"https://polyhaven.com/license","files":rows},indent=2)+"\n",encoding="utf-8")
    print(len(rows),"verified source files")
if __name__=="__main__":
    main()
