"""Mix the starter's flag, gearbox and two waiting engines against the picture edit."""
import subprocess
import sys
import wave
from pathlib import Path

import imageio_ffmpeg
import numpy as np

RATE = 44100
SECONDS = 115 / 24
ASSETS = Path(__file__).resolve().parents[1] / "src"
time = np.arange(round(SECONDS * RATE)) / RATE
mix = np.zeros((len(time), 2))
rng = np.random.default_rng(491)


def mono(path):
    data = subprocess.check_output([imageio_ffmpeg.get_ffmpeg_exe(), "-v", "error", "-i", str(path),
                                   "-vn", "-ar", str(RATE), "-ac", "1", "-f", "f32le", "pipe:1"])
    return np.frombuffer(data, "<f4")


def pan(signal, position):
    mix[:, 0] += signal * np.sqrt((1 - position) / 2)
    mix[:, 1] += signal * np.sqrt((1 + position) / 2)


def curve(points):
    return np.interp(time, *zip(*points))


def engine(stem, speed, gain, position):
    recording = mono(ASSETS / "engines" / (stem + ".mp3"))
    phase = np.cumsum(curve(speed)) % len(recording)
    samples = np.interp(phase, np.arange(len(recording)), recording, period=len(recording))
    pan(samples * curve(gain), position)


bike = len(sys.argv)>2 and sys.argv[2]=="bike"
engine("superbike" if bike else "eight", [(0,.85),(.61,1.03),(1.17,1.43),(1.64,1.01),(3.36,1.15),(4.78,1.64)],
       [(0,.49),(.75,.74),(1.21,.80),(1.85,.43),(3.33,.54),(4.2,.86),(4.78,.53)], -.32)
engine("eight" if bike else "superbike", [(0,.68),(1.7,.93),(2.18,1.31),(2.7,.84),(4.78,1.52)],
       [(0,.18),(1.1,.19),(2.22,.44),(2.86,.21),(3.65,.42),(4.78,.56)], .52)

# The lever takes up slack and engages, then a heavier double snap follows
# the flag through the camera side of the arc.
latch = mono(ASSETS / "cinematic/boarding-latch.mp3")
for at, gain in ([(.31,.12),(.69,.20)] if bike else [(.24,.18),(.71,.40)]):
    start = round(at * RATE)
    aligned = np.zeros(len(time))
    aligned[start:start+len(latch)] = latch
    pan(aligned * gain, -.08)
noise = rng.normal(0, 1, len(time))
fabric = np.convolve(noise, np.ones(5) / 5, "same")
for at, strength in [(1.51,.16),(2.94,.28),(3.44,.42)]:
    age = np.maximum(time - at, 0)
    snap = (time >= at) * np.exp(-age*29) * (1 - np.exp(-age*230))
    pan(snap * (fabric + .30*noise) * strength, -.18)
rush = np.convolve(noise, np.ones(65)/65, "same")
pan(rush * curve([(0,.07),(3.4,.07),(3.94,.5),(4.31,.86),(4.78,.12)]), curve([(0,-.2),(3.6,-.5),(4.62,.75)]))
mix *= curve([(0,.65),(.08,1),(4.63,1),(SECONDS,0)])[:,None]
with wave.open(sys.argv[1], "wb") as out:
    out.setparams((2,2,RATE,0,"NONE",""))
    out.writeframes((np.tanh(mix*1.32)*29400).astype("<i2").tobytes())
