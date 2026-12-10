"""Sample paired CMU optical markers in the coordinate system of the game's rigs."""
from io import BytesIO
from pathlib import Path
import struct

import c3d
import numpy as np


def read_take(path):
    data = bytearray(Path(path).read_bytes())
    # These CMU exports have no analog channels. Their parameter block
    # specifies five samples per point frame but their legacy header says one.
    if Path(path).stem in ("20_02", "20_11", "35_06") and struct.unpack_from("<H", data, 4)[0] == 0:
        struct.pack_into("<H", data, 18, 5)
    reader = c3d.Reader(BytesIO(data))
    labels = [name.strip() for name in reader.point_labels]
    return labels, np.array([points.copy() for _, points, _ in reader.read_frames()]), reader.point_rate


def body_track(take, subject, times, face=False):
    labels, raw, rate = take

    def marker(name):
        points = raw[:, labels.index(subject + ":" + name)]
        valid = np.flatnonzero(points[:, 3] >= 0)
        sampled = np.column_stack([np.interp(times * rate, valid, points[valid, i]) for i in range(3)]) / 1000
        return sampled[:, [0, 2, 1]] * [1, 1, -1]

    center = sum(marker(k) for k in ("LFWT", "RFWT", "LBWT", "RBWT")) / 4
    left = marker("LFWT") + marker("LBWT") - marker("RFWT") - marker("RBWT")
    left[:, 1] = 0
    left /= np.linalg.norm(left, axis=1)[:, None]
    forward = np.cross(left, [0, 1, 0])

    def local(vec):
        return np.column_stack((np.sum(vec * left, axis=1), vec[:, 1], np.sum(vec * forward, axis=1)))

    def direction(a, b):
        delta = local(b - a)
        return delta / np.maximum(.001, np.linalg.norm(delta, axis=1))[:, None]

    yaw = np.unwrap(np.arctan2(-left[:, 2], left[:, 0]))
    shoulders = local(marker("LSHO") - marker("RSHO"))
    lean = local(marker("C7") - center)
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
    if face:
        front = local(marker("LFHD")+marker("RFHD")-marker("LBHD")-marker("RBHD"))
        brow = local(marker("LFHD")-marker("RFHD"))
        pitch = np.arctan2(-front[:, 1], np.hypot(front[:, 0], front[:, 2]))
        tracks.extend((np.arctan2(front[:, 0], front[:, 2]), pitch-np.median(pitch), np.arctan2(brow[:, 1], brow[:, 0])))
    return np.column_stack(tracks)
