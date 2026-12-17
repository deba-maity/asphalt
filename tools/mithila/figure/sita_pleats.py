"""Check the pleats against Sita's torso as she moves in Chapter I.

Run after movement.gd or sita_listens.gd with matching capture labels.
Each ray samples the blouse in the direction of the local cloth normal.
Both cuffs and the sleeves are free to pass in front of the panel.
"""
import argparse
import numpy as np
from drape_scan import connected
from scan import Skinned, Motion
from surface import Source, ART, Tracer, unit


def clearance(motion, source, stride):
    silk = Skinned(source, "Drape")
    blouse = Skinned(source, "Choli")
    # In the two original costumes, the skirt comes first, followed
    # by the same 119 rows of pleats. The last two blouse components
    # are the sleeves. Identify these by size and position.
    panel = np.flatnonzero(connected(silk.mesh) == 1)
    rows = silk.mesh.p[panel.reshape(119, 35)]
    across = rows[:, -1] - rows[:, 0]
    outward = unit(np.cross(across, np.gradient(rows.mean(axis=1), axis=0)))
    network = connected(blouse.mesh)
    largest = np.argsort(np.bincount(network))[-2:]
    for island in largest:
        assert np.min(np.abs(blouse.mesh.p[network == island, 0])) > .10
    triangles = blouse.mesh.tri
    torso = triangles[~np.isin(network[triangles[:, 0]], largest)]
    ids, indices = np.unique(torso, return_inverse=True)
    indices = indices.reshape(-1, 3)
    samples = np.arange(0, len(motion.samples), stride)
    worst, tested, hit, overlaps = np.inf, 0, 0, 0
    for start in range(0, len(samples), 32):
        batch = samples[start:start+32]
        p = silk.pose(motion, batch, panel, False)
        faces = blouse.pose(motion, batch, ids, False)[:, indices]
        rotation = motion.matrices(batch, ["spine_03"])[:, 0, :, :3]
        for frame in range(len(batch)):
            ray = Tracer(faces[frame])
            direction = np.repeat(outward @ rotation[frame].T, 35, axis=0)
            # A 37 mm origin offset clears the folds while keeping the
            # back of the garment out of the search on the far side.
            depth = ray.first(p[frame]+.037*direction, -direction, .083)
            valid = depth < .08299
            distance = (depth[valid]-.037)*1000.
            if distance.size:
                worst = min(worst, float(distance.min()))
                overlaps += int((distance < 0.).sum())
                hit += distance.size
            tested += depth.size
    print(f"{len(samples)} poses, {hit} of {tested} rays reached the blouse, "
          f"minimum clearance {worst:.3f} mm, {overlaps} overlaps", flush=True)
    return hit > 0 and overlaps == 0


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("takes", nargs="+")
    parser.add_argument("--stride", type=int, default=7)
    args = parser.parse_args()
    if args.stride < 1:
        parser.error("Stride must be positive")
    # Verify that applying the court measurement to the bridal costume
    # is valid. The upper drape and blouse share positions and skinning.
    court = Source(ART/"promise-videha.glb")
    bride = Source(ART/"promise-bride.glb")
    for name in ("Choli", "Drape"):
        a, b = Skinned(court, name), Skinned(bride, name)
        assert np.array_equal(a.mesh.tri, b.mesh.tri)
        assert np.array_equal(a.mesh.p, b.mesh.p)
        assert np.allclose(a.weights, b.weights)
        selected = connected(a.mesh) == 1 if name == "Drape" else slice(None)
        assert np.array_equal(np.asarray(a.names)[a.joints[selected]],
                              np.asarray(b.names)[b.joints[selected]])
    success = True
    for key in args.takes:
        print(key, end=" ", flush=True)
        success &= clearance(Motion(key), court, args.stride)
    raise SystemExit(0 if success else 1)
