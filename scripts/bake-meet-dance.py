"""Bake the paired CMU 60_01 salsa take into the game's two crowd rigs.

Usage: python scripts/bake-meet-dance.py path/to/60_01.c3d
Requires c3d and numpy. Positions and unit directions use signed millimetres.
"""
from pathlib import Path
import sys
import numpy as np
from paired_markers import read_take, body_track

take = read_take(sys.argv[1])
times = np.arange(5.45, 34.95, 1/24)
roles = [body_track(take, subject, times) for subject in ("dancerfemale", "dancermale")]
data = np.rint(np.stack(roles, axis=1) * 1000).astype("<i2")
dest = Path(__file__).resolve().parents[1] / "src/cinematic/mercer-duet.bin"
dest.write_bytes(data.tobytes())
print(f"{dest.name}: {len(times)} paired frames, {data.shape[-1]} channels per dancer")
