"""Build a portable warm-up list from complete local checkpoint recordings.

No driver binaries, frame images or save data are published. Each entry
references exact source strings emitted by the game's own Godot export.
The normal export also works without this optional complete recording.
"""
import argparse
from hashlib import sha256
import gzip
import json
from pathlib import Path
import re

import graphics


def page_routes(page):
    match = re.search(rb'const routes = (.+);', page)
    routes = json.loads(match[1])
    # A corrected dependency list only invalidates the affected scenes.
    # All engine, pack, page and non-scene routing data must still match.
    return routes, (page[:match.start(1)], page[match.end(1):],
                    {k: v for k, v in routes.items() if k != 'scenes'})


def recorded(stage: Path, results: Path, previous: Path | None = None):
    page = (stage / 'stream/index.html').read_bytes()
    stamp = sha256(page).hexdigest()
    config = json.loads(re.search(rb'const assets = (.+);', page)[1])
    routes, common = page_routes(page)
    accepted = {stamp: routes['scenes']}
    if previous:
        prior = previous.read_bytes()
        old_routes, old_common = page_routes(prior)
        if common != old_common:
            raise ValueError('The prior recording used a different build')
        accepted[sha256(prior).hexdigest()] = old_routes['scenes']
    revision = graphics.version(config['engine'])
    openings = stage / 'saver/graphics'
    if revision != (openings / 'version.txt').read_text('ascii'):
        raise ValueError('The shader inputs changed since this recording was started')
    sources, times, locations = {}, {}, {}

    def remember(pair, duration=0):
        raw = (pair[0]+'\0'+pair[1]).encode()
        key = sha256(raw).hexdigest()
        sources.setdefault(key, tuple(pair))
        times[key] = max(times.get(key, 0), duration)
        return key

    for place in graphics.OPENINGS + ('field',):
        data = (openings / (place+'.json')).read_bytes()
        locations[place] = [remember(pair) for pair in graphics.read(data)]

    for place in routes['scenes']:
        if place == 'end':
            continue
        if not re.fullmatch('[a-z0-9_]+', place):
            raise ValueError('Invalid area name')
        record = json.loads((results / (place+'.json')).read_bytes())
        if (not record.get('record') or record['errors']
                or accepted.get(record['stamp'], {}).get(place) != routes['scenes'][place]
                or record['id'] != place or record['arrived'] != place or len(record['links']) < 10):
            raise ValueError(f'Need a successful recording for {place} on this release')
        keys = locations.setdefault(place, [])
        for row in record['links']:
            key = row['key']
            if not re.fullmatch(r'[0-9a-f]{64}', key):
                raise ValueError('Invalid program ID')
            if key not in sources:
                raw = gzip.decompress((results / 'links' / (key+'.json.gz')).read_bytes())
                v, f = json.loads(raw)
                if remember((v, f)) != key:
                    raise ValueError('Program source mismatch in '+place)
            times[key] = max(times[key], row['duration'])
            if key not in keys:
                keys.append(key)

    # The smaller opening cast and the first saved objective share a set.
    locations['figtree'] = locations['tataka']
    locations['potters'] = locations['ayodhya']
    keys = sorted(sources)
    indexes = {key: i for i, key in enumerate(keys)}
    profiles = {
        place: [indexes[k] for k in sorted(row, key=lambda k: -times[k])]
        for place, row in sorted(locations.items())
    }
    raw = graphics.encode((sources[k] for k in keys), profiles)
    if not all(pair == sources[key] for pair, key in zip(graphics.read(raw), keys, strict=True)):
        raise ValueError('Non-identical program after compression')
    data = gzip.compress(revision.encode('ascii')+b'\n'+raw, mtime=0)
    print(len(profiles), 'entries,', len(keys), 'distinct programs,', len(data), 'bytes')
    return data


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('stage', type=Path)
    parser.add_argument('recordings', type=Path)
    parser.add_argument('--previous-page', type=Path, help='Reuse unchanged scenes after a route-only fix')
    parser.add_argument('--output', type=Path, default=graphics.CAMPAIGN)
    args = parser.parse_args()
    data = recorded(args.stage, args.recordings, args.previous_page)
    args.output.write_bytes(data)
