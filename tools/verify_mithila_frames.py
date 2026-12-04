"""Catch a missing or blank painted viewport behind an otherwise working HUD."""
import json
import sys
from pathlib import Path
from PIL import Image, ImageStat


def sample(filename):
    with Image.open(filename) as original:
        width, height = original.size
        region = original.crop((round(width * .12), round(height * .16),
                                round(width * .88), round(height * .72))).convert("RGB")
        region.thumbnail((160, 100))
        raster = region.load()
        pixels = [raster[x, y] for y in range(region.height) for x in range(region.width)]
        return {
            "mean_channel_deviation": round(sum(ImageStat.Stat(region).stddev) / 3, 2),
            "lit_fraction": round(sum(max(p) > 80 for p in pixels) / len(pixels), 3),
            "color_fraction": round(sum(max(p) - min(p) > 28 for p in pixels) / len(pixels), 3),
        }


if __name__ == "__main__":
    folder = Path(sys.argv[1])
    results = {}
    for name in ("road-turn", "road-stride", "court-reception", "reach", "rise",
                 "partial-draw", "full-draw", "fracture", "wedding-wide", "wedding-vow"):
        result = results[name] = sample(folder / (name + ".png"))
        if (result["mean_channel_deviation"] < 20 or result["lit_fraction"] < .5
                or result["color_fraction"] < .4):
            raise SystemExit(f"Missing painted scene in {name}: {result}")
    (folder / "frame-checks.json").write_text(json.dumps(results, indent=2), encoding="utf-8")
