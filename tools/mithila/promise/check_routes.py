"""Verify that each streamed entry can be opened without visiting a prior area."""
import json
import re
from pathlib import Path
from bundles import TAG, PARTS, STYLE_PARTS, PROJECT, BOOK, itinerary, strings
from delivery import where


def cues(ways):
    """Account for existing audio selected at runtime, including direct saves."""
    story = (PROJECT / 'scripts/story.gd').read_text(encoding='utf8')
    films = dict(re.findall(r'"(\w+)":\["mithila",\d+,"[^"]*","([^"]*)"', story))
    tracks = {key: [name] for key, name in films.items() if name}
    tracks.setdefault('wedding', []).append('promise-fire')
    tracks['lift'] = ['river-road']
    tracks['end'] = ['empty-throne']
    for key in ('tataka', 'siddhashrama'):
        tracks[key] = ['promise-breeze', 'gold-between-trees']
    for key in ('ahalya', 'homeward'):
        tracks[key] = ['promise-breeze']
    walk = (PROJECT / 'mithila/space/promise/walk.gd').read_text(encoding='utf8')
    for key, name in json.loads(re.search(r'const MUS\s*:=\s*({[^}]+})', walk)[1]).items():
        tracks[key] = ['promise-'+name]
    journey = (PROJECT / 'mithila/space/kosala/journey.gd').read_text(encoding='utf8')
    selection = re.search(r'request_music\(({[^}]+})\.get\(area,"([^"]+)"\)', journey)
    music = json.loads(selection[1])
    for key in ways['kosala']['areas']:
        tracks[key] = [music.get(key, selection[2])]
    for key, area in ways['dandaka']['areas'].items():
        tracks[key] = [area['music']]
    return tracks


def check_routes(records, html, inspected=None):
    graph = json.loads(re.search(r'const routes = (.+);', html)[1])
    groups = {name: TAG[where(name)] for name in records}
    divided = set(PARTS.values()) <= set(groups.values())
    styles = set(STYLE_PARTS.values()) <= set(groups.values())
    assets = json.loads(re.search(r'const assets = (.+);', html)[1])
    assert graph == itinerary(with_parts=divided,with_styles=styles,with_cast=any('sceneSize' in p for p in assets.values()))
    expected = set(TAG)
    if not divided:
        expected -= set(PARTS.values())
    if not styles:
        expected -= set(STYLE_PARTS.values())
    assert set(groups.values()) == expected
    hashes = json.loads(re.search(r'const assets = (.+);', html)[1])
    for package in hashes.values():
        assert package['transfer'] == sum(part['length'] for part in package['chunks'])
    imports = {}
    for path, (data, _) in records.items():
        if path.endswith('.import'):
            payloads = re.findall(r'^path(?:\.[^=]+)?="res://([^"]+)"', data.decode('utf8'), re.M)
            assert payloads, path
            imports[path[:-7]] = [path, *payloads]
    # When a GDScript is loaded, all of its hard preloads are required.
    # Check the closure separately for the title, each film and every walk.
    parsed = {}
    def walk_script(script, seen, targets):
        if script in seen:
            return
        seen.add(script)
        if script not in parsed:
            code = (PROJECT / script).read_text(encoding='utf8')
            parsed[script] = re.findall(r'(?:preload\(|extends\s+)["\']res://([^"\']+)["\']', code)
        targets.add(script+'c')
        for dependency in parsed[script]:
            if dependency.endswith('.gd'):
                walk_script(dependency, seen, targets)
            else:
                targets.add(dependency)

    voices = {chapter:json.loads(records['voices/'+chapter+'.json'][0]) for chapter in ('kosala','dandaka','borrowed')}
    ways = {chapter:json.loads(records['voices/'+chapter+'-ways.json'][0]) for chapter in voices}
    existing_audio = cues(ways)
    count = 0
    dynamic = {}
    materials = {}
    roster = json.loads((PROJECT/'mithila/space/company/roster.json').read_text('utf8'))
    if inspected and inspected.is_file():
        dynamic = json.loads(inspected.read_text(encoding='utf8'))
        materials = {key[1:]:dynamic.pop(key) for key in list(dynamic) if key.startswith('@')}
        assert set(dynamic)==(set(graph['scenes'])-{'end'})|{'potters','figtree'}
    for area, labels in {'title':[], 'potters':graph['opening'], 'figtree':graph['trail'], **graph['scenes']}.items():
        assert not set(labels)-set(assets), (area, set(labels)-set(assets))
        location = 'ayodhya' if area=='potters' else area
        assert len(set(labels)) == len(labels)
        allowed = {'title', *labels}
        targets = set()
        if 'models-Ravana' in labels:
            assert 'king-skin' in allowed and 'households' in allowed, area
        for pack in labels:
            if pack.startswith(('models-', 'group-')):
                role = pack.split('-', 1)[1]
                lead = roster[role].get('lead', role).lower()
                targets.update(path[6:] for path in materials.get(lead, ()))
        if 'court-skin' in labels or area == 'potters' and 'models-Potter' in labels:
            for name in ('sita-scatter.webp', 'sita-contact.webp'):
                targets.add('mithila/space/art/'+name)
        for path in dynamic.get(area, []):
            assert path.startswith('res://'), path
            targets.add(path[6:])
        for name in existing_audio.get(location, []):
            targets.add('audio/'+name+'.ogg')
        seen = set()
        walk_script('scripts/director.gd', seen, targets)
        for entry in ('qa/input_state.gd', 'qa/journey.gd'):
            if entry+'c' in records:
                walk_script(entry, seen, targets)
        if location in BOOK:
            chapter = BOOK[location]
            route = ways[chapter]['areas'][location]
            walk_script('mithila/space/'+chapter+'/journey.gd', seen, targets)
            if divided:
                for file, label in PARTS.items():
                    if label in labels:
                        targets.add('mithila/space/art/'+file)
            if styles:
                for file, label in STYLE_PARTS.items():
                    if label in labels:
                        targets.add('mithila/space/kosala/'+file)
            else:
                targets.add('mithila/space/kosala/kosala-locks.glb')
            if chapter in ('kosala','borrowed') and any(role in route['cast'] for role in ('valmiki','vasishtha','bharadvaja')):
                targets.add('mithila/space/kosala/kosala-sages.glb')
            targets.add('mithila/space/art/promise-kosala-'+route['map']+'.webp')
            legs = [] if area=='potters' else route['legs']
            if chapter in ('dandaka','borrowed'):
                targets.add('mithila/space/dandaka/dandaka-host.glb')
            if chapter == 'borrowed':
                if styles:
                    heads = {'dipika':['daughter'], 'potter':['potter'], 'kaikeyi':['kekaya'],
                             'kausalya':['koshalasilk'], 'manthara':['nurse'], 'bharata':['heir','vow'],
                             'shatrughna':['younger'], 'ferryman':['oarsman'], 'ascetic':['novice'],
                             'father':['father'], 'trijata':['cowherd']}
                    for actor in route['cast']:
                        for mesh in heads.get(actor, []):
                            targets.add('mithila/space/kosala/kosala-lock-'+mesh+'.res')
                # Later encounters use captions and choose a performer at
                # runtime. Inspect that performer's dependencies as well.
                for leg in legs:
                    for option in leg.get('options', [leg]):
                        task = option['task']
                        if task in ('', 'road', 'ascent'):
                            continue
                        name = option.get('script', task.split('_')[0])
                        walk_script('mithila/space/borrowed/'+name+'.gd', seen, targets)
                legs = []
            for scene in set(strings(legs)).intersection(voices[chapter]):
                for line in voices[chapter][scene]:
                    targets.add('voices/'+line[2]+'.ogg')
            if area == 'potters':
                assert not {'dasharatha','guests','janaki','videha','kosala-ayodhya','style-queens'}.intersection(labels)
            elif chapter == 'kosala':
                wants_crowd = area == 'tamasa' or bool(ways[chapter]['maps'][route['map']]['crowd'])
                assert ('guests' in labels) == wants_crowd
            elif chapter == 'dandaka':
                assert 'guests' not in labels
            elif area == 'homestreet':
                assert 'guests' in labels
                targets.add('mithila/space/art/promise-guest-0.res')
                if 'models-Rama' in labels:
                    assert {'models-Dyer', 'models-Miller'} <= set(labels)
        elif area == 'figtree':
            assert set(labels) < set(graph['scenes']['tataka'])
            assert 'guard' not in labels and 'festival' not in labels
            walk_script('mithila/space/promise/tataka.gd', seen, targets)
            for name in ('promise-breeze','promise-timbers','leaf-step','promise-tumble','bow-creak'):
                targets.add('audio/'+name+'.ogg')
        elif area in ('ford', 'city', 'court', 'vigil'):
            walk_script('mithila/space/promise/walk.gd', seen, targets)
        elif area in ('tataka', 'siddhashrama', 'ahalya', 'homeward'):
            walk_script('mithila/space/promise/'+area+'.gd', seen, targets)
            assert 'guests' not in labels
            if area == 'tataka':
                targets.add('mithila/space/promise/promise-tataka-guard.glb')
            if area == 'siddhashrama':
                targets.add('mithila/space/dandaka/dandaka-host.glb')
        elif area not in ('title','end'):
            walk_script('mithila/space/story.gd', seen, targets)
        if area in ('wedding','homeward'):
            assert 'bride' in labels and 'videha' not in labels
            for suffix in ('','-smooth','-hd'):
                targets.add('mithila/art/wedding'+suffix+'.webp')
        for source in targets:
            for path in imports.get(source, [source]):
                count += 1
                assert groups.get(path) in allowed, (area, source, path, groups.get(path))
    # Revisit and Listen can reach every recorded line in the current book.
    for book, speeches in voices.items():
        if book == 'borrowed':
            continue
        for scene, lines in speeches.items():
            group = graph['history'][book].get(scene, book)
            for line in lines:
                targets = imports['voices/'+line[2]+'.ogg']
                assert all(groups[key] in ('title', book, group) for key in targets), (scene, line[2])
    print('Checked', count, 'dependencies across', len(graph['scenes']), 'entries and both journals')
