"""Pack four rectified night elevations, a roof, and a masonry trim into one atlas."""
from pathlib import Path
import sys
from PIL import Image, ImageOps

root = Path(__file__).resolve().parents[1]
source = Image.open(sys.argv[1]).convert("RGB")
size = (1024, 768)
atlas = Image.new("RGB", size)
width, height = source.size
for row in range(2):
    for col in range(2):
        cut = source.crop((col*width//2, row*height//2, (col+1)*width//2, (row+1)*height//2))
        cell = cut.resize((512, 336), Image.Resampling.LANCZOS)
        atlas.paste(cell, (512*col, 336*row))
pavers = Image.open(root/"src/architecture/pavers.webp").convert("RGB")
roof = ImageOps.colorize(ImageOps.grayscale(pavers), "#14171b", "#41454b")
atlas.paste(roof.resize((512,96)), (0,672))
trim = ImageOps.colorize(ImageOps.grayscale(pavers), "#2b2928", "#867b6b")
atlas.paste(trim.resize((256,96)), (512,672))
atlas.paste(pavers.resize((256,96)), (768,672))
atlas.save(root/"src/architecture/neighborhood.webp", quality=86, method=6)
