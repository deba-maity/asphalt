"""Paint the woven floral borders of Rama's teal road garment at their physical scale."""

import math
import numpy as np
from PIL import Image, ImageDraw
from neck import ART


def spray(ink, cx, cy, reach, height, mirror=1):
    umber = (162, 106, 42)
    gold = (227, 174, 76)
    lit = (246, 192, 94)
    t = np.linspace(0.0, 1.0, 27)
    stem = [(cx + reach * u, cy + mirror * height * (0.72 * math.sin(math.pi * u) - 0.45 * u)) for u in t]
    ink.line(stem, fill=umber, width=4)
    ink.line(stem, fill=gold, width=2)
    for i, direction in [(4, -1), (8, 1), (12, -1), (16, 1), (20, -1), (24, 1)]:
        x, y = stem[i]
        dx = math.copysign(1.0, reach)
        dy = mirror * direction
        ink.polygon(
            [(x, y), (x + 4 * dx, y + 2 * dy), (x + 8 * dx, y + 8 * dy), (x + 3 * dx, y + 6 * dy)],
            fill=gold,
        )
        ink.line([(x + dx, y + dy), (x + 6 * dx, y + 6 * dy)], fill=lit, width=1)


def blossom(ink, cx, cy, radius):
    for i in range(10):
        a = math.tau * i / 10
        along = np.array([math.cos(a), math.sin(a)])
        across = np.array([-along[1], along[0]])
        p = np.array([cx, cy])
        petals = [
            p + along * radius * 0.15,
            p + along * radius * 0.49 - across * radius * 0.17,
            p + along * radius * 0.85 - across * radius * 0.11,
            p + along * radius,
            p + along * radius * 0.82 + across * radius * 0.13,
            p + along * radius * 0.48 + across * radius * 0.17,
        ]
        ink.polygon([tuple(v) for v in petals], fill=(234, 168, 62))
        ink.line(
            [tuple(p + along * radius * 0.26), tuple(p + along * radius * 0.78)],
            fill=(253, 199, 97),
            width=2,
        )
    k = max(2, round(radius * 0.19))
    ink.ellipse((cx - k, cy - k, cx + k, cy + k), fill=(142, 75, 34), outline=(241, 180, 67), width=1)
    ink.point((cx, cy), fill=(255, 219, 135))


def brocade():
    w, h = 896, 284
    y, x = np.mgrid[:h, :w]
    # Handloom fibres carry small colour variations even away from the embroidery.
    rng = np.random.default_rng(23)
    warp = np.sin(math.tau * x / 3.3) + 1.3 * np.sin(math.tau * y / 4.3)
    wave = 5.2 * np.cos(y / h * 5.4 * np.pi + 0.37 * np.sin(x / w * math.tau)) + 2.5 * np.sin(
        y / h * 8.1 * np.pi
    )
    rgb = np.array([26.0, 95.0, 87.0]) + (warp + wave + rng.normal(0.0, 1.0, (h, w)))[:, :, None] * [
        0.67,
        0.91,
        0.89,
    ]
    image = Image.fromarray(np.uint8(np.clip(rgb, 0, 255)))
    ink = ImageDraw.Draw(image)
    for top, bottom in [(4, 11), (18, 53), (61, 63), (232, 235), (244, 266), (275, 280)]:
        ink.rectangle((0, top, w, bottom), fill=(175, 124, 52))
        ink.line((0, top, w, top), fill=(236, 182, 85), width=2)
        ink.line((0, bottom, w, bottom), fill=(118, 82, 43), width=2)
    for cx in range(-28, w + 29, 28):
        points = [(cx, 35), (cx + 10, 24), (cx + 20, 35), (cx + 10, 46)]
        ink.polygon(points, fill=(55, 102, 79), outline=(239, 181, 83), width=2)
        ink.line(
            (cx + 5, 36, cx + 11, 30, cx + 15, 35, cx + 10, 40, cx + 6, 37), fill=(217, 159, 69), width=2
        )
        ink.arc((cx + 16, 28, cx + 28, 43), 242, 112, fill=(243, 191, 92), width=3)
        ink.polygon(
            [(cx + 2, 255), (cx + 9, 248), (cx + 16, 255), (cx + 9, 262)],
            fill=(42, 93, 78),
            outline=(229, 173, 73),
        )
    for i, cx in enumerate(range(-112, w + 113, 112)):
        cy = 104 + int(8 * math.cos(i * math.pi))
        if i % 2:
            blossom(ink, cx, cy, 19)
            spray(ink, cx + 6, cy + 9, 47, 11)
            spray(ink, cx - 5, cy + 10, -35, 12, -1)
        else:
            spray(ink, cx - 26, cy + 7, 62, 21, -1)
    for i, cx in enumerate(range(-48, w + 49, 56)):
        y0 = 202 + int(3 * math.cos(i * math.pi))
        spray(ink, cx - 21, y0, 42, 7, (-1) ** i)
        if i % 2:
            blossom(ink, cx + 18, y0 - 6, 7)
    # A very fine alternating warp passes over the opaque embroidery too.
    a = np.asarray(image, dtype=float) + (0.75 * warp)[:, :, None]
    Image.fromarray(np.uint8(np.clip(a, 0, 255))).save(ART / "road-rama-wrap.webp", quality=96, method=5)
