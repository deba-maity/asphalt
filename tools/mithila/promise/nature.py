"""Prepare Thimras' CC0 Park Ambiences for the river and gardens.
Place the first 63 seconds (or more) of the original stereo WAVs in
tools/cache/mithila-nature as birds-part, wind-part and river-part.wav.
"""
from pathlib import Path

import numpy as np
from scipy.signal import butter, resample_poly, sosfilt
import soundfile as sf

ROOT = Path(__file__).resolve().parents[3]
SR = 24000


def field(name, low, high):
    raw, hz = sf.read(ROOT / 'tools/cache/mithila-nature' / (name + '-part.wav'))
    filtered = sosfilt(butter(4, [low, high], btype='bandpass', fs=hz, output='sos'), raw, axis=0)
    return resample_poly(filtered, SR, hz, axis=0)


def loop(source, seconds, start, overlap=2):
    n, a, k = seconds * SR, start * SR, overlap * SR
    x = source[a:a+n+k].copy()
    fade = np.linspace(0, np.pi / 2, k)[:, None]
    x[:k] = x[-k:] * np.cos(fade) + x[:k] * np.sin(fade)
    return x[:n]


def fade(x, enter=.12, leave=.24):
    y = x.copy()
    for v, length in ((y, enter), (y[::-1], leave)):
        n = round(length * SR)
        v[:n] *= np.sin(np.linspace(0, np.pi / 2, n))[:, None] ** 2
    return y


def store(name, x, db):
    gain = min(.86 / np.abs(x).max(), 10 ** (db / 20) / np.sqrt((x*x).mean()))
    file = ROOT / 'ramayana/audio' / ('promise-' + name + '.ogg')
    sf.write(file, gain*x, SR, subtype='VORBIS')
    print(name, round(file.stat().st_size / 1024), 'KiB')


def flight():
    """Staggered wing strokes, with the low push of air followed by feather noise."""
    t = np.arange(round(2.11*SR)) / SR
    field = np.zeros((len(t), 2))
    rng = np.random.default_rng(1449)

    def noise(lo, hi):
        raw = rng.normal(size=len(t))
        sig = sosfilt(butter(3, [lo, hi], btype='bandpass', fs=SR, output='sos'), raw)
        return sig / sig.std()

    for i, delay in enumerate((.114, .155, .193, .218, .285, .352)):
        centre = rng.uniform(.21, .4)
        pan = np.array([centre, 1.-centre]) if i % 2 else np.array([1.-centre, centre])
        period = 1. / rng.uniform(5.87, 6.47)
        bass, air, silk = noise(104, 418), noise(541, 1530), noise(3413, 7820)
        for k in range(9):
            age = t-delay-(k+.015*k*k)*period-rng.uniform(-.006, .006)
            envelope = np.exp(-.5*(age/.025)**2)
            clap = np.exp(-.5*((age+.008)/.0042)**2)
            return_wing = np.exp(-.5*((age-.075)/.018)**2)
            whoosh = envelope*(bass*.76+air*.303) + .261*clap*silk
            whoosh += .278*return_wing*(air+.23*silk)
            field += (.717**k*whoosh)[:, None] * pan
    # Short, soft return from the tree line.
    field[1472:] += .176*field[:-1472, ::-1]
    store('flight', fade(field, .06, .32), -20.5)


if __name__ == '__main__':
    flight()
    wind = field('wind', 150, 7300)
    river = field('river', 95, 5400)
    birds = field('birds', 1550, 8400)
    store('breeze', loop(wind, 26, 5), -25)
    store('current', loop(river, 19, 19), -20)
    store('outflow', fade(river[6*SR:10*SR], .31, 1.68), -15)
    for i, (start, end) in enumerate([(10.42, 13.08), (21.2, 24.43), (36.9, 39.83), (57.34, 59.74)]):
        store(f'chirp{i}', fade(birds[round(start*SR):round(end*SR)]), -19)
    # Cloth brush and two dull ground contacts as shoulder and hips land.
    rustle = wind[SR:SR+round(.82*SR)]
    t = np.arange(len(rustle)) / SR
    roll = rustle * (np.sin(np.pi*t/.82)**2)[:, None]
    roll /= np.sqrt((roll*roll).mean())
    for delay, strength in ((.293, 4), (.502, 2.2)):
        age = np.maximum(0, t-delay)
        roll += (strength*np.sin(2*np.pi*age*(108-85*age))*np.exp(-age*24))[:, None]
    store('tumble', fade(roll, .04, .12), -16)
