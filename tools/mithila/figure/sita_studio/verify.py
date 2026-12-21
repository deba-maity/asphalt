"""Verify the saved portrait, without re-importing any sources."""

import base64
import hashlib
import json
from pathlib import Path
import sys

import bpy
import numpy as np

if not bpy.app.background:
    raise RuntimeError("Run the scene verifier with Blender in background mode.")

root = Path(__file__).resolve().parents[4]
args = sys.argv[sys.argv.index("--") + 1 :]
source = Path(args[0]) if args else root / "exports/Portraits/Studio/Sita.blend"
bpy.ops.wm.open_mainfile(filepath=str(source), load_ui=False)
sc = bpy.context.scene
arm, dress, head = [
    next(o for o in sc.objects if o.name.startswith(f"0{k} | ") and o.type == typ)
    for k, typ in zip((1, 2, 3), ("ARMATURE", "MESH", "MESH"))
]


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
    assert obj["import digest"] == mesh_digest(obj.data), obj.name
    assert obj["imported vertices"] == len(obj.data.vertices)
    assert obj["imported faces"] == len(obj.data.polygons)
    print(
        "inspect",
        obj.name,
        len(obj.data.vertices),
        "vertices,",
        len(obj.data.polygons),
        "faces, geometry digest verified.",
    )
daylight = dress["glTF source"] == "promise-videha.glb"
assert len(arm.pose.bones) == (108 if daylight else 111)
assert head.parent == arm and head.parent_bone == "Head"
assert len(head.data.shape_keys.key_blocks) == 29
assert any(m.type == "ARMATURE" and m.object == arm for m in dress.modifiers)
assert sc.camera and sc.render.engine == "CYCLES" and not sc.render.use_compositing
assert not sc.cycles.use_denoising and not sc.render.use_sequencer
assert sc.render.threads == 4 and sc.render.threads_mode == "FIXED"
used = [i for i in bpy.data.images if i.users > 0 and i.source == "FILE"]
assert len(used) >= 10
for i in used:
    assert i.packed_file and i.packed_file.size > 0, i.name
assert not bpy.data.libraries
# Compare the reopened pose against the saved capture, independently of
# the original working directory or animation cache.
record = json.loads((Path(__file__).parent / ("witness.json" if daylight else "vow.json")).read_text())
assert arm["sample"] == record["index"] and arm["clip"] == record["sample"][1]
assert abs(arm["time_seconds"] - record["sample"][2]) < 1.0e-6
for name, weight in zip(record["channels"], record["sample"][-1]):
    assert abs(head.data.shape_keys.key_blocks[name].value - weight) < 1.0e-6
raw = base64.b64decode(record["matrices"])
assert hashlib.sha256(raw).hexdigest() == record["sha256"]
matrices = np.frombuffer(raw, dtype="<f").reshape(-1, 4, 3).transpose((0, 2, 1))
basis = np.array([[1, 0, 0, 0], [0, 0, -1, 0], [0, 1, 0, 0], [0, 0, 0, 1]])
errors = []
bpy.context.view_layer.update()
for name, m in zip(record["skeleton"], matrices):
    delta = basis @ np.vstack((m, [0, 0, 0, 1])) @ basis.T
    bone = arm.pose.bones[name]
    probe = np.array(bone.matrix) @ np.linalg.inv(np.array(bone.bone.matrix_local))
    errors.append(np.abs(probe - delta).max())
    if name == "Head":
        anchor = np.eye(4)
        anchor[:3, 3] = [0.0, 0.01, 1.64]
        assert np.abs(np.array(head.matrix_world) - delta @ anchor).max() < 1.0e-5
assert max(errors) < 1.0e-5
print("inspect max joint error", round(max(errors), 8), "and all facial channel weights verified")
assert len([o for o in sc.objects if o.type == "LIGHT"]) == 6
print(
    "inspect",
    len(used),
    "packed images,",
    len(arm.pose.bones),
    "bones,",
    len(head.data.shape_keys.key_blocks) - 1,
    "expressions,",
    arm["clip"],
    arm["time_seconds"],
)
print(
    "inspect",
    sc.render.resolution_x,
    sc.render.resolution_y,
    sc.cycles.samples,
    "samples",
    sc.render.filepath,
    flush=True,
)
