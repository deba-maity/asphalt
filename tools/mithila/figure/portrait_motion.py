"""Check Sita's eyelids, moving face and nose ring on captured performances.

From the repository root, generate the three captures and run the check with

    powershell -File tools/mithila/figure/check_silk.ps1

To replay the existing tools/cache/cast16 captures with Python, run

    python tools/mithila/figure/portrait_motion.py lilyface-listen lilyface-speech lilyface-interrupt

The shipped blend shapes are already in final head-local coordinates. The
hoop follows the animated pin. Its inner arc passes through the pierced ala,
and its exposed arc should remain clear of the skin in all expressions.
"""
import sys

from study import ART, Source, Surface, np, parts, head_name, unit, dot
from scan import Motion
from surface import Tracer
from sita_court import BASE_VERTEX_COUNT


class NoseRing:
    """Verify the geometry written by sita_court.pin_ring."""

    def __init__(self, g, dp, dn):
        gold = np.flatnonzero(np.isclose(g.uv[:, 0], -.735))
        pin = gold[gold < BASE_VERTEX_COUNT]
        wire = gold[gold >= BASE_VERTEX_COUNT]
        assert len(pin) == 144 and len(wire) == 40*8, 'Missing nose pin or hoop'
        self.wire = wire

        # The ring has 40 cross sections with eight vertices apiece. Verify
        # the actual 8 mm outside diameter, 0.5 mm wire and the connection
        # through the centre of the pin before classifying exposed points.
        tube = g.p[wire].reshape(40, 8, 3)
        centres = tube.mean(1)
        hub = centres.mean(0)
        seat = g.p[pin].mean(0)
        radii = np.linalg.norm(centres-hub, axis=1)
        thickness = np.linalg.norm(tube-centres[:, None], axis=2)
        assert np.allclose(radii, .00375, atol=1.e-6)
        assert np.allclose(thickness, .00025, atol=1.e-6)
        assert np.linalg.norm(centres-seat, axis=1).min() < 1.e-6
        expected = dp[:, pin].mean(1)[:, None, :]
        assert np.allclose(dp[:, wire], expected, atol=1.e-8), 'Hoop slips from pin'
        assert not np.any(dn[:, wire]), 'Hoop normals stretch in a facial key'

        # The pin marks the outer surface of the piercing. Use the wire's
        # own outward radial axis to distinguish the free arc from the
        # return through the nostril. Include both ends of the free arc.
        axis = unit(centres[0]-hub)
        exposed = (centres-seat)@axis >= -1.e-6
        assert exposed.any() and not exposed.all()
        self.free = np.repeat(exposed, 8)
        self.directions = np.broadcast_to(axis, (len(wire), 3))

        x, y, z = g.p.T
        nose = ((x > -.003) & (x < .036) & (y > .040) & (y < .086) & (z > .072))
        skin = (g.uv[g.tri, 0] > 0.).all(1)
        self.surface = g.tri[skin & nose[g.tri].any(1)]
        assert len(self.surface)

    def clearances(self, position):
        """Return signed wire-to-skin distances for this particular pose."""
        origin = position[self.wire]+.025*self.directions
        hit = Tracer(position[self.surface]).first(origin, -self.directions, .055)
        if not np.isfinite(hit).all() or (hit >= .055).any():
            raise ValueError('Ring ray missed the animated nose')
        distance = hit-.025
        return distance[self.free], distance[~self.free]


def check_eyelids(g, dp, names, mix):
    """Trace the pupil cores through the moving eyelids in head space.

    Follow the centre vertex and a small ring inside the pupil on each
    corneal fan. Test both eyes on every near-closed blink and sample the
    open gaze throughout the take, including the start and end poses.
    """
    u, v = g.uv.T
    globe = (abs(u-.26355) < .0571) & (abs(v-.9324) < .05765)
    centre = globe & (abs(u-.26355) < .004) & (abs(v-.9324) < .004)
    rings = []
    for eye in np.flatnonzero(centre):
        rim = np.unique(g.tri[(g.tri == eye).any(1)])
        rings.append((eye, rim))
    assert len(rings) == 2 and all(len(rim) == 19 for _, rim in rings)
    # Ray origins stay on the piecewise linear surface of the eye.
    # Exclude the globes themselves and anything behind the eyes.
    x, y, z = g.p.T
    socket = (abs(x) < .060) & (y > .066) & (y < .125) & (z > .061)
    lid = g.tri[(~globe & socket)[g.tri].all(1)]
    blink = mix[:, names.index('Blink')]
    shut = np.flatnonzero(blink > .92)
    opened = np.flatnonzero(blink < .05)
    assert len(opened) and len(shut)
    opened = np.unique(np.r_[opened[::45], opened[-1]])
    for i in np.r_[shut, opened]:
        p = g.p + (mix[i] @ dp.reshape(len(dp), -1)).reshape(g.p.shape)
        sample = np.vstack([p[eye]*.77 + p[rim]*.23 for eye, rim in rings])
        direction = np.zeros_like(sample)
        direction[:, 2] = 1.
        distance = Tracer(p[lid]).first(sample, direction, .04)
        blocked = (distance < .04).reshape(2, -1)
        if blink[i] > .92 and not blocked.all():
            raise ValueError(f'Pupil exposed during blink at frame {i}')
        if blink[i] < .05 and blocked.all(1).any():
            raise ValueError(f'Pupil hidden during open gaze at frame {i}')
    print(len(shut), 'blink frames and', len(opened), 'open frames checked in both eyes', flush=True)


def evaluate(label):
    motion = Motion(label)
    src = Source(ART/head_name('sita'))
    prim = next(parts(src))[1]
    g = Surface.read(src, prim)
    names = src.doc['meshes'][0]['extras']['targetNames']
    assert len(names) == 28 and set(names) == set(motion.header['channels'])
    order = [motion.header['channels'].index(name) for name in names]
    mix = np.asarray([sample[-1] for sample in motion.samples], dtype='f')[:, order]
    assert np.isfinite(mix).all() and np.any(mix[:, 0] > .55)
    dp = np.array([src.array(a['POSITION']) for a in prim['targets']])
    dn = np.array([src.array(a['NORMAL']) for a in prim['targets']])
    check_eyelids(g, dp, names, mix)
    hoop = NoseRing(g, dp, dn)
    new = g.tri[(g.tri >= BASE_VERTEX_COUNT).any(1)]
    n_tested, rays, overlaps, detached, folded = 0, 0, 0, 0, 0
    smallest, worst = np.inf, np.inf
    for start in range(0, len(mix), 24):
        batch = mix[start:start+24]
        position = g.p[None]+(batch@dp.reshape(28, -1)).reshape(-1, len(g.p), 3)
        normal = unit(g.n[None]+(batch@dn.reshape(28, -1)).reshape(-1, len(g.p), 3))
        a, b, c = position[:, new].transpose(2, 0, 1, 3)
        shape = dot(np.cross(b-a, c-a), normal[:, new].sum(2))
        scale = np.maximum(dot(b-a, b-a)+dot(c-a, c-a), 1.e-12)
        folded += int((shape < 0.).sum())
        worst = min(worst, float((shape/scale).min()))
        n_tested += shape.size

        for pose in position:
            free, mounted = hoop.clearances(pose)
            smallest = min(smallest, float(free.min()))
            overlaps += int((free < 0.).sum())
            detached += int(mounted.min() >= 0.)
            rays += free.size+mounted.size
        if start % 4800 == 0:
            print(label, start, 'of', len(mix), 'folds', folded, 'overlaps', overlaps,
                  'detached', detached, flush=True)
    print(label, len(mix), 'frames', n_tested, 'new face checks', folded,
          'folds', worst, rays, 'ring rays', overlaps, 'exposed overlaps',
          detached, 'unseated poses, min exposed mm', round(smallest*1000, 3),
          flush=True)
    return folded == 0 and overlaps == 0 and detached == 0


if __name__ == '__main__':
    if not sys.argv[1:]:
        raise SystemExit('Provide one or more capture labels')
    results = [evaluate(label) for label in sys.argv[1:]]
    raise SystemExit(0 if all(results) else 1)
