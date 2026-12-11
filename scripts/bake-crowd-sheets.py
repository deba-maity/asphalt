"""Bake single-level sRGB BC7 versions of the crowd's eight-direction performance sheets.

Requires Pillow and ispc_texcomp. The originals remain the fallback on other GPUs.
The frozen frames reserve a gutter in each cell and use linear sampling without mipmaps.
"""
import gzip
from pathlib import Path
import struct

from PIL import Image
from ispc_texcomp import BC7EncSettings, RGBASurface, compress_blocks_bc7

directory = Path(__file__).resolve().parents[1] / "src/cinematic/sideline"
settings = BC7EncSettings.from_profile("alpha_slow")
for source in sorted(directory.glob("*.webp")):
    with Image.open(source) as original:
        image = original.convert("RGBA").transpose(Image.Transpose.FLIP_TOP_BOTTOM)
    if image.width % 4 or image.height % 4:
        raise ValueError(f"{source} must contain whole 4 by 4 blocks")
    rgba = RGBASurface(image.tobytes(), image.width, image.height)
    blocks = compress_blocks_bc7(rgba, settings)
    # KTX 1.1, COMPRESSED_SRGB_ALPHA_BPTC_UNORM, one face and one level.
    header = b"\xabKTX 11\xbb\r\n\x1a\n" + struct.pack(
        "<13I", 0x04030201, 0, 1, 0, 0x8E8D, 0x1908,
        image.width, image.height, 0, 0, 1, 1, 0)
    target = source.with_suffix(".ktx.gz")
    target.write_bytes(gzip.compress(header + struct.pack("<I", len(blocks)) + blocks,
                                     compresslevel=8, mtime=0))
    print(target.name, target.stat().st_size)
