"""Set the bridal veil behind the shoulder cap, keeping the sewn trim attached.

Start with promise-bride.glb from 33cab61. Run with source and destination
paths. Regenerate the two dress shadows with figure/bake.ps1 -Roles sita
-BodyOnly after installing the new bridal mesh.
"""
from pathlib import Path
import sys

from study import (Source, Surface, copy_scene, gauss, np, parts, reader,
                   save, shape_quality, smooth, warp)


def draw(values):
    x, y, z = values.T
    side = np.sign(x)
    u = abs(x)
    # Draw the open edge over the top of the shoulder. Pull the cloth
    # back from the biceps rather than stretching it around the arm.
    shoulder = gauss((y-1424.-side*6.)/107.)
    nape = gauss((y-1547.)/58.)
    hem = gauss((y-1256.)/114.)
    outer = smooth(u, 132., 248.) * smooth(z, -293., -50.)
    outer *= (1.-smooth(y, 1566., 1610.)) * smooth(y, 1062., 1229.)
    ripples = np.sin(u*.067+z*.047+y*.013)
    tuck = (23.+2.8*side)*shoulder + 8.7*nape + 37.*hem
    drop = 6.1*nape
    sweep = (81.+side*2.3)*shoulder + 70.*hem
    # The right arm comes back beside the waist when the hands part.
    # Leave room behind the elbow without widening the upper outline.
    sweep += (30.5-18.4*side)*gauss((y-1263.)/92.)
    delta = np.stack((-side*(tuck+3.2*ripples), -drop,
                      -sweep+3.8*ripples), 1)
    return values + outer[:, None]*delta


def set_veil(source, target):
    base = Source(source)
    out = copy_scene(base)
    for name, prim in parts(reader(out)):
        if name not in ('VeilGold', 'WeddingVeil'):
            continue
        cloth = Surface.read(base, prim)
        p, n = warp(draw, cloth.p, cloth.n)
        before = shape_quality(cloth.p, cloth.n, cloth.tri)
        after = shape_quality(p, n, cloth.tri)
        if ((before>0.) & (after<0.)).any():
            raise ValueError('Reversed triangle in '+name)
        prim['attributes']['POSITION'] = out.array(p)
        prim['attributes']['NORMAL'] = out.array(n)
    save(out, target)


if __name__ == '__main__':
    src, dst = map(Path, sys.argv[1:])
    if src.resolve() == dst.resolve():
        raise ValueError('Use a separate output file')
    set_veil(src, dst)
