"""Bake the front study onto the neutral Sita UV layout with Blender 4.5.

Input order after -- is the ae03f63 complexion, the new two-view plate,
and an output WebP path. Only the left (frontal) view supplies pigment.
The profile supplies depth landmarks for the sculpt in sita_court.py.
"""
from pathlib import Path
import sys

import bpy
import numpy as np


# Horizontal distance from the centreline and height from top (per mille
# of atlas), then matching pixels in the front view, measured from top left.
AXIS = [
    (0, 146, 390, 204), (0, 182, 391, 277), (0, 219, 395, 344),
    (0, 237, 397, 376), (0, 268, 399, 432), (0, 289, 401, 477),
    (0, 319, 403, 537), (0, 346, 404, 586), (0, 358, 405, 614),
    (0, 369, 405, 634), (0, 380, 406, 654), (0, 390, 406, 674),
    (0, 405, 407, 700), (0, 424, 407, 742), (0, 444, 407, 772),
    (0, 471, 406, 828), (0, 515, 406, 905),
]
# Landmarks on the two sides are deliberately independent.
BOTH = [
    (37, 153, 301, 217, 478, 219), (80, 175, 231, 278, 562, 280),
    (129, 215, 181, 338, 609, 338), (153, 245, 147, 412, 645, 414),
    # Brow root and taper
    (24, 250, 369, 423, 432, 423), (41, 240, 339, 405, 464, 399),
    (67, 235, 289, 395, 514, 389), (90, 236, 241, 394, 556, 386),
    (115, 245, 196, 411, 604, 400), (126, 251, 178, 430, 619, 421),
    (74, 260, 274, 427, 526, 423), (43, 265, 342, 443, 460, 440),
    # Lid margins and outer orbit
    (42, 289, 349, 481, 453, 481), (55, 278, 323, 455, 477, 453),
    (72, 272, 286, 445, 515, 442), (91, 278, 246, 457, 552, 451),
    (104, 282, 224, 471, 573, 466), (77, 294, 278, 484, 524, 481),
    (51, 292, 328, 482, 473, 480), (69, 304, 292, 506, 513, 504),
    (117, 292, 201, 483, 592, 477), (148, 301, 169, 504, 629, 506),
    # Nasal sill and wings
    (13, 350, 377, 598, 433, 596), (15, 358, 375, 617, 438, 614),
    (30, 358, 352, 618, 458, 614), (37, 353, 343, 605, 473, 603),
    (24, 367, 359, 627, 452, 625), (44, 328, 325, 553, 480, 551),
    # Vermilion edge and lip seam
    (13, 388, 385, 670, 430, 668), (31, 396, 353, 682, 467, 677),
    (46, 405, 316, 694, 500, 689), (23, 405, 363, 700, 452, 697),
    (15, 422, 380, 738, 436, 736), (34, 414, 348, 714, 471, 710),
    # Cheek, beauty mark and jaw
    (98, 345, 217, 578, 584, 573), (134, 351, 178, 592, 621, 587),
    (101, 332, 211, 556, 589, 555), (63, 385, 290, 663, 524, 661),
    (106, 383, 212, 659, 595, 652), (141, 397, 189, 687, 618, 681),
    (65, 430, 293, 745, 522, 746), (97, 445, 245, 766, 564, 766),
    (52, 466, 325, 812, 484, 813)
]


def radial(a, b):
    r2 = ((a[:, None] - b[None])**2).sum(axis=2)
    return r2*np.log(np.maximum(1.e-10, r2))


def smooth(x, a, b):
    w = np.clip((x-a)/(b-a), 0., 1.)
    return w*w*(3.-2.*w)


def register(st):
    axis, sides = AXIS, BOTH
    pins = axis + [(-x,y,l,t) for x,y,l,t,_,_ in sides] + [
        (x,y,r,b) for x,y,_,_,r,b in sides]
    source = np.asarray(pins, dtype=float)
    anchors = source[:, :2]*.01
    base = np.c_[np.ones(len(anchors)), anchors]
    system = np.block([[radial(anchors, anchors), base],
                       [base.T, np.zeros((3,3))]])
    weights = np.linalg.solve(system, np.vstack([source[:, 2:], np.zeros((3,2))]))
    q = np.column_stack((st[:, 0]-.5, 1.-st[:, 1])) * 10.
    registered = np.empty_like(q)
    for offset in range(0, len(q), 2048):
        subset = q[offset:offset+2048]
        registered[offset:offset+2048] = np.c_[
            radial(subset, anchors), np.ones(len(subset)), subset] @ weights
    u, v = q.T*100.
    x = abs(u)
    width = np.interp(v, [146,194,235,294,364,410,471], [34,85,122,138,124,96,47])
    fade = (1.-smooth(x, width-27., width+16.))*smooth(v, 150., 194.)
    fade *= 1.-smooth(v, 439., 482.)
    # The illustrated eye and lashes must never remain on a closed lid.
    # Hold the crease back from the dynamic lash margin on both sides.
    orbit = ((x-73.)/37.)**2+((v-284.)/15.3)**2
    fade *= smooth(orbit, 1.14, 2.17)
    # Keep the actual holes under the alae and retain the lip lining.
    wings = ((x-15.)/8.3)**2+((v-358.)/5.1)**2
    fade *= .29+.71*smooth(wings, .51, 2.15)
    mouth = (1.-smooth(x, 38., 46.))*(1.-smooth(abs(v-405.), .57, 2.85))
    fade *= 1.-.8*mouth
    # Follow the brow with a separate, varying-width strip. This keeps
    # the taper as the UV patch curves away toward each temple.
    knots = [21., 28., 42., 67., 84., 96., 108., 119., 128.]
    centre = np.interp(x, knots, [250., 244., 240., 236., 236.5, 240., 244., 248., 254.])
    strand = v-centre
    l = np.interp(x, knots, [373., 358., 331., 289., 253., 229., 206., 190., 176.])
    r = np.interp(x, knots, [426., 439., 468., 516., 550., 574., 595., 609., 623.])
    ly = np.interp(x, knots, [424., 415., 404., 396., 395., 395., 403., 414., 428.])
    ry = np.interp(x, knots, [422., 413., 399., 387., 383., 388., 397., 407., 425.])
    hairs = np.column_stack((np.where(u < 0., l, r), np.where(u < 0., ly, ry)+strand*3.54))
    roots = smooth(x, 11., 23.)*(1.-smooth(x, 125., 139.))
    feather = (1.-smooth(abs(strand), 7., 20.))*roots
    registered += (hairs-registered)*feather[:, None]
    # Replace the entire high brow of the old atlas, including the
    # outside arch. Continue to sample the clean skin above each hair.
    offset = np.clip(strand, -11., 7.)*3.58
    narrow = 1.+.44*smooth(x, 79., 119.)
    hairs[:,1] += narrow*offset-strand*3.54
    patch = roots*(1.-smooth(abs(strand+3.), 10., 19.))
    registered += (hairs-registered)*patch[:,None]
    # Continue into clear skin without double-sampling brow or hairline.
    fade = np.maximum(fade, patch)
    fade *= 1.-roots*(1.-smooth(abs(strand), 17., 31.))*(.08+.92*smooth(abs(strand), 4., 8.))
    fade *= 1.-.62*(1.-smooth(orbit, 2.05, 4.2))
    # The original central dot and shader share their UV centre. Keep the
    # second mark out of the new pigment, including around its mip edges.
    fade *= smooth(np.linalg.norm(registered-[397., 376.], axis=1), 11., 18.)

    uv = registered / [1536., 1024.]
    uv[:, 1] = 1.-uv[:, 1]
    return uv, .98*fade


def transfer_cage():
    """Align both skin charts on a dense patch, with an unchanged outer rim."""
    a = np.r_[0., np.linspace(.303, .697, 245), 1.]
    b = np.r_[0., np.linspace(.489, .871, 243), 1.]
    cols = len(a)
    xy = np.stack(np.meshgrid(a,b), axis=-1).reshape(-1,2)
    corner = np.arange(len(xy)).reshape(len(b), cols)[:-1,:-1].ravel()
    faces = np.column_stack((corner,corner+1,corner+cols+1,corner+cols))
    mesh = bpy.data.meshes.new("Complexion transfer")
    mesh.from_pydata(np.c_[xy,np.zeros(len(xy))].tolist(), [], faces.tolist())
    indices = faces.ravel()
    fitting, blend = register(xy)
    for name, chart in (('Head',xy), ('Capture',fitting)):
        uv = mesh.uv_layers.new(name=name)
        uv.data.foreach_set("uv", np.ravel(chart[indices]).astype('f'))
    opacity = mesh.attributes.new("weight", "FLOAT", "POINT")
    opacity.data.foreach_set("value", blend.astype('f'))
    mesh.uv_layers.active_index = 0
    mesh.uv_layers[0].active_render = True
    mesh.update()
    cage = bpy.data.objects.new("Sita", mesh)
    bpy.context.scene.collection.objects.link(cage)
    bpy.context.view_layer.objects.active = cage
    cage.select_set(True)
    return cage


def bake(original, capture, output):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    cage = transfer_cage()
    mat = bpy.data.materials.new("Sita")
    mat.use_nodes = True
    cage.data.materials.append(mat)
    nodes = mat.node_tree.nodes
    nodes.clear()
    connect = mat.node_tree.links.new

    def surface(chart, file):
        uv = nodes.new("ShaderNodeUVMap")
        uv.uv_map = chart
        tex = nodes.new("ShaderNodeTexImage")
        tex.image = bpy.data.images.load(str(file))
        tex.extension = 'EXTEND'
        connect(uv.outputs[0], tex.inputs['Vector'])
        return tex.outputs['Color']

    exposure = nodes.new('ShaderNodeMixRGB')
    exposure.blend_type = 'MULTIPLY'
    exposure.inputs[0].default_value = 1.
    exposure.inputs[2].default_value = (.79, .746, .69, 1.)
    connect(surface('Capture',capture), exposure.inputs[1])
    mask = nodes.new('ShaderNodeAttribute')
    mask.attribute_name = 'weight'
    coat = nodes.new('ShaderNodeMixRGB')
    connect(mask.outputs['Fac'],coat.inputs[0])
    connect(surface('Head',original),coat.inputs[1])
    connect(exposure.outputs[0],coat.inputs[2])
    emit = nodes.new('ShaderNodeEmission')
    connect(coat.outputs[0],emit.inputs[0])
    out_node = nodes.new('ShaderNodeOutputMaterial')
    connect(emit.outputs[0],out_node.inputs[0])
    result = nodes.new("ShaderNodeTexImage")
    size = 2048
    result.image = bpy.data.images.new("Sita", size, size, alpha=False)
    nodes.active = result
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 1
    scene.render.bake.margin = 0
    bpy.ops.object.bake(type='EMIT', uv_layer="Head")
    scene.view_settings.view_transform = 'Standard'
    scene.render.image_settings.file_format = 'WEBP'
    scene.render.image_settings.quality = 98
    scene.render.image_settings.color_mode = 'RGB'
    result.image.save_render(str(output), scene=scene)


if __name__ == "__main__":
    files = sys.argv[sys.argv.index('--')+1:]
    source, study, destination = [Path(a).resolve() for a in files]
    if destination in (source,study):
        raise ValueError("Bake to a separate file")
    bake(source, study, destination)
