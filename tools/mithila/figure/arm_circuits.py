"""Track material cross sections on the deformed upper arms and forearms.

Sections are cut in the bind pose. Their intersections with every triangle
edge remain attached to those edges during playback. Area is the magnitude
of the polygon's vector area. It is a projection of a nonplanar ring and
does not estimate the volume or the circumference of a real person.
"""
import argparse
import json
from pathlib import Path
from study import ART, WORK, np, Source, body_name, wardrobe
from scan import Motion, Skinned


def section(p, tri, level):
    faces = tri[p[tri, 1].mean(1) > 1.295]
    hi = p[faces, 0] > level
    faces = faces[hi.any(1) & ~hi.all(1)]
    end = np.roll(faces, -1, 1)
    hi = p[faces, 0] > level
    goes_up = ~hi & np.roll(hi, -1, 1)
    goes_down = hi & ~np.roll(hi, -1, 1)
    assert len(faces) and np.all(goes_up.sum(1) == 1) and np.all(goes_down.sum(1) == 1)
    a = np.stack([faces[goes_up], faces[goes_down]], 1)
    b = np.stack([end[goes_up], end[goes_down]], 1)
    factor = (level - p[a, 0]) / (p[b, 0] - p[a, 0])
    assert np.all((factor >= 0.) & (factor <= 1.))
    return a, b, factor[:, :, None]


def stats(points, cut):
    a, b, t = cut
    contour = points[:, a] * (1 - t) + points[:, b] * t
    start, end = contour[:, :, 0], contour[:, :, 1]
    delta = end - start
    gaps = np.linalg.norm(delta.sum(1), axis=1)
    if not np.all(gaps < .00005):
        raise ValueError(f'Open contour, largest gap {gaps.max()*1000:.3f} mm')
    length = np.linalg.norm(delta, axis=2).sum(1)
    centre = start.mean(1, keepdims=True)
    area = .5 * np.linalg.norm(np.cross(start-centre, end-centre).sum(1), axis=1)
    return np.column_stack((length, area))


def measure(rig, name, seq):
    body = Skinned(Source(ART/body_name(name)), 'Skin')
    p, tri = body.mesh.p.astype(np.float64), body.mesh.tri
    cuts = {str(mm): section(p, tri, mm/1000.) for mm in (-570, -400, 400, 570)}
    ids = np.unique(np.concatenate([x.ravel() for a, b, _ in cuts.values() for x in [a, b]]))
    rest = {key: stats(p[None], cut)[0] for key, cut in cuts.items()}
    cuts = {key: (np.searchsorted(ids, a), np.searchsorted(ids, b), factor)
            for key, (a, b, factor) in cuts.items()}
    values = {key: [] for key in cuts}
    for j in range(0, len(seq), 96):
        posed = body.pose(rig, seq[j:j+96], ids, False).astype(np.float64)
        for key, cut in cuts.items():
            values[key].append(stats(posed, cut))
    results = {}
    for key, samples in values.items():
        data = np.concatenate(samples)
        assert np.isfinite(data).all() and np.all(data > 0.)
        minimum = int(np.argmin(data[:, 1]))
        fraction = data / rest[key]
        results[key] = dict(
            circumference_cm=round(float(100. * rest[key][0]), 3),
            circumference_range=[round(float(fraction[:, 0].min()), 5), round(float(fraction[:, 0].max()), 5)],
            projected_area_range=[round(float(fraction[:, 1].min()), 5), round(float(fraction[:, 1].max()), 5)],
            least_area_at=rig.samples[int(seq[minimum])][:4])
    print(name, len(seq), "poses", {k: v["projected_area_range"] for k, v in results.items()}, flush=True)
    return dict(poses=len(seq), sections=results)


def check(label, stride):
    rig = Motion(label)
    report = {}
    for name in wardrobe(rig.name):
        seq = np.arange(len(rig.samples))
        if rig.name == 'sita':
            seq = seq[(rig.areas == 'wedding') == (name == 'bride')]
        if len(seq):
            report[name] = measure(rig, name, seq[::stride])
    return report


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('labels', nargs='+')
    parser.add_argument('--stride', type=int, default=1)
    parser.add_argument('--out', type=Path, default=WORK/'arm-circuits.json')
    args = parser.parse_args()
    assert args.stride > 0
    report = {label: check(label, args.stride) for label in args.labels}
    args.out.write_text(json.dumps(report, indent=2) + '\n', encoding='utf8')
