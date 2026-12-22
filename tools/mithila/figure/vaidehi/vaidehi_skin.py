"""Paint the Vaidehi sculpt in its own cylindrical chart.

The horizontal coordinate is compressed behind the ears. The split meridian
passes down the nape. Only v < .875 is occupied by the sculpt. Inputs are the
original millimetres (lateral, forward, elevation), parametric rows/angles,
seam flags and scene-linear Pigment sampled in the Blender extraction.
"""
import numpy as np
from PIL import Image, ImageDraw


# Give the lids and lips more texels per mm than the scalp and lower jaw.
_Q = [-102.99, -82., -61., -15., 0., 25., 60., 119.]
_V = [.854, .785, .675, .445, .365, .240, .133, .014]


def _smooth(x, start, end):
    t = np.clip((x-start)/(end-start), 0., 1.)
    return t*t*(3.-2.*t)


def _gauss(x, width):
    return np.exp(-(x/width)**2)


def _u(theta):
    return .5 + (.488/np.arctan(np.pi))*np.arctan(theta)


def chart(q, theta, upper):
    """Return the single-valued coordinates before splitting the back seam."""
    # Separate top and bottom waterlines so that kohl cannot bleed onto
    # the lower lid. The corner vertices remain shared and undistorted.
    w = 69.*np.abs(np.sin(theta))
    side = np.where((q > 0.) | upper, 1., -1.)
    opening = .93*_smooth(np.abs(w-31.5), 15.5, 11.)*(np.cos(theta) > .45)
    level = q + side*opening*_smooth(abs(q), 11., 0.)
    uv = np.column_stack((_u(theta), np.interp(level, _Q, _V)))
    # The two radial fans replace terminal collapsed rings in the Blender
    # sculpt. Move their centres clear of the perimeter in texture space.
    pole = np.isclose(theta, -np.pi)
    uv[pole & (q == q.max())] = (.5, .004)
    uv[pole & (q == q.min())] = (.5, .866)
    return uv


def _preview_light(p, f):
    """Unoccluded normal for previews. The production bake uses face_light."""
    xyz = p[:, [0, 2, 1]].astype(float)
    a, b, c = xyz[f].transpose(1, 0, 2)
    face = np.cross(b-a, c-a)
    normal = np.zeros_like(xyz)
    for ids in f.T:
        np.add.at(normal, ids, face)
    return normal/np.maximum(np.linalg.norm(normal, axis=1, keepdims=True), 1.e-12)


def _resample(data, uv, q, theta, upper, n):
    """Welded bands become two rows along the lid and mouth openings.

    Interpolate around each latitude, then along the resulting meridians.
    This leaves edge padding for mipmaps, including inside both eye holes.
    """
    columns, x = np.unique(theta, return_inverse=True)
    rows, y = np.unique(q + .0001*upper, return_inverse=True)
    grid = np.full((len(rows), len(columns)), -1, dtype=int)
    grid[y, x] = np.arange(len(q))
    j, i = np.where(grid < 0)
    grid[j, i] = grid[j-1, i]
    if grid.min() < 0:
        raise ValueError('Expected a latitude grid with doubled aperture rows')
    # Repeat the first meridian at the right margin, across the nape.
    grid = np.column_stack((grid, grid[:, 0]))
    u = _u(np.r_[columns, np.pi])
    field = np.column_stack((uv[:, 1], data))[grid[::-1]]
    # Extrapolate the cap finish to the fans and texture border.
    field[[0, -1], :, 0] = np.array([_V[-1], _V[0]])[:, None]
    pixels = (np.arange(n)+.5)/n
    i = np.searchsorted(u, pixels).clip(1, len(u)-1)
    t = np.clip((pixels-u[i-1])/(u[i]-u[i-1]), 0., 1.)
    field = field[:, i-1]*(1.-t[None, :, None]) + field[:, i]*t[None, :, None]
    height = int(.875*n)
    result = np.empty((height, n, data.shape[1]), dtype=np.float32)
    for j in range(n):
        v = field[:, j, 0]
        for k in range(data.shape[1]):
            result[:, j, k] = np.interp(pixels[:height], v, field[:, j, k+1])
    return result


def _ridge(x, sign):
    # Smooth interpolation of Vaidehi's asymmetric supraorbital arches.
    t = np.array([0., 13., 18., 27., 35., 41., 47., 55., 60.])
    v = np.array([13.3, 14.8, 15.3, 17.1, 18.85, 19.13, 17.65, 12.9, 9.])
    slope = np.diff(v)/np.diff(t)
    a, b = slope[:-1], slope[1:]
    m = np.r_[slope[0], np.where(a*b > 0., 2*a*b/(a+b), 0.), slope[-1]]
    i = np.clip(np.searchsorted(t, x)-1, 0, len(t)-2)
    span = t[i+1]-t[i]
    f = np.clip((x-t[i])/span, 0., 1.)
    return (v[i]+(v[i+1]-v[i])*f*f*(3.-2.*f)
            + f*(1.-f)*span*((1.-f)*m[i]-f*m[i+1]) + sign*.58)


def _filaments(n):
    # Subpixel coverage at the roots, tapering to a thread near each tip.
    scale = 4
    top, bottom = int(.225*n), int(.334*n)
    layer = Image.new('L', (n*scale, (bottom-top)*scale))
    draw = ImageDraw.Draw(layer)
    rng = np.random.default_rng(1806)
    t = np.linspace(0., 1., 10)
    for s in (-1, 1):
        for _ in range(322):
            start = rng.uniform(12.9, 50.3)
            height = 1.94*_smooth(start, 56., 38.)+.29
            x = start+t*rng.uniform(2.9, 6.4)*(.39+.61*_smooth(start, 12., 23.))
            y = _ridge(x, s)+height*(rng.uniform(-1.39, .81)+rng.uniform(.4, 1.12)*t-.16*t*t)
            radius = rng.uniform(.048, .082)*(.43+.57*_smooth(start, 13., 20.))
            width = np.interp(y, [9., 16., 22.], [69., 69., 69.5])
            u = _u(s*np.arcsin(x/width))*n*scale
            v = (np.interp(y, _Q, _V)*n-top)*scale
            ends = list(zip(u, v))
            strength = rng.uniform(.57, .96)*_smooth(start, 53., 47.)
            for k in range(len(ends)-1):
                w = radius*2.*(1.-t[k]**2.3)*n*.005*scale
                draw.line(ends[k:k+2], int(strength*255*min(1., w)), max(1, round(w)))
    hair = layer.resize((n, bottom-top), Image.Resampling.LANCZOS)
    return top, bottom, np.asarray(hair, np.float32)/255.


def _grain(rng, width, height, spacing):
    noise = rng.standard_normal((height//spacing+2, width//spacing+2), dtype=np.float32)
    field = Image.fromarray(noise).resize((width, height), Image.Resampling.BICUBIC)
    return np.asarray(field)


def _tint(image, colour, amount):
    image += (np.asarray(colour, np.float32)-image)*amount[..., None]


def _finish(surface, n):
    h = len(surface)
    rng = np.random.default_rng(231)
    # Small colour modulations at the scale of pores, capillaries, and
    # diffuse tissue. Keep specular response and light direction in Godot.
    grain = (_grain(rng, n, h, 2)*.79 + _grain(rng, n, h, 7)*.92 +
             _grain(rng, n, h, 28)*1.04 + _grain(rng, n, h, 84)*.81)
    paint = np.empty((n, n, 3), dtype=np.uint8)
    paint[:] = [183, 114, 80]
    # Work in small strips and use real interpolated positions for all marks.
    for start in range(0, h, 128):
        span = slice(start, min(h, start+128))
        patch = surface[span]
        rgb = np.maximum(patch[:, :, :3], 0.)
        colour = 255.*np.where(rgb < .0031308, rgb*12.92, 1.055*rgb**(1./2.4)-.055)
        lateral, depth, elevation = patch[:, :, 3:6].transpose(2, 0, 1)
        x, sign = abs(lateral), np.sign(lateral)
        front = _smooth(depth, 25., 54.)
        z = elevation + (.098/.902)*np.minimum(elevation+17., 0.)
        # Warm undertone on the upper cheek and a cooler turning plane.
        cheek = front*_gauss(x-35., 19.)*_gauss(z+23., 14.)
        colour += np.array([5., 3., 1.], np.float32)*front[..., None]
        # The warm court and fire already add strong reflected red. Soften
        # the sculpt's most saturated cheek colour beneath that moving light.
        colour += np.array([1.5, 2.4, 1.4], np.float32)*cheek[..., None]
        _tint(colour, (186., 117., 84.), .24*cheek)
        hollow = _gauss(x-32., 15.)*_gauss(z+8.6, 4.4)*front
        _tint(colour, (143., 81., 65.), .20*hollow)
        colour += grain[span, :, None]*np.array([1., .95, .81], np.float32)
        if start < .345*n and span.stop > .218*n:
            # Soft umber below individual strands. Follow brow action exactly.
            dy = z-_ridge(x, sign)
            radius = .27+1.98*_smooth(x, 54.7, 37.)
            brow = _smooth(x, 12.2, 18.6)*_smooth(x, 54., 45.8)
            shadow = np.exp(-np.abs(dy/radius)**2.45)
            _tint(colour, (40., 21., 18.), .645*shadow*brow*front)
            r = np.hypot(lateral/1.81, (z-18.9)/1.92)
            disc = _smooth(r, 1.055, .942)*front
            _tint(colour, (99., 12., 22.), disc)
            _tint(colour, (182., 34., 35.), disc*_gauss(r-.41, .38)*.70)
            _tint(colour, (255., 184., 132.), disc*_gauss(lateral+.52, .27)
                  *_gauss(z-19.62, .44)*.83)
        if start < .45*n and span.stop > .295*n:
            u = (x-31.5)/15.5
            phase = np.clip(.5*(u+1.), 0., 1.)
            chord = np.maximum(0., np.sin(np.pi*phase))
            base = -1.65+2.27*_smooth(phase, 0., 1.)+.30*sign
            hi = base+4.43*chord**.59*(1.-.26*u)
            lo = base-4.53*chord**.73*(1.-.14*u)
            arch = _smooth(x, 13.8, 17.4)*_smooth(x, 50.5, 46.2)*front
            # Dark lashes over a faintly pearly lower rim. The gap in the UV
            # chart carries the darker contact colour through mip filtering.
            upper = _gauss(np.maximum(z-hi, 0.), .89)
            upper *= _smooth(z-base, -.4, .19)
            _tint(colour, (33., 15., 18.), .81*upper*arch)
            line = _smooth(x, 15.7, 25.)*_smooth(x, 49., 45.)
            lower = _gauss(z-lo+.48, .54)*_smooth(base-z, .1, .6)
            _tint(colour, (86., 40., 31.), lower*front*line*.50)
            _tint(colour, (172., 94., 78.), _gauss(z-lo, .36)*arch*.51)
            _tint(colour, (121., 61., 41.), _gauss(z-hi-2.8, 1.9)*arch*.125)
        if start < .596*n and span.stop > .477*n:
            # Sharpen the alar recess lost when reducing the sculpt grid.
            nostril = _gauss(z+36.6-2.54*_gauss(x-10.9, 4.7), .96)*_gauss(x-9.2, 4.5)
            _tint(colour, (45., 13., 14.), .85*nostril*front)
        if start < .747*n and span.stop > .607*n:
            # Lips use the existing sculpt colours. Add short radial folds,
            # a narrow mucosal contact and slight rose along the lower roll.
            level = (np.arange(start, span.stop, dtype=np.float32)[:, None]+.5)/n
            seam = (level-.675)*200.
            a = 53.247627*np.abs(np.sin(np.tan(
                ((np.arange(n, dtype=np.float32)+.5)/n-.5)*np.arctan(np.pi)/.488)))
            end = _smooth(a, 25., 18.)*front
            band = end*_gauss(seam, 6.3)
            stria = np.sin(5.9*lateral+.28*seam*np.sign(lateral)+.6*grain[span])
            colour += band[..., None]*(stria[..., None]*2.3+np.array([.5, -3., -2.]))
            _tint(colour, (190., 83., 75.), .32*end*_gauss(seam-4.2, 2.4))
            _tint(colour, (78., 19., 23.), .86*end*_gauss(seam, .41))
        paint[span] = np.clip(colour+.5, 0., 255.).astype(np.uint8)
    first, last, hair = _filaments(n)
    area = paint[first:last].astype(np.float32)
    _tint(area, (31., 17., 17.), hair)
    paint[first:last] = np.uint8(area+.5)
    return Image.fromarray(paint)


def bake(p, q, theta, upper, rgb, f, size=2048):
    """Return UV0, sRGB pigment, and a preliminary unoccluded visibility map.

    Before GLB export, split triangles spanning >.5 in u. For these faces
    duplicate the low-u vertices (u < .1), adding .976 to u, including
    the edge of the crown and chin fans. Replace the third return value
    with face_light.py on the completed assembly for cast shadows and bounce.
    """
    uv = chart(q, theta, upper)
    normals = _preview_light(p, f)
    data = np.column_stack((rgb[:, :3], p, normals))
    surface = _resample(data, uv, q, theta, upper, size)
    colour = _finish(surface, size)
    preview = np.full((size, size, 3), [128, 128, 242], dtype=np.uint8)
    preview[:len(surface)] = np.clip(128.+surface[:, :, 6:9]*114., 1., 255.).astype(np.uint8)
    return uv.astype(np.float32), colour, Image.fromarray(preview)


def relief(size=1024):
    """Small tangent-space normal for the front of the Vaidehi chart.

    Keep macro detail in the moving geometry. The height field only adds
    tissue grain, a raised lacquer dot, the roots of the brow hairs, and
    fine radial folds in the vermilion. Godot uses positive green upwards.
    """
    uv = ((np.arange(size, dtype=np.float32)+.5)/size)
    theta = np.tan((uv[None, :]-.5)*np.arctan(np.pi)/.488)
    row = np.interp(uv, _V[::-1], _Q[::-1]).astype(np.float32)[:, None]
    front = _smooth(abs(theta), 1.29, .93)
    mask = front*_smooth(row, -97., -79.)*_smooth(row, 78., 47.)
    rng = np.random.default_rng(607)
    # Temper grain on the mobile eyelid and lip, where the shader adds
    # a moving highlight. Keep a coarser scale around the nose and cheeks.
    orbital = _gauss(abs(theta)-.48, .34)*_gauss(row, 8.4)
    lip_x = 53.247627*np.sin(theta)
    lip_y = row+61.
    lip = _smooth(abs(lip_x), 25., 16.)*_gauss(lip_y, 6.)
    grain = .037*_grain(rng, size, size, 2)+.055*_grain(rng, size, size, 5)
    height = grain*(1.-.75*orbital-.56*lip)
    phase = lip_x*(5.6+.038*lip_y)+.72*_grain(rng, size, size, 7)
    height += .070*np.cos(phase)*lip
    first, last, hair = _filaments(size)
    height[first:last] += .128*hair
    mark_x = 69.25*np.sin(theta)/1.81
    r2 = mark_x**2 + ((row-18.9)/1.92)**2
    height += size*.0021*np.maximum(1.-r2, 0.)**1.12
    dy, dx = np.gradient(height*mask)
    length = np.sqrt(1.+dx*dx+dy*dy)
    tangent = np.stack((-dx/length, dy/length, 1./length), axis=2)
    return Image.fromarray(np.uint8(np.clip(tangent*127.+128.5, 1., 255.)))
