"""Shared rest-space tools for the Chapter 1 figure studies.

Author in millimetres. No scale node is added to the live performer. All
positions, shape keys and inverse-transpose normals are stored in the GLBs.
"""
from pathlib import Path
import subprocess
import sys

TOOLS = Path(__file__).resolve().parents[2]
sys.path[:0] = [str(TOOLS / 'mithila/cast'), str(TOOLS / 'mithila/river')]
from surface import ART, CACHE, ROOT, PIVOT, Source, Surface, copy_scene, parts, reader, save
from surface import mix, dot, smooth, unit, np

START = '30e6ee3202028bd18cb41da0ec0be7f753ffd32f'
WORK = TOOLS / 'cache/figure17'
BEFORE = WORK / 'base/space/art'


def original(path):
    """Use the already built wardrobe, never compound a previous pass."""
    name = Path(path).name
    if path != name and path != ART/name:
        raise ValueError(path)
    target = BEFORE / name
    if not target.exists():
        target.parent.mkdir(parents=True, exist_ok=True)
        key = START + ':ramayana/mithila/space/art/' + name
        data = subprocess.check_output(['git', 'show', key], cwd=ROOT,
                                       creationflags=getattr(subprocess, 'CREATE_NO_WINDOW', 0))
        target.write_bytes(data)
    return target


def wardrobe(role):
    return ['videha', 'bride'] if role == 'sita' else [role]


def prefix(role):
    return 'road-rama' if role == 'rama' else role


def head_name(role):
    return 'road-rama-head.glb' if role == 'rama' else role + '-portrait.glb'


def body_name(costume):
    return 'promise-' + costume + '.glb'


def gauss(d):
    return np.exp(-d*d)


def ellipse(u, v, cx, cy, rx, ry):
    return gauss((u-cx)/rx)*gauss((v-cy)/ry)


def gradient(field, p):
    # Central difference, a fraction of a millimetre to each side.
    h = .0625
    return np.stack([(field(p+a*h)-field(p-a*h))/(2*h) for a in np.eye(3)], axis=2)


def normals(jacobian, n):
    return unit(np.linalg.solve(jacobian.transpose(0, 2, 1), n[:, :, None])[:, :, 0])


def warp(field, p, n):
    mm = np.asarray(p, np.float64)*1000.
    change = gradient(field, mm)
    if not np.isfinite(change).all() or np.linalg.det(change).min() < .05:
        raise ValueError('Local fold in displacement field')
    return field(mm)*.001, normals(change, n)


def shape_quality(p, n, tri):
    a, b, c = p[tri].transpose(1, 0, 2)
    u, v = b-a, c-a
    return dot(np.cross(u, v), unit(n[tri].sum(1))) * np.sqrt(3.) / np.maximum(
        1.e-13, dot(u, u) + dot(v, v) - dot(u, v))
