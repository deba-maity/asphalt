"""Trim two CC0 field recordings for the Sarayu herd and chariot horses.

These are production inputs. Playing and exporting use the checked-in
Vorbis clips and never contact a third-party site.
"""
from hashlib import sha256
from urllib.request import urlopen

import numpy as np
from scipy import signal
import soundfile as sf

from foley import FS, ROOT, write

# Cow and calf by Félix Blume, mastering by Adriana Santiago
# https://freesound.org/people/felix.blume/sounds/391026/
# Horse Snort.wav by black_trillium
# https://freesound.org/people/black_trillium/sounds/397236/
# Both released under CC0 1.0
# https://creativecommons.org/publicdomain/zero/1.0/
HERD = ('391026_1661766', '2fe0a017d27698f47e679d9dc5e0e50b89659f0df6327a978343d8aa1a1806d8')
MARE = ('397236_4889106', 'a135b3f16a1c06ddfd346cce70bc90415093ce8faefaf02abefd553775534560')


def source(track):
    name, digest = track
    folder = ROOT / 'tools/cache/kosala/field'
    folder.mkdir(exist_ok=True)
    cache = folder / (name.split('_')[0] + '.mp3')
    if not cache.exists():
        url = f'https://cdn.freesound.org/previews/{name[:3]}/{name}-hq.mp3'
        with urlopen(url, timeout=20) as reply:
            body = reply.read(2_500_000)
        if sha256(body).hexdigest() != digest:
            raise ValueError(f'Unexpected recording at {url}')
        cache.write_bytes(body)
    if sha256(cache.read_bytes()).hexdigest() != digest:
        raise ValueError(f'Wrong recording in {cache}')
    stereo, rate = sf.read(cache, always_2d=True)
    return signal.resample_poly(stereo.mean(axis=1), FS, rate)


def clip(track, name, start, end, fade):
    data = track[round(start*FS):round(end*FS)]
    sos = signal.butter(2, [73., 7950.], fs=FS, btype='bandpass', output='sos')
    data = signal.sosfiltfilt(sos, data)
    ramp = np.linspace(0., 1., round(fade*FS))**1.6
    data[:len(ramp)] *= ramp
    data[-len(ramp):] *= ramp[::-1]
    write(name, data, .69)


if __name__ == '__main__':
    cattle = source(HERD)
    horses = source(MARE)
    clip(cattle, 'herd', .19, 4.996, .35)
    clip(cattle, 'low', 6.876, 9.429, .23)
    clip(cattle, 'calf', 15.149, 17.61, .23)
    clip(horses, 'snort', .257, 1.16, .094)
    clip(horses, 'breath', 1.701, 2.637, .104)
