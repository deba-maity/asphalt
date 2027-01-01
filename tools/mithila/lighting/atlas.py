"""Pack completed lighting fields into the maps already sampled by Godot.

District blue is the authored path mask. Preserve its values exactly, including
the partly worn edges. Both visibility channels are linear data. Never use
colour conversion or a lossy texture encoder on these files.
"""
import argparse
from io import BytesIO
import json
from pathlib import Path
import re
import zlib

import numpy as np
from PIL import Image
from trails import CLEARINGS

ART = Path(__file__).resolve().parents[3]/"ramayana/mithila/space/art"
SIZE = 2048
HEIGHT = 32
DISTRICTS = {"city": "promise-city", "court": "promise-court", "ford": "promise-ford",
             "ayodhya": "promise-kosala-kosala", "nandigrama": "promise-kosala-saket"}
FILMS = {"janaka": "courtyard-light", "road": "road-light"}


GARDENS = {"orchard": "ashoka-garden", "broken": "ashoka-fallen"}


def fields(root, size=SIZE):
    stamp = (root/"ready").read_text().strip()
    if not re.fullmatch("[a-f0-9]{20}", stamp):
        raise ValueError(f"Invalid bake stamp in {root}")
    result = np.empty((size, size, 2), dtype=np.float32)
    for i in range(size//HEIGHT):
        part = root/stamp/f"{i:02d}.npy"
        band = np.load(part, allow_pickle=False)
        if (band.shape != (HEIGHT, size, 2) or not np.isfinite(band).all()
                or band.min() < 0 or band.max() > 1):
            raise ValueError(f"Damaged visibility values in {part}")
        result[i*HEIGHT:(i+1)*HEIGHT] = band
    return result


def sunlight(root):
    samples = int((root/"samples").read_text())
    if not 1 <= samples <= 65536:
        raise ValueError("Invalid sun sample count")
    total = np.zeros(SIZE*SIZE, dtype=np.uint32)
    for i in range(samples):
        data = zlib.decompress((root/f"{i:04d}.z").read_bytes())
        if len(data) != total.size:
            raise ValueError(f"Incomplete projection {i}")
        total += np.frombuffer(data, np.uint8)
    return 1.-total.reshape(SIZE, SIZE).astype(np.float32)/(samples*255.)


def smooth(values, sigma):
    # Smooth in linear space. The shadow penumbra is already part of the
    # sun integral, and needs less filtering than the ambient term.
    n = int(np.ceil(2.75*sigma))
    weights = np.exp(-.5*(np.arange(-n, n+1)/sigma)**2)
    weights = (weights/weights.sum()).astype(np.float32)
    for axis in (0, 1):
        pad = [(0, 0), (0, 0)]
        pad[axis] = (n, n)
        data = np.pad(values, pad, mode="edge")
        out = np.zeros_like(values)
        for offset, weight in enumerate(weights):
            strip = data[offset:offset+len(values)] if axis == 0 else data[:, offset:offset+values.shape[1]]
            out += weight*strip
        values = out
    return values


def channel(field, steps):
    return np.rint(np.rint(np.clip(field, 0., 1.)*steps)*(255./steps)).astype(np.uint8)


def garden(location, root, geometry):
    """Red and green are shadow fields. Blue is the warm spill from lit bays."""
    size = 1024
    if geometry is None:
        raise ValueError("The gardens require collect.gd --garden output")
    bake = fields(root/location, size)
    rgb = np.zeros((size, size, 3), dtype=np.uint8)
    rgb[:, :, 0] = channel(smooth(bake[:, :, 0], 1.07), 95)
    rgb[:, :, 1] = channel(1.78*smooth(bake[:, :, 1], 1.16), 95)
    span = (np.arange(size, dtype=np.float32)+.5)*(32./size)-16.
    x, z = span[None, :], span[:, None]
    light = np.zeros((size, size), dtype=np.float32)
    for name, poses in json.loads((geometry/(location+".json")).read_text()):
        if name not in ("GardenWall", "ForecourtWall"):
            continue
        for pose in poses:
            dx, dz = x-pose[9], z-pose[11]
            forward = -dx*pose[6]-dz*pose[8]
            across = dx*pose[0]+dz*pose[2]
            light += np.exp(-.49*(forward-1.59)**2-.82*across**2)*np.clip(forward, 0., 1.)
    rgb[:, :, 2] = channel(light*(1.-.64*bake[:, :, 1]), 63)
    if any(np.ptp(ch)<64 for ch in rgb.transpose(2,0,1)):
        raise ValueError("Missing garden geometry or lighting")
    return rgb


# A walk is drawn through the two obstacles, behind the mound and up to
# the teacher's doorway. Each tuple gives the centre and half width in
# metres. Keep the split paths well apart where the trunk passes between.
TRAILS = {
    "chitrakuta": [
        [(-4.,22.43,2.011),(-1.886,17.961,1.511),(-.711,13.46,1.363),
         (1.19,9.82,1.189),(.127,6.16,1.406),(-.664,2.11,1.238),
         (-.014,-3.633,1.67),(1.219,-10.67,1.04),(.543,-16.17,1.342),
         (.51,-20.272,2.364),(-.142,-23.571,1.186)],
        [(-33.,-21.,1.314),(-20.,-19.47,1.533),(-12.,-20.474,1.186),
         (-4.481,-19.613,1.583),(.536,-20.138,1.978),(5.736,-19.242,1.37),
         (17.411,-19.597,1.651),(29.378,-20.151,1.423),(37.,-22.,1.462)],
        [(31.,18.,1.273),(31.424,25.316,1.134),(32.475,30.321,1.472),
         (33.,33.652,2.079),(32.495,37.442,.925),(33.,42.,1.163)],
        [(-19.,30.,.75),(-18.83,33.12,1.08),(-17.32,37.115,1.226),
         (-18.267,41.2,1.313)],[(-4.,23.,1.883),(-2.417,27.311,1.432),
         (.711,31.194,1.156),(3.76,35.425,1.231),(5.,39.22,2.21),
         (5.,41.29,1.676),(5.,42.5,.961)]],
    "janasthana": [
        [(-1.24,41,1.413),(.671,32,.981),(-.517,25.91,2.021),(.37,20.65,3.672),
         (-1.934,15.66,4.251),(.614,10.27,3.91),(-.97,4.535,4.842),
         (.231,-.34,5.193),(-2.686,-7.671,4.041),(-.831,-11.277,4.942),
         (1.063,-19.213,4.17),(-.724,-25.393,5.613),(.176,-32.314,4.161),
         (2.64,-37.061,1.772)],
        [(-14.66,20.764,.931),(-9.986,18.141,1.478),(-3.412,15.781,2.629),
         (5.69,13.374,1.621),(13.734,10.267,.917)],
        [(7.913,23.113,.63),(4.418,15.942,1.431),(7.228,9.142,1.68),(8.842,3.641,1.028),
         (7.24,-4.683,2.173),(7.88,-8.91,2.693),(4.658,-17.127,1.417),(6.575,-24.047,2.186),
         (8.76,-28.31,1.164)],
        [(-10.35,7.461,.737),(-7.61,4.782,1.431),(-8.78,-.531,2.962),(-5.31,-5.342,.961),
         (-6.781,-9.041,1.471),(-7.891,-15.529,2.482),(-6.284,-20.99,1.772),
         (-10.416,-27.113,1.327),(-15.113,-29.187,.873)]],
    "viradha": [
        [(-27.45,62.,.83),(-20.,53.,1.634),(-16.412,48.221,1.482),(-14.684,44.56,1.627),
         (-13.09,39.341,1.981),(-12.79,35.43,1.378),(-9.659,32.504,1.316),(-5.208,30.34,1.043),
         (-1.712,26.22,1.466),(-.379,20.74,1.674),(.0,15.317,1.782),(.413,10.722,1.861),
         (-1.311,7.141,2.351),(.513,2.36,3.917),(-1.428,-2.344,2.311),(.963,-5.141,2.371),
         (-1.686,-11.036,1.413),(.224,-15.173,2.631),(.571,-21.414,1.216),
         (-2.192,-29.413,1.081)],
        [(-7.31,2.713,.51),(-3.68,1.44,1.691),(.37,.17,2.441),(4.171,.591,1.447),(9.1,.423,.431)]],
    "kingofbirds": [
        [(-10.477,-57.89,1.84),(-9.91,-56.47,1.774),(-9.917,-54.97,1.033),
         (-10.,-52.43,2.163),(-10.739,-50.275,2.636),(-8.922,-47.4,1.278),
         (-9.17,-44.618,1.241),(-7.64,-41.22,1.018),(-8.5,-34.,.617)],
        [(-10.41,-50.52,1.361),(-13.18,-51.686,.823),(-15.71,-51.28,.562)]],
    "fallenwheel": [
        [(.4,-6,1.02),(-.27,3,1.531),(1.953,8.323,1.236),(4.436,11.18,1.547),
         (6.223,16.48,1.76),(5.67,19.454,1.414),(1.217,23.654,1.349),
         (-2.17,25.548,.947),(-5.19,28.037,1.346),(-7.82,31.373,2.476),
         (-6.13,35.11,1.823),(-4.32,37.409,1.426),(-3.162,39.57,.962),
         (-2.819,43.1,.895),(-.649,48.273,.932),(.377,52.324,1.571),
         (.464,56.885,1.939),(2.721,59.173,1.126),(5.3,63.194,.319)]],
    "tataka": [
        [(1.38,84,1.64), (.12,79,1.59), (.11,76.87,1.57), (-2.9,74.14,1.01),
         (-4.24,72,1.17), (-4.,70.18,.887), (-1.707,68.67,1.324), (.47,66,1.81)],
        [(.11,76.87,1.25), (2.56,75.11,.98), (2.927,72.31,1.1), (2.47,69,1.362),
         (.47,66,1.81), (.044,61.71,2.37), (-.47,58.,1.749), (1.,53.8,1.41), (3.41,44,.74)]],
    "siddhashrama": [
        [(-2.41,84,.916), (1.41,75,1.44), (2.953,70.,1.461), (1.37,65.34,2.451),
         (0,62.34,3.85), (-.64,58.77,2.241), (-4.7,55.31,.97), (-7.96,53.26,1.37)],
        [(-3.846,65.47,2.04), (2.77,64.84,2.46), (4.71,61.2,1.31), (4.586,56.11,1.081),
         (8.04,53.52,1.3)]],
    "ahalya": [
        [(1.513,84,1.161), (-1.92,74.,1.464), (.817,68.94,1.441), (1.474,65.11,1.36),
         (-.04,60.28,1.974), (-3.24,59.41,1.18), (-4.35,57.778,1.139)],
        [(.73,61.87,1.22), (1.628,59.,.692), (.638,56.23,.73), (-.021,51.18,.932), (4.18,43.,.526)]],
    "homeward": [
        [(-3.114,84,1.69), (-.46,73.71,2.1), (-.848,68.316,2.23), (.0,63.1,3.787),
         (1.772,58.951,2.717), (1.337,55.3,1.901), (-1.76,49.91,1.651), (-3.,44,1.297)],
        [(-8.227,67.43,.717), (-4.071,64.11,1.281), (.187,63.44,3.374), (5.711,61.374,1.14),
         (10.25,62.144,.73)]]
}


def field_wear(x, z, walk):
    """Carts converging from both sides and hoof-worn patches between them."""
    # Leave the specific wreck sites to the live encounter. Tracks here
    # should still agree with the clear meadow of a fresh arrival.
    rng = np.random.default_rng(889152)
    grit = np.zeros_like(walk)
    for length, amplitude in [(5.391,.619),(2.489,.386),(.692,.281),(.231,.183)]:
        angles = rng.random(5)*np.pi
        for angle in angles:
            phase = rng.random()*6.28
            grit += np.sin((np.cos(angle)*x+np.sin(angle)*z)*6.28/length+phase)*amplitude*.292
    broad = np.clip(1.42-.046*np.abs(z-1.6)-.053*np.abs(x),0.,1.)
    wear = np.clip(walk,0.,1.) + grit*.474 + (grit*.238+.18)*broad
    for lateral, rise, phase in [(-8.1,-13.,1.32), (-3.2,13.,.519),
                                 (2.4,-5.1,2.61), (7.2,-18.,.91)]:
        y = z-rise
        lane = lateral+.091*y+1.096*np.sin(y*.27+phase)+.111*grit
        cover = np.clip(1.393-.086*np.abs(y),0.,1.)
        groove = np.abs(np.abs(x-lane)-.99)
        tyre = np.clip(1.39-4.72*groove,0.,1.)*cover
        wear = np.maximum(wear,tyre*(.831+.114*grit))
        wear -= .273*np.clip(1.-8.6*groove,0.,1.)*cover
    return np.clip(wear,0.,1.)


def hill_footpaths(x, z, walk):
    """Worn soil around both homes with a softer transition to open woodland.

    Retain the wider trail network leading into the playable clearing. The
    narrow paths approach the gathering points and meet the river terraces.
    """
    with Image.open(ART/"promise-kosala-ridge.webp") as source:
        guide = np.asarray(source)[:, :, 2]
    def axis(points, n):
        return np.clip(((points/192.+.5)*n).astype(np.intp), 0, n-1)
    prior = guide[axis(z,guide.shape[0]), axis(x,guide.shape[1])]/255.
    # In the middle of the clearing the road forks, leaving broad leaf beds
    # in place of the long parallel edges of the original texture.
    grove = np.clip((28.-np.abs(x))/15.,0.,1.)*np.clip((34.-np.abs(z))/10.,0.,1.)
    paths = np.maximum(prior*(1.-.59*grove),walk)
    slope = np.sin(x*1.054-z*.513)+.32*np.cos(x*2.37+z*3.18)
    litter = np.cos(x*.514+z*1.42)*np.sin(x*2.047-z*.656)
    return np.clip(paths+.104*slope+.091*litter,0.,1.)


def clearing(location, root):
    size = 1024
    bake = fields(root/location, size)
    cx, cz, width = CLEARINGS[location]
    span = (np.arange(size, dtype=np.float32)+.5)*(width/size)-width*.5
    x, z = span[None, :]+cx, span[:, None]+cz
    walk = np.zeros((size, size), dtype=np.float32)
    for trail in TRAILS[location]:
        for (x0,z0,r), (x1,z1,s) in zip(trail, trail[1:]):
            dx, dz = x1-x0, z1-z0
            t = np.clip(((x-x0)*dx+(z-z0)*dz)/(dx*dx+dz*dz), 0., 1.)
            distance = np.hypot(x-x0-dx*t,z-z0-dz*t)
            edge = .5+.761*(r+t*(s-r)-distance)
            np.maximum(walk, edge, out=walk)
    rgb = np.empty((size, size, 3), dtype=np.uint8)
    rgb[:, :, 0] = channel(smooth(bake[:, :, 0], .65), 127)
    rgb[:, :, 1] = channel(1.8*smooth(bake[:, :, 1], 1.13), 95)
    if location=="chitrakuta":
        rgb[:, :, 2] = channel(smooth(hill_footpaths(x,z,walk),1.112), 137)
    elif location=="janasthana":
        rgb[:, :, 2] = channel(smooth(field_wear(x,z,walk),.671), 158)
    else:
        rgb[:, :, 2] = channel(smooth(np.clip(walk, 0., 1.), 2.1), 95)
    if any(np.ptp(ch)<64 for ch in rgb.transpose(2,0,1)):
        raise ValueError(f"Missing forest geometry, lighting or trail in {location}")
    return rgb


SQUARES = {"oldawnings": "lower-street", "opentothepeople": "lower-procession",
           "whatsitasaid": "lower-assembly"}


def square(location, root):
    """A continuous stone inlay follows the actual columns and paving seams.
    Each region has a different centre. The beam in the alley can move and
    has its own contact shadow, so it stays out of the fixed sun mask.
    """
    size = 1024
    bake = fields(root/location, size)
    span = (np.arange(size, dtype=np.float32)+.5)*(64./size)-32.
    x, z = span[None, :], span[:, None]
    street = location == "oldawnings"
    wide = location == "opentothepeople"
    z = z + (-11. if street else 4. if wide else 0.)

    def stripe(distance, width):
        return np.clip(.5+(width-np.abs(distance))/.0625, 0., 1.)

    if street:
        # Sand, tile and two tracks left by carts. The workshop corners
        # are deliberately plainer than the court where Sita speaks.
        r = np.hypot(x, z+4.831)
        crossing = stripe(r-2.193, .128)+.722*stripe(r-2.528, .048)
        tracks = stripe(np.abs(x)-3.949, .413)+stripe(np.abs(x)-5.123, .413)
        dirt = .053*np.sin(z*.471+x*.33)+.071*np.cos(z*.334-x*.714)
        inlay = .342+.124*tracks+.443*crossing+dirt
    else:
        radius = np.hypot(x, z)
        angle = np.arctan2(z, x)
        # The two outer rings are broken at the four cardinal entrances.
        rim = stripe(radius-3.191, .057)+stripe(radius-2.937, .094)
        axis = np.minimum(np.abs(x), np.abs(z))
        petal = np.power(.5+.5*np.cos(12.*angle), .45)
        contour = 1.383+1.073*petal
        fill = np.clip((contour-radius)*11., 0., 1.)*np.clip((radius-.71)*15., 0., 1.)
        rosette = .48*stripe(radius-.719, .066)+.546*stripe(radius-contour, .067)
        rosette += .335*stripe(radius-.487, .058)+.18*petal*fill
        width = 5.713 if wide else 4.94
        inset = np.abs(x)-width+.237
        stop = 19.841 if wide else 3.541
        feet = np.hypot(np.abs(x)-width, np.mod(z+1.6705, 3.341)-1.6705)
        sockets = .491*stripe(feet-.443, .061)*((z>-10.72) & (z<stop+.86))
        run = np.abs(np.abs(x)-width+1.497)
        # Two bronze ribbons along a much darker border, with shallow
        # chevrons between them. The inlay meets the threshold at the arch.
        stair = np.abs(np.mod(z, .827)-.4135)
        ribbon = .471*stripe(run-.346, .061)+.337*stripe(run-stair*.711, .043)
        inlay = .458-.213*stripe(run, .436)+np.where(axis>.387, .43*rim, 0.)
        inlay = inlay+ribbon+rosette+sockets-.21*stripe(inset, .092)
    rgb = np.empty((size, size, 3), dtype=np.uint8)
    rgb[:, :, 0] = channel(smooth(bake[:, :, 0], .551), 159)
    rgb[:, :, 1] = channel(1.83*smooth(bake[:, :, 1], .813), 111)
    rgb[:, :, 2] = channel(smooth(inlay, .403), 127)
    if any(np.ptp(ch)<64 for ch in rgb.transpose(2, 0, 1)):
        raise ValueError("Empty light or inlay in "+location)
    return rgb


def sanctuary(root):
    # Origin nine metres north of the staging pivot. Follow the road to
    # the steps between the standing stones, leaving the flanks in scrub.
    size = 1024
    bake = fields(root/"shrine", size)
    span = (np.arange(size,dtype=np.float32)+.5)*(56./size)-28.
    x, z = span[None,:], span[:,None]-9.
    gate = np.clip((z+27.)/9.,0.,1.)
    middle = (1.-gate)*(.37-.103*(z+29.44))+gate*(1.48*np.sin(z*.33+.3))
    width = 1.592+gate*(.96+.367*np.cos(z*.73)+1.9*np.exp(-.027*(z+9.)**2))
    edge = np.abs(x-middle)-width
    path = np.clip(.5-.37*edge,0.,1.)
    rgb = np.empty((size,size,3), dtype=np.uint8)
    rgb[:,:,0] = channel(smooth(bake[:,:,0],.71),127)
    rgb[:,:,1] = channel(1.81*smooth(bake[:,:,1],1.07),95)
    rgb[:,:,2] = channel(path,95)
    if any(np.ptp(ch)<64 for ch in rgb.transpose(2,0,1)):
        raise ValueError("Missing sanctuary light")
    return rgb


def atlas(location, root, projections):
    bake = fields(root/location)
    rgb = np.zeros((SIZE, SIZE, 3), dtype=np.uint8)
    if location in FILMS:
        if projections is None:
            raise ValueError("The film sets require sunlight.gd output")
        sun = sunlight(projections/location)
        near = smooth(bake[:, :, 0], 1.1)
        ambient = smooth(bake[:, :, 1], 2.4)
        rgb[:, :, 0] = channel(smooth(sun, .81), 127)
        rgb[:, :, 1] = channel(1.54*ambient+.85*near, 95)
    else:
        with Image.open(ART/(DISTRICTS[location]+".webp")) as source:
            if source.size != (SIZE, SIZE) or source.mode != "RGB":
                raise ValueError(f"Invalid source path mask in {location}")
            rgb[:, :, 2] = np.asarray(source)[:, :, 2]
        sun = smooth(bake[:, :, 0], .59)
        ambient = smooth(bake[:, :, 1], 1.18)
        rgb[:, :, 0] = channel(sun, 127)
        rgb[:, :, 1] = channel(1.76*ambient, 95)
    if any(np.ptp(rgb[:, :, ch]) < 64 for ch in (0, 1)):
        raise ValueError(f"An empty lighting channel was detected in {location}")
    return rgb


def write(target, values):
    stream = BytesIO()
    Image.fromarray(values).save(stream, format="WEBP", lossless=True, method=6)
    stream.seek(0)
    with Image.open(stream) as result:
        if not np.array_equal(values, np.asarray(result)):
            raise ValueError(f"Channel mismatch on reloading {target}")
    payload = stream.getvalue()
    if not target.exists() or target.read_bytes() != payload:
        temporary = target.with_suffix(".webp.part")
        temporary.write_bytes(payload)
        temporary.replace(target)
    print(target, len(payload), "bytes", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path)
    parser.add_argument("output", type=Path)
    maps = DISTRICTS | FILMS | GARDENS | SQUARES | {p: "clearing-"+p for p in TRAILS}
    maps.update(chitrakuta="hill-home", janasthana="red-bank", viradha="sal-hollow")
    maps.update(shrine="indrajit-wood", kingofbirds="rites-landing", fallenwheel="wheel-path")
    parser.add_argument("locations", nargs="+", choices=maps)
    parser.add_argument("--garden", type=Path)
    parser.add_argument("--sun", type=Path)
    args = parser.parse_args()
    args.output.mkdir(exist_ok=True, parents=True)
    for place in args.locations:
        name = maps[place]+".webp"
        if place in SQUARES:
            result = square(place, args.root)
        elif place == "shrine":
            result = sanctuary(args.root)
        elif place in TRAILS:
            result = clearing(place, args.root)
        elif place in GARDENS:
            result = garden(place, args.root, args.garden)
        else:
            result = atlas(place, args.root, args.sun)
        write(args.output/name, result)


if __name__ == "__main__":
    main()
