"""Bake the garage panorama and two compact lighting probes from Poly Haven HDRIs."""
import argparse
import tempfile
import urllib.request
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

root = Path(__file__).resolve().parents[1] / "src/cinematic"
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--cache", type=Path, default=Path(tempfile.gettempdir()) / "lets-race-lighting")
cache = parser.parse_args().cache
cache.mkdir(parents=True, exist_ok=True)


def source(name, size):
    file = cache / (name + ("" if size == "1k" else "_" + size) + ".hdr")
    if not file.exists():
        url = f"https://dl.polyhaven.org/file/ph-assets/HDRIs/hdr/{size}/{name}_{size}.hdr"
        req = urllib.request.Request(url, headers={"User-Agent": "LetsRaceBabyFilm/1.0"})
        with urllib.request.urlopen(req, timeout=60) as response:
            file.write_bytes(response.read())
    return cv2.imread(str(file), cv2.IMREAD_UNCHANGED)


for key, asset in [("parking_garage", "curb"), ("rooftop_night", "meet")]:
    radiance = source(key, "1k")
    reduced = cv2.resize(radiance, (512, 256), interpolation=cv2.INTER_AREA)
    # Preserve specular detail near real lamps without pinprick highlights
    # overwhelming an eight-bit phone display.
    luminance = reduced.max(axis=2, keepdims=True)
    reduced *= np.where(luminance > 12, (12 + np.log1p(np.maximum(0,luminance-12))*3) / np.maximum(.001,luminance), 1)
    if not cv2.imwrite(str(root / (asset + "-light.hdr")), reduced):
        raise ValueError("Could not encode " + asset)

# Apply one display grade to the full sphere so the adjoining walls and
# painted parking lines keep the same exposure through the reverse angle.
rgb = source("parking_garage", "4k")[:, :, ::-1]
rgb = cv2.resize(rgb, (3072, 1536), interpolation=cv2.INTER_AREA)
rgb *= np.array([.83, .91, 1.04], dtype=np.float32)
y = np.linspace(0, 1, rgb.shape[0])[:,None,None]
windows = np.clip((y-.35)/.08,0,1)*np.clip((.60-y)/.07,0,1)
bright = np.clip((rgb.max(axis=2,keepdims=True)-.18)/.40,0,1)
rgb *= 1 - windows*bright*np.array([.93,.89,.78],dtype=np.float32)
rgb *= .56
mapped = np.clip((rgb * (2.51 * rgb + .03)) / (rgb * (2.43 * rgb + .59) + .14), 0, 1)
display = np.where(mapped < .0031308, 12.92 * mapped, 1.055 * mapped ** (1 / 2.4) - .055)
Image.fromarray(np.uint8(display * 255)).save(root / "bank-garage.webp", quality=87, method=6)
