"""Bake measured running and seating performances from the CMU database.
Usage: python scripts/bake-getaway-motion.py 02_03.c3d 113_15.c3d (requires c3d, numpy).
Both takes are 120 Hz. Input coordinates are millimetres.
"""
import json
import sys
from pathlib import Path

import c3d
import numpy as np

def capture(path):
    with Path(path).open("rb") as stream:
        reader = c3d.Reader(stream)
        names = [s.strip().split(":")[-1] for s in reader.point_labels]
        frames = np.array([p.copy() for _, p, _ in reader.read_frames()])
        rate = reader.point_rate

    def marker(name):
        data = frames[:, names.index(name)]
        valid = np.flatnonzero(data[:, 3] >= 0)
        return np.stack([np.interp(np.arange(len(data)), valid, data[valid, axis]) for axis in range(3)], axis=1) / 1000
    return marker, rate


marker, rate = capture(sys.argv[1])
pelvis = sum(marker(name) for name in ["LFWT", "LBWT", "RFWT", "RBWT"]) / 4
forward = pelvis[-1] - pelvis[0]
forward[2] = 0
forward /= np.linalg.norm(forward)
left = np.array([-forward[1], forward[0], 0])
basis = np.stack([left, [0,0,1], forward])
first, end = 36, 127  # matching right support phases; one full left/right stride
count = 30
sample_times = first + np.arange(count) * (end-first) / count
destination = {}


def track(key, data):
    # Blend out small inter-stride differences over the last 15% of the cycle.
    correction = (data[first] - data[end]) * np.clip((sample_times-first)/(end-first)/.15 - .85/.15, 0, 1)[:,None]
    sample = np.stack([np.interp(sample_times, np.arange(len(data)), v) for v in data.T], axis=1)
    destination[key] = np.rint((sample + correction) * 1000).astype(int).ravel().tolist()


def direction(start, finish):
    v = (finish - start) @ basis.T
    return v / np.linalg.norm(v, axis=1)[:,None]


def smooth(value, lo, hi):
    u = np.clip((value-lo)/(hi-lo), 0, 1)
    return u*u*(3-2*u)


for side, sign in [("L", 1), ("R", -1)]:
    hip = pelvis + sign * .093 * left
    knee, ankle = marker(side+"KNE"), marker(side+"ANK")
    shoulder, elbow = marker(side+"SHO"), marker(side+"ELB")
    wrist = (marker(side+"WRA")+marker(side+"WRB"))/2
    for joint, start, finish in [("thigh", hip, knee), ("shin", knee, ankle),
                                  ("upper", shoulder, elbow), ("forearm", elbow, wrist)]:
        track(side+joint, direction(start, finish))
    sole = direction(marker(side+"HEE"), marker(side+"TOE"))
    pitch = -np.arctan2(sole[:,1],sole[:,2])
    track(side+"roll", pitch[:,None])
    track(side+"toeAngle", np.clip(np.arctan2(sole[:,0], sole[:,2]), -.50, .50)[:,None])
    for joint, name in [("HEE", "heel"), ("TOE", "ball")]:
        point = marker(side+joint)
        speed = np.linalg.norm(np.gradient(point[:,:2], axis=0)*rate, axis=1)
        floor = np.percentile(point[first:end,2], 6)
        support = (1-smooth(speed, .15, .85))*(1-smooth(point[:,2]-floor, .015, .073))
        track(side+name, support[:,None])

lateral = pelvis @ left
lateral -= np.interp(np.arange(len(lateral)), [first, end], [lateral[first], lateral[end]])
track("sway", (lateral-np.mean(lateral[first:end]))[:,None])
pelvic_line = direction(marker("RFWT"), marker("LFWT"))
track("hipYaw", (-np.arctan2(pelvic_line[:,2], pelvic_line[:,0]))[:,None])
shoulder_line = direction(marker("RSHO"), marker("LSHO"))
chest = direction(pelvis, (marker("RSHO")+marker("LSHO"))/2)
track("lean", np.stack([np.arctan2(chest[:,2],chest[:,1]), -np.arctan2(chest[:,0],chest[:,1]),
                        -np.arctan2(shoulder_line[:,2],shoulder_line[:,0])], axis=1))
soles = np.min([marker(n)[:,2] for n in ["LTOE","RTOE","LHEE","RHEE"]], axis=0)
floor = np.interp(np.arange(len(soles)), [first,end], [np.min(soles[first:first+5]),np.min(soles[end-3:end+5])])
track("flight", np.clip(soles-floor,0,.13)[:,None])
result = {"stride":round(float((pelvis[end]-pelvis[first])@forward),4), "frames":count,
          "seconds":round(float((end-first)/rate),5), "tracks":destination}
target = Path(__file__).resolve().parents[1] / "src/cinematic/getaway-run.json"
target.write_text(json.dumps(result,separators=(",",":"))+"\n", encoding="utf8")

# The seated actor backs onto a chair. Preserve the relative timing of the
# forward trunk fold, descending hips and subsequent head recovery. The game
# fits the measured curves to its individual seat heights and threshold width.
marker, rate = capture(sys.argv[2])
pelvis = sum(marker(name) for name in ["LFWT", "LBWT", "RFWT", "RBWT"]) / 4
forward = marker("LFWT") + marker("RFWT") - marker("LBWT") - marker("RBWT")
forward[:, 2] = 0
forward /= np.linalg.norm(forward, axis=1)[:, None]
left = np.stack([-forward[:, 1], forward[:, 0], np.zeros(len(forward))], axis=1)
shoulders = (marker("LSHO") + marker("RSHO")) / 2
head = sum(marker(n) for n in ["LFHD", "RFHD", "LBHD", "RBHD"]) / 4
spine = shoulders-pelvis
neck = head-shoulders
first, end = 106, 346
at = np.linspace(first, end, 48)
def sample(series):
    return np.rint(np.interp(at, np.arange(len(series)), series) * 1000).astype(int).tolist()
def pitch(v):
    return np.arctan2((v*forward).sum(axis=1), v[:, 2])
def roll(v):
    return np.arctan2((v*left).sum(axis=1), v[:, 2])
lower = (pelvis[first,2]-pelvis[:,2])/(pelvis[first,2]-pelvis[end,2])
curves = {"drop":sample(np.clip(lower,0,1)), "spine":sample(pitch(spine)),
          "shoulder":sample(roll(spine)), "head":sample(pitch(neck)),
          "seat":sample(np.clip((pelvis[first]-pelvis)@forward[first] /
                               ((pelvis[first]-pelvis[end])@forward[first]),0,1))}
target.with_name("getaway-seat.json").write_text(json.dumps(curves,separators=(",",":"))+"\n",encoding="utf8")
