"""Crown pigment with swept groups of strands derived from the side painting."""

import math
import numpy as np
from PIL import Image
from scipy.ndimage import map_coordinates, gaussian_filter


def grain_angle(theta, v):
    # The same coordinate defines the raised locks in geometry and their finer pigment.
    drift = 0.023 * np.sin(theta * 3.0 + v * 6.0) + 0.028 * np.sin(5.0 * theta - 5.7 * v)
    drift += 0.008 * np.sin(13.0 * theta + 10.0 * v) * np.sin(np.pi * v)
    return (theta - drift) / math.tau


def crown_panel(reference, hair_mask):
    h, w = 496, 1024
    y, x = np.mgrid[:h, :w]
    u = (x + 0.5) / w
    v = (y + 0.5) / h
    angle = math.tau * u
    side = np.arccos(np.cos(angle)) / math.pi
    foot = np.array([[329, 138], [305, 144], [273, 156], [242, 178], [203, 170], [167, 169], [135, 167]])
    crest = np.array([[270, 97], [254, 90], [237, 84], [213, 79], [184, 82], [161, 89], [140, 103]])
    xp = (
        np.interp(side, np.linspace(0.0, 1.0, len(foot)), foot[:, 0]) * (1.0 - v)
        + np.interp(side, np.linspace(0.0, 1.0, len(crest)), crest[:, 0]) * v
    )
    yp = (
        np.interp(side, np.linspace(0.0, 1.0, len(foot)), foot[:, 1]) * (1.0 - v)
        + np.interp(side, np.linspace(0.0, 1.0, len(crest)), crest[:, 1]) * v
    )
    xp += 8.0 * np.sin(np.pi * v)
    projection = [yp * reference.shape[0] / 459.0, xp * reference.shape[1] / 365.0]
    sampled = map_coordinates(reference, projection, order=1, mode="nearest")
    valid = map_coordinates(
        gaussian_filter(hair_mask.astype(float), 2.0), projection, order=1, mode="nearest"
    )
    # Fibres travel from the temples up and back into the knot. Short umber and copper
    # brush strokes sit on wider locks, with distinct partings and a broken highlight.
    flow = grain_angle(angle, v)

    def noise(q, count, seed):
        values = np.random.default_rng(seed).normal(0.0, 1.0, count)
        return np.interp(np.mod(q, 1.0), np.arange(count + 1) / count, np.r_[values, values[0]])

    clump = noise(flow, 24, 21)
    fibres = noise(flow + 0.002 * np.sin(angle * 9.0 + v * 27.0), 211, 53)
    lock = math.tau * (17.0 * flow + 0.19 * np.sin(4.0 * math.tau * flow - v * 0.84))
    crest = 0.5 + 0.5 * np.cos(lock)
    highlight = (0.46 + 0.54 * np.cos(2.3 * side - 4.7 * v) ** 2) * crest**1.33
    shade = 22.0 + 5.7 * clump + 7.8 * noise(flow, 84, 31) + 7.9 * fibres + 22.0 * highlight + 6.9 * crest
    shade += np.clip(fibres + 0.22 * clump - 0.3, 0.0, 1.0) * highlight * 8.0
    # Broad waves in the illustration sweep from the temple almost horizontally
    # into the knot. Keep patches of the actual brushwork between the raised locks.
    stroked = np.clip((noise(flow, 173, 76) - 0.28) * 1.4, 0.0, 1.0)
    intervals = noise(flow + 0.065 * v, 78, 39)
    copper = (
        stroked
        * np.clip(0.55 + 0.25 * intervals + 0.33 * np.sin(v * 15.0 + angle * 4.0), 0.0, 1.0)
        * highlight
    )
    shade += 46.0 * copper
    strength = (0.19 + 0.19 * np.sin(np.pi * side) ** 0.75) * valid
    grey = shade * (1.0 - strength) + np.clip(sampled, 13.0, 110.0) * strength
    # Fine strands track the same curved meridians as the broader waves.
    # Vary their value over a short length, so highlights break at the bends.
    thread = noise(flow + 0.0007 * np.sin(15.0 * angle + v * 37.0), 509, 401)
    break_up = noise(flow + 0.12 * v, 66, 332)
    glint = np.clip(0.55 * break_up + 0.75 * highlight, 0.0, 1.0)
    grey += (6.0 + 15.0 * glint) * thread + 4.1 * noise(flow, 308, 28)
    grey += 5.0 * np.sin(16 * math.tau * flow + 2.8) * np.sin(math.pi * v)
    # Break long highlights into short strands, with dark root and tip values.
    bristle = noise(flow + 0.0017 * np.sin(14.0 * angle + 29.0 * v), 993, 120)
    stroke = np.maximum(bristle - 0.45, 0.0) * np.clip(break_up + 0.1, 0.0, 1.0)
    grey = 26.0 + 0.60 * (grey - 28.0) + 11.0 * bristle + 29.0 * stroke
    grey *= 0.61 + 0.39 * np.clip(np.minimum(v, 1.0 - v) / 0.13, 0.0, 1.0)
    rgb = np.stack((grey * 1.155 + 3.0 + copper * 5.0, grey * 0.89 + 1.7, grey * 0.82 + 1.3), axis=2)
    return Image.fromarray(np.uint8(np.clip(rgb, 9, 255)))


def curl_panel(page, source, slot, projected, normals, uv):
    """Keep painted side highlights and lay longitudinal brushwork around the back of each curl."""
    cols, rows = 160, 180
    y, x = np.mgrid[:rows, :cols]
    u = np.clip((x - 3.5) / (cols - 8.0), 0.0, 1.0)
    v = np.clip((y - 3.5) / (rows - 8.0), 0.0, 1.0)
    st = [v * (projected.shape[0] - 1), u * (projected.shape[1] - 1)]

    def sample(img, at):
        return np.stack(
            [map_coordinates(img[..., i], at, order=1, mode="nearest") for i in range(img.shape[2])], axis=-1
        )

    local = sample(projected, st)
    face = np.abs(sample(normals, st)[..., 0])
    pigment = sample(source, [local[..., 1] * 512.0, local[..., 0] * 1024.0])
    # Seamless circumferential flow continues around surfaces edge-on to the
    # painting. It prevents the profile's flat brush strokes streaking across the rear view.
    offset = 0.16 * slot + 0.037 * np.sin(4.6 * v + 1.13 * slot)
    phi = math.tau * (u + offset)
    bundles = np.sin(3.0 * phi + 0.64 * np.sin(2.0 * phi + 3.4 * v))
    fibres = np.sin(37.0 * phi + 0.9 * np.sin(6.0 * phi + 4.0 * v))
    breaks = np.maximum(0.0, np.sin(v * 15.2 + slot + 0.6 * np.cos(2.0 * phi)))
    strands = np.clip((fibres + 0.28 * np.cos(53.0 * phi - 4.0 * v) - 0.4) * 1.7, 0.0, 1.0)
    value = 21.8 + 6.5 * bundles + 7.6 * np.sin(9.0 * phi + 2.5 * v) + 5.2 * fibres
    value += 6.6 * np.sin(math.pi * v) + (5.0 + 11.0 * breaks) * strands * (
        0.42 + 0.58 * (bundles * 0.5 + 0.5)
    )
    lengthwise = np.stack((value * 1.18 + 3.0, value * 0.91 + 1.0, value * 0.81 + 2.0), axis=-1)
    blend = np.clip((face - 0.32) / 0.56, 0.0, 1.0)
    blend = (0.60 * blend * blend * (3.0 - 2.0 * blend))[..., None]
    rgb = lengthwise + blend * (pigment - lengthwise)
    left = (slot % 4) * cols
    top = 145 + (slot // 4) * rows
    page.paste(Image.fromarray(np.uint8(np.clip(rgb, 0.0, 255.0))), (left, top))
    return np.column_stack(
        ((left + 4.0 + (cols - 8.0) * uv[:, 0]) / 1024.0, (top + 4.0 + (rows - 8.0) * uv[:, 1]) / 512.0)
    )
