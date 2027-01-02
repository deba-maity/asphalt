"""Build cast scenes entirely from tracked sources. No gallery or studio GLBs required."""
import argparse
from concurrent.futures import ThreadPoolExecutor
from functools import cache
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
STUDIO = ROOT / 'exports/Cast-Refinement-28/Source'
GAME = ROOT / 'ramayana'
SPACE = GAME / 'mithila/space'
LIBRARY = SPACE / 'company'
CACHE = ROOT / 'tools/cache/campaign-cast'
ROSTER = json.loads((LIBRARY / 'roster.json').read_text('utf-8'))
NO_WINDOW = getattr(subprocess, 'CREATE_NO_WINDOW', 0)
GROUP = set("""
    Guest01 Guest02 Guest03 Guest04 Guest05 Guest06 Guest07 PalaceGuard
    ThirdClaimant Ketu Charioteer Mourner WaterPriest Ruma
    StallKeeper WaterBearer GarlandMaker BannerBearer GateSentry WeddingPriest
    Refugee FestivalDrummer Footman01 Footman02 Footman03 HermitageLancer
    HermitageSlinger HermitageShield ChariotGuard RakshasaArcher RakshasaCaptain
    RakshasaSpearman VanaraScout VanaraWorker VanaraWarrior SiegeDrummer SpearGuard
    Shyenagami Prithugriva Yajnashatru Vihangama Durjaya Karaviraksha Parusha
    Kalakarmuka Hemamali Mahamali Sarpasya Rudhiraksha Narantaka Devantaka
""".split())


def render_source(name):
    """Isolate the two atelier modules, which have intentionally different bind data."""
    info = ROSTER[name]
    if info['kind'] == 'principal' or info.get('lead'):
        sys.path.insert(0, str(STUDIO / 'Principals'))
        from make import build
        build(name)
    else:
        sys.path.insert(0, str(STUDIO))
        from build import assemble, catalogue
        role = next(r for r in catalogue() if r['name'] == name)
        assemble(role)
    # Record the actual generator modules used by each costume, including
    # conditional imports from the other atelier. Editing a cuff shouldn't
    # trigger another full day's cast build on every development machine.
    files = {Path(module.__file__).resolve() for module in tuple(sys.modules.values())
             if getattr(module, '__file__', None)}
    scripts = sorted(p.relative_to(STUDIO).as_posix() for p in files if p.is_relative_to(STUDIO))
    target = Path(os.environ['RAMAYANA_CAST_OUTPUT']) / (name + '.json')
    target.write_text(json.dumps(scripts), encoding='utf-8')


@cache
def digest_of(path):
    digest = hashlib.sha256()
    with path.open('rb') as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b''):
            digest.update(block)
    return digest.digest()


def script_revision(scripts):
    if not scripts:
        return None
    digest = hashlib.sha256()
    for item in scripts:
        script = (STUDIO / item).resolve()
        if not script.is_relative_to(STUDIO) or not script.is_file():
            return None
        digest.update(item.encode())
        digest.update(digest_of(script))
    return digest.hexdigest()


# Environment light maps are selected by the scene loaders. None of
# these textures goes into a cast mesh. Repainting the ground otherwise
# re-runs every costume build during a local scenery import.
def site_lighting(path):
    if path.parent != SPACE / 'art' or path.suffix != '.webp':
        return False
    return path.stem in {
        'promise-city', 'promise-court', 'promise-ford', 'promise-kosala-kosala',
        'promise-kosala-saket', 'courtyard-light', 'mandapa-light', 'road-light', 'ashoka-garden',
        'ashoka-fallen', 'indrajit-wood', 'kosala-lattice', 'lanka-gallery', 'roof-moon', 'vault-moon', 'cloud-depth',
        'lower-street', 'lower-procession', 'lower-assembly',
        'war-camp', 'war-wall', 'war-tents', 'war-dawn', 'war-suvela', 'war-front', 'war-watch',
        'rites-landing', 'wheel-path', 'red-bank', 'sal-hollow', 'honey-run', 'column-road', 'hill-home', 'launchcourt', 'vigil-path', 'homegrove',
        'flight-grove',
        'air-delta', 'air-inland', 'air-passage', 'air-court', 'air-memory',
        'rain-track',
        'thorn-road',
        'sage-path',
        'five-figs',
        'silk-road',
        'watcher-road',
        'pampa-shore', 'old-mooring',
        'guha-bank', 'tamasa-ford', 'craft-yard', 'fifth-gate', 'two-streams',
    } or path.stem.startswith('clearing-')


# The last two pre-split cook runs included seven environmental light
# maps in their digest. Recreate those digests with today's actual mesh,
# animation, material and script inputs. Any genuine cast change still
# invalidates the old record. Never trust scene counts or dates alone.
LEGACY_LIGHTS = {
    'courtyard-light': 'ed0301dac04fe9246318f306d35d400c6d70043d3de1da2e53efdd5f2a45acb0',
    'promise-city': 'a7782dd5abfb0c152b6fec80dbc25c9f0f82c20f01f9256888148ef6d93987e8',
    'promise-court': '13a9f4f0ce1dd18222ae56ad064dfe17493ff5738735325438e6e62db4f46f33',
    'promise-ford': '890fceb60639051e326d4a299fa0d1b416f8d7892cc4f58fa2f292edda71cb0c',
    'promise-kosala-kosala': '8f6a9d0ee49636ccf6087c80cb09e0360502b8f2dcc9327d776332b754011f8c',
    'promise-kosala-saket': 'fa2dd658344aa1488da3f7f1e1479564fee2de0efd821c438254eae4a209894c',
    'road-light': '9812c4a3545211905ec682a1006aebf13e35caa0785fadfeda653756abaa5185',
}
CITY_REBAKE = '675769e884f71c3de7903232f1f9f158cb28ab3fdc513dd6c9bb779d0fcbea3a'


def matches_legacy_cast(revision):
    if not revision:
        return False
    for city in (LEGACY_LIGHTS['promise-city'], CITY_REBAKE):
        old = dict(LEGACY_LIGHTS, **{'promise-city': city})
        lights = {SPACE / 'art' / (k + '.webp'): bytes.fromhex(v) for k, v in old.items()}
        if fingerprint(lights) == revision:
            return True
    return False


def fingerprint(legacy_lights=None):
    # Do not read generated models, cached imports, studio screenshots or user saves.
    files = [HERE / 'bake.gd', LIBRARY / 'channels.gd',
             LIBRARY / 'roster.json', ROOT / 'engine-version.json']
    files.extend([STUDIO / 'humans.txt', STUDIO / 'companions.txt'])
    # The lead costumes draw from their own bind meshes, silk maps and
    # captured poses. Updating those files doesn't change the game originals.
    for inputs in (STUDIO / 'Fittings', STUDIO / 'Principals/Origin', STUDIO / 'Principals/Movement'):
        files.extend(f for f in inputs.rglob('*') if f.is_file() and f.suffix != '.pyc')
    for folder in (SPACE, GAME / 'actors'):
        files.extend(f for f in folder.rglob('*')
                     if f.suffix in {'.glb', '.webp', '.png', '.jpg'} and not site_lighting(f))
    if legacy_lights:
        files.extend(legacy_lights)
    digest = hashlib.sha256()
    # A change to group membership only requires the new group scenes.
    import inspect
    digest.update(inspect.getsource(render_source).encode('utf-8'))
    digest.update(inspect.getsource(bake_batch).encode('utf-8'))
    for path in sorted(files):
        digest.update(path.relative_to(ROOT).as_posix().encode())
        digest.update(legacy_lights[path] if legacy_lights and path in legacy_lights else digest_of(path))
    return digest.hexdigest()


def write_record(record):
    temp = CACHE / 'index.new'
    temp.write_text(json.dumps(record, indent=1), encoding='utf-8')
    temp.replace(CACHE / 'index.json')


def expose(source, destination):
    if destination.exists() and destination.samefile(source):
        return False
    temp = destination.with_suffix('.pending')
    temp.unlink(missing_ok=True)
    try:
        os.link(source, temp)
    except OSError:
        shutil.copyfile(source, temp)
    temp.replace(destination)
    return True


def bake_batch(engine, project, names, models, manifest):
    # Temp directory is a sibling of the scene cache. Replace a cached scene
    # only after the artist's generator and the native Godot import both pass.
    with tempfile.TemporaryDirectory(dir=CACHE, prefix='fitting-') as tmp:
        work = Path(tmp)
        env = dict(os.environ, RAMAYANA_CAST_OUTPUT=tmp, CAST_ROOT=str(GAME),
                   OPENBLAS_NUM_THREADS='1', PYTHONDONTWRITEBYTECODE='1')
        def generate(key):
            subprocess.run([sys.executable, '-B', __file__, '--generate', key], cwd=ROOT,
                           env=env, creationflags=NO_WINDOW, check=True)
            return work / (key + '.glb')

        with ThreadPoolExecutor(max_workers=min(3, max(1, (os.cpu_count() or 2) // 2))) as pool:
            paths = list(pool.map(generate, names))
        log = CACHE / 'bake.log'
        result = subprocess.run([engine, '--headless', '--audio-driver', 'Dummy', '--path', project,
                                 '--log-file', log, '--script', HERE / 'bake.gd', '--', *paths],
                                env=env, cwd=ROOT, creationflags=NO_WINDOW, stdout=subprocess.PIPE,
                                stderr=subprocess.STDOUT)
        if result.returncode or b'ERROR:' in result.stdout:
            raise RuntimeError(result.stdout.decode('utf-8', errors='replace'))
        for key in names:
            target = models / (key + '.scn')
            scene = work / target.name
            if scene.stat().st_size < 1024:
                raise ValueError(f'Incomplete campaign scene for {key}')
            scene.replace(target)
            scripts = json.loads((work / (key + '.json')).read_text('utf-8'))
            manifest[key] = dict(size=target.stat().st_size, scripts=scripts, code=script_revision(scripts))


def make_groups(engine, project, names, manifest):
    directory = CACHE / 'group'
    directory.mkdir(exist_ok=True)
    destination = project / 'mithila/space/company/group'
    destination.mkdir(parents=True, exist_ok=True)
    revision = digest_of(HERE / 'group.gd').hex()
    models = [key for key in names if key in GROUP]
    todo = []
    for key in models:
        path = directory / (key + '.scn')
        if (manifest[key].get('group') != revision or not path.is_file()
                or path.stat().st_size != manifest[key].get('group_size')):
            todo.append(key)
    for i in range(0, len(todo), 6):
        with tempfile.TemporaryDirectory(dir=CACHE, prefix='crowd-') as tmp:
            keys = todo[i:i+6]
            paths = ['res://mithila/space/company/models/' + k + '.scn' for k in keys]
            result = subprocess.run([engine, '--headless', '--audio-driver', 'Dummy', '--path', project,
                                     '--log-file', CACHE / 'group.log', '--script', HERE / 'group.gd', '--', *paths],
                                    env=dict(os.environ, RAMAYANA_CAST_OUTPUT=tmp), cwd=ROOT,
                                    creationflags=NO_WINDOW, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
            if result.returncode or b'ERROR:' in result.stdout:
                raise RuntimeError(result.stdout.decode('utf-8', errors='replace'))
            for key in keys:
                work = Path(tmp) / (key + '.scn')
                if work.stat().st_size < 1024:
                    raise ValueError(f'Incomplete group scene for {key}')
                manifest[key].update(group=revision, group_size=work.stat().st_size)
                work.replace(directory / work.name)
            print(f'Group scenes {i+len(keys)}/{len(todo)}', flush=True)
    return sum(expose(directory / (k + '.scn'), destination / (k + '.scn')) for k in models)


def stage(engine, project, requested):
    models = CACHE / 'models'
    models.mkdir(parents=True, exist_ok=True)
    destination = project / 'mithila/space/company/models'
    destination.mkdir(parents=True, exist_ok=True)
    index = CACHE / 'index.json'
    saved = json.loads(index.read_text('utf-8')) if index.exists() else {}
    print('Setup | Checking cached character models and animation inputs...', flush=True)
    revision = fingerprint()
    if saved.get('revision') != revision:
        if matches_legacy_cast(saved.get('revision')):
            print('Setup | Lighting assets changed. Reusing verified character builds.', flush=True)
            saved['revision'] = revision
        else:
            saved = {'revision': revision, 'scenes': {}}
    manifest = saved['scenes']
    names = requested or list(ROSTER)
    todo = []
    for key in names:
        scene = models / (key + '.scn')
        entry = manifest.get(key, {})
        if (not scene.is_file() or scene.stat().st_size != entry.get('size')
                or not entry.get('code') or entry['code'] != script_revision(entry['scripts'])):
            todo.append(key)
    print(f'Setup | {len(names)-len(todo)}/{len(names)} character models current.', flush=True)
    if todo:
        print(f'Preparing {len(todo)} campaign designs. Allow up to an hour or more for the first setup.', flush=True)
        for start in range(0, len(todo), 4):
            group = todo[start:start + 4]
            bake_batch(engine, project, group, models, manifest)
            write_record(saved)
            print(f'Cast {start + len(group)}/{len(todo)}  ' + ', '.join(group), flush=True)
    changed = 0
    for key in names:
        name = key + '.scn'
        changed += expose(models / name, destination / name)
    changed += make_groups(engine, project, names, manifest)
    write_record(saved)
    if changed:
        print(f'Staged {changed} campaign character scenes.')
        (project.parent / 'cast-changed').touch()
    return changed


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--engine', type=Path)
    parser.add_argument('--project', type=Path)
    parser.add_argument('--only', nargs='+', choices=ROSTER)
    parser.add_argument('--generate', choices=ROSTER, help=argparse.SUPPRESS)
    args = parser.parse_args()
    if args.generate:
        if 'RAMAYANA_CAST_OUTPUT' not in os.environ:
            parser.error('A private working directory is required')
        render_source(args.generate)
    elif args.engine and args.project:
        stage(args.engine.resolve(), args.project.resolve(), args.only)
    else:
        parser.error('Expected --engine and --project')
