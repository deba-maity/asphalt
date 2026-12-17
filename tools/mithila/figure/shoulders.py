"""Refit the archers and their clothes from the last fitted Chapter 1 meshes."""
import subprocess
from study import (ART, ROOT, WORK, Source, Surface, body_name, copy_scene, parts,
                   reader, save, np, gauss, smooth, warp, shape_quality)

FITTED = 'fec65842dcec9a938ca264fae1d0e247bfc1469b'


def shoulder(p):
    # Coordinates in millimetres. The rig is in a T-pose. Blend the anterior
    # deltoid into the outer pectoral and add depth to the full axillary fold.
    x, y, z = p.T
    a = abs(x)
    arm = smooth(a, 129, 244) * (1-smooth(a, 298, 441))
    cap = arm * gauss((y-1448)/132)
    front = smooth(z, -4, 145)
    trunk = (1-smooth(a, 124, 226))*smooth(y, 920, 1230)*(1-smooth(y, 1465, 1574))
    dz = -(27 + 13*gauss((y-1395)/106))*front*trunk
    dz += cap * (10.5 + .20*(z+14))
    dz += 9.5*gauss((a-182)/52)*gauss((y-1440)/75)*smooth(z, 12, 92)
    # The spine bends at the ribs in the walking and draw clips. The
    # triangular peak is lower on screen than on the unposed T-pose.
    # Round it into the collar and rib cage on both sides of that bend.
    rib = 1-smooth(a, 163, 233)
    ridge = gauss((y-1455)/40) * smooth(z, 55, 155)
    dz -= (21 + 7*smooth(a, 108, 154))*ridge*rib
    dz += (12*gauss((y-1375)/92) + 12*gauss((y-1504)/35))*smooth(z, 14, 114)*rib
    dy = cap * (.175*(y-1448) - 2)
    dx = np.sign(x)*gauss((a-169)/56)*gauss((y-1395)/101)*7.2
    return np.stack((x+dx, y+dy, z+dz), 1)


def build(role):
    key = body_name(role)
    base = WORK / ('fitted-' + key)
    base.parent.mkdir(parents=True, exist_ok=True)
    base.write_bytes(subprocess.check_output(
        ['git', 'show', FITTED + ':ramayana/mithila/space/art/' + key], cwd=ROOT,
        creationflags=getattr(subprocess, 'CREATE_NO_WINDOW', 0)))
    source = Source(base)
    b = copy_scene(source)
    for name, pr in parts(reader(b)):
        geo = Surface.read(source, pr)
        p, n = geo.p.astype(float), geo.n.astype(float)
        pos, normal = warp(shoulder, p, n)
        if np.max(abs(pos-p)) < .00001:
            continue
        folds = (shape_quality(pos, normal, geo.tri) < 0) & (shape_quality(p, n, geo.tri) > 0)
        if folds.any() or name == 'Skin':
            print(role, name, 'inverted', folds.sum(), 'max mm', np.round(abs(pos-p).max(0)*1000, 1))
        pr['attributes']['POSITION'] = b.array(pos)
        pr['attributes']['NORMAL'] = b.array(normal)
    save(b, ART/key)


if __name__ == '__main__':
    for person in ('rama', 'lakshmana'):
        build(person)
