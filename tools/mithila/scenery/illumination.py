"""Bake and apply architectural occlusion without runtime shadow maps.

Only the offline authoring step needs Blender. For example, run
blender --background --factory-startup --python illumination.py -- vaideha raghu
after changing the two palace kits. The .ao assets contain one sky visibility
sample per vertex, never geometry. Packing them into the GLB's existing
colour channel keeps the same number of draw calls, attributes and samplers.
"""
from hashlib import sha256
from math import cos, sin, sqrt, tau
from pathlib import Path
from struct import pack
import argparse
import sys
import zlib

FOLDER = Path(__file__).resolve().parent/"light"
HEADER = b"SKY1"


def signature(part):
    # The index stream and quantised frame identify both vertex order
    # and topology. Allow for tiny variations between Python math libraries.
    h = sha256(pack("<%dH" % len(part.triangles), *part.triangles))
    for v in part.vertices:
        h.update(pack("<6i", *(round(x*2048) for x in v[:6])))
    return HEADER+h.digest()[:16]


def load(name, part):
    path = FOLDER/(name+".ao")
    if not path.exists():
        return None
    data = path.read_bytes()
    if not data.startswith(signature(part)):
        print("Rebake changed scenery lighting:", name, file=sys.stderr)
        return None
    visibility = zlib.decompress(data[20:])
    if len(visibility) != len(part.vertices):
        raise ValueError(f"Wrong lighting sample count for {name}")
    return visibility


def colours(part, visibility):
    # Soft indirect light retains the hue of each material. Lamp and window
    # emission runs separately in pigment.gdshader. Never affect slot IDs.
    for v, sample in zip(part.vertices, visibility):
        strength = 1.-sample/255
        slot = int(v[11]*255/16)
        if slot == 8:
            # Transmitted light keeps the lower foliage a clear green.
            strength *= .6
        if slot == 11 and v[8]-v[10] > .16:
            # Preserve the rock shader's exposed ore threshold.
            strength = min(strength, max(0., (1.-.168/(v[8]-v[10]))/.62))
        yield (v[8]*(1.-.604*strength), v[9]*(1.-.633*strength),
               v[10]*(1.-.599*strength), v[11])


def hemisphere(samples):
    # Cosine-weighted Fibonacci disc. Rotate its tangent frame for vertical
    # surfaces as well, so all façades receive the same integrated energy.
    from mathutils import Vector
    for i in range(samples):
        theta = tau*i*.618033988749895
        radius = sqrt((i+.5)/samples)
        yield Vector((radius*cos(theta), radius*sin(theta), sqrt(1.-radius**2)))


def bake(part, samples, reach, adjacent=(), width=1.):
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    # Some pavilion ornaments are authored at unit width and stretched
    # across the roof on placement. Trace them at the mean actual span.
    pos = [Vector((v[0]*width, v[1], v[2]*width)) for v in part.vertices]
    idx = part.triangles
    faces = list(zip(idx[::3], idx[1::3], idx[2::3]))
    combined = list(pos)
    geometry = list(faces)
    for other in adjacent:
        base = len(combined)
        combined.extend(Vector(v[:3]) for v in other.vertices)
        tri = other.triangles
        geometry.extend((a+base, b+base, c+base) for a, b, c in zip(tri[::3], tri[1::3], tri[2::3]))
    tree = BVHTree.FromPolygons(combined, geometry, all_triangles=True)
    rays = list(hemisphere(samples))
    result = bytearray()
    known = {}
    centroids = [Vector() for _ in pos]
    for i, j, k in faces:
        centre = (pos[i]+pos[j]+pos[k])/3
        for corner in (i, j, k):
            centroids[corner] += (centre-pos[corner]).normalized()
    for point, vertex, pull in zip(pos, part.vertices, centroids):
        normal = Vector((vertex[3]/width, vertex[4], vertex[5]/width)).normalized()
        # Sample inside the surface boundary rather than just past a seam.
        inset = (pull-normal*pull.dot(normal)).normalized()
        origin = point+.008*normal+.012*inset
        key = tuple(round(x, 4) for x in (*origin, *normal))
        if key not in known:
            turn = normal.to_track_quat('Z', 'Y').to_matrix()
            occlusion = 0.
            for ray in rays:
                direction = turn @ ray
                distance = tree.ray_cast(origin, direction, reach)[3]
                if distance is not None:
                    occlusion += (1.-distance/reach)**2
            known[key] = max(0, round(255*(1.-occlusion/samples)))
        result.append(known[key])
    return bytes(result)


def main():
    sys.path.insert(0, str(FOLDER.parent))
    from build import MODELS
    parser = argparse.ArgumentParser()
    parser.add_argument("kits", nargs="+", choices=MODELS)
    parser.add_argument("--samples", type=int, default=384)
    parser.add_argument("--only", nargs="+", help="Limit baking to named meshes.")
    args = parser.parse_args(sys.argv[sys.argv.index("--")+1:])
    FOLDER.mkdir(exist_ok=True)
    for kit in args.kits:
        parts = MODELS[kit]()
        for name, part in parts.items():
            # Ground shadow decals encode their opacity directly in the colour.
            if name.endswith("Shade") or (args.only and name not in args.only):
                continue
            adjacent = []
            if kit in ("goldpeak", "ashram"):
                adjacent = [other for other in parts.values() if other is not part]
            if name in ("LionSeat", "CrownSeat"):
                adjacent = [parts["SerpentDais"]]
            reach = 1.18 if kit == "bazaar" else 3.65
            print("Baking", name, len(part.vertices), flush=True)
            width = {"CopperChhatri": 4.4, "EnamelChhatri": 4.6625}.get(name, 1.)
            data = bake(part, args.samples, reach, adjacent, width)
            target = FOLDER/(name+".ao")
            tmp = target.with_suffix(".part")
            tmp.write_bytes(signature(part)+zlib.compress(data, 9))
            tmp.replace(target)
            print(name, min(data), round(sum(data)/len(data)), max(data), flush=True)


if __name__ == "__main__":
    main()
