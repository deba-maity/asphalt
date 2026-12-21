"""Bake the two maps for Sita's embroidered veil, in Blender 4.5.

blender -b --factory-startup --python tools/mithila/figure/bridal_weave.py \
    -- source_assets/ramayana/wedding-lotus.png OUTPUT_DIRECTORY
The shader consumes linear red/green tangent slopes and a metal mask in
blue. Both maps use the original 0..1 veil chart. No extra runtime pass.
"""
import sys
from pathlib import Path

import bpy


def weave(pattern, destination, size=1280):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.mesh.primitive_plane_add(size=1.)
    piece=bpy.context.object
    piece.name='Veil pattern'
    silk=bpy.data.materials.new('Pomegranate silk')
    silk.use_nodes=True
    piece.data.materials.append(silk)
    nodes=silk.node_tree.nodes
    nodes.clear()
    link=silk.node_tree.links.new
    uv=nodes.new('ShaderNodeTexCoord')
    mosaic=nodes.new('ShaderNodeTexImage')
    mosaic.image=bpy.data.images.load(str(pattern))
    mosaic.extension='EXTEND'
    link(uv.outputs['UV'],mosaic.inputs['Vector'])
    silk_rgb=mosaic.outputs['Color']
    channels=nodes.new('ShaderNodeSeparateXYZ')
    link(silk_rgb,channels.inputs[0])

    # Gold and silk both reflect red. Only the spun wire returns a strong
    # green component. Compress the specular peak before raising the yarn.
    wire=nodes.new('ShaderNodeMapRange')
    wire.interpolation_type='SMOOTHSTEP'
    wire.inputs['From Min'].default_value=.008
    wire.inputs['From Max'].default_value=.155
    link(channels.outputs['Y'],wire.inputs['Value'])
    raised=nodes.new('ShaderNodeBump')
    raised.inputs['Strength'].default_value=.78
    raised.inputs['Distance'].default_value=.00187
    link(wire.outputs['Result'],raised.inputs['Height'])
    packed=nodes.new('ShaderNodeVectorMath')
    packed.operation='MULTIPLY_ADD'
    packed.inputs[1].default_value=(.5,-.5,.0)
    packed.inputs[2].default_value=(.5,.5,.0)
    link(raised.outputs['Normal'],packed.inputs[0])
    relief=nodes.new('ShaderNodeSeparateXYZ')
    link(packed.outputs[0],relief.inputs[0])
    embroidery=nodes.new('ShaderNodeCombineXYZ')
    for i in range(2):
        link(relief.outputs[i],embroidery.inputs[i])
    link(wire.outputs['Result'],embroidery.inputs[2])
    scene=bpy.context.scene
    scene.render.engine='CYCLES'
    scene.cycles.samples=1
    scene.render.bake.margin=0
    scene.render.image_settings.file_format='WEBP'
    scene.render.image_settings.color_mode='RGB'
    scene.render.image_settings.quality=84
    emit=nodes.new('ShaderNodeEmission')
    surface=nodes.new('ShaderNodeOutputMaterial')
    link(emit.outputs[0],surface.inputs[0])
    for file, feed, data in [('kumkum',silk_rgb,False),
                             ('sita-veil-weave',embroidery.outputs[0],True)]:
        link(feed,emit.inputs[0])
        target=nodes.new('ShaderNodeTexImage')
        target.image=bpy.data.images.new(file,size,size,alpha=False,is_data=data)
        nodes.active=target
        bpy.ops.object.bake(type='EMIT')
        scene.view_settings.view_transform='Raw' if data else 'Standard'
        target.image.save_render(str(destination/(file+'.webp')),scene=scene)
        nodes.remove(target)


if __name__=='__main__':
    weave(*[Path(q).resolve() for q in sys.argv[sys.argv.index('--')+1:]])
