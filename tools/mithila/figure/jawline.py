"""Follow fixed pairs of jaw and cheek points through the actual speech mix.

Head coordinates are in mm. A horizontal cut on the neutral GLB is clipped
to the front half of the cheek. The outermost point on either side may be
inside a triangle. Carry the same interpolation through every shape key.
The measurements track those landmarks, not a silhouette in screen space.
"""
from argparse import ArgumentParser
from pathlib import Path
import json
from study import ART, WORK, Source, Surface, head_name, np, original, parts
from compare_faces import read

HEIGHTS = np.arange(10, 71, 5)
DEPTH = 50.


def landmarks(arrays, tri, height):
    # arrays[0] is the neutral model. The other rows are deltas in the same order.
    high = arrays[0, tri, 1] > height
    tri = tri[high.any(1) & ~high.all(1)]
    end = np.roll(tri, -1, axis=1)
    edges = (arrays[0, tri, 1] > height) != (arrays[0, end, 1] > height)
    a, b = arrays[:, tri[edges]], arrays[:, end[edges]]
    t = (height - a[0, :, 1]) / (b[0, :, 1] - a[0, :, 1])
    cut = a + (b-a)*t[None, :, None]
    front = cut[0, :, 2] >= DEPTH
    crossing = np.flatnonzero(front[::2] != front[1::2])*2
    a, b = cut[:, crossing], cut[:, crossing+1]
    t = (DEPTH - a[0, :, 2]) / (b[0, :, 2] - a[0, :, 2])
    clipped = np.concatenate([cut[:, front], a+(b-a)*t[None, :, None]], axis=1)
    x = clipped[0, :, 0]
    return clipped[:, [x.argmin(), x.argmax()]]


def verify_import(geo, arrays, stream, spec):
    # The importer removes unreferenced vertices and changes their order.
    # Sort the whole performance per vertex. Neutral positions alone cannot
    # distinguish two vertices that coincide when the eyes are open.
    ids = np.unique(geo.tri)
    assert spec['count'] == len(ids)
    base = np.asarray(geo.p[ids], '<f4')
    delta = np.asarray(arrays[1:], '<f4')[:, ids]
    expected = np.concatenate((base[None], base+delta))
    desktop, _, _ = read(stream, spec)
    actual = np.concatenate((desktop[0:1, :, :3], desktop[2:, :, :3]))

    def ordered(p):
        rows = np.ascontiguousarray(p.transpose(1, 0, 2).reshape(len(ids), -1))
        return rows[np.lexsort(rows.T[::-1])]

    assert np.array_equal(ordered(expected), ordered(actual)), stream


def locate(path, stream=None, spec=None):
    src = Source(path)
    pr = next(parts(src))[1]
    geo = Surface.read(src, pr)
    arrays = [geo.p]
    if stream:
        assert src.doc['meshes'][0]['extras']['targetNames'] == spec['channels']
        arrays.extend(src.array(target['POSITION']) for target in pr['targets'])
        verify_import(geo, arrays, stream, spec)
    arrays = np.asarray(arrays, np.float64) * 1000.
    points = np.stack([landmarks(arrays, geo.tri, h) for h in HEIGHTS], axis=1)
    assert np.max(abs(points[0, :, :, 1] - HEIGHTS[:, None])) < .00001
    assert np.min(points[0, :, :, 2]) > DEPTH - .00001
    return points


def widths(sample):
    return sample[..., 1, 0]-sample[..., 0, 0]


def compare(role, folder, spec):
    name = head_name(role)
    old = locate(original(name))[0]
    rig = locate(ART/name, folder/(role+'-faces.bin'), spec)
    weights = np.fromfile(folder/(role+'-mouth.bin'), '<f4').reshape(-1, len(spec['channels']))
    assert len(weights) and np.isfinite(weights).all()
    track = rig[0] + np.einsum('nc,chsd->nhsd', weights, rig[1:], optimize=True)
    assert np.isfinite(track).all()
    spans = widths(track)
    minimum = np.diff(track[:, :, :, 1], axis=1).min()
    # Do any neighbouring samples pass through one another vertically?
    assert minimum > 0. and spans.min() > 0., (role, minimum)
    report = {}
    for i, y in enumerate(HEIGHTS):
        values = (widths(old)[i], widths(rig[0])[i], spans[:, i].min(), spans[:, i].max())
        report[str(y)] = dict(zip(('before', 'after', 'min', 'max'), np.round(values, 3).tolist()))
    print(role, len(track), 'poses, minimum vertical separation', round(float(minimum), 2),
          'mm, jaw', report['15'], 'cheek', report['60'])
    return dict(poses=len(track), min_height_step_mm=round(float(minimum), 3), widths_mm=report)


if __name__ == '__main__':
    cli = ArgumentParser()
    cli.add_argument('speech', nargs='+', help='Folders under the figure cache with output from verify_speech.gd and compare_faces.gd')
    cli.add_argument('--out', type=Path)
    args = cli.parse_args()
    result = {}
    for item in args.speech:
        directory = WORK/item
        spec = json.loads((directory/'cast-morphs.json').read_text(encoding='utf-8-sig'))
        for key, info in spec.items():
            assert key not in result
            result[key] = compare(key, directory, info)
    if args.out:
        args.out.write_text(json.dumps(result, indent=2)+'\n', encoding='utf8')
