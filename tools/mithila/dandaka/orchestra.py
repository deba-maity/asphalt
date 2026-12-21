"""The forest fight sound palette. No recordings, presets or samples.

Run with the dialogue Python environment. All pitches are in hertz.
"""
from pathlib import Path

import numpy as np
import soundfile as sf

OUT = Path(__file__).resolve().parents[3] / "ramayana/mithila/space/dandaka"
RATE = 32000
TAU = np.pi * 2
rng = np.random.default_rng(55761)


def clock(length):
    return np.arange(round(RATE * length)) / RATE


def sine(f):
    return np.sin(TAU * np.cumsum(f) / RATE)


def band(t, base, width):
    f = np.fft.rfftfreq(len(t), 1 / RATE)
    noise = np.fft.rfft(rng.normal(size=len(t)))
    noise *= np.exp(-.5 * ((f - base) / width) ** 2)
    noise[f < 35] = 0
    y = np.fft.irfft(noise, n=len(t))
    return y / y.std()


def pan(y, balance):
    return np.column_stack((y * np.sqrt(1 - balance), y * np.sqrt(1 + balance)))


def mix(output, instant, y, balance):
    n = round(RATE * instant)
    m = min(len(y), len(output) - n)
    if m > 0:
        output[n:n + m] += pan(y[:m], balance)


def render(key, y, volume=.775, reverb=.32):
    t = np.arange(len(y)) / RATE
    if y.ndim == 1:
        y = pan(y, .04)
    # Non-periodic diffuse echoes from the trees.
    dry = y.copy()
    for onset, weight in [(.029, .55), (.061, .42), (.093, .27), (.127, .35), (.203, .16), (.312, .08)]:
        n = round(RATE * onset)
        y[n:] += dry[:-n, ::-1] * reverb * weight
    y *= (np.clip(t / .003, 0, 1) * np.clip((t[-1] - t) / .071, 0, 1))[:, None]
    y = np.tanh(y / np.max(np.abs(y)) * 1.24) * volume
    path = OUT / ("dandaka-" + key + ".ogg")
    sf.write(path, y, RATE)
    x, hz = sf.read(path)
    assert hz == RATE and x.shape == y.shape and np.max(np.abs(x)) < .99
    print(f"{key:11} {t[-1]:5.2f}s   peak {np.max(np.abs(x)):.3f}  {path.stat().st_size:6d} bytes")


def drum(freq, length, strike=.028):
    t = clock(length)
    envelope = np.minimum(1., t / .0043)
    hit = np.exp(-t / strike)
    pitch = freq * (1 + .64 * hit + .087 * np.exp(-12 * t))
    y = (sine(pitch) + .42 * sine(1.524 * pitch)) * np.exp(-7.1 * t)
    y += .36 * sine(2.967 * pitch) * np.exp(-13.9 * t)
    y += (.37 * band(t, 736, 470) + .16 * band(t, 3107, 1170)) * hit
    return envelope * y


def iron():
    t = clock(1.67)
    out = np.zeros((len(t), 2))
    mix(out, .052, drum(142, .526, .013), -.13)
    for timbre, pan_position, start in [(1., -.42, .048), (.893, .41, .064)]:
        y = .0 * t
        for freq, weight, life in [(817, .63, .23), (1523, .57, .38), (2941, .32, .15), (3828, .28, .29),
                                   (4680, .23, .21), (6537, .121, .16)]:
            y += weight * sine(timbre * freq * (1 - .014 * np.exp(-34 * t))) * np.exp(-t / life)
        y += (band(t, 3444, 1777) + .41 * band(t, 904, 316)) * np.exp(-t / .044)
        mix(out, start, y * np.clip(720 * t, 0, 1), pan_position)
    render("iron", out, .74)


def flights():
    t = clock(1.72)
    out = np.zeros((len(t), 2))
    for rank in range(3):
        for i in range(29):
            accord = clock(rng.uniform(.18, .51))
            f = accord / accord[-1]
            tilt = rng.uniform(656, 2113)
            wind = np.sin(np.pi * f) ** 3
            glide = tilt * (1.11 - .5 * f)
            y = (.16 * sine(glide) + .27 * band(accord, tilt * 1.17, .67 * tilt)) * wind
            y += .46 * band(accord, tilt * .412, 188) * np.sin(np.pi * f) ** 1.5
            mix(out, .02 + .209 * rank + rng.uniform(.0, .244), y, rng.uniform(-.92, .92))
    render("shafts", out, .774, .76)
    t = clock(.673)
    y = band(t, 436, 313) + band(t, 1287, 464) * .52 + band(t, 3725, 1510) * .21
    y *= np.exp(-((t - .236) / .109) ** 2)
    render("swing", pan(y, np.tanh((t - .25) * 17) * .691))


def cracking():
    t = clock(1.989)
    out = np.zeros((len(t), 2))
    mix(out, .043, drum(51, 1.31, .04), .0)
    for section in range(61):
        t = clock(.317)
        start = .044 + .973 * rng.random() ** 2.73
        f = rng.uniform(139, 2682)
        y = band(t, f, f * .51) * np.exp(-t / rng.uniform(.016, .079))
        y *= np.clip(t / .002, 0, 1) * .51 * (1 - start * .73)
        mix(out, start, y, rng.uniform(-.79, .79))
    mix(out, .06, drum(89, .937), -.1)
    render("splinter", out, .792, .673)


def march():
    t = clock(8.64)
    out = np.zeros((len(t), 2))
    blur = band(t, 144, 94) + .41 * band(t, 542, 217)
    out += pan(.041 * blur, .79 * np.sin(t * 1.17))
    steps = [drum(hz, .263, .031) for hz in [67, 87, 109, 121, 167]]
    for beat in range(18):
        for j in range(43):
            at = beat * .47 + rng.uniform(.0, .26)
            mix(out, at, steps[j % len(steps)] * rng.uniform(.011, .094), rng.uniform(-.97, .97))
        if beat % 4 in (0, 1, 3):
            mix(out, .052 + beat * .47, drum(47 if beat % 4 == 0 else 68, .73), .43 * np.cos(beat))
    render("march", out, .71, .791)


if __name__ == "__main__":
    render("drum", drum(55, 1.39), .84, .73)
    iron()
    flights()
    cracking()
    march()
