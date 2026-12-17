"""Fit expanded surfaces to recorded gameplay without changing the animation.

Use the slowest and fastest performances together. Find the few places
that still fold, include their immediate neighbours across UV seams, and
refit positions and weights in those regions. Save every role independently.
"""
import argparse
from pathlib import Path
from time import monotonic

from study import ART, WORK, CACHE, np, Source, parts, body_name, copy_scene, save, reader
from scan import Motion, Skinned, orientation
from deformation import Fit


def restrict_bones(problem):
    # Keep extra channels within this joint. In particular, never let
    # an empty influence at the wrist drag a vertex towards the root.
    unused = problem.w < 1.e-6
    distant = np.isin(problem.bones, [i for i, name in enumerate(problem.names)
        if name in ('root', 'pelvis', 'spine_01')])
    change = unused & distant
    primary = problem.by_id[np.arange(len(unused)), problem.w.argmax(1)]
    problem.by_id[change] = np.broadcast_to(primary[:, None], unused.shape)[change]
    problem.bones[change] = problem.unique[problem.by_id[change]]


def train(src, motion, label, passes, stride, margin, kind='Skin', wardrobe=None, resume=False):
    skin = Skinned(src, kind)
    g = skin.mesh
    v = g.p
    tri = g.tri
    rows = np.arange(len(motion.samples))
    if wardrobe:
        rows = rows[(motion.areas == 'wedding') == (wardrobe == 'bride')]
    frames = rows[::stride]
    begin = monotonic()
    select = g.p[tri].mean(1)[:, 1] > 1.175
    if kind != 'Skin':
        select = np.ones(len(tri), bool)
    scan_name = label + '-scan'
    if not resume:
        report = orientation(skin, motion, select, frames, scan_name)
        print('initial peak', report['peak'], 'for', report['samples'], 'frames', flush=True)
    scan = np.load(CACHE/(scan_name+'.npz'))
    q = scan['q']
    low = q.min(0) < margin
    train_at = np.unique(np.r_[rows[::13], scan['seq'][q[:, low].argmin(0)]])
    faces = scan['indices'][low]
    x, y, z = v[tri[faces]].mean(1).T
    regions = {
        'shoulder': abs(x) < .382,
        'elbow': (abs(x) >= .382) & (abs(x) < .636),
        'hand': abs(x) >= .636
    }
    b = copy_scene(src)
    attrs = dict(parts(reader(b)))[kind]['attributes']
    fields = {k:src.array(attrs[k]) for k in ('POSITION', 'WEIGHTS_0', 'JOINTS_0')}
    changed = np.zeros(len(v), bool)
    for zone, region in regions.items():
        for suffix in ['L','R']:
            select = region & ((x > .0) == (suffix == 'L'))
            if not select.any():
                continue
            tag = zone + suffix
            chosen = np.unique(tri[faces[select]])
            vertices = np.unique(tri[np.isin(tri, chosen).any(1)])
            free = np.zeros(len(v), bool)
            free[vertices] = True
            free[changed] = False
            if not free.any():
                continue
            job = Fit(skin, motion, tag, train_at, free)
            job.names = skin.names
            restrict_bones(job)
            if zone == 'shoulder':
                job.delta = 8.1
                job.change = .239
            elif zone == 'elbow':
                job.delta = 5.2
                job.change = .178
            else:
                job.delta = 1.97
                job.change = .106
            job.save(job.train(passes), label)
            mat = np.load(CACHE/(label+'-'+motion.name+'-'+tag+'.npz'))
            ids = mat['indices']
            changed[ids] = True
            for field, key in [('POSITION','points'),('WEIGHTS_0','weights'),('JOINTS_0','joints')]:
                fields[field][ids] = mat[key]
            print('finished',tag,'seconds',round(monotonic()-begin,2),flush=True)
    assert np.max(abs(fields['WEIGHTS_0'].sum(1)-1.)) < 1.e-4
    for field, value in fields.items():
        attrs[field] = b.array(value, component=5123 if field == 'JOINTS_0' else 5126)
    print('fitted',changed.sum(), 'of', len(v), 'vertices')
    return b


if __name__ == '__main__':
    cli = argparse.ArgumentParser()
    cli.add_argument('role')
    cli.add_argument('label')
    cli.add_argument('--motion')
    cli.add_argument('--source', type=Path)
    cli.add_argument('--passes', type=int, default=9)
    cli.add_argument('--stride', type=int, default=7)
    cli.add_argument('--margin', type=float, default=.036)
    cli.add_argument('--resume', action='store_true')
    cli.add_argument('--costume')
    args = cli.parse_args()
    motion = Motion(args.motion or 'fig-'+args.role)
    assert motion.name == args.role
    path = ART/body_name(args.costume or args.role)
    result = train(Source(args.source or path), motion, args.label, args.passes, args.stride,
                   args.margin, wardrobe=args.costume, resume=args.resume)
    save(result, WORK/(args.label+'.glb'))
