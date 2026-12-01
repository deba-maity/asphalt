"""Bake regional ground-cover weights. Run from the project root with Pillow and NumPy."""
from pathlib import Path
import json

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

root = Path(__file__).resolve().parents[1] / "src" / "landscape"
size = 512
extent = 2800
axis = ((np.arange(size) + .5) / size - .5) * extent
x, z = np.meshgrid(axis, axis)

def smooth(start, end, value):
    t = np.clip((value - start) / (end - start), 0, 1)
    return t * t * (3 - 2 * t)

def noise(rng, steps):
    samples = rng.integers(0, 256, size=(steps, steps), dtype=np.uint8)
    image = Image.fromarray(samples).resize((size, size), Image.Resampling.BICUBIC)
    return np.asarray(image, dtype=float) / 255

def pixel(value):
    return (value / extent + .5) * size

for index, district in enumerate(("coast", "dock", "mesa")):
    rng = np.random.default_rng(3952 + index)
    broad, medium, fine = (noise(rng, n) for n in (11, 52, 136))
    if district == "coast":
        reach = np.abs(x)
        north = -288 + 91 * np.exp(-(((x - 100) / 185) ** 4)) + 108 * smooth(680, 1200, reach) + 6 * np.sin(x * .012)
        south = 340 + 190 * np.exp(-(((x - 75) / 390) ** 2)) - 90 * smooth(900, 1250, reach) + 9 * np.sin(x * .011)
        inland = smooth(16, 89, np.minimum(z - north, south - z) + 23 * (medium - .5))
        weight = .04 + inland * (.46 + .52 * broad) + .35 * (medium - .5) + .09 * (fine - .5)
    elif district == "dock":
        # Solid hardstanding around the quays gives way to gravel at the edge of each yard.
        north = -279 - 33 * smooth(-215, -75, x)
        inland = smooth(17, 97, z - north)
        beds = smooth(.42, .66, .45 * broad + .55 * medium)
        weight = .07 + inland * (.28 + .62 * beds) + .09 * (fine - .5)
    else:
        # Dry channels follow the valley floor and spread into alluvial fans.
        along = x * .68 + z * .18
        across = z - x * .30 + 60 * np.sin(along * .006) + medium * 19
        channel = 1 - smooth(4, 43, np.abs((across + 105) % 210 - 105))
        weight = .09 + .52 * channel + .33 * broad + .27 * (medium - .5) + .12 * (fine - .5)

    # Softer, scuffed ground sits beneath the surveyed shops in both layouts.
    yards = Image.new("L", (size, size), 255)
    draw = ImageDraw.Draw(yards)
    for variant in ("compact", "full"):
        lots = json.loads((root / "layouts" / (district + "-" + variant + ".json")).read_text())["lots"]
        for lx, lz, _, _ in lots:
            px, pz = pixel(lx), pixel(lz)
            draw.ellipse((px - 2.1, pz - 1.8, px + 2.1, pz + 1.8), fill=74)
    weight *= np.asarray(yards.filter(ImageFilter.GaussianBlur(.75)), dtype=float) / 255
    image = Image.fromarray(np.uint8(np.clip(weight, 0, 1) * 255))
    image.save(root / (district + "-cover.webp"), quality=79, method=6)
