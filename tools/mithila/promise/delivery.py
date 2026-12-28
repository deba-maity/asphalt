"""Package the native Web export for the campaign on GitHub Pages.

Split the Godot 4.7 export on file boundaries. A compact build can use a
verified partition of the shared craft library and optional mobile resources.
No source directory is copied to the public site.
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
from bundles import PARTS, STYLE_PARTS, TAG, itinerary, specific
from saver import alternatives, partition_craft, partition_styles

HERE = Path(__file__).resolve().parent
BASE = HERE.parents[2]
CAMPAIGN = '--campaign' in sys.argv
COMPACT = CAMPAIGN or '--compact' in sys.argv
SUFFIX = '-compact' if COMPACT else ''
ROOT = BASE / ('exports/ramayana-stream' if COMPACT else 'exports/ramayana-web-mithila')
OUT = BASE / ('exports/ramayana-pages'+SUFFIX)
PREPARED = BASE / 'tools/cache/mithila-stream/saver'
if CAMPAIGN:
    ROOT = BASE / 'tools/cache/dec24/stream/export'
    OUT = BASE / 'exports/Dec24/Campaign/Stream'
    PREPARED = ROOT.parent / 'saver'
# Stage a local verification build without touching earlier release folders
# or their file lists. The Web exporter writes <stage>/web/index.html.
LOCAL = None
if '--local-stage' in sys.argv:
    LOCAL = Path(sys.argv[sys.argv.index('--local-stage')+1]).resolve(strict=True)
    ROOT = LOCAL / 'web'
    OUT = LOCAL / 'stream'
    PREPARED = LOCAL / 'saver'
ART = BASE / 'ramayana/mithila/art'
CONFIG = re.compile(r'const GODOT_CONFIG = (.*?);')
ROAD = """
river-gate.glb river-cane.glb river-herbs.webp river-stone.webp
river-path.webp horizon.webp mango.webp earth.webp lotus-frieze.webp
palace-relief.webp lotus-screen.webp pomegranate.webp sandstone.webp road.webp knotted-fibre.webp
promise-rama-v2.glb reed-plumage.webp archer-leather.webp promise-lakshmana.glb
promise-vishvamitra.glb chapter-forest-uttariya.webp chapter-ochre-weave.webp
chapter-ascetic-cotton.webp chapter-woven-selvage.webp chapter-ivory-silk.webp
threaded-waist-silk.webp threaded-waist-river.webp threaded-waist-mithila.webp
grey-fibre.webp portrait-skin-normal.webp bow-grip.webp bow-laminate.webp
loose.ogg bow-creak.ogg leaf-step.ogg stone-step.ogg river-road.ogg promise-tumble.ogg promise-breeze.ogg
""".split()
COURT = """
janakas-courtyard.glb wedding-pavilion.glb promise-bride-v2.glb promise-janaka.glb
promise-court.webp hall.webp wedding.webp
chapter-court-indigo.webp chapter-vermilion-silk.webp chapter-goldwork.webp
chapter-goldwork-normal.webp
""".split()

# Director and HUD read the two catalogs before a chapter is chosen. The
# road, court and wedding also reuse a few costume and geometry helpers.
# Keep the remap files in the title directory so paths are discoverable.
# Only mount the remaining compiled chapter code when the player needs it.
SHARED_SCRIPT = {
    'kosala': {'catalog', 'atlas', 'visits', 'goals', 'column', 'family', 'grip', 'pin', 'finery', 'trail'},
    'dandaka': {'catalog', 'visits', 'carving'},
    'borrowed': {'catalog', 'contents', 'recollections', 'practice'},
}

def where(path):
    if path.startswith(('voices/road-hi.', 'voices/road-field-')):return TAG.index('road')
    name=path.rsplit('/',1)[-1]
    script=re.fullmatch(r'mithila/space/(kosala|dandaka|borrowed)/([a-z0-9_]+)\.gdc',path)
    if script and script[2] not in SHARED_SCRIPT[script[1]]:return TAG.index(script[1])
    # Siddhashrama and Janasthana share the same vertex-coloured ranks.
    # Keep both the scene and its import record in their common pack.
    if path in ('scripts/vanara.gdc', 'scripts/attention.gdc'):return TAG.index('borrowed')
    if name.startswith('dandaka-host.glb'):return TAG.index('ranks')
    if path.startswith('.godot/imported/') or name.endswith(('.scn','.res')):
        raw=re.sub(r'-[a-f0-9]{32}\..+$','',name)
        bundle=specific(raw)
        if bundle:return TAG.index(bundle)
    if name.startswith(('borrowed-', 'borrowed.', 'panchavati-chariot.glb')):return TAG.index('borrowed')
    if name.startswith(('dandaka-','dandaka.','rama-cuirass-v2.glb')):return TAG.index('dandaka')
    if name.startswith(('promise-kosala-','kosala-','kosala.','empty-throne.')):return TAG.index('kosala')
    if name.endswith(('-expressions.scn','-groom.res')):
        if name.startswith(('road-','vishvamitra-','lakshmana-')):return TAG.index('road')
        if name.startswith('janaka-'):return TAG.index('assembly')
        return TAG.index('festival')
    if name.endswith('.res'):
        if name.startswith(('promise-guest-','shadow-promise-ketu','shadow-promise-malini','promise-drum.','promise-pipe.')):return TAG.index('festival')
        if name.startswith('shadow-promise-dasharatha'):return TAG.index('festival')
        if name.startswith(('shadow-promise-janaka','shadow-promise-bride')):return TAG.index('assembly')
        return TAG.index('road')
    if not path.startswith('.godot/imported/'):return TAG.index('title')
    raw=re.sub('-[a-f0-9]{32}\\..+$','',name)
    # The road sign and silk frame helper are also preloaded by the
    # optional Web observer, before the first area has mounted.
    if raw in ['title.webp','Cinzel.ttf','bow-and-bough.svg','mango-bark.webp']:return TAG.index('title')
    if raw in ROAD or raw.startswith(('road-','vishvamitra-','lakshmana-')):return TAG.index('road')
    # Direct entry to Dandaka skips the Mithila assembly. Both Khara's
    # final arrow and Shiva's bow need this sample in the shared pack.
    if raw=='bow-thunder.ogg':return TAG.index('festival')
    # Both chapters use Dasharatha, the forest score and the firelight.
    if raw in ('promise-dasharatha.glb','gold-between-trees.ogg') or raw.startswith(('dasharatha-','promise-fire','promise-garden','promise-lights')):return TAG.index('festival')
    if raw in COURT or raw.startswith(('janaka-','wedding-','thunder-','hall-','promisevow-')):return TAG.index('assembly')
    return TAG.index('festival')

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
        assert name.endswith(('.ctex','.scn','.res','.oggvorbisstr','.voice','.import','.fontdata','.bin','.json','.gdc','.txt','.remap','.binary','.cfg','.gdshader','.gdshaderinc','.svg')),name
        assert not re.search(r'(secret|\.pem|\.env|deploy[-_]key|private[-_]key|\.ssh)',name,re.I),name
        blob=raw[base+address:base+address+count]
        assert hashlib.md5(blob).digest()==digest,name
        records[name]=(blob,digest)
    return records

def build_pack(header, files, mobile):
    # Changed rows come last. The unchanged range is then identical in
    # both profiles, so a player can switch without re-fetching that range.
    buf=bytearray(header)
    entries=[]
    common=0
    for name in sorted(files,key=lambda key:(key in mobile,key)):
        body,digest=files[name]
        buf.extend(bytes(-len(buf)%16))
        if name in mobile and common==0:
            common=len(buf)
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
    assert parse(data)==files
    return data,common


def split(raw):
    records=parse(raw)
    prepared=PREPARED
    if SUFFIX=='-compact':
        partition_craft(records,prepared,raw)
        partition_styles(records,prepared,raw)
    variants=alternatives(records,prepared) if SUFFIX=='-compact' else {}
    by_group=defaultdict(dict)
    for path,record in records.items():
        by_group[where(path)][path]=record
    assert sum(map(len,by_group.values()))==len(records)
    for group,label in enumerate(TAG):
        files=by_group[group]
        if not files and (label in PARTS.values() or label in STYLE_PARTS.values()):continue
        main,common=build_pack(raw[:112],files,variants)
        small=None
        if common:
            replacements={key:variants.get(key,entry) for key,entry in files.items()}
            small,offset=build_pack(raw[:112],replacements,variants)
            assert offset==common and small[112:common]==main[112:common]
        yield label,main,small,common


def ranges(size,common):
    # Only the directory offset in the header changes before the common
    # region. Keep that first chunk short enough to reuse the rest.
    block=5*1024*1024
    pos=0
    if common>512*1024:
        pos=128*1024
        yield 0,pos,False
        while pos<common:
            stop=min(common,pos+block)
            yield pos,stop,True
            pos=stop
    while pos<size:
        stop=min(size,pos+block)
        yield pos,stop,False
        pos=stop


def pack(label,blob,common=0,shared=None):
    parts=[]
    for i,(start,stop,reuse) in enumerate(ranges(len(blob),common)):
        if reuse and shared:
            parts.append(shared[i])
            continue
        piece=blob[start:stop]
        zipped=gzip.compress(piece,compresslevel=6,mtime=0)
        encoding='gzip' if len(zipped)+4096<len(piece) else 'raw'
        body=zipped if encoding=='gzip' else piece
        outname='packs/'+label+'-'+str(i)+'.bin'
        (OUT/outname).write_bytes(body)
        parts.append({'file':outname,'hash':hashlib.sha256(body).hexdigest(),'length':len(body),'out':len(piece),'type':encoding})
    print(label,round(len(blob)/1048576,2),'MiB ->',round(sum(p['length'] for p in parts)/1048576,2),'MiB')
    return {'length':len(blob),'transfer':sum(p['length'] for p in parts),'chunks':parts}


def published(config):
    for group in config.values():
        yield from group['chunks']
        if 'saver' in group:
            yield from group['saver']['chunks']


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
        return {item['file']:item['hash'] for item in published(json.loads(entry[1]))}
    except (ValueError, KeyError, AttributeError, TypeError):
        return {}


def retire_packs(previous, current):
    for name in previous.keys() - current:
        if not re.fullmatch(r'packs/[a-z][a-z0-9_-]*-[0-9]+\.bin', name):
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
    for name,pck,small,common in split((ROOT/'index.pck').read_bytes()):
        config[name]=pack(name,pck,common)
        if small is not None:
            assert name!='title'
            config[name]['saver']=pack('saver-'+name,small,common,config[name]['chunks'])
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
    html=html.replace('__STREAM__',(HERE/'stream.js').read_text(encoding='utf8'))
    routes=itinerary(with_parts=all(tag in config for tag in PARTS.values()),
                     with_styles=all(tag in config for tag in STYLE_PARTS.values()))
    html=html.replace('__ROUTES__',json.dumps(routes,separators=(',',':')))
    html=html.replace('__ENGINE__',json.dumps(settings,separators=(',',':'))).replace('__GRAPH__',json.dumps(config,separators=(',',':')))
    html=html.replace('__VERSION__',hashlib.sha256(src.encode()).hexdigest()[:16])
    (OUT/'index.html').write_text(html,encoding='utf8',newline='\n')
    exact={'index.html','index.js','title.webp','index.audio.worklet.js','index.audio.position.worklet.js','index.apple-touch-icon.png','index.icon.png'}
    exact.update(p['file'] for p in published(config))
    ledger = (ROOT.parent/'manifest.json' if CAMPAIGN or LOCAL
              else BASE/('tools/cache/promise-public-files'+SUFFIX+'.json'))
    ledger.parent.mkdir(parents=True,exist_ok=True)
    ledger.write_text(json.dumps(sorted(exact),indent=2))
    retire_packs(previous,exact)
    print(len(exact),'public files')
    print('Page transfer',sum((OUT/f).stat().st_size for f in exact))
    print('Title transfer',sum((OUT/f).stat().st_size for f in exact if f.startswith(('packs/engine','packs/title','index.','title.'))))

if __name__=='__main__':
    release()
