"""Bake body and head movement for the street scenes. Pass a directory of original CMU C3D files."""
import sys
from pathlib import Path

import numpy as np
from paired_markers import read_take, body_track

source = Path(sys.argv[1])
output = Path(__file__).resolve().parents[1] / "src/cinematic"
for filename, name, subjects in [
    ("18_08", "conversation", ("Justin", "rory")),
    ("20_11", "high-five", ("Justin1", "rory1")),
    ("20_02", "promenade", ("rory1", "Justin1")),
]:
    take = read_take(source / (filename+".c3d"))
    times = np.arange(0, (len(take[1])-1)/take[2], 1/24)
    paired = np.stack([body_track(take, actor, times, face=True) for actor in subjects], axis=1)
    if not np.isfinite(paired).all():
        raise ValueError(f"Missing marker in {filename}")
    (output / ("mercer-"+name+".bin")).write_bytes(np.rint(paired*1000).astype("<i2").tobytes())
    print(name, len(times), "frames at 24 fps")
