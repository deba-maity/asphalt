"""Paint the ground at the start and end of the return flight in world metres.

Collect the grounded hull, garden or river settlement with the argument
"launchcourt", "homegrove" or "old-mooring" after the output directory of
warfield.gd. For the river settlement pack guha-bank in river_ways.py first.
Run visibility.py on the corresponding manifest at 512 samples. Pass the
trace directory to this packer. Red and green remain linear site lighting.
"""
import argparse
from pathlib import Path

import numpy as np
from PIL import Image

from atlas import ART, channel, fields, smooth, write
from trails import RIVER, SITES
from warfield import fade, ribbon, weather

SIZE = 1024
SLATE, LIMESTONE, BRICK, TEAL, GOLD = .111, .316, .513, .723, .992


def lotus(x, z):
    """Lotus and sun inlay below the five steps. Each row of leaves
    interlocks with the preceding ring without intersecting its tip."""
    r = np.hypot(x, z)
    angle = np.arctan2(x, z)
    disk = np.full_like(r, SLATE)
    disk[r < 2.482] = TEAL
    for i, inner, outer, n, stone in [
        (0, 1.024, 2.179, 18, LIMESTONE),
        (1, .416, 1.477, 12, BRICK),
        (2, .118, .769, 9, LIMESTONE),
    ]:
        t = (r-inner)/(outer-inner)
        a = np.mod(angle*n/np.pi+i*.332+1., 2.)-1.
        tip = 1.-np.clip(t, .0, 1.)
        width = .853*np.sqrt(1.-tip**3)*np.sqrt(tip)
        d = (abs(a)-width)*r*np.pi/n
        leaf = (t >= 0.) & (t <= 1.)
        disk[leaf & (d < .039)] = GOLD
        disk[leaf & (d < -.037)] = stone
        disk[leaf & (d < -.039) & (a < .0)] = LIMESTONE if stone == BRICK else BRICK
    disk[r < .269] = GOLD
    for radius, width, stone in [
        (.271, .048, BRICK), (.375, .046, LIMESTONE), (2.188, .046, GOLD),
        (2.281, .036, BRICK), (2.412, .052, LIMESTONE), (2.536, .043, GOLD),
    ]:
        disk[abs(r-radius) < width] = stone
    return np.where(r > 2.691, .0, disk)


def inlay():
    cx, cz, span = SITES["launchcourt"]
    q = (np.arange(SIZE, dtype="f")+.5)*(span/SIZE)-.5*span
    x, z = np.meshgrid(q+cx, q+cz)
    ax = abs(x)
    surface = np.full_like(x, LIMESTONE)
    # Slate edges around the four tanks. Carry the same bronze band
    # along the passage between each pool and the raised gallery.
    garden = np.hypot((ax-10.124)/1.073, np.maximum(.0, abs(z+13.62)-14.293))
    surface[garden < 1.363] = SLATE
    surface[garden < 1.191] = .0
    for centre in [-9.128, -20.594]:
        pool = np.maximum(abs(ax-6.987)-1.313, abs(z-centre)-4.19)
        surface[pool < .417] = BRICK
        surface[pool < .311] = GOLD
        surface[pool < .218] = TEAL
    # An inset causeway starts under the doorway and finishes beneath
    # the ship. The outer line continues behind the mooring lamps.
    lane = np.maximum(ax-4.763, abs(z+14.)-15.11)
    surface[abs(lane+.016) < .092] = SLATE
    surface[abs(lane+.164) < .053] = BRICK
    surface[abs(lane+.266) < .043] = GOLD
    rail = abs(ax-1.737)
    surface[rail < .423] = BRICK
    surface[rail < .302] = GOLD
    surface[rail < .248] = TEAL
    beads = abs(np.mod(z+.081, .493)-.2465)
    surface[rail+beads < .157] = GOLD
    # Alternate small paired leaves with the larger sun and lotus disk.
    medallion = lotus(x, z+10.327)
    surface = np.where(medallion > .0, medallion, surface)
    # The surrounding Vatsa atlas resumes outside the walls.
    return surface*fade(np.maximum(ax, abs(z+14.)), 18.73, 18.119)


def grove():
    cx, cz, span = SITES["homegrove"]
    q = (np.arange(SIZE, dtype="f")+.5)*(span/SIZE)-.5*span
    x, z = np.meshgrid(q+cx,q+cz)
    wide = weather(867,21)
    dust = weather(6781,63)
    erosion = weather(4161,113)
    variation = .313*wide+.289*dust+.178*erosion
    paths = np.zeros_like(wide)
    for route in [
        # Follow the same three picking points as Sita. Fan out at the
        # gate where the pilgrims wait, then thin out towards the river.
        [(-7.,65.114,1.981),(.31,65.418,1.43),(7.,66.,1.341),(15.1,65.377,.861),
         (22.673,64.18,.889),(27.,64.,1.334),(30.184,63.22,.619),(33.13,64.71,.513)],
        [(26.,56.77,.991),(26.,60.787,.576),(26.419,63.74,1.21),(26.941,68.243,.437)],
        [(4.21,57.04,.976),(4.371,59.071,1.046),(6.134,61.761,.569),(7.,66.,.683)],
        [(18.26,56.,1.187),(17.89,58.318,.634),(18.138,61.197,.319),(17.68,65.21,.519)],
        [(25.813,61.924,.473),(28.71,61.48,.381),(31.637,58.99,.619),
         (32.14,56.71,.847),(31.78,52.896,.567),(29.671,46.373,.689),(29.24,38.147,1.738)],
        [(-7.,49.531,1.722),(6.36,50.991,1.076),(15.08,51.887,.759),
         (23.301,51.481,.822),(30.83,50.66,.632)],
        [(4.349,59.246,.491),(10.681,58.68,.316),(17.579,58.131,.418),
         (21.966,58.371,.299),(24.78,60.193,.465)],
        [(10.2,62.343,.173),(12.119,64.831,.331),(14.799,65.47,.236)],
    ]:
        dist = ribbon(x,z,route)+variation
        paths = np.maximum(paths,fade(dist,1.041,-.637))
    for a,b,r in [(26.,57.,3.31),(4.37,56.54,2.89),(18.27,56.08,2.04),
                  (11.16,54.31,2.914),(32.16,56.83,2.537),(34.11,64.94,1.773)]:
        edge = np.hypot(x-a,z-b)-r
        paths = np.maximum(paths,.823*fade(edge+variation,1.057,-.019))
    # Leave moss around the buttresses at each trunk, with scattered
    # patches of exposed soil towards the edge of the root system.
    for a,b in [(22.673,62.516),(15.1,63.713),(7.,64.336),(2.281,61.827),
                (11.26,60.639),(19.681,60.327),(32.883,61.272)]:
        paths *= .234+.766*fade(np.hypot(x-a,z-b)+variation,.073,1.131)
    return np.clip(paths*(.957+.153*wide+.133*dust+.109*erosion),.091,.993)


def mooring():
    """Traffic between the steps, the old watch, the hall and the boat."""
    cx, cz, span = SITES["old-mooring"]
    q = (np.arange(SIZE, dtype="f")+.5)*(span/SIZE)-.5*span
    x, z = np.meshgrid(q+cx,q+cz)
    turf = weather(419,21)
    shell = weather(3112,92)
    dust = weather(101,161)
    offset = .293*turf+.184*shell+.129*dust
    paths = np.zeros_like(turf)
    for lane in [
        [(-23.,28.237,1.493),(-23.,31.,1.334),(-28.127,33.419,.946),
         (-33.,36.,1.519),(-29.91,40.397,.937),(-25.134,47.54,1.119),
         (-23.,51.,1.637),(-29.288,53.647,.877),(-35.,56.,1.472)],
        [(-16.,31.016,1.52),(-23.,31.73,1.138),(-24.139,35.576,.883),
         (-24.216,43.92,1.217),(-20.46,47.7,.863)],
        [(-41.,47.26,1.546),(-41.938,51.291,1.227),(-39.261,55.396,.982),
         (-36.264,53.728,1.174),(-35.,56.,1.419),(-38.771,57.67,.941),(-41.451,62.277,1.416)],
        [(-35.092,41.84,1.757),(-34.318,38.716,.675),(-33.,36.,1.039),
         (-38.427,34.873,.787),(-40.734,30.11,1.131)],
        [(-23.,51.,1.019),(-24.148,54.619,.616),(-24.729,57.744,.927),
         (-28.117,59.243,.793),(-34.947,56.,.77)],
    ]:
        paths = np.maximum(paths, fade(ribbon(x,z,lane)+offset,1.076,-.416))
    # Reed baskets and the old charcoal bed sit on packed earth.
    for a,b,r in [(-28.648,30.682,1.823),(-36.264,52.641,2.658),(-39.939,57.116,1.478),
                  (-24.729,57.744,1.131),(-20.413,49.,1.072),(-23.616,37.812,1.032)]:
        paths = np.maximum(paths,fade(np.hypot(x-a,z-b)+offset,r+.836,r-.37))
    return np.clip(paths*(.913+.169*turf+.172*shell+.073*dust),.043,.997)


def river_overlay(rgb):
    """Resample the shared trees, steps and village at Ganga in world metres.

    The return trip uses all the original river-district placements. Keep
    their shadow wherever stronger, including under the new roofs, without
    counting the shade twice. The GPU still needs only one local map.
    """
    with Image.open(ART/"guha-bank.webp") as image:
        if image.mode!="RGB" or image.size!=(SIZE,SIZE):
            raise ValueError("Unexpected Ganga map")
        bank = np.asarray(image, dtype=np.float32)
    cx, cz, span = SITES["old-mooring"]
    bx, bz, width = RIVER["ganga"]
    q = ((np.arange(SIZE,dtype="f")+.5)/SIZE-.5)*span
    def index(v):
        u = (v/width+.5)*SIZE-.5
        i = np.floor(u).astype(np.int32)
        if i.min()<0 or i.max()+1>=SIZE:
            raise ValueError("Landing exceeds the Ganga map")
        return i,(u-i).astype(np.float32)
    x,u = index(q+cx-bx)
    z,v = index(q+cz-bz)
    strip = bank[:,x]*(1-u[None,:,None])+bank[:,x+1]*u[None,:,None]
    local = strip[z]*(1-v[:,None,None])+strip[z+1]*v[:,None,None]
    local[...,2] *= .673
    return np.maximum(rgb,np.rint(local).astype(np.uint8))


DESIGNS = {"launchcourt": inlay, "homegrove": grove, "old-mooring": mooring}


def pack(source, place):
    light = fields(source/place, SIZE)
    rgb = np.empty((SIZE, SIZE, 3), dtype=np.uint8)
    rgb[..., 0] = channel(smooth(light[..., 0], .556), 127)
    rgb[..., 1] = channel(1.81*smooth(light[..., 1], .914), 95)
    rgb[..., 2] = channel(smooth(DESIGNS[place](), .451), 95)
    if place=="old-mooring":
        rgb = river_overlay(rgb)
    if any(np.ptp(layer) < 135 for layer in rgb.transpose(2, 0, 1)):
        raise ValueError("Lost a lighting channel in "+place)
    return rgb


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("traces", type=Path)
    parser.add_argument("place",choices=DESIGNS)
    parser.add_argument("--output", type=Path, default=ART)
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    write(args.output/(args.place+".webp"),pack(args.traces,args.place))
