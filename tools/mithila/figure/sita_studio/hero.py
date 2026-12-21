"""Render the two playable Sita rigs from a captured performance.

Blender 4.5 LTS background mode. This creates a new empty scene, imports the
two shipped glTFs, translates game shader masks into Cycles materials and
activates one entry from lilyface-listen. Geometry and UVs are left intact.
The model stays live, rigged, editable and self-contained in the final file.
"""

import argparse
import base64
import hashlib
import json
import sys
from math import sin, cos, radians
from pathlib import Path

import bpy
from mathutils import Matrix, Vector
import numpy as np

if not bpy.app.background:
    raise RuntimeError("Run the studio build with Blender in background mode.")


here = Path(__file__).resolve().parent
repo = here.parents[3]
assets = repo / "ramayana/mithila/space/art"
cache = repo / "tools/cache/sita23/studio"
cache.mkdir(parents=True, exist_ok=True)
out = repo / "exports/Portraits/Studio"
args = sys.argv[sys.argv.index("--") + 1 :]


def report(*items):
    print("inspect", *items, flush=True)


bpy.ops.wm.read_factory_settings(use_empty=True)


def read(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(path), import_pack_images=True)
    return [o for o in bpy.data.objects if o not in before]


parser = argparse.ArgumentParser()
parser.add_argument("--name", default="study")
parser.add_argument("--width", type=int, default=512)
parser.add_argument("--samples", type=int, default=8)
parser.add_argument("--yaw", type=float)
parser.add_argument("--height", type=float, default=0.477)
parser.add_argument("--final", action="store_true")
parser.add_argument("--check", action="store_true")
parser.add_argument("--daylight", action="store_true")
opt = parser.parse_args(args)
if opt.check:
    out = cache / "package-test"
if Path(opt.name).name != opt.name or opt.width < 1 or opt.samples < 1 or opt.height <= 0:
    parser.error("Use a plain filename and positive dimensions, sample count and height.")

body_name = "promise-videha.glb" if opt.daylight else "promise-bride.glb"
scene_name = "Sita-Daylight" if opt.daylight else "Sita"
body = read(assets / body_name)
arm = next(o for o in body if o.type == "ARMATURE")
dress = max((o for o in body if o.type == "MESH"), key=lambda o: len(o.data.vertices))
head = next(o for o in read(assets / "sita-portrait.glb") if o.type == "MESH")


def mesh_digest(mesh):
    # Only imported position, triangle corner, UV and morph data. The physical
    # material slots are translated into Cycles independently of the geometry.
    digest = hashlib.sha256()

    def feed(data, field, width, dtype=np.float32):
        values = np.empty((len(data), width), dtype=dtype)
        data.foreach_get(field, values.ravel())
        digest.update(values.tobytes())

    feed(mesh.vertices, "co", 3)
    feed(mesh.loops, "vertex_index", 1, np.int32)
    for uv in mesh.uv_layers:
        feed(uv.data, "uv", 2)
    if mesh.shape_keys:
        for shape in mesh.shape_keys.key_blocks:
            digest.update(shape.name.encode())
            feed(shape.data, "co", 3)
    return digest.hexdigest()


for obj in (dress, head):
    obj["import digest"] = mesh_digest(obj.data)
sc = bpy.context.scene
sc.name = "Sita | Court of Janaka" if opt.daylight else "Sita | Mithila wedding"
sc.render.engine = "CYCLES"
sc.cycles.device = "CPU"
sc.render.threads_mode = "FIXED"
sc.render.threads = 4
sc.render.resolution_x = opt.width
sc.render.resolution_y = round(opt.width * 1.25)
sc.render.resolution_percentage = 100
sc.cycles.samples = opt.samples
sc.cycles.use_denoising = False
sc.cycles.use_adaptive_sampling = True
sc.cycles.adaptive_threshold = 0.012
sc.cycles.adaptive_min_samples = min(16, opt.samples)
sc.cycles.max_bounces = 6
sc.cycles.diffuse_bounces = 3
sc.cycles.glossy_bounces = 3
sc.cycles.transparent_max_bounces = 12
sc.render.image_settings.file_format = "PNG"
sc.render.image_settings.color_mode = "RGB"
sc.render.image_settings.color_depth = "16" if opt.final or opt.check else "8"
sc.render.film_transparent = False
sc.render.use_compositing = False
sc.render.use_sequencer = False
sc.view_settings.view_transform = "AgX"
sc.view_settings.look = "AgX - Medium High Contrast"
sc.view_settings.exposure = 0
sc.view_settings.gamma = 1
sc.render.image_settings.compression = 30
sc.display.shading.color_type = "MATERIAL"

# Each capture stores a 3 x 4 matrix per bone, in glTF rest-space metres.
# The lossless extract contains one dialogue beat, so rebuilds require no
# raw capture archive or game executable. The conversion maps glTF metres
# to Blender axes before applying the bone offsets to the local rest rig.
with open(here / ("witness.json" if opt.daylight else "vow.json")) as f:
    capture = json.load(f)
sample = capture["sample"]
joint_names = capture["skeleton"]
raw = base64.b64decode(capture["matrices"])
assert hashlib.sha256(raw).hexdigest() == capture["sha256"]
assert sample[0] == ("janaka" if opt.daylight else "wedding")
assert len(raw) == 48 * len(joint_names)
poses = np.frombuffer(raw, dtype="<f").reshape(-1, 4, 3).transpose(0, 2, 1)
basis = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))


def convert(m):
    gltf = Matrix(np.vstack((m, (0, 0, 0, 1))).tolist())
    return basis @ gltf @ basis.transposed()


delta = {name: convert(m) for name, m in zip(joint_names, poses)}
weights = dict(zip(capture["channels"], sample[-1]))
keys = head.data.shape_keys.key_blocks
assert len(keys) == 29 and set(keys.keys()[1:]) == set(weights)
for name, weight in weights.items():
    keys[name].value = weight
arm.name = "01 | Sita | performance rig"
dress.name = (
    "02 | Court sari, lotus earrings and jasmine" if opt.daylight
    else "02 | Bridal sari, veil, ornaments and hair"
)
head.name = "03 | Sita | portrait and 28 expressions"
head.data.shape_keys.name = "Mithila | Sita facial performance"
arm.data.display_type = "OCTAHEDRAL"
arm.show_in_front = False
assert all(b.name in delta for b in arm.pose.bones)


def level(b):
    return len(b.parent_recursive)


for b in sorted(arm.pose.bones, key=level):
    b.matrix = delta[b.name] @ b.bone.matrix_local
    bpy.context.view_layer.update()
error = max(
    max(abs(v) for row in (b.matrix @ b.bone.matrix_local.inverted() - delta[b.name]) for v in row)
    for b in arm.pose.bones
)
report("bone fit max", round(error, 7), len(arm.pose.bones))
assert error < 2.0e-4
rest = Matrix.Translation((0.0, 0.010, 1.640))
head.parent = arm
head.parent_type = "BONE"
head.parent_bone = "Head"
bpy.context.view_layer.update()
head.matrix_world = delta["Head"] @ rest
bpy.context.view_layer.update()
assert (head.matrix_world.translation - (delta["Head"] @ rest).translation).length < 1e-5
report(
    "pose", sample[:4], len(head.data.vertices), len(dress.data.vertices), head.matrix_world.translation
)
arm["capture"] = capture["source"]
arm["sample"] = capture["index"]
arm["clip"] = sample[1]
arm["time_seconds"] = sample[2]
for obj, filename in [(dress, body_name), (head, "sita-portrait.glb")]:
    obj["glTF source"] = filename
    obj["SHA256"] = hashlib.sha256((assets / filename).read_bytes()).hexdigest()
    obj["imported vertices"] = len(obj.data.vertices)
    obj["imported faces"] = len(obj.data.polygons)


# The game's surface IDs and UV sentinels drive the material assignments.
# New slots only; the mesh and the facial keys are never remeshed or baked.
class Surface:
    def __init__(self, name, base, r=0.48, metal=0.0, spec=0.35):
        self.mat = bpy.data.materials.new(name)
        self.mat.use_nodes = True
        self.net = self.mat.node_tree
        self.out = self.net.nodes.get("Material Output")
        self.out.location = (480.0, 190.0)
        self.bs = self.net.nodes.get("Principled BSDF")
        self.bs.location = (80.0, 200.0)
        self.bs.width = 255
        self.input("Base Color", (*base, 1))
        self.input("Roughness", r)
        self.input("Metallic", metal)
        self.input("Specular IOR Level", spec)
        self.mat.diffuse_color = (*base, 1)

    def node(self, kind, x, y, label=""):
        n = self.net.nodes.new("ShaderNode" + kind)
        n.location = (x, y)
        if label:
            n.label = label
        return n

    def link(self, a, b):
        self.net.links.new(a, b)

    def input(self, key, val):
        if key == "Anisotropic IOR Level":
            key = next(k.name for k in self.bs.inputs if "Anisotropic" in k.name)
        if isinstance(val, bpy.types.NodeSocket):
            self.link(val, self.bs.inputs[key])
        else:
            self.bs.inputs[key].default_value = val

    def uv(self, x=-1100, y=120):
        return self.node("TexCoord", x, y).outputs["UV"]

    def tex(self, path, x=-680, y=180, data=False, coords=None):
        path = Path(path)
        if not path.is_absolute():
            path = assets / path
        n = self.node("TexImage", x, y, path.stem)
        n.image = bpy.data.images.load(str(path), check_existing=True)
        n.interpolation = "Linear"
        if data:
            n.image.colorspace_settings.name = "Non-Color"
        if coords is not None:
            self.link(coords, n.inputs[0])
        return n.outputs[0]

    def vec(self, op, a, v, x, y):
        n = self.node("VectorMath", x, y)
        n.operation = op
        self.link(a, n.inputs[0])
        if v is not None:
            n.inputs[1].default_value = v
        return n.outputs[1 if op == "LENGTH" else 0]

    def mix(self, lower, upper, factor, x, y, op="MIX"):
        n = self.node("MixRGB", x, y)
        n.blend_type = op
        for s, v in zip(n.inputs, (factor, lower, upper)):
            if isinstance(v, bpy.types.NodeSocket):
                self.link(v, s)
            else:
                s.default_value = (*v, 1) if isinstance(v, tuple) else v
        return n.outputs[0]

    def ramp(self, a, levels, x, y):
        n = self.node("ValToRGB", x, y)
        r = n.color_ramp
        r.elements.remove(r.elements[1])
        for i, (p, c) in enumerate(levels):
            e = r.elements.new(p) if i else r.elements[0]
            e.position = p
            e.color = (*c, 1)
        self.link(a, n.inputs[0])
        return n.outputs[0]

    def bump(self, height, distance, amount=0.2, x=-200, y=-420):
        n = self.node("Bump", x, y)
        n.inputs["Distance"].default_value = distance
        n.inputs["Strength"].default_value = amount
        self.link(height, n.inputs["Height"])
        self.input("Normal", n.outputs[0])
        return n

    def skin(self, amount):
        self.input("Subsurface Weight", amount)
        self.input("Subsurface Scale", 0.0015)
        self.input("Subsurface Radius", (0.93, 0.42, 0.25))
        self.input("IOR", 1.43)

    def cloth(self):
        self.input("Sheen Weight", 0.25)
        self.input("Sheen Roughness", 0.51)
        self.input("Sheen Tint", (0.92, 0.27, 0.16, 1))
        self.input("Anisotropic IOR Level", 0.26)


def portrait():
    skin = Surface("Sita 01 | Pigment and vermilion", (0.466, 0.214, 0.122), 0.51, 0.0, 0.31)
    skin.skin(0.211)
    base = skin.tex("sita-pigment.webp", -825, 70)
    uv = skin.uv(-1580, 420)
    vec = skin.vec("SUBTRACT", uv, (0.5, 1.0 - 0.2373, 0), -1370, 420)
    vec = skin.vec("DIVIDE", vec, (0.0043, 0.0049, 1), -1150, 420)
    vec = skin.vec("LENGTH", vec, None, -950, 420)
    scale = skin.node("Math", -738, 420, "Bindi radius")
    scale.operation = "MULTIPLY"
    scale.inputs[1].default_value = 0.5
    skin.link(vec, scale.inputs[0])
    mark = skin.ramp(
        scale.outputs[0],
        [
            (0.0, (0.47, 0.012, 0.008)),
            (0.442, (0.205, 0.006, 0.004)),
            (0.5, (0.14, 0.006, 0.004)),
            (0.537, (0.42, 0.108, 0.019)),
            (0.57, (0.674, 0.28, 0.044)),
            (0.611, (0.317, 0.104, 0.013)),
        ],
        -550,
        680,
    )
    strength = skin.ramp(
        scale.outputs[0], [(0.583, (1.0, 1.0, 1.0)), (0.633, (0.0, 0.0, 0.0))], -530, 375
    )
    # Moisture and rouge in the mouth UV patch, following the game material.
    lip = skin.vec("SUBTRACT", uv, (0.5, 1.0 - 0.406, 0), -1390, -805)
    lip = skin.vec("DIVIDE", lip, (0.05, 0.019, 1.0), -1170, -805)
    lip = skin.vec("LENGTH", lip, None, -930, -805)
    lm = skin.ramp(
        lip, [(0.49, (1.0, 1.0, 1.0)), (0.77, (0.86, 0.86, 0.86)), (0.995, (0.0, 0.0, 0.0))], -665, -766
    )
    paint = skin.mix(base, mark, strength, -220, 323)
    pigment = skin.mix(paint, (1.084, 0.847, 0.838), lm, 10, 294, "MULTIPLY")
    skin.bs.location = (281.0, 283.0)
    skin.out.location = (638.0, 283.0)
    skin.input("Base Color", pigment)
    coords = skin.vec("MULTIPLY", uv, (4.0, 4.0, 1.0), -1150, -395)
    detail = skin.tex("road-skin-detail.webp", -790, -404, True, coords)
    skin.bump(detail, 0.000075, 0.2)
    dry = skin.mix((0.516, 0.516, 0.516), detail, 0.145, -448, -38)
    skin.input("Roughness", skin.mix(dry, (0.337, 0.337, 0.337), lm, 1, -108))
    iris = []
    for side in (-1, 1):
        eye = Surface(
            "Sita 02 | Cornea " + ("R" if side < 0 else "L"), (0.4, 0.3, 0.25), 0.185, 0.0, 0.38
        )
        v = eye.uv(-1750, 230)
        v = eye.vec(
            "SUBTRACT",
            v,
            (0.26355 - side * 0.026 * 0.05628, 1.0 - (0.9324 + 0.049 * 0.05710), 0.0),
            -1540,
            230,
        )
        v = eye.vec("MULTIPLY", v, (1.189 / 0.05628, 1.031 / 0.0571, 1.0), -1340, 230)
        radius = eye.vec("LENGTH", v, None, -1130, 210)
        colours = eye.ramp(
            radius,
            [
                (0, (0.002, 0.0008, 0.0004)),
                (0.155, (0.002, 0.0008, 0.0004)),
                (0.187, (0.024, 0.008, 0.003)),
                (0.246, (0.068, 0.023, 0.005)),
                (0.305, (0.055, 0.017, 0.003)),
                (0.343, (0.009, 0.003, 0.002)),
                (0.353, (0.014, 0.005, 0.004)),
                (0.368, (0.382, 0.323, 0.248)),
                (0.68, (0.464, 0.356, 0.301)),
                (0.88, (0.305, 0.209, 0.176)),
            ],
            -845,
            260,
        )
        noise = eye.node("TexNoise", -995, -125, "Iris fibre")
        noise.inputs["Scale"].default_value = 48.0
        noise.inputs["Detail"].default_value = 2.9
        eye.link(v, noise.inputs[0])
        eye.input("Base Color", eye.mix(colours, noise.outputs[0], 0.28, -430, 210, "MULTIPLY"))
        eye.input("IOR", 1.374)
        eye.input("Coat Weight", 0.21)
        eye.input("Coat Roughness", 0.067)
        iris.append(eye)
    brow = Surface("Sita 03 | Brow and upper lashes", (0.024, 0.008, 0.004), 0.62, 0.0, 0.12)
    lid = Surface("Sita 04 | Moist lid margin", (0.19, 0.062, 0.035), 0.366, 0.0, 0.42)
    lining = Surface("Sita 05 | Mouth lining", (0.091, 0.013, 0.009), 0.41, 0.0, 0.32)
    enamel = Surface("Sita 06 | Enamel", (0.555, 0.422, 0.324), 0.34, 0.0, 0.27)
    enamel.skin(0.26)
    slots = [skin, *iris, brow, lid, lining, enamel, gold, pearl]
    mesh = head.data
    mesh.materials.clear()
    for m in slots:
        mesh.materials.append(m.mat)
    data = mesh.uv_layers.active.data
    uvs = np.empty((len(data), 2), dtype=np.float32)
    data.foreach_get("uv", uvs.ravel())
    uvs[:, 1] = 1.0 - uvs[:, 1]
    pos = np.empty((len(mesh.vertices), 3), dtype=np.float32)
    mesh.vertices.foreach_get("co", pos.ravel())
    for face in mesh.polygons:
        u, v = uvs[face.loop_start]
        px, py, pz = pos[face.vertices[0]]
        slot = 0
        if u < -1.72:
            slot = 5
        elif u < -0.92:
            slot = 6
        elif u < -0.65:
            slot = 8 if v > 0.5 else 7
        elif u < -0.4:
            slot = 4
        elif u < -0.1:
            slot = 3
        elif v > 0.84 and pz > 0.07 and 0.18 < u < 0.35:
            slot = 1 if px < 0 else 2
        elif v > 0.6 and 0.012 < pz < 0.058:
            slot = 5
        face.material_index = slot
    report("portrait slots", np.bincount([f.material_index for f in mesh.polygons]))


gold = Surface("Metal | Polished gold", (0.921, 0.478, 0.1), 0.268, 1.0, 0.42)
gilt = Surface("Metal | Chased gold", (0.79, 0.36, 0.063), 0.38, 0.91, 0.36)
pearl = Surface("Jewel | Pearl", (0.802, 0.612, 0.41), 0.278, 0.12, 0.48)
pearl.input("Coat Weight", 0.43)
pearl.input("Coat Roughness", 0.165)
ruby = Surface("Jewel | Garnet", (0.319, 0.004, 0.011), 0.147, 0.26, 0.58)
emerald = Surface("Jewel | Green beryl", (0.004, 0.197, 0.153), 0.145, 0.22, 0.62)
for stone in (ruby, emerald):
    stone.input("Coat Weight", 0.54)
    stone.input("Coat Roughness", 0.135)
    stone.input("IOR", 1.62)
portrait()


def silk(label, cloth, thread, dye, veil=False):
    s = Surface(label, (0.46, 0.056, 0.022), 0.408, 0.0, 0.39)
    cloth_colour = s.tex(cloth, -1200, 400)
    thread_map = s.tex(thread, -1200, -18, True)
    sep = s.node("SeparateColor", -861, -15, "Woven gold")
    s.link(thread_map, sep.inputs[0])
    mask = sep.outputs[2]
    if opt.daylight:
        # In court the red channel carries the weave, with a second
        # dye for the choli. The gold thread keeps its own reflectance.
        warp = s.node("SeparateColor", -1032, 455, "Warp")
        s.link(cloth_colour, warp.inputs[0])
        strength = s.node("Math", -815, 510, "Fibre")
        strength.operation = "MULTIPLY_ADD"
        s.link(warp.outputs[0], strength.inputs[0])
        strength.inputs[1].default_value = 1.15
        strength.inputs[2].default_value = 0.44
        cloth_colour = strength.outputs[0]
        s.mat.diffuse_color = (*dye, 1.0)
    ground = s.mix(cloth_colour, dye, 1.0, -605, 433, "MULTIPLY")
    thread_colour = s.mix((0.485, 0.159, 0.026), (0.959, 0.595, 0.172), mask, -597, 210)
    s.input("Base Color", s.mix(ground, thread_colour, mask, -257, 240))
    s.input("Metallic", s.mix((0.018, 0.018, 0.018), (0.643, 0.643, 0.643), mask, -251, -95))
    s.input("Roughness", s.mix((0.43, 0.43, 0.43), (0.295, 0.295, 0.295), mask, -527, -126))
    s.bump(mask, 0.00036, 0.43)
    s.cloth()
    if veil:
        s.input("Sheen Weight", 0.135)
        s.input("Alpha", s.mix((0.916, 0.916, 0.916), (1.0, 1.0, 1.0), mask, -459, -370))
    return s


def costume():
    body_skin = Surface("Sita | Neck and shoulders", (0.4, 0.144, 0.065), 0.52, 0.0, 0.315)
    body_skin.skin(0.128)
    base = body_skin.tex("sita-complexion.webp", -833, 230)
    body_skin.input(
        "Base Color", body_skin.mix(base, (0.846, 0.791, 0.774), 1.0, -305, 192, "MULTIPLY")
    )
    body_skin.bump(body_skin.tex("road-skin-detail.webp", -817, -219, True), 0.0001, 0.185)
    hair = Surface("Hair | Black plum", (0.017, 0.006, 0.004), 0.492, 0.015, 0.31)
    fibre = hair.tex(repo / "ramayana/actors/straight-fibre.webp", -809, 265)
    hair.input("Base Color", hair.mix(fibre, (0.349, 0.335, 0.376), 1.0, -383, 230, "MULTIPLY"))
    strand = hair.tex("road-hair-strand.webp", -809, -251, True)
    hair.bump(strand, 0.00021, 0.255)
    hair.input("Anisotropic IOR Level", 0.379)
    hair.input("Sheen Weight", 0.116)
    hair.input("Sheen Tint", (0.342, 0.199, 0.164, 1))
    petal = Surface("Bloom | Jasmine", (0.828, 0.681, 0.376), 0.61, 0.0, 0.19)
    petal.skin(0.18)
    leaf = Surface("Bloom | Calyx", (0.038, 0.106, 0.033), 0.57)
    flowers = Surface("Bloom | Wreath", (0.527, 0.093, 0.04), 0.56)
    flowers.skin(0.106)
    floral = flowers.node("VertexColor", -377, 218)
    floral.layer_name = "Color"
    flowers.input("Base Color", floral.outputs[0])
    choli = silk(
        "Silk | Fitted bodice", "sita-choli.webp", "sita-choli-weave.webp",
        (0.153, 0.012, 0.037) if opt.daylight else (0.95, 0.534, 0.437)
    )
    sari = silk(
        "Silk | Peacock sari" if opt.daylight else "Silk | Copper sari",
        "sita-sari.webp", "sita-sari-weave.webp",
        (0.005, 0.110, 0.123) if opt.daylight else (1.241, 1.315, 0.811)
    )
    border = Surface("Silk | Woven gold border", (0.703, 0.344, 0.073), 0.39, 0.42, 0.38)
    border.input("Base Color", border.tex(repo / "ramayana/actors/chapter-woven-selvage.webp"))
    border.cloth()
    lacquer = Surface("Bridal | Red lacquer", (0.271, 0.009, 0.012), 0.235, 0.16, 0.47)
    mesh = dress.data
    slots = {
        "Skin": body_skin,
        "Choli": choli,
        "Drape": sari,
        "WovenBorder": border,
        "Hair": hair,
        "Jewellery": gold,
        "VeilGold": gilt,
        "WeddingGold": gold,
        "Lac": lacquer,
        "Pearl": pearl,
        "Glass": emerald,
        "TiedFlowers": flowers,
    }
    if not opt.daylight:
        slots["WeddingVeil"] = silk(
            "Silk | Bridal veil", "kumkum.webp", "sita-veil-weave.webp", (1.35, 1.05, 0.755), True
        )
    names = [m.name.split(".")[0] for m in mesh.materials]
    assert set(names) <= slots.keys(), set(names) - slots.keys()
    for i, name in enumerate(names):
        mesh.materials[i] = slots[name].mat
    gems = [gold, emerald, ruby, pearl, petal, leaf, ruby]
    offset = len(mesh.materials)
    for m in gems:
        mesh.materials.append(m.mat)
    uvs = mesh.uv_layers[0].data
    for face in mesh.polygons:
        if names[face.material_index] == "Jewellery":
            value = 1.0 - uvs[face.loop_start].uv.y
            face.material_index = offset + min(max(int(0.36 - value), 0), len(gems) - 1)
    report("dress slots", np.bincount([f.material_index for f in mesh.polygons]))


costume()
for material in list(bpy.data.materials):
    if material.users == 0:
        bpy.data.materials.remove(material)
for image in list(bpy.data.images):
    if image.type == "IMAGE" and image.users == 0:
        bpy.data.images.remove(image)


# All the lighting is physical studio illumination. The environment shader
# supplies the seamless background without adding geometry to the portrait.
world = bpy.data.worlds.new("Mithila | Soft umber")
sc.world = world
world.use_nodes = True
nt = world.node_tree
nt.nodes.clear()


def node(kind, x, y):
    n = nt.nodes.new("ShaderNode" + kind)
    n.location = (x, y)
    return n


def link(a, b):
    nt.links.new(a, b)


output = node("OutputWorld", 570, 0)
lightpath = node("LightPath", -180, 439)
mix = node("MixShader", 345, 0)
link(lightpath.outputs["Is Camera Ray"], mix.inputs[0])
env = node("Background", 20, 166)
env.inputs[0].default_value = (0.139, 0.124, 0.116, 1)
env.inputs[1].default_value = 0.414
back = node("Background", 20, -96)
link(env.outputs[0], mix.inputs[1])
link(back.outputs[0], mix.inputs[2])
link(mix.outputs[0], output.inputs[0])
co = node("TexCoord", -1022, -127)
dist = node("VectorMath", -801, -118)
dist.operation = "DISTANCE"
dist.inputs[1].default_value = (0.462, 0.598, 0)
link(co.outputs["Window"], dist.inputs[0])
ramp = node("ValToRGB", -444, -91)
ramp.color_ramp.elements[0].color = (0.108, 0.085, 0.068, 1)
ramp.color_ramp.elements[1].color = (0.009, 0.011, 0.014, 1)
ramp.color_ramp.elements[1].position = 0.81
link(dist.outputs[1], ramp.inputs[0])
link(ramp.outputs[0], back.inputs[0])
studio = bpy.data.collections.new("Studio | Camera and lighting")
sc.collection.children.link(studio)
camera_data = bpy.data.cameras.new("Mithila | 105 mm")
cam = bpy.data.objects.new("Hero camera", camera_data)
studio.objects.link(cam)
sc.camera = cam
camera_data.lens = 105.0
camera_data.sensor_fit = "VERTICAL"
camera_data.sensor_height = 36.0
distance = opt.height * 105.0 / 36.0
# The court and wedding poses turn the head through different arcs.
# Frame each gaze from the open side without rotating any pose bones.
yaw = radians(opt.yaw if opt.yaw is not None else (14.0 if opt.daylight else 17.0))
toward = Vector((-sin(yaw), -cos(yaw), 0))
right = Vector((cos(yaw), -sin(yaw), 0))
up = Vector((0, 0, 1))
matrix = head.matrix_world.copy()
pivot = matrix @ Vector((0.0, -0.062, 0.098))
target = pivot - up * (0.194 * opt.height) + right * 0.020
cam.location = target + toward * distance + up * (0.209 * opt.height + 0.008)


def look(o, p):
    o.rotation_euler = (p - o.location).to_track_quat("-Z", "Y").to_euler()


look(cam, target)
camera_data.dof.use_dof = False
camera_data.dof.focus_distance = distance


def softbox(name, along, across, high, power, size, colour, height=None):
    data = bpy.data.lights.new(name, type="AREA")
    data.shape = "RECTANGLE" if height else "DISK"
    data.size = size
    if height:
        data.size_y = height
    data.energy = power
    data.color = colour
    o = bpy.data.objects.new(name, data)
    studio.objects.link(o)
    o.location = pivot + along * toward + across * right + high * up
    look(o, pivot - up * 0.072)
    return o


softbox("01 | Large portrait key", 0.65, 0.58, 0.57, 20.0, 0.715, (1.0, 0.872, 0.765), 0.832)
softbox("02 | Cool silk fill", 0.47, -0.68, 0.18, 6.0, 0.88, (0.757, 0.843, 1.0))
softbox("03 | Warm rim", -0.46, -0.68, 0.38, 10.5, 0.43, (1.0, 0.737, 0.49), 0.708)
softbox("04 | Crown ribbon", -0.27, 0.608, 0.636, 11.0, 0.41, (1.0, 0.913, 0.816), 0.625)
softbox("05 | Lower bounce", 0.51, -0.02, -0.497, 1.07, 0.71, (1.0, 0.831, 0.711))
softbox("06 | Eye glint", 0.71, -0.073, 0.111, 0.46, 0.113, (1.0, 0.936, 0.84))
report("camera", cam.location, "target", target)
bpy.ops.object.select_all(action="DESELECT")
head.select_set(True)
bpy.context.view_layer.objects.active = head
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type == "VIEW_3D":
            space = area.spaces.active
            space.region_3d.view_perspective = "CAMERA"
            space.region_3d.view_camera_zoom = 12.0
            space.overlay.show_overlays = False
            space.shading.type = "SOLID"
            space.shading.color_type = "MATERIAL"
for obj in (dress, head):
    assert obj["import digest"] == mesh_digest(obj.data), obj.name
if opt.final or opt.check:
    out.mkdir(parents=True, exist_ok=True)
    sc.render.filepath = f"//{scene_name}.png"
    note = bpy.data.texts.new("READ ME | Sita")
    note.write(
        "SITA IN MITHILA\n\nEditable study of the playable rig.\n\n"
        "The scene contains the complete body rig and fitted 28-key head. "
        "The camera shows the bust. Orbit outside the camera for the full figure. "
        "Select 01 for pose controls, 02 for the costume materials and 03 for expression keys. "
        "Use F12 to render the saved portrait. All used textures are packed.\n\n"
        f"Pose from {sample[1]} at {sample[2]:.3f} seconds, capture {arm['sample']}. "
        "The Cycles materials interpret the original game maps and jewellery IDs. "
        "The studio camera and lights are in a separate collection. No compositing or denoising is enabled.\n\n"
        "Each mesh has source and topology digests in Object Properties. The scene preserves original UVs, geometry and morphs.\n"
    )
    bpy.ops.file.pack_all()
    packed = [i for i in bpy.data.images if i.users > 0 and i.source == "FILE"]
    assert all(i.packed_file for i in packed)
    report("packed", len(packed))
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(out / (scene_name + ".blend")))
    sc.render.filepath = str(out / (scene_name + ".png"))
else:
    sc.render.filepath = str(cache / (opt.name + ".png"))
if not opt.check:
    bpy.ops.render.render(write_still=True)
