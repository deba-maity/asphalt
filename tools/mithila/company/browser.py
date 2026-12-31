"""Package original native scenes independently of the game's main export."""
import argparse
import json
from hashlib import sha256
from pathlib import Path
import shutil

from prepare import CACHE, GROUP, HERE, LIBRARY, ROSTER, digest_of, stage
from scene_codec import common_buffers, encode

OUTPUT = CACHE / 'streamed'


def prepare(engine):
    # Source generation still needs a project on fresh clones. Keep its
    # native scene links completely outside the web export's resource scan.
    project = CACHE / 'oven'
    scripts = project / 'mithila/space/company'
    scripts.mkdir(exist_ok=True, parents=True)
    (project/'project.godot').write_text('config_version=5\n', encoding='utf8')
    shutil.copyfile(LIBRARY/'channels.gd', scripts/'channels.gd')
    stage(engine, project, None)
    files = {f'{kind}-{key}': CACHE/kind/(key+'.scn')
             for key in ROSTER for kind in (['models', 'group'] if key in GROUP else ['models'])}
    OUTPUT.mkdir(exist_ok=True)
    index = OUTPUT / 'index.json'
    old = json.loads(index.read_text('utf8')) if index.is_file() else {}
    revision = sha256(digest_of(HERE/'scene_codec.py') + digest_of(Path(__file__))).hexdigest()
    inputs = {key: [path.stat().st_size, path.stat().st_mtime_ns] for key, path in files.items()}
    if old.get('revision') == revision and old.get('inputs') == inputs:
        manifest = old['assets']
    else:
        manifest = {}
    pending = [name for name in files if name not in manifest or any(
        not (OUTPUT/Path(c['file']).name).is_file() or digest_of(OUTPUT/Path(c['file']).name).hex() != c['hash']
        for c in manifest[name]['chunks'])]
    if pending:
        print('Indexing identical buffers across the campaign cast.', flush=True)
        common = common_buffers(files)
        for i, name in enumerate(pending, 1):
            if shutil.disk_usage(OUTPUT).free < 640 * 1024**2:
                raise OSError('Low disk space. The browser build will resume from the last finished group.')
            manifest[name] = encode(files[name], OUTPUT, common)
            if i % 6 == 0 or i == len(pending):
                update = OUTPUT/'index.new'
                update.write_text(json.dumps(dict(revision=revision, inputs=inputs, assets=manifest),
                                             separators=(',', ':')))
                update.replace(index)
                print(f'Browser cast {i}/{len(pending)}  {name}', flush=True)
    unique = {c['file']: c['length'] for p in manifest.values() for c in p['chunks']}
    print(f'{len(files)} scenes, {len(unique)} unique files, {sum(unique.values())} bytes.')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--engine', required=True, type=Path)
    prepare(parser.parse_args().engine.resolve())
