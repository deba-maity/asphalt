"""Register the bare planes of the game's painted front pose to Rama's skinned torso."""

from functools import lru_cache
import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt, gaussian_filter, map_coordinates
from compile_performance_assets import ROOT


@lru_cache(maxsize=1)
def chest_plate():
    image = np.asarray(
        Image.open(ROOT / "ramayana/mithila/art/travel/walk-rama-body.webp").convert("RGBA"), float
    )
    y, x = np.mgrid[0:249, 0:119]
    row = 232 + y
    left = 1402 - x
    rgb = image[row, left, :3].copy()
    red, green, blue = rgb.transpose(2, 0, 1)
    mask = (
        (image[row, left, 3] > 0.9 * 255)
        & (red > 160.0)
        & (red > green * 1.32)
        & (green > blue * 1.26)
        & (green - blue < 84.0)
    )
    nipple = ((left - 1344.0) / 9.0) ** 2 + ((row - 341.0) / 7.0) ** 2 < 1.0
    mask |= nipple

    def exclude(stops, margin):
        py, px = np.array(stops).T
        centre = np.interp(row, py, px)
        return (row >= py[0] - margin) & (row <= py[-1] + margin) & (abs(left - centre) < margin)

    # Remove the two necklaces, narrow shoulder strap and waistband before transfer.
    mask &= ~exclude([(228, 1352), (246, 1363), (257, 1377), (266, 1394), (270, 1407)], 8.0)
    mask &= ~exclude(
        [(229, 1350), (257, 1357), (284, 1365), (310, 1375), (335, 1384), (352, 1391), (359, 1406)], 7.8
    )
    mask &= ~exclude([(239, 1309), (259, 1329), (282, 1351), (310, 1377)], 8.0)
    mask &= left > np.interp(
        row, [232, 245, 260, 320, 360, 410, 451, 481], [1360, 1332, 1315, 1310, 1309, 1314, 1318, 1330]
    )
    mask &= row < np.interp(left, [1280, 1318, 1350, 1390, 1407], [444, 451, 465, 473, 466])
    # Continue the surrounding skin tone and brushwork across those narrow occlusions.
    dist, indices = distance_transform_edt(~mask, return_indices=True)
    fill = rgb[indices[0], indices[1]]
    for channel in range(3):
        plane = np.where(mask, rgb[:, :, channel], fill[:, :, channel])
        for k in range(13):
            plane = np.where(mask, plane, gaussian_filter(plane, 1.8))
        fill[:, :, channel] = plane
    # Subtract broad illumination inherited from the painted pose. The mesh supplies
    # its own large light and shadow as the player turns; the atlas contributes only
    # the pectoral fold, sternum and oblique detail actually visible in the source.
    return fill - gaussian_filter(fill, (9.0, 9.0, 0.0))


def project(points):
    x, y, z = points.T
    width = np.abs(x)
    sy = np.interp(
        y,
        [1.025, 1.085, 1.16, 1.24, 1.305, 1.333, 1.36, 1.46, 1.52, 1.565],
        [477, 457, 424, 385, 356, 342, 329, 277, 246, 228],
    )
    scale = np.interp(y, [1.03, 1.16, 1.30, 1.42, 1.55], [536, 555, 584, 575, 535])
    sx = np.clip(width * scale, 0.0, 118.0)
    plate = chest_plate()
    color = np.stack(
        [map_coordinates(plate[:, :, k], [sy - 232, sx], order=1, mode="nearest") for k in range(3)], axis=1
    )
    color = np.clip(color, -20.0, 13.0) * [0.87, 0.73, 0.59]
    fade = lambda value, a, b: np.clip((value - a) / (b - a), 0.0, 1.0) ** 2 * (
        3.0 - 2.0 * np.clip((value - a) / (b - a), 0.0, 1.0)
    )
    strength = (
        fade(z, 0.036, 0.096)
        * (1.0 - fade(width, 0.136, 0.22))
        * fade(y, 1.036, 1.09)
        * (1.0 - fade(y, 1.48, 1.547))
    )
    clean = (
        fade(sy, 296.0, 326.0)
        * (1.0 - fade(sy, 429.0, 453.0))
        * fade(sx, 14.0, 32.0)
        * (1.0 - fade(sx, 78.0, 94.0))
    )
    return color, 0.94 * strength * clean
