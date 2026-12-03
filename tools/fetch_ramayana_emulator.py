"""Prepare an isolated, windowless Android SDK emulator for APK lifecycle tests."""
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import hashlib
import shutil
import urllib.request
from zipfile import ZipFile
from fetch_ramayana_android import CACHE

PACKAGES=(
    ("https://dl.google.com/android/repository/emulator-windows_x64-16970787.zip",
     "7599293267e61ce67423f87848ff8219da09258b","emulator","emulator.exe"),
    ("https://dl.google.com/android/repository/sys-img/google_apis/x86_64-34_r14.zip",
     "e0f6c9a0691aa27bd597d0deb1bcfdc943ac8ca7","system-images/android-34/google_apis/x86_64","system.img"),
)

def fetch(package):
    url,digest,folder,probe=package
    dest=(CACHE/"sdk"/folder).resolve()
    if (dest/probe).is_file():return str(dest)
    archive=CACHE/url.rsplit("/",1)[-1]
    if not archive.is_file():
        partial=archive.with_suffix(".part")
        with urllib.request.urlopen(url,timeout=90) as stream,partial.open("wb") as holder:
            shutil.copyfileobj(stream,holder,1024*1024)
        partial.replace(archive)
    with archive.open("rb") as data:
        if hashlib.file_digest(data,"sha1").hexdigest()!=digest:raise ValueError(archive.name+" digest differs from Google repository manifest")
    with ZipFile(archive) as pack:
        for record in pack.infolist():
            parts=Path(record.filename).parts
            if record.is_dir() or len(parts)<2:continue
            path=(dest/Path(*parts[1:])).resolve()
            if not path.is_relative_to(dest):raise ValueError(record.filename)
            path.parent.mkdir(parents=True,exist_ok=True)
            with pack.open(record) as src,path.open("wb") as target:shutil.copyfileobj(src,target,1024*1024)
    if not (dest/probe).is_file():raise RuntimeError("Missing "+str(dest/probe))
    return str(dest)

if __name__=="__main__":
    with ThreadPoolExecutor(max_workers=2) as pool:print(list(pool.map(fetch,PACKAGES)))