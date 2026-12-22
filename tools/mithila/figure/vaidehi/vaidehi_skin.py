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
    """Lay down individual brow hairs with a changing growth direction.

    The young hairs at the nose stand up. Beyond the arch both rows of
    follicles run parallel before tapering together towards the temple.
    """
    scale = 4
    top, bottom = int(.218*n), int(.339*n)
    layer = Image.new('L', (n*scale, (bottom-top)*scale))
    draw = ImageDraw.Draw(layer)
    rng = np.random.default_rng(1806)
    t = np.linspace(0., 1., 10)
    for s in (-1, 1):
        for k in range(302):
            start = rng.uniform(12.6, 50.2)
            angle = _smooth(start, 13., 28.)
            tail = _smooth(start, 37., 54.)
            # Distinct upper and lower rows. The roots lie further from
            # the arch than the tips. Shorter downy hairs soften the edge.
            down = k < 54
            root = rng.uniform(-1.21, 1.03)
            travel = rng.uniform(3.1, 6.4)*(.62+.38*angle)
            if down:
                root *= 1.19
                travel *= .67
            x = start + travel*t*(.77+.23*t)
            rise = rng.uniform(.34, .93)*(1.-.54*angle)
            y = _ridge(x, s) + (2.51-.26*angle)*(
                root*(1.-.32*t)+rise*t-.21*t**2+(.071-root*.064)*np.sin(np.pi*t)
            )*(.08+.92*_smooth(x, 56.4, 38.5))
            radius = rng.uniform(.061, .119)*(.72+.28*angle)
            width = np.interp(y, [9., 16., 22.], [69., 69., 69.5])
            u = _u(s*np.arcsin(x/width))*n*scale
            v = (np.interp(y, _Q, _V)*n-top)*scale
            ends = list(zip(u, v))
            opacity = rng.uniform(.66, .99)*(.49 if down else 1.)*(1.-.13*tail)
            for j in range(len(ends)-1):
                w = radius*2.*(1.-t[j]**1.79)*n*.005*scale
                ink = int(255.*opacity*min(1., w))
                draw.line(ends[j:j+2], ink, max(1, round(w)))
    hair = layer.resize((n, bottom-top), Image.Resampling.LANCZOS)
    return top, bottom, np.asarray(hair, np.float32)/255.


def _lash_roots(n):
    """Soft roots on both sides of the gap in the moving waterline chart."""
    scale = 4
    top, bottom = int(.32*n), int(.413*n)
    layer = Image.new('L', (n*scale, (bottom-top)*scale))
    draw = ImageDraw.Draw(layer)
    rng = np.random.default_rng(9021)
    for s in (-1, 1):
        for high in (False, True):
            for x in rng.uniform(17.4, 46.7, 85 if high else 58):
                t = (x-16.)/31.
                lift = .93*_smooth(abs(x-31.5), 15.5, 11.)
                length = rng.uniform(.75, 2.7)*np.sin(np.pi*t)**.42
                dx = (.93*t-.23+rng.uniform(-.15, .15))*length
                for i in range(5):
                    frac = np.array([i, i+1])*.2
                    pos = s*(x+dx*frac**1.32)
                    row = (lift+.32+length*frac)*(1. if high else -1.)
                    uu = _u(np.arcsin(pos/69.))*scale*n
                    vv = (np.interp(row, _Q, _V)*n-top)*scale
                    alpha = (1.-i*.19)*(.74 if high else .56)
                    draw.line(list(zip(uu, vv)), round(255*alpha), max(1, round(n*scale*.00075*alpha)))
    roots = layer.resize((n, bottom-top), Image.Resampling.LANCZOS)
    return top, bottom, np.asarray(roots, np.float32)/255.


def _grain(rng, width, height, spacing):
    noise = rng.standard_normal((height//spacing+2, width//spacing+2), dtype=np.float32)
    field = Image.fromarray(noise).resize((width, height), Image.Resampling.BICUBIC)
    return np.asarray(field)


def _tint(image, colour, amount):
    image += (np.asarray(colour, np.float32)-image)*amount[..., None]


def _tone(image, channels, strength):
    image += np.asarray(channels, np.float32)*strength[..., None]


def _brows(colour, x, sign, z, front):
    # Keep a warm translucent root layer under the darker individual hairs.
    dy = z-_ridge(x, sign)
    tail = _smooth(x, 55., 38.)
    radius = .37+2.21*tail
    brow = _smooth(x, 11.6, 18.2)*_smooth(x, 55., 47.5)
    shadow = np.exp(-np.abs(dy/radius)**2.32)
    _tint(colour, (79., 38., 26.), .33*_gauss(dy+.48, radius+1.2)*brow*front)
    _tint(colour, (42., 22., 18.), .58*shadow*brow*front)
    _tone(colour, (7., 4., 2.), _gauss(dy+4., 1.7)*brow*front)
    r = np.hypot(x/1.91, (z-18.9)/2.02)
    disc = _smooth(r, 1.05, .94)*front
    _tint(colour, (99., 12., 22.), disc)
    _tint(colour, (183., 32., 33.), disc*_gauss(r-.41, .38)*.73)
    _tint(colour, (247., 185., 133.), disc*_gauss(x*sign+.52, .33)
          *_gauss(z-19.62, .46)*.83)


def _lids(colour, x, sign, z, front):
    # Follow the actual asymmetric lids. The soft fold is parametrised in
    # millimetres above the top rim, with a much narrower strip at the tail.
    u = (x-31.5)/15.5
    phase = np.clip(.5*(u+1.), 0., 1.)
    chord = np.maximum(0., np.sin(np.pi*phase))
    base = -1.65+2.27*_smooth(phase, 0., 1.)+.30*sign
    hi = base+4.43*chord**.59*(1.-.26*u)
    lo = base-4.53*chord**.73*(1.-.14*u)
    arch = _smooth(x, 13.8, 17.4)*_smooth(x, 50.5, 46.2)*front
    gap = z-hi
    crease = gap-6.65*(1.-.12*np.clip(u, 0., 1.))*(.59+.41*_gauss(u, 1.))
    fold = _smooth(x, 14.8, 19.)*_smooth(x, 49.9, 44.)*front
    _tint(colour, (150., 72., 44.), _gauss(gap-2.7, 2.7)*arch*.34)
    _tint(colour, (93., 43., 31.), .23*fold*_gauss(crease, 1.1))
    _tint(colour, (80., 35., 24.), .19*fold*_gauss(crease, .48))
    _tone(colour, (13., 8., 5.), fold*_gauss(crease+1.25, .89))
    # Dark kohl along the upper lashes with a soft flick at the outer
    # canthus. Preserve a glistening rose margin along the lower lid.
    flick = .30*np.clip(x-45., 0., 6.)
    line = _gauss(np.maximum(gap-flick, 0.), .92+.27*phase)
    line *= _smooth(z-base-.73*flick, -.42, .20)
    _tint(colour, (26., 11., 14.), .90*line*arch)
    _tint(colour, (61., 28., 21.), .32*arch*_gauss(gap-1.2, 1.12))
    taper = _smooth(x, 15.7, 25.)*_smooth(x, 49., 45.)
    lower = _gauss(z-lo+.57, .59)*_smooth(base-z, .1, .6)
    _tint(colour, (77., 35., 31.), lower*front*taper*.59)
    _tint(colour, (172., 91., 76.), _gauss(z-lo, .30)*arch*.53)
    _tint(colour, (105., 48., 36.), _gauss(z-lo+2.1, 1.9)*fold*.13)


def _lip_grain(side, rise):
    # Broken radial furrows converge towards the seam and split as the
    # lower lip rolls forwards. Keep the same field in pigment and relief.
    phase = side*(4.31-.041*rise)+.74*np.sin(side*1.43+.17*rise)
    phase += .41*np.sin(2.7*side-.14*rise)+.19*np.sin(.94*rise+.5*side)
    return np.maximum(np.cos(phase), 0.)**3*(.52+.48*np.sin(side*2.1+.94*rise))


def _lips(colour, side, z, front, grain):
    # Vaidehi's oral seam is lower in the centre and has a shallow dip
    # below each peak of the cupid's bow. Use the sculpt meridian for width.
    x = np.abs(side)
    u = np.minimum(1., x/25.)
    seam = -61.1+3.84*u**2.48-.61*_gauss(x-6.7, 4.2)-.55*np.sign(side)*u
    rise = z-seam
    # Height profiles through the peaks, centre tubercle and commissures.
    crown = np.interp(x, [0., 2., 4.8, 8., 11., 16., 21., 25.],
                     [5.92, 6.54, 7.77, 7.40, 6.38, 4.86, 2.91, 0.])
    roll = np.interp(x, [0., 6., 12., 18., 21., 23., 25.],
                    [9.20, 9.14, 8.44, 6.01, 4.15, 2.58, 0.])
    top = rise-crown
    base = rise+roll
    end = _smooth(x, 25.6, 22.3)*front
    edge = _smooth(top+.052*grain, 1.09, -1.14)*_smooth(base+.048*grain, -1.35, 1.29)*end
    _tint(colour, (167., 69., 62.), .44*edge)
    _tint(colour, (136., 51., 48.), .51*edge*_smooth(rise, -.9, 1.6))
    _tint(colour, (174., 76., 68.), .70*edge*_smooth(rise, .9, -2.9))
    # A softer vermilion border and lighter Cupid's bow above the two
    # raised peaks. Warmth under the lower roll fades into the chin.
    _tint(colour, (135., 55., 47.), .44*_gauss(base-1.14, 1.6)*end)
    _tint(colour, (108., 45., 37.), .25*_gauss(base+1.25, 2.8)*end*_gauss(x, 14.))
    _tint(colour, (135., 59., 47.), .27*_gauss(top+.62, 1.3)*end)
    _tone(colour, (20., 13., 9.), end*_gauss(x-5.4, 5.2)*_gauss(top-1.1, .86))
    _tone(colour, (11., 8., 6.), edge*_gauss(x, 6.1)*_gauss(rise-3.7, 2.4))
    _tone(colour, (7., 8., 6.), edge*_gauss(x, 14.3)*_gauss(rise+2.81, 2.1))
    _tone(colour, (-8., -6., -5.), edge*_lip_grain(side, rise))
    _tone(colour, (1.05, .83, .66), edge*grain)
    _tint(colour, (87., 21., 23.), .41*end*_gauss(rise, 1.25))
    _tint(colour, (52., 8., 12.), .91*end*_gauss(rise, .43))
    _tint(colour, (96., 35., 29.), .55*front*_gauss(x-23.8, 2.1)*_gauss(rise, 1.6))


def _finish(surface, n):
    h = len(surface)
    rng = np.random.default_rng(231)
    # Capillary warmth, melanin and pore-scale detail vary independently.
    # Work at several scales to retain a little colour at dialogue distance.
    grain = 1.28*_grain(rng, n, h, 2)+1.04*_grain(rng, n, h, 7)
    warmth = _grain(rng, n, h, 31)+.56*_grain(rng, n, h, 93)
    tone = _grain(rng, n, h, 23)+.57*_grain(rng, n, h, 8)
    sx = ((np.arange(n, dtype=np.float32)+.5)/n-.5)*np.arctan(np.pi)/.488
    mouth_x = 53.247627*np.sin(np.tan(sx))[None, :]
    paint = np.empty((n, n, 3), dtype=np.uint8)
    paint[:] = [183, 114, 80]
    for start in range(0, h, 128):
        span = slice(start, min(h, start+128))
        patch = surface[span]
        rgb = np.maximum(patch[:, :, :3], 0.)
        colour = 255.*np.where(rgb < .0031308, rgb*12.92, 1.055*rgb**(1./2.4)-.055)
        lateral, depth, elevation = patch[:, :, 3:6].transpose(2, 0, 1)
        x, sign = abs(lateral), np.sign(lateral)
        front = _smooth(depth, 25., 54.)
        z = elevation + (.098/.902)*np.minimum(elevation+17., 0.)
        cheek = front*_gauss(x-35., 21.)*_gauss(z+24., 17.)
        skin = _smooth(depth, 20., 62.)*_smooth(z, -92., -64.)
        pore = _gauss(x-16., 23.)*_gauss(z+24., 28.)*skin
        # Hold the amber brown of the original sculpt through additive
        # light in the game. Roll off the tint before the jaw and ears.
        _tone(colour, (-3., -3., -2.), skin)
        _tint(colour, (173., 99., 71.), .18*cheek)
        _tone(colour, (4., .4, 1.7), cheek)
        _tone(colour, (1.14, .27, .07), warmth[span]*skin)
        _tone(colour, (1.53, 1.44, 1.02), tone[span]*skin)
        _tone(colour, (1., .88, .80), grain[span]*(.74+.28*skin))
        fleck = _smooth(grain[span], -1.86, -4.5)
        _tone(colour, (-6., -4.5, -3.), fleck*(.4*skin+.6*pore))
        hollow = _gauss(x-32., 14.)*_gauss(z+8.2, 4.1)*front
        _tint(colour, (118., 64., 47.), .20*hollow)
        if start < .345*n and span.stop > .218*n:
            _brows(colour, x, sign, z, front)
        if start < .45*n and span.stop > .295*n:
            _lids(colour, x, sign, z, front)
        if start < .596*n and span.stop > .477*n:
            # Muted recess below the alar rim. Preserve the septum's small
            # highlight and the rounded softness of the outer wings.
            sill = z+36.6-2.54*_gauss(x-10.9, 4.7)
            nostril = _gauss(sill, 1.17)*_gauss(x-9.2, 4.9)
            _tint(colour, (47., 15., 14.), .76*nostril*front)
            _tint(colour, (28., 10., 10.), .85*_gauss(sill, .75)*_gauss(x-9., 3.96)*front)
        if start < .762*n and span.stop > .595*n:
            _lips(colour, mouth_x, z, front, grain[span])
        paint[span] = np.clip(colour+.5, 0., 255.).astype(np.uint8)
    for painter, ink in ((_filaments, (28., 15., 14.)), (_lash_roots, (39., 17., 17.))):
        first, last, hairs = painter(n)
        area = paint[first:last].astype(np.float32)
        _tint(area, ink, hairs)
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
    pores = _grain(rng, size, size, 2)
    grain = .047*pores+.064*_grain(rng, size, size, 5)
    grain -= .084*_smooth(pores, -1.12, -2.56)
    height = grain*(1.-.75*orbital-.56*lip)
    height -= .15*_lip_grain(lip_x, lip_y)*lip
    first, last, hair = _filaments(size)
    height[first:last] += .19*hair
    mark_x = 69.25*np.sin(theta)/1.91
    r2 = mark_x**2 + ((row-18.9)/2.02)**2
    height += size*.0021*np.maximum(1.-r2, 0.)**1.12
    dy, dx = np.gradient(height*mask)
    length = np.sqrt(1.+dx*dx+dy*dy)
    tangent = np.stack((-dx/length, dy/length, 1./length), axis=2)
    return Image.fromarray(np.uint8(np.clip(tangent*127.+128.5, 1., 255.)))
