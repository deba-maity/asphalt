"""Lossless browser transport for the pinned Godot 4.7 binary scenes.

Keep every subresource exactly as authored. The only container change is
from Godot's block-compressed RSCC to its uncompressed RSRC header. Address
identical buffers once across costumes, then use reversible integer filters
to bring repeated values within the browser gzip decoder's history window.
"""
from collections import defaultdict
import gzip
from hashlib import sha256
from pathlib import Path
import struct

import numpy as np

try:
    from compression import zstd  # Python 3.14+
except ImportError:
    import zstandard as zstd


def scene(path):
    data = memoryview(path.read_bytes())
    signature, codec, block, length = struct.unpack_from('<4sIII', data)
    if signature != b'RSCC' or codec != 2 or not block:
        raise ValueError(f'Unexpected compression in {path}')
    count = length // block + 1
    sizes = struct.unpack_from(f'<{count}I', data, 16)
    position = 16 + count * 4
    result = bytearray(b'RSRC')
    for size in sizes:
        result.extend(zstd.decompress(data[position:position + size]))
        position += size
    if len(result) != length + 4 or data[position:] != b'RSCC' or result[-4:] != b'RSRC':
        raise ValueError(f'Incomplete scene {path}')

    # Check the precise binary version before editing container offsets.
    header = struct.unpack_from('<6I12sQIQ', result, 4)
    if header != (0, 0, 4, 7, 6, 12, b'PackedScene\0', 0, 3, 0xffffffffffffffff):
        raise ValueError(f'Unrecognised Godot scene header in {path}')
    pos = 104  # flags and reserved words at the end of the fixed header
    def u32():
        nonlocal pos
        value = struct.unpack_from('<I', result, pos)[0]
        pos += 4
        return value

    def skip_string():
        nonlocal pos
        length = u32()
        pos += length

    for _ in range(u32()):
        skip_string()
    if u32() != 0:
        raise ValueError(f'{path} references an external resource')
    table = []
    for _ in range(u32()):
        skip_string()
        offset = struct.unpack_from('<Q', result, pos)[0] + 4
        struct.pack_into('<Q', result, pos, offset)
        table.append(offset)
        pos += 8
    if not table or pos != table[0] or sorted(set(table)) != table or table[-1] >= len(result):
        raise ValueError(f'Invalid subresource directory in {path}')
    return result, table


# String dictionary keys followed by a Godot PackedByteArray. There is no
# guessing of pointers, and every filter round-trips arbitrary input bytes.
KEYS = {s: struct.pack('<II', 5, len(s) + 1) + s.encode() + b'\0' + struct.pack('<I', 31)
        for s in ('vertex_data', 'attribute_data', 'index_data', 'skin_data', 'blend_shapes', 'data')}


def buffers(data, table):
    for begin, end in zip(table, table[1:] + [len(data)]):
        kind = data[begin+4:begin+4+struct.unpack_from('<I', data, begin)[0]]
        if kind not in (b'Image\0', b'ArrayMesh\0'):
            continue
        rows = []
        for key, prefix in KEYS.items():
            if (kind == b'Image\0') != (key == 'data'):
                continue
            pos = begin
            while (p := data.find(prefix, pos, end)) != -1:
                at = p + len(prefix) + 4
                size = struct.unpack_from('<I', data, at - 4)[0]
                pos = at + size
                if pos > end:
                    raise ValueError('Buffer outside its containing resource')
                if size >= 8192:
                    rows.append((at, size, key))
        previous = begin
        base, stride = 0, 0
        for at, size, key in sorted(rows):
            if at < previous:
                raise ValueError('Overlapping buffer ranges')
            previous = at + size
            if key == 'vertex_data':
                base, stride = at, size
            yield at, size, key, base, stride


def shared_key(data, row):
    pos, size, kind, base, stride = row
    digest = sha256(kind.encode())
    if kind == 'blend_shapes':
        digest.update(memoryview(data)[base:base+stride])
    digest.update(memoryview(data)[pos:pos+size])
    return digest.digest()


def common_buffers(files):
    owners = defaultdict(set)
    lengths = {}
    for role, path in files.items():
        data, table = scene(path)
        for row in buffers(data, table):
            key = shared_key(data, row)
            owners[key].add(role)
            lengths[key] = row[1]
    # A set of small ornaments shared by the same roles fits into one
    # request. Leave isolated pieces in their owner to avoid tiny requests.
    groups = {k: tuple(sorted(group)) for k, group in owners.items() if len(group) > 1}
    totals = defaultdict(int)
    for key, group in groups.items():
        totals[group] += lengths[key]
    return {k: group for k, group in groups.items() if totals[group] >= 65536}


def planes(words, rows):
    """Keep X, Y, Z and each packed normal component in its own byte lanes."""
    points = words.size // (5 * rows)
    matrix = words.reshape(rows, points * 5)
    positions = matrix[:, :3*points].reshape(-1, 3)
    directions = matrix[:, 3*points:].reshape(-1, 2)
    return (positions.view('u1').T.tobytes() + directions.view('u1').T.tobytes())


def predict(data, row):
    """Use modular arithmetic on raw words, never float rounding or resampling."""
    at, size, key, base, stride = row
    source = memoryview(data)[at:at+size]
    if key == 'blend_shapes' and stride and not (size % stride or stride % 4):
        reference = np.frombuffer(data, '<u4', stride//4, base)
        values = np.frombuffer(source, '<u4').reshape((-1, stride//4))
        # Process morphs before their neutral buffer is transformed.
        words = values - reference
        mode = 8 if stride % 20 == 0 else 1
    elif key == 'vertex_data' and not size % 20:
        # Consecutive positions use three words, normals + tangents two.
        # This is a predictor only. Any vertex layout decodes bit-for-bit.
        n = size // 20
        values = np.frombuffer(source, '<u4')
        words = values.copy()
        words[3:3*n] -= values[:3*n-3]
        words[3*n+2:] -= values[3*n:-2]
        mode = 7
    elif key == 'index_data' and not size % 2:
        values = np.frombuffer(source, '<u2')
        mode = 3
        # Wide index buffers interleave low words and mostly zero high
        # words. This choice only affects compression, not the index type.
        if not size % 4 and values[1::2].max() < 128:
            values = np.frombuffer(source, '<u4')
            mode = 6
        words = values.copy()
        words[1:] -= values[:-1]
    elif key == 'skin_data' and not size % 16:
        # Group each joint ID and weight by channel for the compressor.
        source[:] = np.frombuffer(source, 'u1').reshape((-1, 16)).T.tobytes()
        return struct.pack('<5I', 5, at, size, base, stride)
    elif key in ('skin_data', 'attribute_data') and not size % 4:
        words = np.frombuffer(source, '<u4')
        mode = 4
    else:
        return None
    if mode in (7, 8):
        source[:] = planes(words, size // stride if mode == 8 else 1)
    else:
        source[:] = words.view('u1').reshape((-1, words.itemsize)).T.tobytes()
    return struct.pack('<5I', mode, at, size, base, stride)


def transfer(directory, payload, destinations):
    compressed = gzip.compress(payload, compresslevel=5, mtime=0)
    digest = sha256(compressed).hexdigest()
    name = 'actor-' + digest[:32] + '.bin'
    dest = directory / name
    if not dest.exists() or sha256(dest.read_bytes()).hexdigest() != digest:
        temp = dest.with_suffix('.pending')
        temp.write_bytes(compressed)
        temp.replace(dest)
    return dict(file='packs/' + name, hash=digest, type='gzip', out=len(payload),
                length=len(compressed), spans=destinations)


def chunks(directory, data, spans, block=4*1024*1024):
    payload = bytearray()
    destinations = []
    for at, size in spans:
        while size:
            count = min(block-len(payload), size)
            payload.extend(memoryview(data)[at:at+count])
            destinations.extend((at, count))
            at += count
            size -= count
            if len(payload) == block:
                yield transfer(directory, payload, destinations)
                payload = bytearray()
                destinations = []
    if payload:
        yield transfer(directory, payload, destinations)


def encode(path: Path, directory: Path, common):
    data, table = scene(path)
    decoded = sha256(data).hexdigest()
    length = len(data)
    fields = list(buffers(data, table))
    grouped = defaultdict(list)
    private = []
    start = 0
    for row in fields:
        key = shared_key(data, row)
        if key in common:
            offset, size = row[:2]
            grouped[common[key]].append((key, offset, size))
            if offset > start:
                private.append((start, offset-start))
            start = offset + size
    # The inverse filter list follows the scene. It never enters Godot.
    for row in reversed(fields):
        meta = predict(data, row)
        if meta:
            data.extend(meta)
    private.append((start, len(data)-start))
    parts = list(chunks(directory, data, private))
    for group in sorted(grouped):
        parts.extend(chunks(directory, data, [(a, b) for _, a, b in sorted(grouped[group])]))
    return dict(length=len(data), sceneSize=length, decoded=decoded, chunks=parts,
                transfer=sum(part['length'] for part in parts))
