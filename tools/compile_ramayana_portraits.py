"""Keep the licensed face topology and expression deltas on the Ramayana skeleton's head socket."""
from pathlib import Path
import bpy
from mathutils import Vector

ROOT=Path(__file__).resolve().parents[1]
CACHE=ROOT/"tools/cache"
OUT=ROOT/"ramayana/actors"
GAZE={"Blink":["AU_45_Blink"],"Focus":["AU_04_BrowLowerer"],"Breath":["AK_25_JawOpen"],
      "Squint":["AU_44_Squint"],"LookLeft":["SR_07_Eye_Left_Left","SR_14_Eye_Right_Left"],
      "LookRight":["SR_08_Eye_Left_Right","SR_15_Eye_Right_Right"],
      "LookUp":["SR_10_Eye_Left_Up","SR_17_Eye_Right_Up"],
      "LookDown":["SR_06_Eye_Left_Down","SR_13_Eye_Right_Down"]}

def compile_face(actor):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    input_path=(CACHE/"wayfarer-face/Male_Adult_04_facial.fbx" if actor=="rama"
                else next((CACHE/"ramayana-cast"/actor).glob("*.fbx")))
    bpy.ops.import_scene.fbx(filepath=str(input_path),use_anim=False)
    source=next(o for o in bpy.context.scene.objects if o.type=="MESH" and "hipoly" in o.name.lower())
    rig=next(o for o in bpy.context.scene.objects if o.type=="ARMATURE")
    head=next(b for b in rig.data.bones if b.name.lower().endswith(" head"))
    pivot=rig.matrix_world@head.head_local
    mesh=source.data
    mat=next(i for i,m in enumerate(mesh.materials) if m.name.endswith("_head"))
    faces=[p for p in mesh.polygons if p.material_index==mat]
    if actor=="bharata":
        # The scan's modern cap shares the head material, but occupies separate UV islands.
        def cap_polygon(p):
            uv=sum((mesh.uv_layers.active.data[i].uv for i in p.loop_indices),Vector((0.,0.)))/len(p.loop_indices)
            height=sum(((source.matrix_world@mesh.vertices[i].co-pivot)*.92).z for i in p.vertices)/len(p.vertices)
            return height>.061 and uv.y<.405 and (uv.x>.35 or uv.y>.20)
        faces=[p for p in faces if not cap_polygon(p)]
    vertices=sorted({v for p in faces for v in p.vertices})
    remap={v:i for i,v in enumerate(vertices)}
    world=source.matrix_world
    def point(pos):
        q=(world@pos-pivot)*.92
        if actor in ("kaikeyi","dasharatha","bharata"):
            # Seat the dangling lower scan edge inside the fitted throat while retaining the jawline.
            throat=min(1.,max(0.,(-q.z-.048)/.046))
            throat=throat*throat*(3.-2.*throat)
            q.x*=1.-.50*throat
            q.y=q.y*(1.-.53*throat)+.008*throat
        return q
    result=bpy.data.meshes.new("Portrait")
    result.from_pydata([point(mesh.vertices[v].co) for v in vertices],[],[[remap[v] for v in p.vertices] for p in faces])
    result.update()
    obj=bpy.data.objects.new("WayfarerFace" if actor=="rama" else "Portrait",result)
    bpy.context.scene.collection.objects.link(obj)
    uv=result.uv_layers.new(name="UVMap")
    transform=world.to_3x3().inverted().transposed()
    normals=[]
    for old,new in zip(faces,result.polygons):
        new.use_smooth=True
        for i,j in zip(old.loop_indices,new.loop_indices):
            uv.data[j].uv=mesh.uv_layers.active.data[i].uv
            normals.append((transform@mesh.corner_normals[i].vector).normalized())
    result.normals_split_custom_set(normals)
    shapes=mesh.shape_keys.key_blocks
    expressions=dict(GAZE)
    for i in range(1,15):
        expressions["Mouth%02d"%i]=[next(k.name for k in shapes if k.name.startswith("AA_VI_%02d_"%i))]
    for a,prefix in [("Smile","AU_12"),("Concern","AU_01")]:
        keys=[k.name for k in shapes if k.name.startswith(prefix)]
        if keys:expressions[a]=keys
    obj.shape_key_add(name="Basis")
    for label,keys in expressions.items():
        target=obj.shape_key_add(name=label)
        for j,i in enumerate(vertices):
            neutral=mesh.vertices[i].co
            posed=neutral.copy()
            for key in keys:posed+=shapes[key].data[i].co-neutral
            target.data[j].co=point(posed)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active=obj
    def write(name):
        bpy.ops.export_scene.gltf(filepath=str(OUT/name),export_format="GLB",use_selection=True,export_animations=False,
                                  export_yup=True,export_materials="NONE",export_morph=True,export_morph_normal=False)
    write(actor+"-head.glb")
    if actor=="rama":
        for key in list(result.shape_keys.key_blocks)[4:]:
            obj.shape_key_remove(key)
        write("portrait.glb")
    print("PORTRAIT",actor,len(vertices),len(expressions),pivot[:],flush=True)

import sys
actors=sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else ["rama","sita","lakshmana","vishvamitra"]
for actor in actors:compile_face(actor)