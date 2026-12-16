"""Read the published launch page, then compare each response with the tested package."""
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from hashlib import sha256
from urllib.request import Request,urlopen
import json,time,sys

BASE="https://deba-maity.github.io/asphalt/ramayana/"
ROOT=Path(__file__).resolve().parents[3]
EVIDENCE=ROOT/'exports/ramayana-evidence'
manifest=json.loads((EVIDENCE/'cast-public-manifest.json').read_text())
tag=manifest['index.html']['sha256'][:16]


def check(file):
    info=manifest[file]
    assert not file.startswith('/') and '..' not in file.split('/')
    url=BASE+('' if file=='index.html' else file)
    if file.startswith('packs/'):
        url+='?v='+info['sha256'][:20]
    elif file!='index.html':
        url+='?release='+tag
    start=time.monotonic()
    error='not read'
    for attempt in range(3):
        try:
            req=Request(url,headers={'Accept-Encoding':'identity','Cache-Control':'no-cache'})
            with urlopen(req,timeout=35) as response:
                body=response.read(info['bytes']+1048576)
                status=response.status
                assert response.url.startswith(BASE)
            observed=sha256(body).hexdigest()
            if observed==info['sha256'] and len(body)==info['bytes']:
                return file,dict(bytes=len(body),sha256=observed,code=status,elapsed=round(time.monotonic()-start,2))
            error=f"{status} bytes={len(body)} hash={observed[:16]}"
            if file=='index.html':break
        except Exception as exc:
            error=str(exc)[:135]
        if attempt<2:time.sleep(1+2*attempt)
    raise RuntimeError(f"{file} failed: {error}")


if __name__=='__main__':
    page,result=check('index.html')
    print('Live page',result,flush=True)
    if '--page' in sys.argv:sys.exit(0)
    data={page:result}
    with ThreadPoolExecutor(3) as worker:
        for key,row in worker.map(check,[f for f in manifest if f!=page]):
            data[key]=row
    (EVIDENCE/'cast-live.json').write_text(json.dumps(data,indent=2)+'\n')
    print(len(data),'files match the local build,',sum(r['bytes']for r in data.values()),'bytes')
