"""Check and bundle Chapter I review media, separate from the playable ZIP."""
from pathlib import Path
from hashlib import sha256
from zipfile import ZipFile, ZIP_STORED, ZIP_DEFLATED
import argparse
import base64
import json
import re
import tempfile

ROOT = Path(__file__).resolve().parents[3]
EXPORT = ROOT / 'exports'
QA = EXPORT / 'ramayana-evidence'
CACHE = ROOT / 'tools/cache/cast16'
WINDOWS = EXPORT / 'Mithila-Windows.zip'
GALLERY = EXPORT / 'Mithila-Before-and-After.html'
WATCH = EXPORT / 'Mithila-Review.html'
REVIEW = EXPORT / 'Mithila-Review.zip'
MEDIA = ['Mithila-Cast-in-Motion.mp4', 'Mithila-Wedding-Comparison.mp4', 'Mithila-Wedding.mp4',
         'Mithila-Cast-Comparison.mp4']
README = """Faces of Mithila

Extract the files together. The pictures and movies play offline.

Mithila-Review.html
Start here in your browser. Choose a character, switch between the updated game and the side-by-side view, or open Full wedding. Use Dialogue below video to show the spoken lines under the picture. For the picture gallery, select Compare 28 pictures.

Mithila-Before-and-After.html
Open in a browser to compare 28 scenes. Use the arrows to change scenes and B to switch between builds. Select an image for the larger view. The labels show the internal render size after adaptive scaling.

Mithila-Cast-in-Motion.mp4
Six moments from the game in story order. The player controls, dialogue and music come from the game. Use the chapter markers to jump between characters if your video player supports them.

Mithila-Cast-Comparison.mp4
Watch the same six exchanges side by side. Each pair starts at a common dialogue cue. Both recordings keep their original speed and in-game camera. The revised game provides the sound. Walking to a speaker takes a different amount of time in each build, so the comparison includes a shorter approach.

Mithila-Wedding-Comparison.mp4
The old and new wedding run side by side. Audio comes from the revised version. Each recording runs at its original speed, so the exact frames and cut times can differ slightly.

Mithila-Wedding.mp4
The updated wedding by itself.

Play Chapter I in the browser at https://deba-maity.github.io/asphalt/ramayana/
For the offline Windows game, use the separate Mithila-Windows.zip.
"""


def digest(path):
    sha = sha256()
    with path.open('rb') as src:
        for block in iter(lambda: src.read(1048576), b''):
            sha.update(block)
    return sha.hexdigest()


def record(path):
    return dict(bytes=path.stat().st_size, sha256=digest(path))


def read(name):
    return json.loads((QA / (name+'.json')).read_text(encoding='utf8'))


def windows():
    inventory = {}
    for line in (QA/'cast-windows.sha256').read_text().splitlines():
        sha, subpath = line.split('  ')
        assert digest(EXPORT/subpath) == sha, subpath
        inventory[subpath] = sha
    assert inventory.pop(WINDOWS.name) == digest(WINDOWS)
    with ZipFile(WINDOWS) as package:
        assert set(package.namelist()) == set(inventory)
        for relative, expected in inventory.items():
            with package.open(relative) as src:
                h = sha256()
                for block in iter(lambda: src.read(1048576), b''):
                    h.update(block)
                assert h.hexdigest() == expected
    print('Windows archive verified', WINDOWS.stat().st_size)


def comparisons(reference='cast-original-uhd', latest='cast-12h'):
    contents = GALLERY.read_text(encoding='utf8')
    node = re.search('<script id="data" type="application/json">(.*?)</script>', contents, re.S)
    rows = json.loads(node[1])
    assert len(rows) == 28 and len({row['key'] for row in rows}) == 28
    counts = {}
    for row in rows:
        key = row['key']
        for build, label in [('early', reference), ('late', latest)]:
            exported = base64.b64decode(row[build]['frame'], validate=True)
            path = QA / label / (key+'.jpg')
            assert exported == path.read_bytes(), key
        counts[row['group']] = counts.get(row['group'], 0)+1
    print('Verified both complete frames of all 28 comparisons')
    return counts


def archive():
    files = [WATCH,GALLERY]+[EXPORT / name for name in MEDIA]
    player = WATCH.read_text(encoding='utf8')
    assert '[[MOTION]]' not in player and all(file.name in player for file in files[1:])
    assert len(read('cast-playback')) == 4
    player_check = read('cast-player')
    assert not player_check['errors'] and player_check['captions']==60 and player_check['chapters']==24
    summary = {path.name: record(path) for path in files}
    movie = read('cast-movie')
    reel = read('cast-reel')
    assert len(reel['chapters']) == 6
    paired = read('cast-paired')
    assert [s['id'] for s in paired['chapters']] == [s['id'] for s in reel['chapters']]
    for media, result in zip(MEDIA, [reel['video'], movie['comparison'], movie['wedding'], paired['video']], strict=True):
        assert summary[media]['bytes'] == result['bytes']
        assert result['seconds'] > 50 and result['audio_peak_db'] > -30
    with tempfile.TemporaryDirectory(dir=CACHE) as work:
        draft = Path(work) / REVIEW.name
        with ZipFile(draft, 'w') as package:
            package.writestr('Read me.txt', README, compress_type=ZIP_DEFLATED)
            for path in files:
                package.write(path, arcname=path.name, compress_type=ZIP_DEFLATED if path.suffix=='.html' else ZIP_STORED)
        with ZipFile(draft) as package:
            assert package.read('Read me.txt').decode() == README
            for name, source in summary.items():
                assert sha256(package.read(name)).hexdigest() == source['sha256']
        draft.replace(REVIEW)
    summary[REVIEW.name] = record(REVIEW)
    print('Review archive verified', REVIEW.stat().st_size)
    return summary


def validate_live():
    target = read('cast-public-manifest')
    responses = read('cast-live')
    assert len(responses) == len(target) == 36 and set(responses) == set(target)
    for path, unique in target.items():
        assert responses[path]['code'] == 200
        assert all(responses[path][key] == value for key, value in unique.items()), path
        assert record(EXPORT/'ramayana-pages-compact'/path) == unique
    for label in ['cast-online-final','cast-online-desktop']:
        assert not read(label+'/errors')
        entries=read(label+'/release')
        names = [entry['id'] for entry in entries]
        assert names[-3:] == ['first-step', 'continue', 'after-reload']
        saved = [re.findall(r'"(?:area|leg|x|z)": [^,\r\n]*', entries[i]['stored']) for i in [-3,-1]]
        assert saved[0] == saved[1] and len(saved[0])>=4
    assert not read('cast-rotate-final/errors')
    assert all((QA/'cast-rotate-final'/(file+'.jpg')).is_file() for file in ['opening-resume','ford-resume','map','hd','recovered'])
    print('Published release verified', target['index.html']['sha256'][:16])
    return dict(url='https://deba-maity.github.io/asphalt/ramayana/', index=target['index.html'],
                files=len(target), bytes=sum(src['bytes'] for src in target.values()))


if __name__ == '__main__':
    cli = argparse.ArgumentParser()
    cli.add_argument('--windows', action='store_true')
    cli.add_argument('--gallery', action='store_true')
    cli.add_argument('--live', action='store_true')
    options = cli.parse_args()
    all_checks = not any(vars(options).values())
    if all_checks or options.windows:
        windows()
    if all_checks or options.gallery:
        images = comparisons()
    if all_checks or options.live:
        live = validate_live()
    if all_checks:
        exports = archive()
        exports[WINDOWS.name] = record(WINDOWS)
        report = dict(web=live, downloads=exports, pictures=images,
                      repeated_scene=read('cast-dusk-summary'), trial=read('cast-cut-summary'),
                      release_checks={'compass': read('cast-music-touch/measured'), 'media': read('cast-playback'),
                                      'player':read('cast-player'), 'compass_desktop':read('cast-music-hd/measured'),
                                      'cast':read('cast-reel'), 'paired':read('cast-paired'),
                                      'ceremony':read('cast-movie')},
                      runs={key:read(key+'-result') for key in [
                          'cast-final-west','cast-final-east','cast-final-quick','cast-east']})
        (QA / 'cast-delivery.json').write_text(json.dumps(report, indent=2)+'\n')
        print('Saved cast-delivery.json')
