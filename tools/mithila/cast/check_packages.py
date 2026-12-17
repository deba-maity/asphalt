"""Verify the exact bytes used by the streamed Chapter I page and Windows ZIP."""
from pathlib import Path
from hashlib import sha256
import json,gzip,re,sys,zipfile
ROOT=Path(__file__).resolve().parents[3]
sys.path.insert(0,str(ROOT/'tools/mithila/promise'))
from delivery import parse, where, TAG


def check(target):
    released=ROOT/'exports/ramayana-stream'
    names=json.loads((ROOT/'tools/cache/promise-public-files-compact.json').read_text())
    assert len(set(names))==len(names)
    html=(target/'index.html').read_text(encoding='utf8')
    manifest=json.loads(re.search(r'const assets = (.+);',html)[1])
    assert set(manifest)=={'engine',*TAG}
    other={'index.apple-touch-icon.png','index.audio.position.worklet.js','index.audio.worklet.js',
           'index.html','index.icon.png','index.js','title.webp'}
    unpacked={}
    result={}
    for group,parts in manifest.items():
        pack=bytearray()
        for seq,chunk in enumerate(parts['chunks']):
            name=chunk['file']
            assert name==f'packs/{group}-{seq}.bin'
            other.add(name)
            data=(target/name).read_bytes()
            assert len(data)==chunk['length'] and sha256(data).hexdigest()==chunk['hash'],name
            body=gzip.decompress(data) if chunk['type']=='gzip' else data
            assert len(body)==chunk['out']
            pack.extend(body)
        assert len(pack)==parts['length']
        if group=='engine':
            assert (released/'index.wasm').read_bytes()==pack
            continue
        records=parse(bytes(pack))
        assert not set(unpacked).intersection(records)
        for path,(data,digest) in records.items():
            assert where(path)==TAG.index(group),path
            unpacked[path]=digest
        print(group,len(records),'entries')
    assert set(names)==other
    original=parse((released/'index.pck').read_bytes())
    assert {key:item[1] for key,item in original.items()}==unpacked
    for path in original:
        assert not re.search(r'/(board|craft|business|rounds)\.gd[.c]', path), path
        assert not re.search(r'/(promise-(?:note\d+|reed|drum|water|stream|bells))\.ogg', path), path
    scenes=json.loads(original['voices/procession.json'][0])
    routes=json.loads(original['voices/quarters.json'][0])['routes']
    used={'vow'}
    for area in routes.values():
        for row in area:
            for destination in row.get('options',[row]):
                assert destination['task'] in {'practice','bridge','stones','sluice',''}
                if destination['scene']:
                    used.add(destination['scene'])
    assert set(scenes)==used and len(scenes['palace'])==1
    for lines in scenes.values():
        for line in lines:
            assert 'voices/'+line[2]+'.ogg.import' in original, line[2]
    for name in sorted(other):
        file=target/name
        assert not file.is_symlink() and file.resolve().is_relative_to(target.resolve())
        result[name]={'bytes':file.stat().st_size,'sha256':sha256(file.read_bytes()).hexdigest()}
    print('Matched',len(original),'resources in',len(result),'public files')
    print('Page SHA256',result['index.html']['sha256'])
    return result


if __name__=='__main__':
    local=ROOT/'exports/ramayana-pages-compact'
    target=Path(sys.argv[1]) if len(sys.argv)>1 else local
    observed=check(target)
    ledger=ROOT/'exports/ramayana-evidence/cast-public-manifest.json'
    if target==local:
        ledger.write_text(json.dumps(observed,indent=2)+'\n')
    else:
        assert observed==json.loads(ledger.read_text())
        assert set(observed)=={p.relative_to(target).as_posix()for p in target.rglob('*')if p.is_file()}
