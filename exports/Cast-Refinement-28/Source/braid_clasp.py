"""Keep the woven collar and cuffs when a loose hairstyle replaces the braid."""

import numpy as np
from vayu import joints


def unbraided(model, border):
    """Discard only the isolated clasp island on the BraidEnd joint."""
    joint = model.j['skins'][0]['joints'].index(model.nameid('BraidEnd'))
    attrs = {k: model.arr(a) for k, a in border['attributes'].items()}
    indices = attrs.pop('JOINTS_0')
    weights = attrs.pop('WEIGHTS_0')
    keep = ((indices == joint)*weights).sum(1) < .5
    if keep.all():
        return
    faces = model.arr(border['indices']).reshape(-1, 3)
    connected = keep[faces]
    if (connected.any(1) != connected.all(1)).any() or 'targets' in border:
        raise ValueError('Expected an independent braid clasp in the woven border.')
    remap = np.cumsum(keep) - 1
    border['indices'] = model.put(remap[faces[connected.all(1)]].ravel(), True)
    border['attributes'] = {key: model.put(value[keep]) for key, value in attrs.items()}
    joints(model, border, indices[keep], weights[keep])
