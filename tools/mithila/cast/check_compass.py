"""Measure the position of the gold pointer in untouched browser screenshots."""
from pathlib import Path
import json
import sys

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[3]


def measure(folder):
    records = json.loads((folder/'cues.json').read_text())
    result = []
    for frame in records:
        with Image.open(folder/(frame['name']+'.jpg')) as picture:
            pixels = np.asarray(picture, dtype=float)
            w, h = picture.size
        width, height = frame['logical']
        x0, y0 = frame['origin']
        x, y = (np.arange(w)+.5)/w*width-x0, (np.arange(h)+.5)/h*height-y0
        y, x = np.meshgrid(y, x, indexing='ij')
        r = np.hypot(x, y)
        red, green, blue = np.moveaxis(pixels, -1, 0)
        # The bright tip is fixed to the circumference. Exclude the arcs inside
        # the disk, the darker outline and the words outside it.
        mask = (r >= 34) & (r <= 49.5) & (red > 180) & (green > 141) & (red > blue+25)
        assert mask.any(), frame['name']
        weights = np.maximum(red[mask]+green[mask]-310., 0.)
        u = np.average(x[mask], weights=weights)
        v = np.average(y[mask], weights=weights)
        theta = np.arctan2(v, u)
        delta = np.degrees(np.arctan2(np.sin(theta-frame['dir']), np.cos(theta-frame['dir'])))
        print(frame['name'], 'bearing error', round(delta, 2), 'deg', 'observed radius', round(np.hypot(u, v), 2))
        result.append(dict(name=frame['name'], error_deg=round(float(delta),3), radius=round(float(np.hypot(u,v)),3)))
    (folder/'measured.json').write_text(json.dumps(result, indent=2)+'\n')
    assert len(result)==6 and all(abs(r['error_deg'])<8.0 and 33<r['radius']<45 for r in result)
    for first in (0, 3):
        assert abs(records[first]['yaw'] - records[first + 1]['yaw']) > .25


if __name__ == '__main__':
    for label in sys.argv[1:] or ['cast-music-touch']:
        measure(ROOT/'exports/ramayana-evidence'/label)
