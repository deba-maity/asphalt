"""Package the native Web export for the campaign on GitHub Pages.

Split the exported Godot 4.7 pack on file boundaries, retaining each byte and
its engine-generated digest. No source directory is copied to the public site.
The standard unsplit export is still usable on a local static server.
"""
from pathlib import Path
import struct
import re
import hashlib
import json
import gzip
import sys
import shutil
from collections import defaultdict
from io import BytesIO

HERE = Path(__file__).resolve().parent
BASE = HERE.parents[2]
COMPACT = '--compact' in sys.argv
SUFFIX = '-compact' if COMPACT else ''
ROOT = BASE / ('exports/ramayana-stream' if COMPACT else 'exports/ramayana-web-mithila')
OUT = BASE / ('exports/ramayana-pages'+SUFFIX)
ART = BASE / 'ramayana/mithila/art'
TAG = ('title','road','festival','assembly','kosala','dandaka')
CONFIG = re.compile(r'const GODOT_CONFIG = (.*?);')
ROAD = """
river-gate.glb river-cane.glb river-herbs.webp river-stone.webp
river-path.webp horizon.webp mango-bark.webp mango.webp earth.webp lotus-frieze.webp
palace-relief.webp lotus-screen.webp pomegranate.webp sandstone.webp road.webp knotted-fibre.webp
promise-rama.glb reed-plumage.webp archer-leather.webp promise-lakshmana.glb
promise-vishvamitra.glb chapter-forest-uttariya.webp chapter-ochre-weave.webp
chapter-ascetic-cotton.webp chapter-woven-selvage.webp chapter-ivory-silk.webp
threaded-waist-silk.webp threaded-waist-river.webp threaded-waist-mithila.webp
grey-fibre.webp portrait-skin-normal.webp bow-grip.webp bow-laminate.webp
loose.ogg bow-creak.ogg leaf-step.ogg stone-step.ogg river-road.ogg promise-tumble.ogg promise-breeze.ogg
""".split()
COURT = """
janakas-courtyard.glb wedding-pavilion.glb promise-bride.glb promise-janaka.glb
promise-court.webp hall.webp wedding.webp
chapter-court-indigo.webp chapter-vermilion-silk.webp chapter-goldwork.webp
chapter-goldwork-normal.webp
""".split()

def where(path):
    name=path.rsplit('/',1)[-1]
    if name.startswith(('dandaka-','dandaka.')):return 5
    if name.startswith(('promise-kosala-','kosala-','kosala.','empty-throne.')):return 4
    if name.endswith(('-expressions.scn','-groom.res')):
        if name.startswith(('road-','vishvamitra-','lakshmana-')):return 1
        if name.startswith('janaka-'):return 3
        return 2
    if name.endswith('.res'):
        if name.startswith(('promise-guest-','shadow-promise-ketu','shadow-promise-malini','promise-drum.','promise-pipe.')):return 2
        if name.startswith('shadow-promise-dasharatha'):return 2
        if name.startswith(('shadow-promise-janaka','shadow-promise-bride')):return 3
        return 1
    if not path.startswith('.godot/imported/'):return 0
    raw=re.sub('-[a-f0-9]{32}\\..+$','',name)
    if raw in ['title.webp','Cinzel.ttf','bow-and-bough.svg']:return 0
    if raw in ROAD or raw.startswith(('road-','vishvamitra-','lakshmana-')):return 1
    # Direct entry to Dandaka skips the Mithila assembly. Both Khara's
    # final arrow and Shiva's bow need this sample in the shared pack.
    if raw=='bow-thunder.ogg':return 2
    # Both chapters use Dasharatha, the forest score and the firelight.
    if raw in ('promise-dasharatha.glb','gold-between-trees.ogg') or raw.startswith(('dasharatha-','promise-fire','promise-garden','promise-lights')):return 2
    if raw in COURT or raw.startswith(('janaka-','wedding-','thunder-','hall-','promisevow-')):return 3
    return 2

def parse(raw):
    f=BytesIO(raw)
    assert f.read(4)==b'GDPC'
    version,major,minor,patch,flags,base,directory=struct.unpack('<IIIIIQQ',f.read(36))
    assert (version,major,minor,flags,base)==(4,4,7,2,112)
    f.seek(directory)
    records={}
    def number():return struct.unpack('<I',f.read(4))[0]
    for _ in range(number()):
        name=f.read(number()).decode('utf8').rstrip(chr(0))
        address,count,digest,flags=struct.unpack('<QQ16sI',f.read(36))
        assert flags==0 and name not in records and '..' not in name.split('/')
        assert name.endswith(('.ctex','.scn','.res','.oggvorbisstr','.import','.fontdata','.bin','.json','.gdc','.txt','.remap','.binary','.cfg','.gdshader','.gdshaderinc','.svg')),name
        assert not re.search(r'(secret|\.pem|\.env|deploy[-_]key|private[-_]key|\.ssh)',name,re.I),name
        blob=raw[base+address:base+address+count]
        assert hashlib.md5(blob).digest()==digest,name
        records[name]=(blob,digest)
    return records

def split(raw):
    records=parse(raw)
    check={}
    for group in range(len(TAG)):
        parts={k:v for k,v in records.items() if where(k)==group}
        buf=bytearray(raw[:112])
        entries=[]
        for name,(body,digest) in sorted(parts.items()):
            buf.extend(bytes(-len(buf)%16))
            address=len(buf)-112
            buf.extend(body)
            title=name.encode('utf8')
            title+=bytes(-len(title)%4)
            entries.append(struct.pack('<I',len(title))+title+struct.pack('<QQ16sI',address,len(body),digest,0))
        buf.extend(bytes(-len(buf)%16))
        struct.pack_into('<Q',buf,32,len(buf))
        buf.extend(struct.pack('<I',len(entries)))
        buf.extend(b''.join(entries))
        data=bytes(buf)
        check.update(parse(data))
        yield TAG[group],data
    assert check==records

def pack(label,blob):
    # Independently compressed ranges can be retried without losing the whole download.
    block=5*1024*1024
    parts=[]
    for i in range(0,len(blob),block):
        piece=blob[i:i+block]
        zipped=gzip.compress(piece,compresslevel=6,mtime=0)
        encoding='gzip' if len(zipped)+4096<len(piece) else 'raw'
        body=zipped if encoding=='gzip' else piece
        outname='packs/'+label+'-'+str(i//block)+'.bin'
        (OUT/outname).write_bytes(body)
        parts.append({'file':outname,'hash':hashlib.sha256(body).hexdigest(),'length':len(body),'out':len(piece),'type':encoding})
    print(label,round(len(blob)/1048576,2),'MiB ->',round(sum(p['length'] for p in parts)/1048576,2),'MiB')
    return {'length':len(blob),'chunks':parts}

def previous_packs():
    # An updated pack may shrink. Remember only chunks described by the
    # preceding local export, so user files in this directory are untouched.
    page = OUT/'index.html'
    if not page.is_file():
        return {}
    entry = re.search(r'const assets = (.+);', page.read_text(encoding='utf8'))
    if not entry:
        return {}
    try:
        return {item['file']:item['hash'] for group in json.loads(entry[1]).values()
                for item in group['chunks']}
    except (ValueError, KeyError, AttributeError, TypeError):
        return {}


def retire_packs(previous, current):
    for name in previous.keys() - current:
        if not re.fullmatch(r'packs/(?:engine|road|title|assembly|festival|kosala|dandaka)-[0-9]+\.bin', name):
            continue
        path = OUT/name
        if (path.is_file() and not path.is_symlink() and path.resolve().parent == OUT.resolve()/'packs'
                and hashlib.sha256(path.read_bytes()).hexdigest() == previous[name]):
            path.unlink()


def release():
    previous = previous_packs()
    OUT.mkdir(exist_ok=True,parents=True)
    (OUT/'packs').mkdir(exist_ok=True)
    settings=json.loads(CONFIG.search((ROOT/'index.html').read_text(encoding='utf-8')).group(1))
    assert not settings['args']
    config={'engine':pack('engine',(ROOT/'index.wasm').read_bytes())}
    for name,pck in split((ROOT/'index.pck').read_bytes()):
        config[name]=pack(name,pck)
    settings['fileSizes']['index.pck']=config['title']['length']
    settings['ensureCrossOriginIsolationHeaders']=False
    src=(ROOT/'index.js').read_text(encoding='utf8')
    bridge='return fetch(file).then(function (response) {'
    assert src.count(bridge)==1
    src=src.replace(bridge,'return window.ramayanaLoad(file).then(function (response) {')
    (OUT/'index.js').write_text(src,encoding='utf8',newline='\n')
    for name in ['index.audio.worklet.js','index.audio.position.worklet.js','index.apple-touch-icon.png','index.icon.png']:
        shutil.copyfile(ROOT/name,OUT/name)
    shutil.copyfile(ART/'title.webp',OUT/'title.webp')
    html=(HERE/'pages.html').read_text(encoding='utf8')
    html=html.replace('__ENGINE__',json.dumps(settings,separators=(',',':'))).replace('__GRAPH__',json.dumps(config,separators=(',',':')))
    html=html.replace('__VERSION__',hashlib.sha256(src.encode()).hexdigest()[:16])
    (OUT/'index.html').write_text(html,encoding='utf8',newline='\n')
    exact={'index.html','index.js','title.webp','index.audio.worklet.js','index.audio.position.worklet.js','index.apple-touch-icon.png','index.icon.png'}
    for data in config.values():
        exact.update(p['file'] for p in data['chunks'])
    ledger = BASE/('tools/cache/promise-public-files'+SUFFIX+'.json')
    ledger.parent.mkdir(parents=True,exist_ok=True)
    ledger.write_text(json.dumps(sorted(exact),indent=2))
    retire_packs(previous,exact)
    print(len(exact),'public files')
    print('Page transfer',sum((OUT/f).stat().st_size for f in exact))
    print('Title transfer',sum((OUT/f).stat().st_size for f in exact if f.startswith(('packs/engine','packs/title','index.','title.'))))

if __name__=='__main__':
    release()
