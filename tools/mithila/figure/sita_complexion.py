"""Bake the chosen Sita painting onto the mobile face with Blender 4.5.

Input order after -- is the ae03f63 atlas, the selected Sita painting
and an output WebP. Keep the hidden skin, hair, ears and eye islands
on the original chart. The rotated painting needs a different fit on
each side of the head, especially at the nostrils and brow tails.
"""
from pathlib import Path
import sys

import bpy
import numpy as np


# Coordinates in thousandths of the neutral UV chart and pixels on
# the original 1122 x 1402 painting, measured from the top left.
AXIS = [
    (0, 145, 495, 211), (0, 182, 523, 288), (0, 219, 554, 381),
    (0, 237, 565, 419), (0, 268, 578, 482), (0, 288, 586, 523),
    (0, 318, 600, 584), (0, 332, 611, 626), (0, 345, 624, 665),
    (0, 357, 628, 689), (0, 365, 630, 702), (0, 380, 635, 730),
    (0, 390, 638, 747), (0, 405, 643, 775), (0, 423, 649, 814),
    (0, 447, 661, 861), (0, 469, 670, 916), (0, 499, 679, 964)
]

BOTH = [
    # Forehead, temples and brow.
    (39,159,408,287,637,225), (77,190,329,367,713,272),
    (114,214,316,446,817,349), (151,247,296,543,850,409),
    (21,251,543,475,608,452), (42,241,505,463,657,428),
    (68,236,445,457,717,406), (89,235,396,465,766,404),
    (112,244,357,484,810,405), (126,252,331,506,835,418),
    (71,256,447,488,713,436), (43,266,518,509,663,464),
    # Upper and lower rim of each eyelid.
    (40,288,541,547,650,519), (54,278,518,518,679,475),
    (64,272,469,505,718,451), (78,274,431,518,752,455),
    (94,283,383,553,795,475), (109,284,351,565,814,471),
    (53,293,512,552,687,515), (66,295,467,559,725,506),
    (82,292,425,564,771,489), (101,298,376,578,806,497),
    (72,306,466,581,735,527), (122,302,353,598,831,492),
    # Bridge, alar wings and the groove above the lip.
    (43,323,526,607,706,559), (60,339,496,643,743,604),
    (13,347,596,675,652,664), (18,358,590,690,669,674),
    (26,358,570,691,681,669), (34,352,550,677,692,652),
    (24,367,582,701,682,684), (36,373,555,715,713,682),
    # Mouth and chin.
    (13,389,613,746,663,738), (31,396,572,774,712,736),
    (46,405,538,794,743,741), (28,405,585,789,703,760),
    (13,422,618,810,683,802), (33,415,579,805,721,774),
    (61,402,504,807,773,735), (70,427,512,852,784,789),
    (50,466,578,927,750,888), (92,441,479,888,817,805),
    # The mole sits just outside the highlight on the far cheek.
    (101,332,394,668,816,585), (133,336,358,686,850,577),
    (138,368,385,758,860,650), (84,380,464,746,785,671),
    (117,404,426,815,832,739)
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
    # The painting supplies skin only. Fade out both illustrated eyes as
    # well as the undercut at each nostril. The live corneas, eyelids and
    # nasal sill are fully modelled with their own contact shadows.
    width = np.interp(v, [150,190,235,290,348,400,441,475], [27,64,110,135,138,115,87,51])
    fade = (1.-smooth(x,width-28.,width+19.))*smooth(v,151.,212.)
    fade *= 1.-smooth(v,443.,488.)
    orbit = ((x-67.)/33.)**2+((v-284.)/14.2)**2
    fade *= smooth(orbit,1.27,3.9)
    sx, sy = registered.T
    for cx,cy,rx,ry in [(462.,536.,84.,27.),(724.,485.,84.,28.)]:
        w = ((sx-cx)/rx)**2+((sy-cy+.199*(sx-cx))/ry)**2
        fade *= smooth(w,1.01,1.72)
    # Keep the neutral receiving surface below the lower lid. Reproject
    # only the lit cheek below it, leaving the orbit to the live bake.
    underside = ((x-68.)/42.)**2+((v-306.)/13.)**2
    fade *= .033+.967*smooth(underside,.41,2.93)
    wings = ((x-17.)/10.4)**2+((v-357.)/6.4)**2
    fade *= .18+.82*smooth(wings,.39,1.99)
    under = (x/35.)**2+((v-366.)/9.)**2
    fade *= .29+.71*smooth(under,.26,1.2)
    mouth = (1.-smooth(x,38.,47.))*(1.-smooth(abs(v-405.),.6,2.4))
    fade *= 1.-.58*mouth

    # Roll the brows across the moving supraorbital ridge. Register both
    # tails in the clear part of the painted forehead and use the entire
    # sweep of each brush stroke. Keep the unpainted temple hair outside.
    knots = [14.,23.,39.,56.,68.,82.,94.,110.,123.,132.]
    centre = np.interp(x,knots,[253.,247.,241.,237.,235.8,236.4,238.8,244.,252.7,257.])
    strand = v-centre
    l = np.interp(x,knots,[555.,535.,507.,473.,442.,411.,381.,353.,333.,318.])
    r = np.interp(x,knots,[592.,612.,651.,688.,718.,749.,775.,807.,827.,841.])
    ly = np.interp(x,knots,[480.,475.,466.,460.,457.,460.,466.,486.,505.,517.])
    ry = np.interp(x,knots,[464.,450.,432.,418.,409.,404.,401.,400.,408.,421.])
    brow = np.column_stack((np.where(u<0.,l,r),np.where(u<0.,ly,ry)+strand*3.09))
    root = smooth(x,14.,24.)*(1.-smooth(x,111.,127.))
    flow = (1.-smooth(abs(strand),5.,12.))*root
    registered += (brow-registered)*flow[:,None]
    fade = np.maximum(fade,flow)
    fade *= 1.-.84*smooth(abs(strand),4.,8.)*(1.-smooth(abs(strand),17.,26.))*smooth(x,50.,108.)
    fade *= 1.-.93*smooth(x,106.,127.)*(1.-smooth(abs(v-246.),18.,30.))
    fade *= 1.-.75*smooth(x,70.,106.)*(1.-smooth(abs(v-300.),5.,22.))
    # The eyelid skin carries the highlights and umber lid crease of
    # the painting. Pair the two curved margins independently and clamp
    # the texture source on the skin side of each lash. Leave the mobile
    # cornea and the actual lip of the waterline on separate islands.
    spans = [37.,44.,50.,56.,64.,72.,80.,88.,96.,104.]
    lx = np.interp(x,spans,[541.,531.,516.,498.,476.,453.,430.,409.,386.,367.])
    rx = np.interp(x,spans,[649.,662.,675.,690.,711.,733.,754.,775.,792.,806.])
    upper = np.interp(x,spans,[288.,283.,279.,275.,272.,271.,273.,277.,281.,283.])
    lower = np.interp(x,spans,[288.,290.,292.,293.,294.,294.,293.,291.,286.,283.])
    lid_l = np.interp(x,spans,[541.,532.,521.,515.,509.,512.,521.,533.,546.,552.])
    lid_r = np.interp(x,spans,[515.,500.,485.,472.,463.,459.,461.,467.,472.,466.])
    edge_l = np.interp(x,spans,[548.,550.,554.,557.,560.,562.,563.,564.,560.,559.])
    edge_r = np.interp(x,spans,[526.,523.,519.,515.,510.,505.,499.,490.,480.,474.])
    across = smooth(x,35.,48.)*(1.-smooth(x,91.,113.))
    for distance,left,right,direction,gain in (
            (upper-v,lid_l,lid_r,-1.,.85),
            (v-lower,edge_l,edge_r,1.,.68)):
        height = direction*(1.+np.maximum(0.,distance)*1.77)
        coordinates = np.column_stack((np.where(u<0.,lx,rx),np.where(u<0.,left,right)+height))
        weight = across*smooth(distance,-.5,2.3)*(1.-smooth(distance,8.,14.))
        registered += (coordinates-registered)*weight[:,None]
        fade = np.maximum(fade,weight*gain)
    # The original dot already registers to the moving UV disc.
    fade *= smooth(np.linalg.norm(registered-[565.,419.],axis=1),12.,19.)
    uv = registered/[1122.,1402.]
    uv[:,1] = 1.-uv[:,1]
    return uv, (.89+.08*flow)*fade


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
    exposure.inputs[2].default_value = (1.0, 1.002, 1.038, 1.)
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
