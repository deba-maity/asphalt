"""Stream full animation audits, retaining the worst frames for the next fit.

The chapter has many more posed triangles than will fit in a workstation's
RAM at once. Keep exact extrema and counts, not one giant [time, triangle]
allocation. This uses the signed, normalised face area from cast/scan.py.
"""
import json
import argparse
from pathlib import Path
from time import monotonic
from study import ART, CACHE, WORK, np, Source, body_name, wardrobe, unit, dot
from scan import Skinned, Motion


def measure(source, rig, seq, label, material='Skin'):
    t0 = monotonic()
    obj = Skinned(source, material)
    mesh = obj.mesh
    vertices = np.unique(mesh.tri)
    ids, tri = np.unique(mesh.tri, return_inverse=True)
    tri = tri.reshape(-1,3)
    assert np.array_equal(vertices,ids)
    worst = np.zeros(len(tri), np.int32)
    minimum = np.full(len(tri),np.inf)
    failed = np.zeros(len(seq), np.int32)
    total = 0
    previous = 0.
    for base in range(0, len(seq), 24):
        batch = seq[base:base+24]
        p, n = obj.pose(rig, batch, ids)
        a, b, c = (p[:, j] for j in tri.T)
        direction = unit(sum(n[:, j] for j in tri.T))
        u, v = (b-a)*1000., (c-a)*1000.
        norm = np.maximum(.001, dot(u,u)+dot(v,v)-dot(u,v))
        q = np.sqrt(3.)*dot(np.cross(u, v), direction)/norm
        if not np.isfinite(q).all():
            raise ValueError('Nonfinite pose '+str(base))
        now = q.min(0)
        changed = now < minimum
        worst[changed] = batch[np.argmin(q[:, changed], axis=0)]
        minimum[changed] = now[changed]
        failed[base:base+len(batch)] = (q < .0).sum(1)
        total += int((q < .0).sum())
        elapsed = monotonic() - t0
        if elapsed-previous > 45.:
            previous = elapsed
            print(label, base+len(batch), 'of', len(seq), 'posed,', int(elapsed),
                  'seconds, inversions', total, flush=True)
    k = int(minimum.argmin())
    by_clip = {}
    for index, count in zip(seq, failed):
        key = rig.samples[index][1]
        row = by_clip.setdefault(key, [0,0,0])
        row[0] += 1
        row[1] += int(count>0)
        row[2] = max(row[2], int(count))
    report = dict(character=rig.name, material=material, vertices=len(mesh.p), triangles=len(tri),
                  pose_count=len(seq), checks=len(seq)*len(tri), inverted=total,
                  failed_frames=int(np.sum(failed>0)), peak=int(failed.max()),
                  affected=int((minimum<0).sum()), minimum=float(minimum[k]),
                  worst=rig.samples[int(worst[k])][:4])
    print(label, report, flush=True)
    report['clips'] = by_clip
    (WORK/(label+'.json')).write_text(json.dumps(report,indent=2))
    np.savez_compressed(WORK/(label+'.npz'), seq=seq, minimum=minimum,
                        worst=worst, failed=failed)
    return report


def changed_rows(motion,baseline):
    """Identify changed joint frames between takes with identical timelines."""
    old=Motion(baseline)
    if old.name!=motion.name or old.header['skeleton']!=motion.header['skeleton']:
        raise ValueError('Mismatched performers')
    if len(old.samples)!=len(motion.samples) or old.mem.size!=motion.mem.size:
        raise ValueError('Mismatched take lengths')
    stamps=np.array([p[4]//4 for p in motion.samples])
    if stamps[0]!=0 or np.any(np.diff(stamps)<=0):
        raise ValueError('Expected a consecutive capture')
    if any(a[:5]!=b[:5] for a,b in zip(old.samples,motion.samples)):
        raise ValueError('Mismatched times or sample order')
    different=np.logical_or.reduceat(old.mem!=motion.mem,stamps)
    print('Joint frames differing from',baseline,int(different.sum()),'of',len(stamps))
    return np.flatnonzero(different)


def test(args):
    motion = Motion(args.motion)
    rows = changed_rows(motion,args.changed) if args.changed else np.arange(len(motion.samples))
    rows = rows[::args.stride]
    costumes = wardrobe(motion.name)
    for costume in costumes:
        indices = rows
        name = args.label
        if len(costumes)>1:
            indices = rows[(motion.areas[rows] == 'wedding') == (costume == 'bride')]
            name += '-'+costume
        if len(indices):
            measure(Source(args.source or ART/body_name(costume)), motion, indices, name, args.material)


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('motion')
    parser.add_argument('label')
    parser.add_argument('--stride',type=int,default=1)
    parser.add_argument('--source',type=Path)
    parser.add_argument('--changed',help='Repeat on frames that differ from another capture of this motion')
    parser.add_argument('--material',default='Skin')
    test(parser.parse_args())
