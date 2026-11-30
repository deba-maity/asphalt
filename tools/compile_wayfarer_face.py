"""Fit the licensed Rocketbox face to the Knight's Head socket using Blender.

Run Blender in background mode with this script from the repo root. The pinned
FBX and maps live in tools/cache/wayfarer-face (see character_sources.json).
The game uses only the face and hair. Its existing combat rig drives the head.
"""
from pathlib import Path

import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[1]
CACHE = ROOT / "tools/cache/wayfarer-face"
OUT = ROOT / "game/assets/performance"
SCALE = .92
PIVOT = Vector((0, -.008, 1.587))
EXPRESSIONS = {
    "Blink": ("AU_45_Blink",),
    "Focus": ("AU_04_BrowLowerer",),
    "Breath": ("AK_25_JawOpen",),
    "Flinch": ("AU_44_Squint",),
    "LookLeft": ("SR_07_Eye_Left_Left", "SR_14_Eye_Right_Left"),
    "LookRight": ("SR_08_Eye_Left_Right", "SR_15_Eye_Right_Right"),
    "LookUp": ("SR_10_Eye_Left_Up", "SR_17_Eye_Right_Up"),
    "LookDown": ("SR_06_Eye_Left_Down", "SR_13_Eye_Right_Down"),
}


def extract(source, material_name, name, expressions):
    mesh = source.data
    material = mesh.materials.find(material_name)
    faces = [p for p in mesh.polygons if p.material_index == material]
    ids = sorted({v for p in faces for v in p.vertices})
    remap = {old: new for new, old in enumerate(ids)}
    world = source.matrix_world
    coordinate = lambda p: (world @ p - PIVOT) * SCALE
    data = bpy.data.meshes.new(name)
    data.from_pydata([coordinate(mesh.vertices[v].co) for v in ids], [],
                     [[remap[v] for v in p.vertices] for p in faces])
    data.update()
    obj = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(obj)

    # Keep the artist's UV seams and split normals on the lips and eyelids.
    uv = data.uv_layers.new(name="UVMap")
    source_uv = mesh.uv_layers.active.data
    normal_matrix = world.to_3x3().inverted().transposed()
    normals = []
    for old, new in zip(faces, data.polygons):
        new.use_smooth = True
        for a, b in zip(old.loop_indices, new.loop_indices):
            uv.data[b].uv = source_uv[a].uv
            normals.append((normal_matrix @ mesh.corner_normals[a].vector).normalized())
    data.normals_split_custom_set(normals)
    if expressions:
        obj.shape_key_add(name="Basis")
        for label, keys in EXPRESSIONS.items():
            target = obj.shape_key_add(name=label)
            # The source drives each eye separately. Combining its two
            # conjugate movements keeps one sparse target per gaze direction.
            targets = [mesh.shape_keys.key_blocks[key].data for key in keys]
            for new, old in enumerate(ids):
                neutral = mesh.vertices[old].co
                posed = neutral.copy()
                for shape in targets: posed += shape[old].co - neutral
                target.data[new].co = coordinate(posed)
    return obj


bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=str(CACHE / "Male_Adult_04_facial.fbx"), use_anim=False)
source = next(obj for obj in bpy.context.scene.objects if obj.type == "MESH" and "hipoly" in obj.name)
face = extract(source, "m006_head", "WayfarerFace", True)
hair = extract(source, "m006_opacity", "WayfarerCurls", False)
bpy.ops.object.select_all(action="DESELECT")
for part in (face, hair):
    part.select_set(True)
bpy.context.view_layer.objects.active = face
bpy.ops.export_scene.gltf(filepath=str(OUT / "wayfarer_face.glb"), export_format="GLB",
                          use_selection=True, export_animations=False, export_yup=True,
                          export_materials="NONE", export_morph=True, export_morph_normal=False)
