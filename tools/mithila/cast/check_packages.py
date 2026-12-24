"""Verify the exact bytes used by the streamed campaign page."""
from pathlib import Path
from hashlib import sha256
import json,gzip,re,sys,zipfile
ROOT=Path(__file__).resolve().parents[3]
sys.path.insert(0,str(ROOT/'tools/mithila/promise'))
from delivery import parse, where, TAG
from check_routes import check_routes
from saver import alternatives, partition_craft, partition_styles


def check(target, released=None, manifest_path=None, prepared=None):
    released=released or ROOT/'exports/ramayana-stream'
    manifest_path=manifest_path or ROOT/'tools/cache/promise-public-files-compact.json'
    names=json.loads(manifest_path.read_text())
    assert len(set(names))==len(names)
    html=(target/'index.html').read_text(encoding='utf8')
    manifest=json.loads(re.search(r'const assets = (.+);',html)[1])
    other={'index.apple-touch-icon.png','index.audio.position.worklet.js','index.audio.worklet.js',
           'index.html','index.icon.png','index.js','title.webp'}
    unpacked={}
    result={}
    def unpack(label,parts,saver=False):
        pack=bytearray()
        assert parts['transfer']==sum(chunk['length'] for chunk in parts['chunks'])
        for seq,chunk in enumerate(parts['chunks']):
            name=chunk['file']
            normal=f'packs/{label}-{seq}.bin'
            if saver and name==normal:
                assert chunk==manifest[label]['chunks'][seq]
            elif saver:
                assert name==f'packs/saver-{label}-{seq}.bin'
            else:
                assert name==normal
            other.add(name)
            data=(target/name).read_bytes()
            assert len(data)==chunk['length'] and sha256(data).hexdigest()==chunk['hash'],name
            body=gzip.decompress(data) if chunk['type']=='gzip' else data
            assert len(body)==chunk['out']
            pack.extend(body)
        assert len(pack)==parts['length']
        return bytes(pack)

    raw=(released/'index.pck').read_bytes()
    original=parse(raw)
    prepared=prepared or manifest_path.parent/'mithila-stream/saver'
    has_saver=any('saver' in part for part in manifest.values())
    if has_saver:
        partition_craft(original,prepared,raw)
        partition_styles(original,prepared,raw)
    del raw
    assert set(manifest)=={'engine',*(TAG[where(path)] for path in original)}
    compact=alternatives(original,prepared) if has_saver else {}
    checked=set()
    for group,parts in manifest.items():
        pack=unpack(group,parts)
        if group=='engine':
            assert (released/'index.wasm').read_bytes()==pack
            continue
        records=parse(pack)
        assert not set(unpacked).intersection(records)
        for path,(data,digest) in records.items():
            assert where(path)==TAG.index(group),path
            unpacked[path]=digest
        changed=set(records).intersection(compact)
        if changed:
            reduced=parse(unpack(group,parts['saver'],True))
            assert reduced.keys()==records.keys()
            for key,entry in records.items():
                assert reduced[key]==compact.get(key,entry),key
            checked.update(changed)
        else:assert 'saver' not in parts
        print(group,len(records),'entries')
    assert checked==set(compact)
    # Require the shared effects on direct entry, without assuming which
    # of the common bundles owns them or that a player visited the court.
    routes=json.loads(re.search(r'const routes = (.+);',html)[1])
    common=set(routes['scenes']['atri']).intersection(routes['scenes']['tataka'],routes['opening'])
    thunder=[p for p in unpacked if p.startswith('.godot/imported/bow-thunder.ogg-')]
    assert len(thunder)==1 and TAG[where(thunder[0])]=='festival',thunder
    for effect in ('flight','straw','peg','timbers','outflow'):
        prefix='.godot/imported/promise-'+effect+'.ogg-'
        hits=[p for p in unpacked if p.startswith(prefix)]
        assert len(hits)==1 and TAG[where(hits[0])] in common,(effect,hits)
    assert set(names)==other
    assert {key:item[1] for key,item in original.items()}==unpacked
    check_routes(original,html,prepared/'needs.json')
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
    # Branch dialogue and both mid-crossing prayers are fired by the
    # game while the player is under way, outside the route's scene list.
    kosala=json.loads(original['voices/kosala.json'][0])
    book=json.loads(original['voices/kosala-ways.json'][0])
    assert list(book['areas'])[0]=='ayodhya' and list(book['areas'])[-1]=='nandigrama'
    used={'flowers_again','yamuna','prayer'}
    footsteps=set()
    for key,area in book['areas'].items():
        assert area['map'] in book['maps'], key
        assert area.get('lead','rama') in area['cast'], key
        previous=0
        for mark in area['legs']:
            assert mark['step']>previous, (key,mark)
            previous=mark['step']
            for option in mark.get('options',[mark]):
                if option['person']:
                    assert option['person'] in area['cast'],(key,option)
                if option['scene']:
                    used.add(option['scene'])
                used.update(option.get('after',[]))
                if 'exchange' in option:
                    source=option['exchange']
                    if isinstance(source,dict):
                        assert len(source)==1
                        exchanges=next(iter(source.values())).values()
                    else:
                        exchanges=[source]
                    for name in exchanges:
                        assert name.startswith('walk_') and name not in footsteps
                        actors={line[0].lower() for line in kosala[name]}
                        assert len(actors)==2 and actors<=set(area['cast']),(key,actors)
                        footsteps.add(name)
    scenes_total=len(used)
    used.update(footsteps)
    assert set(kosala)==used, set(kosala)^used
    script={}
    for row in (ROOT/'tools/mithila/kosala/verses.txt').read_text(encoding='utf8').splitlines():
        if row.startswith('['):
            key=row[1:-1]
            assert key not in script
            script[key]=[]
        elif row and not row.startswith('#'):
            script[key].append(row.split('|'))
    assert set(script)==used
    cues=json.loads(original['voices/performances.json'][0])
    for scene,lines in kosala.items():
        assert script[scene]==[[row[0],row[1],row[4]] for row in lines],scene
        for i,(speaker,text,clip,seconds,pose) in enumerate(lines):
            assert speaker and text and seconds>.1 and pose, (scene,i)
            assert clip==f'kosala-{scene}-{i}'
            assert cues[clip]['seconds']==seconds,clip
            assert 'voices/'+clip+'.ogg.import' in original,clip
    for folder,pattern in [('audio','kosala-*.ogg'),('mithila/space/art','kosala-*.webp')]:
        for file in (ROOT/'ramayana'/folder).glob(pattern):
            assert folder+'/'+file.name+'.import' in original,file.name
    assert 'mithila/space/art/kosala-craft.res' in original
    print('Validated',scenes_total,'scenes,',len(footsteps),'walking conversations and',sum(map(len,kosala.values())),'lines in Chapter II')
    for name in sorted(other):
        file=target/name
        assert not file.is_symlink() and file.resolve().is_relative_to(target.resolve())
        result[name]={'bytes':file.stat().st_size,'sha256':sha256(file.read_bytes()).hexdigest()}
    print('Matched',len(original),'resources in',len(result),'public files')
    print('Page SHA256',result['index.html']['sha256'])
    return result


if __name__=='__main__':
    if sys.argv[1:]==['--campaign']:
        area=ROOT/'tools/cache/dec24/stream'
        public=ROOT/'exports/Dec24/Campaign/Stream'
        check(public,area/'export',area/'manifest.json',area/'saver')
        sys.exit(0)
    local=ROOT/'exports/ramayana-pages-compact'
    target=Path(sys.argv[1]) if len(sys.argv)>1 else local
    observed=check(target)
    ledger=ROOT/'exports/ramayana-evidence/cast-public-manifest.json'
    if target==local:
        ledger.parent.mkdir(parents=True,exist_ok=True)
        ledger.write_text(json.dumps(observed,indent=2)+'\n')
    else:
        assert observed==json.loads(ledger.read_text())
        assert set(observed)=={p.relative_to(target).as_posix()for p in target.rglob('*')if p.is_file()}
