"""Optional Data Saver resources for the compact Web release."""
import hashlib
import json
import re
import struct
from pathlib import Path
from bundles import CRAFT, PARTS, LOCKS, STYLE_PARTS

# Packed heads use centimetre-scale expression deltas and are kept intact.
UNTOUCHED = ('rama-v2-face', 'sita-v2-pigment', 'skin-detail', 'title.', 'mango-bark.', 'expression', 'brocade')


def partition_craft(records, folder, release):
    """Keep an unsplit library unless the exact export has verified partitions."""
    index = folder/'craft.json'
    if not index.is_file():
        return
    manifest = json.loads(index.read_text(encoding='utf8'))
    directory = 'mithila/space/art/'
    source = records[directory+'kosala-craft.res'][0]
    if (hashlib.sha256(source).hexdigest() != manifest.get('source')
            or hashlib.sha256(CRAFT.read_bytes()).hexdigest() != manifest.get('config')
            or hashlib.sha256(release).hexdigest() != manifest.get('release')):
        raise ValueError('Outdated craft library. Export the Web project again.')
    assert set(manifest['files']) == {'kosala-craft.res', *PARTS}
    for name, digest in manifest['files'].items():
        file = folder/name
        assert file.resolve().parent == folder.resolve() and not file.is_symlink()
        data = file.read_bytes()
        assert hashlib.sha256(data).hexdigest() == digest
        records[directory+name] = (data, hashlib.md5(data).digest())


def partition_styles(records, folder, release):
    """Use only the same checked regional meshes that were imported into this release."""
    index = folder/'locks.json'
    if not index.exists():
        return
    source = 'mithila/space/kosala/kosala-locks.glb'
    manifest = json.loads(index.read_text(encoding='utf8'))
    imported = manifest['imported']
    if (hashlib.sha256(LOCKS.read_bytes()).hexdigest() != manifest.get('config')
            or hashlib.sha256(release).hexdigest() != manifest.get('release')
            or hashlib.sha256(records[imported][0]).hexdigest() != manifest.get('source')):
        raise ValueError('Outdated costume set. Export the Web project again.')
    assert set(manifest['files']) == set(STYLE_PARTS)
    assert imported.startswith('.godot/imported/kosala-locks.glb-')
    assert imported.encode() in records[source+'.import'][0]
    for name, digest in manifest['files'].items():
        file = folder/name
        assert file.resolve().parent == folder.resolve() and not file.is_symlink()
        data = file.read_bytes()
        assert hashlib.sha256(data).hexdigest() == digest
        records['mithila/space/kosala/'+name] = (data, hashlib.md5(data).digest())
    del records[imported]
    del records[source+'.import']


def smaller_mips(data, limit):
    """Keep complete, already imported Godot 4.7 mip levels and their colour flags."""
    if len(data) < 52 or data[:4] != b'GST2':
        return data
    version, width, height = struct.unpack_from('<III', data, 4)
    encoding, w, h, levels = struct.unpack_from('<IHHI', data, 36)
    if version != 1 or encoding != 2 or (w, h) != (width, height):
        return data
    start = 52
    while levels and max(w, h) > limit:
        length, = struct.unpack_from('<I', data, start)
        # This layout is specific to Godot's length-prefixed WebP mip chain.
        if data[start+4:start+8] != b'RIFF' or data[start+12:start+16] != b'WEBP':
            return data
        start += length+4
        w, h, levels = max(1, w//2), max(1, h//2), levels-1
    if start == 52 or start+16 >= len(data) or data[start+12:start+16] != b'WEBP':
        return data
    header = bytearray(data[:52])
    struct.pack_into('<II', header, 8, w, h)
    struct.pack_into('<HHI', header, 40, w, h, levels)
    return bytes(header)+data[start:]


def alternatives(records, folder):
    """Demand an exact source match before substituting any prepared mesh."""
    changed = {}
    for path, (data, _) in records.items():
        if not path.endswith('.ctex'):
            continue
        name = path.rsplit('/', 1)[-1]
        if any(key in name for key in UNTOUCHED):
            continue
        limit = 1024 if name.startswith(('sita-', 'wedding', 'hall.', 'road.')) else 512
        compact = smaller_mips(data, limit)
        if len(compact)+4096 < len(data):
            changed[path] = (compact, hashlib.md5(compact).digest())
    index = folder/'resources.json'
    if not index.exists():
        print('No prepared mesh set. Data Saver will only use smaller textures.')
        return changed
    shapes = json.loads(index.read_text(encoding='utf8'))
    for key, entry in shapes.items():
        name = Path(key).name
        assert key in records and re.fullmatch(r'[a-z0-9.-]+\.(scn|res)', name), key
        assert not name.endswith('-expressions.scn') and key not in changed, key
        assert entry['vertices'] <= entry['original_vertices'] and entry['vertices'] > 0
        original = records[key][0]
        if entry['source'] != hashlib.sha256(original).hexdigest():
            raise ValueError('Outdated mesh for '+key+'. Export the Web project again.')
        file = folder/name
        assert file.resolve().parent == folder.resolve() and not file.is_symlink()
        compact = file.read_bytes()
        assert len(compact) == entry['bytes'] < len(original) == entry['original_bytes']
        assert hashlib.sha256(compact).hexdigest() == entry['sha256']
        changed[key] = (compact, hashlib.md5(compact).digest())
    print('Verified', len(shapes), 'compact meshes and', len(changed)-len(shapes), 'texture mip chains')
    return changed
