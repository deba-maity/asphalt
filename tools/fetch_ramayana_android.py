"""Extract the two official Android CLI packages Godot needs for an offline ARM64 APK."""
from pathlib import Path
from zipfile import ZipFile
import hashlib
import shutil
import urllib.request
from concurrent.futures import ThreadPoolExecutor

ROOT=Path(__file__).resolve().parents[1]
CACHE=ROOT/"tools/cache/ramayana-android"
URL="https://dl.google.com/android/repository/"
ITEMS=[("platform-tools_r37.0.3-win.zip","platform-tools","7fea85bc18d0480bc81d3603952d666f49496e5a"),
       ("build-tools_r35_windows.zip","build-tools/35.0.0","af059bb67cf7786f45ee0db85e2d24985df1b4b6")]

def fetch(item):
    file,folder,expected=item
    archive=CACHE/file
    if not archive.exists():
        with urllib.request.urlopen(URL+file,timeout=60) as source,archive.with_suffix(".partial").open("wb") as target:
            shutil.copyfileobj(source,target)
        archive.with_suffix(".partial").replace(archive)
    with archive.open("rb") as stream:
        if hashlib.file_digest(stream,"sha1").hexdigest()!=expected:raise ValueError("SDK package digest changed: "+file)
    target=(CACHE/"sdk"/folder).resolve()
    with ZipFile(archive) as pack:
        for entry in pack.infolist():
            if entry.is_dir():continue
            suffix=Path(*Path(entry.filename).parts[1:])
            path=(target/suffix).resolve()
            if not path.is_relative_to(target):raise ValueError(entry.filename)
            path.parent.mkdir(parents=True,exist_ok=True)
            with pack.open(entry) as inp,path.open("wb") as out:shutil.copyfileobj(inp,out)
    return folder

if __name__=="__main__":
    CACHE.mkdir(parents=True,exist_ok=True)
    with ThreadPoolExecutor(max_workers=2) as pool:print(list(pool.map(fetch,ITEMS)))
