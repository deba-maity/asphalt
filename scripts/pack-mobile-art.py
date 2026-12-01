"""Package Nightshift menu images, district textures and contact shadows for mobile delivery."""
import json
from pathlib import Path
from PIL import Image

models = Path(__file__).resolve().parents[1] / "src" / "models"
destination = models / "shadow-sheets"
destination.mkdir(exist_ok=True)
atlas = json.loads((models / "contact-shadows.json").read_text(encoding="utf-8"))
with Image.open(models / "contact-shadows.webp") as master:
    # The shadow shader reads the red channel exclusively.
    pixels = master.getchannel("R")
width = pixels.width // atlas["cols"]
height = pixels.height // atlas["rows"]

def family(key):
    if key.startswith("bike"):
        return "bikes-" + str(int(key[4:]) // 2)
    if key.startswith("car"):
        return "cars"
    if key == "patrol" or key.startswith("street-"):
        return "traffic"
    return "utility"

families = {}
for key, frame in atlas["frames"].items():
    families.setdefault(family(key), []).append((key, frame))

result = {"sheets": {}, "frames": {}}
for name, frames in families.items():
    count = sum(len(frame["slots"]) for _, frame in frames)
    cols = min(4, count)
    rows = (count + cols - 1) // cols
    result["sheets"][name] = [cols, rows]
    image = Image.new("L", (width * cols, height * rows))
    index = 0
    for key, frame in frames:
        slots = []
        for source in frame["slots"]:
            x = (source % atlas["cols"]) * width
            y = (source // atlas["cols"]) * height
            mask = pixels.crop((x, y, x + width, y + height))
            image.paste(mask, ((index % cols) * width, (index // cols) * height))
            slots.append(index)
            index += 1
        result["frames"][key] = {"sheet":name, "slots":slots, "box":frame["box"]}
    path = destination / (name + ".webp")
    image.save(path, format="WEBP", lossless=True, method=6)
    with Image.open(path) as saved:
        if saved.convert("L").tobytes() != image.tobytes():
            raise ValueError(f"{name} changed the authored mask")
(destination / "layout.json").write_text(json.dumps(result, separators=(",", ":")) + "\n", encoding="utf-8")

# These photographed surfaces appear along the shoulder and beyond the barriers.
# Full-size sources remain available for High fidelity and large displays.
src = models.parent
for folder, name in [
    ("architecture", "coast-shops"), ("architecture", "dock-shops"), ("architecture", "mesa-shops"),
    ("architecture", "coast-facade"), ("architecture", "dock-facade"),
    ("landscape", "coast-dune"), ("landscape", "dock-ballast"), ("landscape", "mesa-wash"),
]:
    with Image.open(src / folder / (name + ".webp")) as source:
        size = tuple(round(x * .6875) for x in source.size)
        source.resize(size, Image.Resampling.LANCZOS).save(
            src / folder / (name + "-mobile.webp"), quality=87, method=6
        )
with Image.open(src / "cinematic" / "bank-alarm.webp") as source:
    source.thumbnail((528, 528), Image.Resampling.LANCZOS)
    source.save(src / "cinematic" / "bank-card.webp", quality=86, method=6)
