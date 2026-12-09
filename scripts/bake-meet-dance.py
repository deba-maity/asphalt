"""Bake the paired CMU 60_01 salsa take into the game's two crowd rigs.

Usage: python scripts/bake-meet-dance.py path/to/60_01.c3d
Requires c3d and numpy. Positions and unit directions use signed millimetres.
"""
from pathlib import Path
import sys
import c3d
import numpy as np

with Path(sys.argv[1]).open("rb") as stream:
    reader = c3d.Reader(stream)
    labels = [name.strip() for name in reader.point_labels]
    raw = np.array([points.copy() for _, points, _ in reader.read_frames()])
    rate = reader.point_rate

# Use the original partners together, starting midway into their first phrase.
times = np.arange(5.45, 34.95, 1/24) * rate
roles = []
for subject in ("dancerfemale", "dancermale"):
    def marker(name):
        points = raw[:, labels.index(subject + ":" + name)]
        valid = np.flatnonzero(points[:, 3] >= 0)
        sampled = np.array([np.interp(times, valid, points[valid, i]) for i in range(3)]).T / 1000
        return sampled[:, [0, 2, 1]] * [1, 1, -1]

    center = sum(marker(k) for k in ("LFWT","RFWT","LBWT","RBWT")) / 4
    left = marker("LFWT") + marker("LBWT") - marker("RFWT") - marker("RBWT")
    left[:, 1] = 0
    left /= np.linalg.norm(left, axis=1)[:, None]
    forward = np.cross(left, np.array([0, 1, 0]))
    def local(vec):
        return np.column_stack((np.sum(vec * left, axis=1), vec[:, 1], np.sum(vec * forward, axis=1)))

    def direction(a, b):
        delta = local(b - a)
        return delta / np.maximum(.001, np.linalg.norm(delta, axis=1))[:, None]

    yaw = np.unwrap(np.arctan2(-left[:, 2], left[:, 0]))
    trunk = marker("C7") - center
    shoulders = local(marker("LSHO") - marker("RSHO"))
    lean = local(trunk)
    tracks = [center[:, 0], center[:, 2], yaw, center[:, 1] - np.percentile(center[:, 1], 70),
              np.arctan2(lean[:, 2], lean[:, 1]), np.arctan2(-shoulders[:, 2], shoulders[:, 0]),
              np.arctan2(-lean[:, 0], lean[:, 1])]
    for side, sign in (("L", 1), ("R", -1)):
        hip = center + left * (.092 * sign)
        knee, ankle = marker(side+"KNE"), marker(side+"ANK")
        shoulder, elbow = marker(side+"SHO"), marker(side+"ELB")
        wrist = (marker(side+"WRA") + marker(side+"WRB")) * .5
        for a, b in [(hip,knee), (knee,ankle), (shoulder,elbow), (elbow,wrist)]:
            tracks.extend(direction(a,b).T)
        foot = local(ankle - center)
        ground = np.percentile(ankle[:, 1], 9)
        tracks.extend((foot[:,0], np.maximum(-.012,ankle[:,1]-ground), foot[:,2]))
    roles.append(np.column_stack(tracks))
data = np.rint(np.stack(roles, axis=1) * 1000).astype("<i2")
dest = Path(__file__).resolve().parents[1] / "src/cinematic/mercer-duet.bin"
dest.write_bytes(data.tobytes())
print(f"{dest.name}: {len(times)} paired frames, {data.shape[-1]} channels per dancer")
