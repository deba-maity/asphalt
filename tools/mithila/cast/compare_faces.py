"""Check the sparse WebGL face data against Godot's full desktop shapes.

Read the packed arrays from compare_faces.gd and the 60 Hz performance weights
from verify_speech.gd. This measures the morph representation itself, before
lighting, rasterization, browser scaling or temporal sampling of the game.
"""
import argparse
import json
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[3]
EVIDENCE = ROOT / 'exports/ramayana-evidence'
CACHE = ROOT / 'tools/cache/cast16/expressions'


def unit(x):
    size = np.sqrt(np.einsum('...k,...k->...', x, x))
    return x / np.maximum(size[..., None], 1.e-10)


def angle(x, y):
    # Chord length avoids catastrophic cancellation in acos(dot(u,v)).
    v = unit(x) - unit(y)
    return float(np.degrees(2 * np.arcsin(min(1., np.sqrt(np.einsum('...k,...k->...', v, v).max()) / 2))))


def read(path, info):
    n = info['count']
    with path.open('rb') as f:
        uv2 = np.fromfile(f, '<f4', count=2*n).reshape((n, 2))
        pixels = np.fromfile(f, '<f2', count=info['height']*768*4).reshape((-1, 12)).astype('<f4')
        frames = np.fromfile(f, '<f4').reshape((30, 10*n))
    values = np.concatenate((frames[:, :3*n].reshape(30, n, 3),
                             frames[:, 3*n:6*n].reshape(30, n, 3),
                             frames[:, 6*n:].reshape(30, n, 4)), axis=2)
    assert np.all(uv2 == np.trunc(uv2))
    offset, length = uv2.astype(int).T
    assert length.min() >= 0 and length.max() <= 28
    assert np.array_equal(offset, np.cumsum(length) - length)
    indices = np.repeat(np.arange(n), length)
    # Coordinates used by the WebGL shader for three adjacent RGBA texels.
    record = np.arange(len(indices))
    coords = ((record >> 8) * 768 + (record & 255)*3)//3
    data = pixels[coords]
    channel = data[:, 3].astype(int)
    assert (channel == data[:, 3]).all() and channel.min() >= 0 and channel.max() < 28
    assert np.unique(indices * 28 + channel).size == len(channel)
    web = np.zeros_like(values[2:])
    # Mirror the GPU including the rest-axis contribution stored in normal.w.
    scale = info.get('scale', 1.)
    data[:, 4:7] += data[:, 11:12] * values[1, indices, 6:9]
    web[channel, indices] = data[:, [0, 1, 2, 8, 9, 10, 4, 5, 6, 7]] / scale
    assert np.isfinite(values).all() and np.isfinite(web).all()
    return values, web, len(indices)


def compare(directory, role, info):
    n = info['count']
    original, web, records = read(directory / (role + '-faces.bin'), info)
    weights = np.fromfile(directory / (role + '-mouth.bin'), '<f4').reshape(-1, 28)
    assert np.isfinite(weights).all() and len(weights) > 0
    # Also exercise neutral and isolated extremes for every authored channel.
    cases = np.vstack((np.zeros((1, 28), 'f'), np.eye(28, dtype='f'), weights))
    desktop = (original[2:] - original[0]).reshape(28, -1)
    web = web.reshape(28, -1)
    peak = normal = tangent = total = 0.
    at = None
    parity = 0
    for start in range(0, len(cases), 32):
        group = cases[start:start+32]
        a = original[0] + (group @ desktop).reshape(-1, n, 10)
        b = original[1] + (group @ web).reshape(-1, n, 10)
        err = (a[:, :, :3] - b[:, :, :3]) * 1000
        d2 = np.einsum('ijk,ijk->ij', err, err)
        total += float(d2.sum(dtype=np.float64))
        if d2.max() > peak:
            peak = float(d2.max())
            i, j = np.unravel_index(np.argmax(d2), d2.shape)
            at = [int(start + i), int(j)]
        normal = max(normal, angle(a[:, :, 3:6], b[:, :, 3:6]))
        tangent = max(tangent, angle(a[:, :, 6:9], b[:, :, 6:9]))
        parity += int(np.count_nonzero(np.sign(a[:, :, 9]) != np.sign(b[:, :, 9])))
    result = dict(vertices=n, records=records, channels=len(info['channels']), dialogue_frames=len(weights),
                  tests=len(cases)*n, max_mm=round(peak**.5, 7), rms_mm=round((total/(len(cases)*n))**.5, 7),
                  max_normal_deg=round(normal, 6), max_tangent_deg=round(tangent, 6),
                  parity_errors=parity, worst_case_and_vertex=at)
    log = directory / (role + '-dialogue.log')
    if log.exists():
        data = log.read_bytes()
        encoding = 'utf-16' if data[:2] in (b'\xff\xfe', b'\xfe\xff') else 'utf-8-sig'
        lines = data.decode(encoding).splitlines()
        rates = [json.loads(s.split('CAST_VOICE ', 1)[1]) for s in lines if 'CAST_VOICE ' in s]
        assert [s['rate'] for s in rates] == [20, 24, 30, 45, 60, 90]
        assert rates[4]['count'] == len(weights)
        result['speech'] = rates
    return result


def main():
    cli = argparse.ArgumentParser()
    cli.add_argument('--directory', type=Path, default=CACHE)
    cli.add_argument('--role')
    options = cli.parse_args()
    index = json.loads((options.directory / 'cast-morphs.json').read_text())
    status = {}
    for role, info in index.items():
        if options.role and options.role != role:
            continue
        row = compare(options.directory, role, info)
        status[role] = row
        print(role, row['dialogue_frames'], 'frames, max', row['max_mm'], 'mm, normal',
              row['max_normal_deg'], 'deg, tangent', row['max_tangent_deg'], 'deg, parity errors',
              row['parity_errors'], flush=True)
    if not options.role:
        assert len(status) == 8
        (EVIDENCE / 'cast-face-check.json').write_text(json.dumps(status, indent=2) + '\n')
    assert status and all(r['max_mm'] < .03 and r['max_normal_deg'] < .5 and
                          r['max_tangent_deg'] < .5 and r['parity_errors'] == 0 for r in status.values())


if __name__ == '__main__':
    main()
