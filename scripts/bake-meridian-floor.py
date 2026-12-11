"""Lay the bank's limestone and green-marble inlay from its original stone swatches."""
from pathlib import Path

import numpy as np
from PIL import Image

art = Path(__file__).resolve().parents[1] / "src/cinematic"
size = 768
y, x = np.mgrid[0:size, 0:size]
rng = np.random.default_rng(224)
green = np.asarray(Image.open(art / "counter-marble.webp").convert("RGB"))
stone = np.asarray(Image.open(art / "marlow-terrazzo.webp").convert("RGB"))
# Clean centres from differently cut limestone slabs, clear of the hotel's inlay.
patches = [stone[20:113, 21:118], stone[147:241, 142:234],
           stone[282:368, 24:117], stone[414:505, 288:364]]
panel = size // 3
floor = np.zeros((size, size, 3), dtype=float)

for row in range(3):
    for col in range(3):
        patch = patches[(2 * row + col) % len(patches)]
        patch = np.rot90(patch, (3 * row + col) % 4)
        patch = np.asarray(Image.fromarray(patch).resize((panel, panel), Image.Resampling.BICUBIC), dtype=float)
        intensity = patch @ [0.30, 0.58, 0.12]
        base = np.array([157, 142, 117]) + rng.normal(0, 2.0)
        grain = rng.normal(0, 1.7, (panel, panel))
        mottling = (intensity - np.median(intensity)) * .80 + grain
        floor[row*panel:(row+1)*panel, col*panel:(col+1)*panel] = base + mottling[:, :, None]

# A continuous three-slab repeat. Each clipped corner meets the other three
# across its joint, so a green lozenge is laid into the floor at every crossing.
dx = np.minimum(x % panel, panel - x % panel)
dy = np.minimum(y % panel, panel - y % panel)
stone_green = green[(y + 73) % 512, (x + 29) % 512].astype(float)
diamond = dx + dy
insert = diamond < 46
floor[insert] = stone_green[insert] * .86 + [17, 18, 16]
mortar = (np.minimum(dx, dy) < 1.15) & ~insert
floor[mortar] = .71 * floor[mortar]
lead = (diamond >= 45) & (diamond < 48)
floor[lead] = .45 * floor[lead] + [57, 49, 36]
bead = (diamond >= 51) & (diamond < 53)
floor[bead] = floor[bead] * .75
Image.fromarray(np.uint8(np.clip(floor, 0, 255))).save(art / "meridian-floor.webp", quality=84, method=6)
