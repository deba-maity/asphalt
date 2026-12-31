"""Adapt the Godot 4.7 no-threads glue for optional, exact WebGL reuse.

Keep the ordinary compilation path for every other source, driver and
transform-feedback program. Check the Emscripten ABI at export time.
"""
from pathlib import Path
from hashlib import sha256
import gzip
import json
import os
import subprocess
from tempfile import TemporaryDirectory

HERE = Path(__file__).resolve().parent
CAMPAIGN = HERE / 'campaign-programs.json.gz'
OPENINGS = ('menu', 'tataka', 'ayodhya', 'atri', 'wheel', 'road', 'ford',
            'city', 'janaka', 'wedding', 'drumsbelow')

# Emscripten looks up every program and shader through these handle tables.
# The warmed objects live on the same WebGL2 context. On a cache hit only
# the fresh, unused handle is retired. Its ID continues to name the linked
# program, with the same initial uniform bookkeeping as _glCreateProgram.
HOOKS = (
    ('GL.shaders[id]=GLctx.createShader(shaderType);return id',
     'GL.shaders[id]=GLctx.createShader(shaderType);if(GL.shaders[id])GL.shaders[id].ramayanaType=shaderType;return id'),
    ('GLctx.shaderSource(GL.shaders[shader],source)',
     'var old=GL.shaders[shader],prepared=old&&globalThis.ramayanaGraphics?.take(GLctx,old.ramayanaType,source);if(prepared){GL.shaders[shader]=prepared;GLctx.deleteShader(old)}else GLctx.shaderSource(old,source)'),
    ('GLctx.compileShader(GL.shaders[shader])',
     'if(!globalThis.ramayanaGraphics?.isCompiled(GL.shaders[shader]))GLctx.compileShader(GL.shaders[shader])'),
    ('GLctx.transformFeedbackVaryings(program,vars,bufferMode)',
     'program.ramayanaFeedback=true;GLctx.transformFeedbackVaryings(program,vars,bufferMode)'),
    ('program=GL.programs[program];GLctx.linkProgram(program);',
     'var id=program;program=GL.programs[id];var prepared=globalThis.ramayanaGraphics?.getProgram(GLctx,program);if(prepared){GLctx.deleteProgram(program);program=GL.programs[id]=prepared;program.name=id;program.maxUniformLength=program.maxAttributeLength=program.maxUniformBlockNameLength=0;program.uniformIdCounter=1}else GLctx.linkProgram(program);'),
)


def bridge(source):
    if 'GLctx.bindAttribLocation(' in source or 'GLctx.detachShader(' in source:
        raise ValueError('Review pre-link state in the new Web template')
    init = 'program.maxUniformLength=program.maxAttributeLength=program.maxUniformBlockNameLength=0;program.uniformIdCounter=1'
    if source.count(init) != 1:
        raise ValueError('Unexpected Godot Web program initializer')
    for before, after in HOOKS:
        if source.count(before) != 1:
            raise ValueError(f'Unexpected Web template at {before[:32]}')
        source = source.replace(before, after)
    return source


def encode(pairs, profiles=None):
    """Encode identical lines once. Keep all whitespace and source order."""
    lines = {}

    def runs(source):
        result = []
        for line in source.splitlines(True):
            n = lines.setdefault(line, len(lines))
            if result and result[-2] + result[-1] == n:
                result[-1] += 1
            else:
                result.extend((n, 1))
        return result

    # A short fingerprint lets the next scene avoid repeating work. Never
    # use it for program substitution, which requires complete source equality.
    programs = [[runs(v), runs(f), sha256((v+'\0'+f).encode()).hexdigest()[:20]]
                for v, f in pairs]
    bundle = [list(lines), programs]
    if profiles is not None:
        bundle.append(profiles)
    return json.dumps(bundle, separators=(',', ':')).encode('utf8')


def read(blob):
    lines, programs, *catalog = json.loads(blob)
    if not 0 < len(programs) < 4096 or not all(isinstance(s, str) for s in lines):
        raise ValueError('Unexpected graphics recipe')
    if catalog:
        profiles, = catalog
        for place, indexes in profiles.items():
            if not place or not indexes or len(indexes) != len(set(indexes)):
                raise ValueError('Empty or repeated program in ' + place)
            if any(i < 0 or i >= len(programs) for i in indexes):
                raise ValueError('Missing program in ' + place)

    def restore(runs):
        if not runs or len(runs) % 2:
            raise ValueError('Incomplete graphics source')
        parts = []
        for start, count in zip(runs[::2], runs[1::2]):
            if start < 0 or count < 1 or count > len(lines) - start:
                raise ValueError('Invalid graphics range')
            parts.extend(lines[start:start+count])
        source = ''.join(parts)
        if not source.startswith('#version 300 es'):
            raise ValueError('Expected Godot WebGL 2 output')
        return source

    for vertex, fragment, *_ in programs:
        yield restore(vertex), restore(fragment)


def register(config, directory: Path, pack):
    # An approved complete recording is a small, shared source dictionary.
    # Fall back to recording the openings if this export has different
    # shaders, compiler or engine. Never ship native driver cache binaries.
    if CAMPAIGN.is_file():
        with gzip.open(CAMPAIGN, 'rb') as archive:
            if archive.readline().strip() == version(config['engine']).encode('ascii'):
                data = archive.read()
                count = sum(1 for _ in read(data))
                label = 'graphics-campaign'
                dest = directory / 'graphics'
                dest.mkdir(parents=True, exist_ok=True)
                (dest/'campaign.json').write_bytes(data)
                config[label] = dict(pack(label, data), programs=count)
                return
    for entry in (*OPENINGS, 'field'):
        path = directory / 'graphics' / (entry + '.json')
        if not path.is_file():
            continue
        data = path.read_bytes()
        count = sum(1 for _ in read(data))
        label = 'graphics-' + entry
        config[label] = dict(pack(label, data), programs=count)


def version(engine):
    # The recorded pairs are only suggestions. A difference in any
    # actual source string still takes the standard compile path.
    digest = sha256(json.dumps(engine, sort_keys=True).encode())
    space = HERE.parents[2] / 'ramayana' / 'mithila' / 'space'
    paths = [HERE/'gather_graphics.cjs', Path(__file__), space/'company/road_portrait.gd']
    for path in paths + sorted(space.rglob('*.gdshader*')):
        if path.suffix in ('.gdshader', '.gdshaderinc', '.gd', '.cjs', '.py'):
            digest.update(path.read_bytes().replace(b'\r\n', b'\n'))
    return digest.hexdigest()


def save_recipes(source, target, revision):
    target.mkdir(exist_ok=True, parents=True)
    starts = {}
    for entry in OPENINGS:
        with gzip.open(source/(entry+'.json.gz'), 'rt', encoding='utf8') as file:
            rows = json.load(file)
        # Start expensive pairs early so short ones can run beside them.
        pairs = [(v,f) for _,v,f in sorted(rows, key=lambda r: -r[0])]
        starts[entry] = list(dict.fromkeys(pairs))
    # A checkpoint outside a recorded start gets only common programs.
    shared = set(starts['ayodhya']) & set(starts['atri'])
    starts['field'] = [row for row in starts['tataka'] if row in shared]
    for key, pairs in starts.items():
        blob = encode(pairs)
        if list(read(blob)) != pairs:
            raise ValueError('WebGL source changed while encoding '+key)
        (target/(key+'.json')).write_bytes(blob)
    (target/'version.txt').write_text(revision, encoding='ascii')


def refresh(config, directory, release, ledger):
    if 'graphics-campaign' in config:
        return False
    revision = version(config['engine'])
    target = directory/'graphics'
    marker = target/'version.txt'
    if (marker.is_file() and marker.read_text('ascii') == revision
            and all('graphics-'+key in config for key in (*OPENINGS,'field'))):
        return False
    # Do not store WebGL program binaries. They differ per device.
    with TemporaryDirectory(dir=directory) as temporary:
        subprocess.run(['node', HERE/'gather_graphics.cjs', release, ledger, temporary],
                       check=True, creationflags=subprocess.CREATE_NO_WINDOW if os.name == 'nt' else 0)
        save_recipes(Path(temporary), target, revision)
    return True
