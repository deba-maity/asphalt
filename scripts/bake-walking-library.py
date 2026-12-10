"""Bake distance-indexed gait cycles from CMU optical markers at a left heel strike.

Pass the normal, slow, brisk and second performer's C3D files in that order.
"""
from pathlib import Path
import sys
import json
import numpy as np
from paired_markers import body_track, read_take


def smooth(x, low, high):
    u = np.clip((x - low) / (high - low), 0, 1)
    return u * u * (3 - 2 * u)


def sample(path):
    labels, raw, fps = take = read_take(path)
    prefix = labels[0].split(":")[0]
    clock = np.arange(len(raw)) / fps

    def marker(name):
        points = raw[:, labels.index(prefix + ":" + name)]
        visible = np.flatnonzero(points[:, 3] >= 0)
        return np.column_stack([np.interp(clock, clock[visible], points[visible, k]) for k in range(3)]) / 1000

    body = body_track(take, prefix, clock, face=True)
    forward = body[:, 21]
    filtered = np.convolve(forward, np.ones(7) / 7, "same")
    peaks = [i for i in range(7, len(clock) - 7)
             if filtered[i] >= filtered[i - 1] and filtered[i] > filtered[i + 1]
             and filtered[i] > np.percentile(filtered, 62)]
    pairs = [(a, b) for a in peaks for b in peaks
             if .67 < (b - a) / fps < 1.90 and .60 < np.linalg.norm(body[b, :2] - body[a, :2]) < 2.32]
    if not pairs:
        raise ValueError(f"No matching heel strikes in {path.name}: {peaks}")
    start, end = min(pairs, key=lambda p: np.mean((body[p[0], 7:37] - body[p[1], 7:37]) ** 2)
                     + .3 * abs(body[p[1], 2] - body[p[0], 2]))
    hip = body[start:end + 1, :2]
    axis = hip[-1] - hip[0]
    stride = np.linalg.norm(axis)
    axis /= stride
    run = (hip - hip[0]) @ axis
    if np.any(np.diff(run) <= 0):
        raise ValueError(f"Reversed step in {path.name}")
    sway = (hip - hip[0]) @ np.array([-axis[1], axis[0]])
    rolls, supports, toe_angles = [], [], []
    heading = np.arctan2(axis[0], axis[1])
    for side in ("L", "R"):
        toe, heel = marker(side + "TOE"), marker(side + "HEE")
        foot = toe - heel
        pitch = np.arctan2(foot[:, 2], np.linalg.norm(foot[:, :2], axis=1))
        rolls.append(pitch - np.percentile(pitch[start:end + 1], 55))
        yaw = np.arctan2(foot[:, 0], -foot[:, 1]) - heading
        toe_angles.append(np.clip(np.arctan2(np.sin(yaw), np.cos(yaw)), -.55, .55))
        speed = np.minimum(np.linalg.norm(np.gradient(toe[:, :2], axis=0) * fps, axis=1),
                           np.linalg.norm(np.gradient(heel[:, :2], axis=0) * fps, axis=1))
        height = np.minimum(toe[:, 2], heel[:, 2])
        floor = np.percentile(height[start:end + 1], 8)
        supports.append((1 - smooth(speed, .17, .67)) * (1 - smooth(height - floor, .018, .070)))
    cycle = np.column_stack([body[start:end + 1], *(s[start:end + 1] for s in rolls + supports + toe_angles)])
    cycle[:, 0] = sway - np.mean(sway)
    cycle[:, 1] = 0
    cycle[:, 2] = np.unwrap(cycle[:, 2] - np.arctan2(axis[0], axis[1]))
    cycle[:, 2] -= 2 * np.pi * round(np.median(cycle[:, 2]) / (2 * np.pi))
    cycle[:, 3] -= np.mean(cycle[:, 3])
    for channel in (20, 35):
        cycle[:, channel] -= np.percentile(cycle[:, channel], 9)
    cycle += smooth(np.linspace(0, 1, len(cycle)), 0, 1)[:, None] * (cycle[0] - cycle[-1])
    cycle[:, 42:44] = np.clip(cycle[:, 42:44], 0, 1)
    distances = np.linspace(0, stride, 49)
    values = np.column_stack([np.interp(distances, run, col) for col in cycle.T])
    print(f"{path.stem}: frames {start}..{end}, {stride:.3f} m, {stride*fps/(end-start):.2f} m/s")
    return {"source": path.stem, "stride": round(float(stride), 5),
            "speed": round(float(stride * fps / (end - start)), 4),
            "frames": np.rint(values * 1000).astype(int).tolist()}


if __name__ == "__main__":
    styles = ("walk", "slow", "brisk", "companion")
    if len(sys.argv) != 5:
        raise SystemExit("Supply a C3D file for each style: " + ", ".join(styles))
    result = {style: sample(Path(file)) for style, file in zip(styles, sys.argv[1:])}
    output = Path(__file__).resolve().parents[1] / "src/cinematic/street-gaits.json"
    output.write_text(json.dumps(result, separators=(",", ":")) + "\n", encoding="utf8")
