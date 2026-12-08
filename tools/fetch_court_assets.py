"""Offline asset preparation. Powered by Poly Haven (https://polyhaven.com).
CC0 downloads are committed; the game never calls the live API.
"""
from pathlib import Path
import hashlib
import json
import urllib.request

ROOT=Path(__file__).resolve().parents[1]
CACHE=ROOT/'tools/cache/polyhaven'
HEADERS={'User-Agent':'RamayanaAssetCompiler/0.6 (offline CC0 game art)'}
def metadata(asset):
    path=CACHE/(asset+'.json')
    if not path.exists():
        path.parent.mkdir(parents=True,exist_ok=True)
        request=urllib.request.Request('https://api.polyhaven.com/files/'+asset,headers=HEADERS)
        path.write_bytes(urllib.request.urlopen(request,timeout=60).read())
    return json.loads(path.read_text(encoding='utf-8'))
