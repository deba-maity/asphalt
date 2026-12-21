"""Measure both sides of Sita's skinned cloth across the contact takes.

Run after sita_dress. The inputs are the fitted portrait, two costumes
and the Sita poses recorded with cast/contact_poses.gd. The resulting
costumes keep the same materials, UV charts and draw surfaces.
"""
import argparse
import json
from pathlib import Path

from study import Source, copy_scene, np, parts, reader, save, smooth
from body_light import assembly


def measure(source, poses, rays):
    head = Source(source/'sita-portrait.glb')
    costumes = {k: Source(source/('promise-'+k+'.glb')) for k in ('videha', 'bride')}
    frames = json.loads(poses.read_text())
    results = {}
    for i, pose in enumerate(frames):
        scene = pose['scene']
        costume = costumes['bride' if scene == 'wedding' else 'videha']
        models, light = assembly(costume, head, pose)
        names = [k for k in ('WeddingVeil', 'Drape', 'Choli') if k in models]
        p = np.concatenate([models[k].p for k in names])
        n = np.concatenate([models[k].n for k in names])
        times = []
        for sign in (1., -1.):
            data = light.irradiance(p, sign*n, rays, reach=.187,
                                    seed=1673+i, lift=.00073, cache=False)
            times.append(.74*data[:, 0]+.26*data[:, 4])
        start = 0
        for k in names:
            end = start+len(models[k].p)
            sample = np.stack([side[start:end] for side in times], 1)
            results.setdefault(scene+'-'+k, []).append(sample)
            start = end
        print(i+1, 'of', len(frames), scene, pose['clip'], flush=True)
    return {k: np.asarray(v) for k, v in results.items()}


def access(samples, label, p, uv, wedding):
    # Keep the sustained obstruction of a fold, dropping momentary shadows
    # cast by moving wrists. The free silk accepts more transmitted light
    # than brocade drawn tight against a sleeve or the upper torso.
    sample = .43*samples.mean(0)+.57*np.quantile(samples, .76, axis=0)
    outer, inner = sample.T
    if label == 'WeddingVeil':
        # A turned double edge is less translucent than the gauze under it.
        edge = 1.-smooth(np.minimum(uv[:, 0], 1.-uv[:, 0]), .0, .083)
        through = .329-.153*edge
        # The lower folds fall in front of the tied braid and the skirt.
        # Retain the contrast of their valleys as the wearer turns.
        weight = .872+.072*edge-.079*(1.-smooth(p[:, 1], 1.14, 1.55))
    elif label == 'Drape':
        loose = (uv[:, 1] < .64)*(1.-smooth(p[:, 1], .86, 1.14))
        through = .069+.174*loose
        weight = 1.-(.227 if wedding else .068)*loose
    else:
        through = .049
        weight = 1.
    return np.clip(weight*((1.-through)*outer+through*inner), .07, 1.)


def apply(source, output, fields):
    for key in ('videha', 'bride'):
        name = 'promise-'+key+'.glb'
        out = copy_scene(Source(source/name))
        src = reader(out)
        for label, pr in parts(src):
            if label not in ('WeddingVeil', 'Drape', 'Choli'):
                continue
            attrs = pr['attributes']
            p, uv = (src.array(attrs[k]) for k in ('POSITION', 'TEXCOORD_0'))
            c = src.array(attrs['COLOR_0']).copy()
            previous = np.median(c[:, 2 if key == 'bride' else 1])
            for j, scene in enumerate(('janaka', 'janaka', 'wedding')):
                item = scene+'-'+label
                if item in fields:
                    c[:, j] = access(fields[item], label, p, uv, scene == 'wedding')
            attrs['COLOR_0'] = out.array(c)
            print(key, label, 'median visibility', round(float(previous), 3),
                  'to', round(float(np.median(c[:, 2 if key == 'bride' else 1])), 3))
        save(out, output/name)


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--source', type=Path, required=True)
    parser.add_argument('--output', type=Path, required=True)
    parser.add_argument('--poses', type=Path, required=True)
    parser.add_argument('--rays', type=int, default=512)
    parser.add_argument('--apply-only', action='store_true')
    args = parser.parse_args()
    if args.source.resolve() == args.output.resolve():
        parser.error('Choose a separate output directory')
    args.output.mkdir(exist_ok=True, parents=True)
    path = args.output/'sita-cloth-light.npz'
    if not args.apply_only:
        np.savez(path, **measure(args.source, args.poses, args.rays))
    with np.load(path) as fields:
        apply(args.source, args.output, fields)
